import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../shared/debugLog.dart';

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

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _available = false;

  /// False when Firebase could not start, for example in a build without
  /// google-services.json or GoogleService-Info.plist. Push is then skipped.
  bool get available => _available;

  /// Call once before runApp
  Future<void> initialise() async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
      _available = true;
    } catch (e) {
      debugLog("Push notifications are unavailable: $e");
    }
  }
}
