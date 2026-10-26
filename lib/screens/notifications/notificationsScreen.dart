import 'package:flutter/material.dart';
import 'package:jiffy/jiffy.dart';

import '../../models/notificationModel.dart';
import '../../resources/R.dart';
import '../../shared/ErrorWidget.dart';
import '../../shared/loadingPage.dart';
import '../../viewmodels/NotificationsViewModel.dart';
import '../../views/baseView.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BaseView<NotificationsViewModel>(
      onModelReady: (model) {
        model.fetchNotifications();
      },
      builder: (context, model, child) => Scaffold(
        appBar: AppBar(
          title: Text("Notifications"),
        ),
        body: _body(context, model),
      ),
    );
  }

  Widget _body(BuildContext context, NotificationsViewModel model) {
    if (model.isBusy) {
      return Center(
        child: LoadingPage(),
      );
    }
    final List<NotificationModel>? notifications = model.notifications;
    if (notifications == null) {
      return ErrorWidgetWithRefreshCallback(onRefresh: model.refresh);
    }
    return RefreshIndicator(
      onRefresh: model.refresh,
      child: notifications.isEmpty
          ? CustomScrollView(
              physics: AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverFillRemaining(
                  child: Center(
                    child: Text(
                      "No notifications yet.",
                      style: TextStyle(color: R.textColPrimary, fontSize: 16),
                    ),
                  ),
                ),
              ],
            )
          : ListView.builder(
              physics: AlwaysScrollableScrollPhysics(),
              itemCount: notifications.length + (model.hasNext ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == notifications.length) return _loadMore(model);
                return _row(model, notifications[index]);
              },
            ),
    );
  }

  Widget _loadMore(NotificationsViewModel model) {
    if (model.loadMoreFailed) {
      return Center(
        child: TextButton(
          child: Text("Load more"),
          onPressed: () {
            model.loadMore();
          },
        ),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      model.loadMore();
    });
    return SizedBox(height: 80, child: LoadingPage());
  }

  Widget _row(NotificationsViewModel model, NotificationModel notification) {
    final String? time = notification.datetimeModified;
    return Card(
      elevation: 1,
      color: notification.unread ? Color(0xFFe6f0ff) : Colors.white,
      margin: EdgeInsets.only(bottom: 1),
      child: ListTile(
        title: Text(
          notification.title,
          style: TextStyle(
              fontWeight:
                  notification.unread ? FontWeight.bold : FontWeight.normal),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(notification.body),
            if (time != null)
              Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  Jiffy.parse(time).fromNow(),
                  style: TextStyle(color: R.textColPrimary, fontSize: 12),
                ),
              ),
          ],
        ),
        onTap: () {
          model.open(notification);
        },
      ),
    );
  }
}
