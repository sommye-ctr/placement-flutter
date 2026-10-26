/// A row of the Channeli notifications setting, from
/// GET /api/notifications/subscription/
class NotificationSettingModel {
  final String slug;
  final String name;
  final bool subscribed;
  final List<NotificationSettingModel> subcategories;

  NotificationSettingModel({
    required this.slug,
    required this.name,
    required this.subscribed,
    required this.subcategories,
  });

  bool get isLeaf => subcategories.isEmpty;

  /// The slugs of every leaf below this row, or of the row itself if it is one
  List<String> get leafSlugs {
    if (isLeaf) return [slug];
    return subcategories.expand((child) => child.leafSlugs).toList();
  }

  factory NotificationSettingModel.fromJson(Map<String, dynamic> json) {
    List<NotificationSettingModel> _subcategories = [];
    for (var item in json['subcategories'] ?? []) {
      _subcategories.add(NotificationSettingModel.fromJson(item));
    }
    return NotificationSettingModel(
      slug: json['slug'],
      name: json['name'] ?? '',
      subscribed: json['subscribed'] ?? false,
      subcategories: _subcategories,
    );
  }
}
