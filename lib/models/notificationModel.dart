/// A row of the in-app inbox, from GET /api/notifications/user_notifications/
class NotificationModel {
  final int id;
  final String title;
  final String body;
  final String? datetimeModified;
  bool unread;

  /// The data map sent with the push. Empty for notifications sent before
  /// pushes carried one.
  final Map<String, dynamic> data;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    this.datetimeModified,
    required this.unread,
    required this.data,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> _data =
        Map<String, dynamic>.from(json['data'] ?? {});
    return NotificationModel(
      id: json['id'],
      title: _data['title'] ?? json['category']?['name'] ?? '',
      body: json['template'] ?? '',
      datetimeModified: json['datetimeModified'],
      unread: json['unread'] ?? false,
      data: _data,
    );
  }
}
