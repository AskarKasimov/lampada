import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/log/net_log.dart';
import '../../../daily_cards/domain/entities/day_section.dart';
import '../../domain/entities/planned_reminder.dart';

/// Канал в `MainActivity`: плагин уведомлений не умеет ни открыть настройки,
/// ни сказать, покажет ли Android системный запрос ещё раз.
const notificationSettingsChannel = MethodChannel(
  'ru.lampada.lampada/notifications',
);

/// Одноцветный значок строки состояния. Цветную иконку приложения Android
/// закрасил бы сплошным кругом.
const androidNotificationIcon = 'ic_notification';

/// Платформенная часть напоминаний. Всё знание про
/// `flutter_local_notifications` и часовые пояса заканчивается здесь —
/// выше по стеку живут только [PlannedReminder] и булевы флаги.
abstract interface class NotificationService {
  /// Готовит плагин к работе. Разрешения НЕ запрашивает: система показывает
  /// запрос один раз за установку, и потратить его на холодный старт значит
  /// потерять большинство согласий.
  ///
  /// [onTap] получает нажатое напоминание, в том числе когда нажатие
  /// запустило приложение с нуля.
  Future<void> init({void Function(NotificationTap tap)? onTap});

  /// Показывает системный запрос. true — разрешили.
  Future<bool> requestPermission();

  /// Разрешены ли уведомления сейчас. Юзер мог отключить их в Настройках
  /// iOS мимо приложения, и хранимый флаг об этом не знает.
  Future<bool> isPermitted();

  /// Система отказала, и повторный запрос окна уже не покажет: разрешить
  /// уведомления можно только в настройках телефона. Так бывает на Android
  /// после второго отказа и на версиях до 13, где запроса нет вовсе.
  /// Спрашивать имеет смысл только после отказа в [requestPermission].
  Future<bool> isRequestBlocked();

  /// Открывает настройки уведомлений приложения.
  Future<void> openSettings();

  Future<void> schedule(List<PlannedReminder> reminders);

  Future<void> cancelAll();
}

/// Нажатое напоминание: раздел из payload, номер слота (по нему аналитика
/// отличает утро от вечера) и признак запуска приложения с нуля.
typedef NotificationTap = ({DaySection section, int? id, bool coldStart});

NotificationTap tapFrom({
  required String? payload,
  required int? id,
  required bool coldStart,
}) => (section: sectionFromPayload(payload), id: id, coldStart: coldStart);

/// Раздел кладётся в payload уведомления, чтобы нажатие открыло его сразу.
String payloadFor(DaySection section) => section.name;

/// Неизвестный или пустой payload (расписание прошлой версии ещё живёт в
/// системе) ведёт в «Мудрость дня», как раньше вело любое напоминание.
DaySection sectionFromPayload(String? payload) =>
    DaySection.values.asNameMap()[payload] ?? DaySection.wisdom;

class LocalNotificationService implements NotificationService {
  LocalNotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _channelId = 'daily_reminders';

  @override
  Future<void> init({void Function(NotificationTap tap)? onTap}) async {
    if (_ready) return;

    tz_data.initializeTimeZones();
    // Без явной установки зоны `tz.local` остаётся UTC, и напоминание,
    // назначенное на 9 утра, приходило бы в полночь по Москве.
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } on Exception catch (e) {
      netLog('часовой пояс не определился, остаёмся на UTC: $e');
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        android: AndroidInitializationSettings(androidNotificationIcon),
      ),
      onDidReceiveNotificationResponse: (response) => onTap?.call(
        tapFrom(payload: response.payload, id: response.id, coldStart: false),
      ),
    );
    _ready = true;

    // Нажатие, которое запустило приложение с нуля, в колбэк выше не
    // приходит: плагин отдаёт его только через детали запуска.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      final response = launch!.notificationResponse;
      onTap?.call(
        tapFrom(payload: response?.payload, id: response?.id, coldStart: true),
      );
    }
  }

  @override
  Future<bool> requestPermission() async {
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<bool> isPermitted() async {
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final granted = await ios.checkPermissions();
      return granted?.isAlertEnabled ?? false;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.areNotificationsEnabled() ?? false;
  }

  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> isRequestBlocked() async {
    if (!_isAndroid) return false;
    try {
      final canAskAgain = await notificationSettingsChannel.invokeMethod<bool>(
        'canAskAgain',
      );
      return !(canAskAgain ?? true);
    } on Exception catch (e) {
      netLog('не узнали, заблокирован ли запрос уведомлений: $e');
      return false;
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      if (_isAndroid) {
        await notificationSettingsChannel.invokeMethod<void>('openSettings');
      } else {
        await launchUrl(Uri.parse('app-settings:'));
      }
    } on Exception catch (e) {
      netLog('настройки уведомлений не открылись: $e');
    }
  }

  @override
  Future<void> schedule(List<PlannedReminder> reminders) async {
    await cancelAll();
    for (final r in reminders) {
      final at = tz.TZDateTime.from(r.at, tz.local);
      // Прошедшее время система молча проглатывает — не отправляем вовсе,
      // чтобы в логе было видно реальное расписание.
      if (!at.isAfter(tz.TZDateTime.now(tz.local))) continue;
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        scheduledDate: at,
        notificationDetails: const NotificationDetails(
          iOS: DarwinNotificationDetails(),
          android: AndroidNotificationDetails(
            _channelId,
            'Напоминания',
            channelDescription: 'Тихое напоминание о непрочитанном за день',
            importance: Importance.defaultImportance,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payloadFor(r.section),
      );
    }
    netLog('напоминаний запланировано: ${reminders.length}');
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}
