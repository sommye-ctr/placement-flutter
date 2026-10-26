import 'package:flutter/material.dart';

import '../models/notificationSettingModel.dart';
import '../resources/R.dart';
import '../shared/loadingPage.dart';
import '../viewmodels/NotificationSettingsViewModel.dart';
import 'baseView.dart';

/// The Notifications section of the Profile tab. One switch covers the
/// in-app inbox, browser push and phone push for that row.
class NotificationSettingsView extends StatelessWidget {
  const NotificationSettingsView({super.key, required this.width});
  final double width;

  @override
  Widget build(BuildContext context) {
    return BaseView<NotificationSettingsViewModel>(
      onModelReady: (model) {
        model.fetchSettings();
      },
      builder: (context, model, child) => _section(context, model),
    );
  }

  Widget _section(BuildContext context, NotificationSettingsViewModel model) {
    final NotificationSettingModel? root = model.root;
    if (model.isBusy) {
      return SizedBox(height: 80, child: LoadingPage());
    }
    if (model.loadFailed) {
      return SizedBox(
        width: width * 0.9,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _heading(),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    "Could not load your notification settings",
                    style: TextStyle(color: R.textColPrimary),
                  ),
                ),
                TextButton(
                  child: Text("Retry"),
                  onPressed: () {
                    model.fetchSettings();
                  },
                ),
              ],
            ),
          ],
        ),
      );
    }
    // The server does not have the placement rows yet
    if (root == null || root.isLeaf) return const SizedBox.shrink();
    return SizedBox(
      width: width * 0.9,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _heading(),
          ...root.subcategories.map((node) => node.isLeaf
              ? _switch(model, node, model.label(node))
              : _group(model, node)),
        ],
      ),
    );
  }

  Widget _heading() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Text(
        "Notifications",
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
      ),
    );
  }

  Widget _group(
      NotificationSettingsViewModel model, NotificationSettingModel group) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(10, 10, 0, 0),
          child: Text(
            model.label(group),
            style: TextStyle(fontSize: 17, color: R.textColPrimary),
          ),
        ),
        ...group.subcategories
            .map((season) => _switch(model, season, season.name, indent: 20)),
      ],
    );
  }

  Widget _switch(NotificationSettingsViewModel model,
      NotificationSettingModel node, String title,
      {double indent = 10}) {
    return SwitchListTile(
      dense: true,
      contentPadding: EdgeInsets.fromLTRB(indent, 0, 5, 0),
      activeThumbColor: R.primaryCol,
      title: Text(title, style: TextStyle(fontSize: 15)),
      value: model.isOn(node.slug),
      onChanged: (value) => model.toggle(node.slug, value),
    );
  }
}
