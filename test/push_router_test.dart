import 'package:flutter_test/flutter_test.dart';
import 'package:placement/services/push/push_router.dart';

void main() {
  group('PushRouter.targetFor', () {
    test('profile notifications open the profile', () {
      for (String type in [
        'profile_announcement',
        'profile_update',
        'application_status'
      ]) {
        PushTarget target =
            PushRouter.targetFor({'type': type, 'profileId': '42'});
        expect(target.route, '/profileDetail');
        expect(target.args, {'profileId': 42});
      }
    });

    test('a profile notification without a usable id opens the inbox', () {
      expect(
          PushRouter.targetFor({'type': 'profile_update', 'profileId': ''})
              .route,
          '/notifs');
      expect(
          PushRouter.targetFor({'type': 'application_status', 'profileId': 'x'})
              .route,
          '/notifs');
      expect(PushRouter.targetFor({'type': 'profile_announcement'}).route,
          '/notifs');
    });

    test('results open the Results tab on the season', () {
      PushTarget target =
          PushRouter.targetFor({'type': 'results', 'season': 'ear'});
      expect(target.route, '/home');
      expect(target.args, {'initialTab': 1, 'season': 'ear'});
    });

    test('results without a season leave the season unselected', () {
      PushTarget target =
          PushRouter.targetFor({'type': 'results', 'season': ''});
      expect(target.args, {'initialTab': 1, 'season': null});
    });

    test('credits and talk open the Profile tab', () {
      PushTarget target =
          PushRouter.targetFor({'type': 'credits_talk', 'profileId': ''});
      expect(target.route, '/home');
      expect(target.args, {'initialTab': 3});
    });

    test('an unknown type opens the inbox', () {
      expect(PushRouter.targetFor({}).route, '/notifs');
      expect(PushRouter.targetFor({'type': 'something_new'}).route, '/notifs');
    });
  });
}
