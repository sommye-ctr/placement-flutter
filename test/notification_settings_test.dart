import 'package:flutter_test/flutter_test.dart';
import 'package:placement/models/notificationSettingModel.dart';
import 'package:placement/services/generic/notificationSettingsService.dart';

const String app = 'placement_and_internship';

Map<String, dynamic> leaf(String slug, {bool subscribed = true}) =>
    {'slug': slug, 'name': slug, 'subscribed': subscribed};

Map<String, dynamic> group(String slug) => {
      'slug': '${app}__$slug',
      'name': slug,
      'subscribed': false,
      'subcategories': [
        for (String season in ['pla', 'int', 'ear'])
          leaf('${app}__${slug}__$season'),
      ],
    };

NotificationSettingModel placementTree() {
  return NotificationSettingModel.fromJson({
    'slug': app,
    'name': 'Placement and Internship',
    'subscribed': false,
    'subcategories': [
      group('profile_announcement'),
      group('profile_update'),
      group('results'),
      leaf('${app}__app_status_update'),
      leaf('${app}__credits_audit', subscribed: false),
    ],
  });
}

void main() {
  test('the tree has the 11 leaves of the contract', () {
    expect(placementTree().leafSlugs.length, 11);
  });

  test('the body holds all 15 slugs, with the root and groups dropped', () {
    NotificationSettingModel root = placementTree();
    Map<String, List<String>> body = NotificationSettingsService.saveBody(
        root, {'${app}__results__ear': false});

    expect(body['save']!.length + body['drop']!.length, 15);
    expect(body['drop'], containsAll([
      app,
      '${app}__profile_announcement',
      '${app}__profile_update',
      '${app}__results',
    ]));
    expect(body['drop'], contains('${app}__results__ear'));
    expect(body['save'], isNot(contains('${app}__results__ear')));
  });

  test('a leaf missing from the switches keeps its server state', () {
    Map<String, List<String>> body =
        NotificationSettingsService.saveBody(placementTree(), {});

    expect(body['save'], contains('${app}__app_status_update'));
    expect(body['drop'], contains('${app}__credits_audit'));
  });

  test('a switch turned on moves its slug to save', () {
    Map<String, List<String>> body = NotificationSettingsService.saveBody(
        placementTree(), {'${app}__credits_audit': true});

    expect(body['save'], contains('${app}__credits_audit'));
    expect(body['drop'], isNot(contains('${app}__credits_audit')));
  });
}
