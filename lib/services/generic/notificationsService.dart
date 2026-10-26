import 'dart:convert';

import '../../locator.dart';
import '../../models/notificationModel.dart';
import '../../resources/endpoints.dart';
import 'requestService.dart';

/// One page of the inbox
class NotificationPage {
  final List<NotificationModel> notifications;
  final bool hasNext;

  NotificationPage(this.notifications, this.hasNext);
}

class NotificationsService {
  final RequestService _requestService = locator<RequestService>();

  /// Returns null when the request failed. Pages hold 10 rows, newest first.
  Future<NotificationPage?> fetchPage(int page) async {
    var _res = await _requestService.makeJsonRequest(
        'GET',
        EndPoints.HOST +
            EndPoints.USER_NOTIFICATIONS +
            '?app=placement_and_internship&page=' +
            page.toString());
    if (_res == null || _res.statusCode != 200) return null;
    var _data = json.decode(_res.body);
    List<NotificationModel> _list = [];
    for (var n in _data['results']) {
      _list.add(NotificationModel.fromJson(n));
    }
    return NotificationPage(_list, _data['next'] != null);
  }

  Future<bool> markRead(int notificationId) async {
    var _res = await _requestService.makeJsonRequest(
      'POST',
      EndPoints.HOST + EndPoints.NOTIFICATIONS_READ,
      body: {
        'ids': [notificationId]
      },
    );
    return _res != null && _res.statusCode == 201;
  }
}
