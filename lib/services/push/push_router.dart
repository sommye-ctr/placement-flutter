import '../../locator.dart';
import '../auth/auth_service.dart';
import '../routing/navigationService.dart';

/// The screen a notification opens
class PushTarget {
  final String route;
  final Map<String, dynamic> args;

  const PushTarget(this.route, [this.args = const {}]);
}

/// Opens the screen for a notification's data map. Every entry point goes
/// through [open]: a tap on a push or on a local notification, a cold start
/// from either, and a row in the inbox.
class PushRouter {
  PushTarget? _pending;
  int _homePages = 0;

  static PushTarget targetFor(Map<String, dynamic> data) {
    switch (data['type']) {
      case 'profile_announcement':
      case 'profile_update':
      case 'application_status':
        int? _profileId = int.tryParse(data['profileId']?.toString() ?? '');
        if (_profileId == null) return PushTarget('/notifs');
        return PushTarget('/profileDetail', {'profileId': _profileId});
      case 'results':
        String _season = data['season']?.toString() ?? '';
        return PushTarget('/home', {
          'initialTab': 1,
          'season': _season.isEmpty ? null : _season,
        });
      case 'credits_talk':
        return PushTarget('/home', {'initialTab': 3});
      default:
        return PushTarget('/notifs');
    }
  }

  void open(Map<String, dynamic> data) {
    if (!AuthService().authStateListener()) return;
    PushTarget _target = targetFor(data);
    // On a cold start the splash screen clears the route stack after two
    // seconds, so the target waits for HomePage instead
    if (_homePages == 0) {
      _pending = _target;
      return;
    }
    _go(_target);
  }

  /// HomePage calls this after its first frame
  void homeShown() {
    _homePages++;
    PushTarget? _target = _pending;
    _pending = null;
    if (_target != null && AuthService().authStateListener()) _go(_target);
  }

  void homeClosed() {
    _homePages--;
  }

  /// Drops a target that has not been opened yet, on logout
  void clear() {
    _pending = null;
  }

  void _go(PushTarget target) {
    NavigationService _navigation = locator<NavigationService>();
    if (target.route == '/home') {
      _navigation.navigateToWithRemove(target.route, target.args);
    } else {
      _navigation.navigateTo(target.route, target.args);
    }
  }
}
