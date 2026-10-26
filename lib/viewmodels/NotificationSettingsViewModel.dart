import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../locator.dart';
import '../models/notificationSettingModel.dart';
import '../services/generic/notificationSettingsService.dart';
import 'BaseViewModel.dart';

class NotificationSettingsViewModel extends BaseViewModel {
  final NotificationSettingsService _service =
      locator<NotificationSettingsService>();

  NotificationSettingModel? _root;
  NotificationSettingModel? get root => _root;
  bool _loadFailed = false;
  bool get loadFailed => _loadFailed;

  /// What each leaf switch shows
  Map<String, bool> _switches = {};

  /// The last state the server confirmed, put back when a save fails and the
  /// settings cannot be read again
  Map<String, bool> _confirmed = {};

  bool _saving = false;
  bool _saveQueued = false;

  /// Labels from the app's design, by slug. Other rows use the server's name.
  static const Map<String, String> _labels = {
    'placement_and_internship__profile_announcement': 'New profiles',
    'placement_and_internship__profile_update': 'Profile updates',
    'placement_and_internship__results': 'Results',
    'placement_and_internship__app_status_update': 'My application status',
    'placement_and_internship__credits_audit': 'Credits and talk',
  };

  String label(NotificationSettingModel node) => _labels[node.slug] ?? node.name;

  bool isOn(String slug) => _switches[slug] ?? false;

  Future<void> fetchSettings() async {
    setLoading();
    NotificationSettingModel? _fetched = await _service.fetch();
    _loadFailed = _fetched == null;
    if (_fetched != null) _apply(_fetched);
    setIdle();
  }

  void _apply(NotificationSettingModel root) {
    _root = root;
    _switches = _readLeaves(root);
    _confirmed = Map.of(_switches);
  }

  /// A leaf reads as on when it or any row above it is subscribed
  Map<String, bool> _readLeaves(NotificationSettingModel node,
      [bool parentOn = false]) {
    bool _on = parentOn || node.subscribed;
    if (node.isLeaf) return {node.slug: _on};
    Map<String, bool> _leaves = {};
    for (var child in node.subcategories) {
      _leaves.addAll(_readLeaves(child, _on));
    }
    return _leaves;
  }

  /// Shows the change at once, then saves. A toggle during a save is sent
  /// when that save finishes. Each body holds the whole state, so the last
  /// one wins.
  void toggle(String slug, bool value) {
    _switches[slug] = value;
    reload();
    _saveQueued = true;
    if (!_saving) _save();
  }

  Future<void> _save() async {
    NotificationSettingModel? _tree = _root;
    if (_tree == null) return;
    _saving = true;
    while (_saveQueued) {
      _saveQueued = false;
      Map<String, bool> _sent = Map.of(_switches);
      if (await _service.save(_tree, _sent)) {
        _confirmed = _sent;
        continue;
      }
      Fluttertoast.showToast(
          msg: "Could not save your notification settings",
          textColor: Colors.red,
          toastLength: Toast.LENGTH_LONG);
      NotificationSettingModel? _fetched = await _service.fetch();
      if (_fetched != null) {
        _apply(_fetched);
      } else {
        _switches = Map.of(_confirmed);
      }
      // The server's state replaces any toggle made while this ran
      _saveQueued = false;
      reload();
    }
    _saving = false;
  }
}
