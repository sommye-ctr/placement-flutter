import 'package:flutter_test/flutter_test.dart';
import 'package:placement/models/notificationModel.dart';

void main() {
  test('the title comes from the push data map', () {
    NotificationModel n = NotificationModel.fromJson({
      'id': 7,
      'template': 'Acme (SDE) is open.',
      'category': {'name': 'Placement'},
      'data': {
        'title': 'New profiles · Placement',
        'type': 'profile_announcement',
        'profileId': '42',
      },
      'datetimeModified': '2026-10-26T10:00:00+05:30',
      'unread': true,
    });
    expect(n.title, 'New profiles · Placement');
    expect(n.body, 'Acme (SDE) is open.');
    expect(n.unread, true);
    expect(n.data['profileId'], '42');
  });

  test('a row without a data map falls back to the category name', () {
    NotificationModel n = NotificationModel.fromJson({
      'id': 8,
      'template': 'Old notification',
      'category': {'name': 'Profile Announcement'},
      'data': null,
      'unread': false,
    });
    expect(n.title, 'Profile Announcement');
    expect(n.data, isEmpty);
  });
}
