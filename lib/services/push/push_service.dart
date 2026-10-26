import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_settings/app_settings.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../locator.dart';
import '../../resources/endpoints.dart';
import '../../shared/debugLog.dart';
import '../auth/auth_service.dart';
import '../generic/requestService.dart';
import '../routing/navigationService.dart';
import 'push_router.dart';

/// Runs in its own isolate when a push arrives while the app is in the
/// background. The OS shows the notification itself, so there is nothing to
/// do. It must not open Hive, since the app's isolate may hold the box.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {}

class PushService {
  static const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'placement_default',
    'Placement notifications',
    description:
        'New profiles, profile updates, results, application status, credits and talk',
    importance: Importance.high,
  );

  final AuthService _auth = AuthService();
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _available = false;

  /// False when Firebase could not start, for example in a build without
  /// google-services.json or GoogleService-Info.plist. Push is then skipped.
  bool get available => _available;

  /// True from register until logout. Token refreshes are only posted while
  /// it is set, so a refresh during logout cannot register the token again.
  bool _registered = false;
  bool _permitted = false;
  StreamSubscription<String>? _tokenRefresh;

  /// Call once before runApp
  Future<void> initialise() async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      await _localNotifications.initialize(
        settings: InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/launcher_icon'),
          // Permission is asked for through FirebaseMessaging in register
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) =>
            _openPayload(response.payload),
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
      _available = true;
    } catch (e) {
      debugLog("Push notifications are unavailable: $e");
      return;
    }
    await _listen();
  }

  Future<void> _listen() async {
    PushRouter _router = locator<PushRouter>();
    // Neither OS shows a push while the app is in the foreground
    FirebaseMessaging.onMessage.listen(_showInForeground);
    FirebaseMessaging.onMessageOpenedApp
        .listen((message) => _router.open(message.data));
    try {
      RemoteMessage? _initial =
          await FirebaseMessaging.instance.getInitialMessage();
      if (_initial != null) {
        _router.open(_initial.data);
        return;
      }
      NotificationAppLaunchDetails? _launch =
          await _localNotifications.getNotificationAppLaunchDetails();
      if (_launch != null && _launch.didNotificationLaunchApp) {
        _openPayload(_launch.notificationResponse?.payload);
      }
    } catch (e) {
      debugLog("Reading the notification that opened the app failed: $e");
    }
  }

  Future<void> _showInForeground(RemoteMessage message) async {
    Map<String, dynamic> _data = message.data;
    try {
      await _localNotifications.show(
        id: int.tryParse(_data['notificationId']?.toString() ?? '') ??
            DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
        title: _data['title'] ?? message.notification?.title,
        body: message.notification?.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        payload: json.encode(_data),
      );
    } catch (e) {
      debugLog("Showing a foreground notification failed: $e");
    }
  }

  void _openPayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    try {
      locator<PushRouter>()
          .open(Map<String, dynamic>.from(json.decode(payload)));
    } catch (e) {
      debugLog("Opening a notification failed: $e");
    }
  }

  /// Call after login and on every launch while logged in. Asks for
  /// permission if it is not granted, then posts this phone's token.
  Future<void> register() async {
    if (!_available || _registered) return;
    _registered = true;
    // The server subscribes registration tokens to topics and sends to them
    // with firebase-admin. The newer register()/onRegistered API gives a
    // Firebase Installation ID instead, which it cannot use.
    _tokenRefresh ??=
        // ignore: deprecated_member_use
        FirebaseMessaging.instance.onTokenRefresh.listen(_postToken);
    try {
      _permitted = await _ensurePermission();
      if (!_permitted) return;
      // ignore: deprecated_member_use
      String? _token = await FirebaseMessaging.instance.getToken();
      if (_token != null) await _postToken(_token);
    } catch (e) {
      debugLog("Push registration failed: $e");
    }
  }

  /// Call on logout, before the access token is deleted. Both steps are best
  /// effort, so logout always completes.
  Future<void> unregister() async {
    _registered = false;
    _permitted = false;
    locator<PushRouter>().clear();
    if (!_available) return;
    await locator<RequestService>().makeJsonRequest(
      'DELETE',
      EndPoints.HOST + EndPoints.NOTIFICATIONS_TOKEN,
      body: {'client_identifier': await _auth.pushClientIdentifier()},
      timeout: const Duration(seconds: 5),
    );
    try {
      // Once deleted here FCM rejects the old token, so this phone stops
      // getting pushes even if the request above failed offline
      await FirebaseMessaging.instance
          // ignore: deprecated_member_use
          .deleteToken()
          .timeout(const Duration(seconds: 5));
    } catch (e) {
      debugLog("Deleting the push token failed: $e");
    }
  }

  Future<bool> _ensurePermission() async {
    FirebaseMessaging _messaging = FirebaseMessaging.instance;
    NotificationSettings _settings = await _messaging.getNotificationSettings();
    if (_isGranted(_settings.authorizationStatus)) return true;
    if (_osWillNotAsk(_settings.authorizationStatus)) {
      await _offerSettings();
      return false;
    }
    _settings = await _messaging.requestPermission();
    return _isGranted(_settings.authorizationStatus);
  }

  bool _isGranted(AuthorizationStatus status) {
    return status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
  }

  /// iOS reports a refusal as denied and never shows the prompt again.
  /// Android 13+ reports deniedPermanently after the second refusal.
  bool _osWillNotAsk(AuthorizationStatus status) {
    return status == AuthorizationStatus.deniedPermanently ||
        (Platform.isIOS && status == AuthorizationStatus.denied);
  }

  Future<void> _offerSettings() async {
    BuildContext? _context =
        locator<NavigationService>().navigatorKey.currentContext;
    if (_context == null) return;
    await showDialog(
        context: _context,
        builder: (context) => AlertDialog(
              content: Text(
                  "Notifications are turned off for Placement Online. Turn them on in Settings to hear about new profiles, results and your applications."),
              actions: <Widget>[
                TextButton(
                  child: Text("Not now"),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                TextButton(
                  child: Text("Open settings"),
                  onPressed: () {
                    Navigator.of(context).pop();
                    AppSettings.openAppSettings(
                        type: AppSettingsType.notification);
                  },
                ),
              ],
            ));
  }

  Future<void> _postToken(String token) async {
    if (!_registered || !_permitted) return;
    await locator<RequestService>().makeJsonRequest(
      'POST',
      EndPoints.HOST + EndPoints.NOTIFICATIONS_TOKEN,
      body: {
        'token': token,
        'client_identifier': await _auth.pushClientIdentifier(),
      },
    );
  }
}
