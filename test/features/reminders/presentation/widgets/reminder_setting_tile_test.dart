import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/analytics/analytics_provider.dart';
import 'package:lampada/core/storage/shared_preferences_provider.dart';
import 'package:lampada/core/theme/app_theme.dart';
import 'package:lampada/features/reminders/data/services/notification_service.dart';
import 'package:lampada/features/reminders/domain/entities/planned_reminder.dart';
import 'package:lampada/features/reminders/presentation/providers/providers.dart';
import 'package:lampada/features/reminders/presentation/widgets/reminder_setting_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../support/fake_analytics.dart';

class _Notifications implements NotificationService {
  _Notifications({required this.permitted});

  bool permitted;
  int settingsOpened = 0;

  @override
  Future<void> init({void Function(NotificationTap tap)? onTap}) async {}
  @override
  Future<bool> requestPermission() async => permitted;
  @override
  Future<bool> isPermitted() async => permitted;
  @override
  Future<bool> isRequestBlocked() async => !permitted;
  @override
  Future<void> openSettings() async => settingsOpened++;
  @override
  Future<void> schedule(List<PlannedReminder> reminders) async {}
  @override
  Future<void> cancelAll() async {}
}

void main() {
  late ProviderContainer container;
  late SharedPreferences prefs;

  Future<void> pumpTile(
    WidgetTester tester,
    _Notifications notifications, {
    required bool enabled,
  }) async {
    SharedPreferences.setMockInitialValues({
      'flutter.reminders_enabled': enabled,
      'flutter.reminders_asked': true,
    });
    prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        analyticsProvider.overrideWithValue(FakeAnalytics()),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: ReminderSettingTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool shown(WidgetTester tester) =>
      tester.widget<Switch>(find.byType(Switch)).value;

  testWidgets('в строке только название и переключатель', (tester) async {
    await pumpTile(tester, _Notifications(permitted: true), enabled: true);

    expect(find.byType(Text), findsOneWidget);
    expect(find.text('Напоминания'), findsOneWidget);
  });

  testWidgets('без разрешения системы переключатель выключен', (tester) async {
    await pumpTile(tester, _Notifications(permitted: false), enabled: true);

    expect(shown(tester), isFalse);
  });

  testWidgets('отказ системы объясняется и ведёт в настройки', (tester) async {
    final notifications = _Notifications(permitted: false);
    await pumpTile(tester, notifications, enabled: false);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.textContaining('выключены в настройках'), findsOneWidget);
    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();
    expect(notifications.settingsOpened, 1);

    // Вернулись, разрешив: напоминания включены без второго нажатия.
    notifications.permitted = true;
    container.invalidate(remindersPermittedProvider);
    await tester.pumpAndSettle();
    expect(shown(tester), isTrue);
    expect(prefs.getBool('reminders_enabled'), isTrue);
  });

  testWidgets('выданное разрешение включает без подсказки', (tester) async {
    await pumpTile(tester, _Notifications(permitted: true), enabled: false);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(shown(tester), isTrue);
    expect(find.byType(SnackBar), findsNothing);
  });
}
