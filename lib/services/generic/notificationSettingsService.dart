import 'dart:convert';

import '../../locator.dart';
import '../../models/notificationSettingModel.dart';
import '../../resources/endpoints.dart';
import 'requestService.dart';

/// Reads and writes the placement rows of the Channeli notifications setting,
/// the same rows as Settings → Manage notifications on the website
class NotificationSettingsService {
  static const String APP = 'placement_and_internship';

  final RequestService _requestService = locator<RequestService>();

  /// Returns the placement root, or null when the request failed. The root
  /// has no rows when the server does not have the placement tree yet.
  Future<NotificationSettingModel?> fetch() async {
    var _res = await _requestService.makeJsonRequest('GET',
        EndPoints.HOST + EndPoints.NOTIFICATIONS_SUBSCRIPTION + '?app=' + APP);
    if (_res == null || _res.statusCode != 200) return null;
    List<dynamic> _roots = json.decode(_res.body);
    if (_roots.isEmpty) {
      return NotificationSettingModel(
          slug: APP, name: '', subscribed: false, subcategories: []);
    }
    return NotificationSettingModel.fromJson(_roots.first);
  }

  /// Saves the whole placement tree. True only on a 201.
  Future<bool> save(
      NotificationSettingModel root, Map<String, bool> switches) async {
    var _res = await _requestService.makeJsonRequest(
      'POST',
      EndPoints.HOST + EndPoints.NOTIFICATIONS_SUBSCRIPTION,
      body: saveBody(root, switches),
    );
    return _res != null && _res.statusCode == 201;
  }

  /// Every row of the tree has to be in the body, or the server answers 500.
  /// The root and the groups always go in drop: they keep their children, so
  /// their state follows the leaves.
  static Map<String, List<String>> saveBody(
      NotificationSettingModel root, Map<String, bool> switches) {
    List<String> _save = [];
    List<String> _drop = [];
    void _walk(NotificationSettingModel node) {
      if (node.isLeaf && (switches[node.slug] ?? node.subscribed)) {
        _save.add(node.slug);
      } else {
        _drop.add(node.slug);
      }
      node.subcategories.forEach(_walk);
    }

    _walk(root);
    return {'save': _save, 'drop': _drop};
  }
}
