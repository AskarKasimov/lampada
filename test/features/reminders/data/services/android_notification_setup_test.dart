import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/features/reminders/data/services/notification_service.dart';

/// Без этих нативных деклараций плагин молчит: будильник срабатывает, а
/// показать уведомление некому, и ошибки нет ни в коде, ни в логах.
void main() {
  const main = 'android/app/src/main';

  test('манифест объявляет ресиверы запланированных уведомлений', () {
    final manifest = File('$main/AndroidManifest.xml').readAsStringSync();

    for (final receiver in [
      'ScheduledNotificationReceiver',
      'ScheduledNotificationBootReceiver',
    ]) {
      expect(
        manifest,
        contains('com.dexterous.flutterlocalnotifications.$receiver"'),
      );
    }
    expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
    expect(manifest, contains('android.intent.action.BOOT_COMPLETED'));
    expect(manifest, contains('android.intent.action.MY_PACKAGE_REPLACED'));
  });

  test('значок уведомления есть и защищён от сжатия ресурсов', () {
    // Имя значка живёт только в Dart: R8 его не видит и выбросил бы файл,
    // а без значка инициализация плагина падает на старте.
    expect(
      File('$main/res/drawable/$androidNotificationIcon.xml').existsSync(),
      isTrue,
    );
    expect(
      File('$main/res/raw/keep.xml').readAsStringSync(),
      contains('@drawable/$androidNotificationIcon'),
    );
  });

  group('системные настройки уведомлений', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <String>[];
    var canAskAgain = false;

    setUp(() {
      calls.clear();
      messenger.setMockMethodCallHandler(notificationSettingsChannel, (
        call,
      ) async {
        calls.add(call.method);
        return call.method == 'canAskAgain' ? canAskAgain : null;
      });
    });
    tearDown(
      () =>
          messenger.setMockMethodCallHandler(notificationSettingsChannel, null),
    );

    test('запрос заблокирован, если Android больше не покажет окно', () async {
      canAskAgain = false;
      expect(await LocalNotificationService().isRequestBlocked(), isTrue);
      canAskAgain = true;
      expect(await LocalNotificationService().isRequestBlocked(), isFalse);
    });

    test('настройки открываются через платформенный канал', () async {
      await LocalNotificationService().openSettings();
      expect(calls, ['openSettings']);
    });

    test('канал и методы совпадают с нативной стороной', () {
      final activity = File(
        '$main/kotlin/ru/lampada/lampada/MainActivity.kt',
      ).readAsStringSync();
      expect(activity, contains('"${notificationSettingsChannel.name}"'));
      expect(activity, contains('"openSettings"'));
      expect(activity, contains('"canAskAgain"'));
    });
  });

  test('ошибка канала не считается блокировкой', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          notificationSettingsChannel,
          (_) async => throw PlatformException(code: 'x'),
        );
    expect(await LocalNotificationService().isRequestBlocked(), isFalse);
  });
}
