// Единственное место, где presentation фичи видит data.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/result/result.dart';
import '../../../../core/storage/shared_preferences_provider.dart';
import '../../data/repositories/prefs_reminder_repository.dart';
import '../../data/repositories/prefs_return_prompt_repository.dart';
import '../../data/services/notification_service.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../../domain/repositories/return_prompt_repository.dart';
import '../../domain/usecases/claim_return_reminder_prompt.dart';
import '../../domain/usecases/plan_reminders.dart';

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotificationService(),
);

final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => PrefsReminderRepository(ref.watch(sharedPreferencesProvider)),
);

const planReminders = PlanReminders();

final returnPromptRepositoryProvider = Provider<ReturnPromptRepository>(
  (ref) => PrefsReturnPromptRepository(ref.watch(sharedPreferencesProvider)),
);

final claimReturnReminderPromptProvider = Provider<ClaimReturnReminderPrompt>(
  (ref) => ClaimReturnReminderPrompt(ref.watch(returnPromptRepositoryProvider)),
);

/// Разрешает ли система уведомления прямо сейчас. Юзер меняет это в
/// настройках телефона мимо приложения, поэтому `ReminderScheduler`
/// перечитывает значение при каждом возврате из фона.
final remindersPermittedProvider = FutureProvider<bool>((ref) async {
  try {
    return await ref.watch(notificationServiceProvider).isPermitted();
  } on Object {
    // Сбой проверки не повод снимать напоминания: лишнее расписание система
    // сама не покажет.
    return true;
  }
});

/// Настройка напоминаний. Загружается один раз и живёт в состоянии: экран
/// запроса, Профиль и планировщик должны видеть одно и то же.
final reminderSettingsProvider =
    AsyncNotifierProvider<ReminderSettingsNotifier, ReminderSettings>(
      ReminderSettingsNotifier.new,
    );

class ReminderSettingsNotifier extends AsyncNotifier<ReminderSettings> {
  @override
  Future<ReminderSettings> build() async {
    final result = await ref.read(reminderRepositoryProvider).load();
    return switch (result) {
      Success(value: final s) => s,
      // Сбой чтения настройки не должен ломать экран: считаем, что
      // напоминания выключены и мы ещё не спрашивали.
      Failure() => ReminderSettings.initial,
    };
  }

  /// Спрашивает разрешение у системы и запоминает исход.
  ///
  /// [asked] ставим в любом случае, даже при отказе: iOS больше не покажет
  /// системный запрос, и повторно предлагать его — обманывать.
  Future<bool> requestAndEnable() async {
    final granted = await ref
        .read(notificationServiceProvider)
        .requestPermission();
    // До сохранения: иначе переключатель успел бы мигнуть выключенным.
    ref.invalidate(remindersPermittedProvider);
    await ref.read(remindersPermittedProvider.future);
    final saved = await _save(ReminderSettings(enabled: granted, asked: true));
    return granted && saved;
  }

  /// Отказ на нашем экране, без системного запроса. Разрешение остаётся
  /// непотраченным — включить можно позже из Профиля.
  Future<void> declineForNow() =>
      _save(const ReminderSettings(enabled: false, asked: true));

  /// Ведёт в настройки телефона, когда системный запрос уже не показать.
  /// Напоминания считаем желанными сразу: как только юзер разрешит их там,
  /// они заработают без второго нажатия в приложении.
  Future<void> openSystemSettings() async {
    await _save(const ReminderSettings(enabled: true, asked: true));
    await ref.read(notificationServiceProvider).openSettings();
  }

  /// false — напоминания просили включить, но система не разрешила.
  Future<bool> setEnabled({required bool enabled}) async {
    final analytics = ref.read(analyticsProvider);
    if (!enabled) {
      await ref.read(notificationServiceProvider).cancelAll();
      await _save(const ReminderSettings(enabled: false, asked: true));
      analytics.log(AnalyticsEvent.remindersToggled(enabled: false));
      return true;
    }
    final granted = await requestAndEnable();
    analytics.log(
      AnalyticsEvent.remindersToggled(enabled: true, osGranted: granted),
    );
    return granted;
  }

  Future<bool> _save(ReminderSettings settings) async {
    final result = await ref.read(reminderRepositoryProvider).save(settings);
    return switch (result) {
      Success() => () {
        state = AsyncData(settings);
        return true;
      }(),
      Failure() => false,
    };
  }
}
