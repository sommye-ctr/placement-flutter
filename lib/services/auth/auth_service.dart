import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../locator.dart';
import '../../resources/endpoints.dart';
import '../../resources/strings.dart';
import '../../shared/GlobalCache.dart';
import '../../shared/debugLog.dart';
import '../push/push_service.dart';

class AuthService {
  // FetchService _fetchService;
  static final AuthService _auth = AuthService._internal();

  factory AuthService() => _auth;

  AuthService._internal() {
    initState();
  }

  Future<void> initState() async {
    await _openEncryptedBox();
  }

  var _box;
  Future<int> signInWithEmailPassword(Map<String, String> data) async {
    var jsonData;
    try {
      var res = await http.post(Uri.parse(EndPoints.HOST + EndPoints.LOGIN),
          body: data);
      debugLog("Login request returned status ${res.statusCode}");
      if (res.statusCode == 200) {
        jsonData = json.decode(res.body);
        await _encrypt(jsonData["access"], jsonData["refresh"]);
        return 0;
      }
      return -2;
    } catch (e) {
      debugLog(e.toString());
      return -1;
    }
  }

  Future<void> refreshToken() async {
    var _jsonData;
    String? _refresh = _box.get('refresh');
    try {
      var _res = await http.post(
        Uri.parse(EndPoints.HOST + EndPoints.REFRESH),
        body: {'refresh': _refresh},
      );
      if (_res.statusCode == 200) {
        _jsonData = json.decode(_res.body);
        _encryptToken(_jsonData['access']);
      }
    } catch (e) {}
  }

  bool authStateListener() {
    return !(_box.get('access', defaultValue: '') == '');
  }

  dynamic logOut() async {
    GlobalCache _cache = locator<GlobalCache>();
    _cache.branchWiseResults = null;
    _cache.companyWiseResults = null;
    _cache.filterFields = null;
    _cache.profilesForMe = null;
    _cache.profilesOpenForAll = null;
    _cache.candidateData = null;
    // Needs the access token, so it runs before the keys are deleted
    await locator<PushService>().unregister();
    await _box.delete('access');
    await _box.delete('refresh');
    return true;
  }

  /// Names this install's push token on the server. It is created once and
  /// kept across logins, so a new login replaces the token instead of adding one.
  Future<String> pushClientIdentifier() async {
    String? _identifier = _box.get('pushClientIdentifier');
    if (_identifier == null) {
      _identifier = 'placement-app:' + Uuid().v4();
      await _box.put('pushClientIdentifier', _identifier);
    }
    return _identifier;
  }

  _encrypt(String access, String refresh) async {
    await _box.put('access', access);
    await _box.put('refresh', refresh);
  }

  fetchHeaderProvider(String endpoint) async {
    String _access = await _box.get('access');
    return {'Authorization': 'Bearer ' + _access};
  }

  _encryptToken(String access) {
    _box.put('access', access);
  }

  Future<void> _openEncryptedBox() async {
    debugLog("initialising box");
    await Hive.initFlutter();
    await Hive.openBox(Strings.AUTH_BOX);
    _box = Hive.box(Strings.AUTH_BOX);
    await refreshToken();
  }
}
