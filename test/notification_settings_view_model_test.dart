import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:placement/locator.dart';
import 'package:placement/models/notificationSettingModel.dart';
import 'package:placement/services/generic/notificationSettingsService.dart';
import 'package:placement/viewmodels/NotificationSettingsViewModel.dart';

const String status = 'placement_and_internship__app_status_update';
const String credits = 'placement_and_internship__credits_audit';

NotificationSettingModel tree({bool statusOn = true, bool creditsOn = true}) {
  return NotificationSettingModel.fromJson({
    'slug': 'placement_and_internship',
    'name': 'Placement and Internship',
    'subscribed': false,
    'subcategories': [
      {'slug': status, 'name': 'Status', 'subscribed': statusOn},
      {'slug': credits, 'name': 'Credits', 'subscribed': creditsOn},
    ],
  });
}

/// Saves wait until the test completes them
class FakeSettingsService implements NotificationSettingsService {
  NotificationSettingModel? serverTree = tree();
  final List<Map<String, bool>> saved = [];
  final List<Completer<bool>> saves = [];

  @override
  Future<NotificationSettingModel?> fetch() async => serverTree;

  @override
  Future<bool> save(NotificationSettingModel root, Map<String, bool> switches) {
    saved.add(Map.of(switches));
    saves.add(Completer<bool>());
    return saves.last.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeSettingsService service;
  late NotificationSettingsViewModel model;
  int toasts = 0;

  setUp(() async {
    toasts = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('PonnamKarthik/fluttertoast'), (call) async {
      toasts++;
      return true;
    });
    await locator.reset();
    service = FakeSettingsService();
    locator.registerSingleton<NotificationSettingsService>(service);
    model = NotificationSettingsViewModel();
    await model.fetchSettings();
  });

  test('a toggle shows at once and saves', () async {
    model.toggle(status, false);
    expect(model.isOn(status), false);
    expect(service.saved, [
      {status: false, credits: true}
    ]);
  });

  test('toggles during a save are sent together when it finishes', () async {
    model.toggle(status, false);
    model.toggle(credits, false);
    model.toggle(status, true);
    expect(service.saved.length, 1);

    service.saves[0].complete(true);
    await pumpEventQueue();

    expect(service.saved.length, 2);
    expect(service.saved[1], {status: true, credits: false});
  });

  test('a failed save shows a toast and the server state', () async {
    model.toggle(status, false);
    service.serverTree = tree(statusOn: true, creditsOn: false);

    service.saves[0].complete(false);
    await pumpEventQueue();

    expect(toasts, 1);
    expect(model.isOn(status), true);
    expect(model.isOn(credits), false);
  });

  test('when the server cannot be read either, the last saved state returns',
      () async {
    model.toggle(credits, false);
    service.saves[0].complete(true);
    await pumpEventQueue();

    model.toggle(status, false);
    service.serverTree = null;
    service.saves[1].complete(false);
    await pumpEventQueue();

    expect(model.isOn(status), true);
    expect(model.isOn(credits), false);
  });
}
