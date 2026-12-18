import '../result/result.dart';

/// Каталог событий аналитики. Имена и допустимые значения живут только
/// здесь, чтобы строки не расходились по коду; карта событий с вопросами,
/// на которые они отвечают, лежит в docs/superpowers/specs.
///
/// Правила: имена `объект_действие` в snake_case, без текста контента, URL и
/// дат; дату передаём сдвигом от сегодня (`day_offset`).
class AnalyticsEvent {
  AnalyticsEvent._(this.name, [Map<String, Object?> params = const {}])
    : params = {
        for (final MapEntry(:key, :value) in params.entries)
          if (value != null) key: value is Enum ? _snake(value.name) : value,
      };

  final String name;
  final Map<String, Object> params;

  // Онбординг.
  factory AnalyticsEvent.onboardingStepViewed(OnboardingStep step) =>
      AnalyticsEvent._('onboarding_step_viewed', {'step': step});
  factory AnalyticsEvent.onboardingCompleted() =>
      AnalyticsEvent._('onboarding_completed');
  factory AnalyticsEvent.onboardingVideoFailed() =>
      AnalyticsEvent._('onboarding_video_failed');

  // Лампада.
  factory AnalyticsEvent.lampLit({
    required LampSource source,
    required int streak,
    required bool restarted,
  }) => AnalyticsEvent._('lamp_lit', {
    'source': source,
    'streak': streak,
    'restarted': restarted,
  });

  // Мудрость дня.
  factory AnalyticsEvent.wisdomOpened({
    required OpenSource source,
    required int dayOffset,
    required int cardsTotal,
    required bool resumed,
    required bool alreadyCompleted,
  }) => AnalyticsEvent._('wisdom_opened', {
    'source': source,
    'day_offset': dayOffset,
    'cards_total': cardsTotal,
    'resumed': resumed,
    'already_completed': alreadyCompleted,
  });
  factory AnalyticsEvent.wisdomCompleted({
    required int dayOffset,
    required bool countsStreak,
    required int lifetimeDays,
  }) => AnalyticsEvent._('wisdom_completed', {
    'day_offset': dayOffset,
    'counts_streak': countsStreak,
    'lifetime_days': lifetimeDays,
  });
  factory AnalyticsEvent.wisdomClosed({
    required int dayOffset,
    required int pagesSeen,
    required int pagesTotal,
    required bool completed,
  }) => AnalyticsEvent._('wisdom_closed', {
    'day_offset': dayOffset,
    'pages_seen': pagesSeen,
    'pages_total': pagesTotal,
    'completed': completed,
  });
  factory AnalyticsEvent.cardRead({
    required String cardType,
    required int dayOffset,
  }) => AnalyticsEvent._('card_read', {
    'card_type': cardType,
    'day_offset': dayOffset,
  });
  factory AnalyticsEvent.summaryChapterOpened({required bool auto}) =>
      AnalyticsEvent._('summary_chapter_opened', {'auto': auto});
  factory AnalyticsEvent.interpretationOpened() =>
      AnalyticsEvent._('interpretation_opened');
  factory AnalyticsEvent.fullTextOpened(String content) =>
      AnalyticsEvent._('full_text_opened', {'content': content});

  // Основы веры.
  factory AnalyticsEvent.courseOpened({
    required OpenSource source,
    required int topic,
    required bool firstTime,
  }) => AnalyticsEvent._('course_opened', {
    'source': source,
    'topic': topic,
    'first_time': firstTime,
  });
  factory AnalyticsEvent.courseTopicCompleted({
    required int topic,
    required int topicsCompleted,
  }) => AnalyticsEvent._('course_topic_completed', {
    'topic': topic,
    'topics_completed': topicsCompleted,
  });
  factory AnalyticsEvent.courseFinished() =>
      AnalyticsEvent._('course_finished');
  factory AnalyticsEvent.courseInfoOpened(CourseInfoScreen screen) =>
      AnalyticsEvent._('course_info_opened', {'screen': screen});

  // Планы чтения по книгам. У «Основ веры» свои события выше, чтобы не
  // рвать их историю. `plan` — id плана в snake_case: `zakon_bozhij_2`.
  factory AnalyticsEvent.readingPlanOpened({
    required String plan,
    required OpenSource source,
    required int topic,
    required bool firstTime,
  }) => AnalyticsEvent._('reading_plan_opened', {
    'plan': _snakePlan(plan),
    'source': source,
    'topic': topic,
    'first_time': firstTime,
  });
  factory AnalyticsEvent.readingPlanTopicCompleted({
    required String plan,
    required int topic,
    required int topicsCompleted,
  }) => AnalyticsEvent._('reading_plan_topic_completed', {
    'plan': _snakePlan(plan),
    'topic': topic,
    'topics_completed': topicsCompleted,
  });
  factory AnalyticsEvent.readingPlanFinished(String plan) =>
      AnalyticsEvent._('reading_plan_finished', {'plan': _snakePlan(plan)});
  factory AnalyticsEvent.readingPlanContentsOpened({
    required String plan,
    required int topic,
  }) => AnalyticsEvent._('reading_plan_contents_opened', {
    'plan': _snakePlan(plan),
    'topic': topic,
  });

  /// Переход к главе из оглавления: [fromTopic] — глава, с которой ушли.
  factory AnalyticsEvent.readingPlanTopicSelected({
    required String plan,
    required int topic,
    required int fromTopic,
  }) => AnalyticsEvent._('reading_plan_topic_selected', {
    'plan': _snakePlan(plan),
    'topic': topic,
    'from_topic': fromTopic,
  });

  /// Выход из читалки плана: [topic] — глава, на которой остановились,
  /// [topicsCompleted] — сколько глав дочитано за этот заход.
  factory AnalyticsEvent.readingPlanClosed({
    required String plan,
    required int topic,
    required int topicsCompleted,
  }) => AnalyticsEvent._('reading_plan_closed', {
    'plan': _snakePlan(plan),
    'topic': topic,
    'topics_completed': topicsCompleted,
  });

  /// Ряд планов на главной пролистали: одно событие за показ главной.
  factory AnalyticsEvent.readingPlansScrolled() =>
      AnalyticsEvent._('reading_plans_scrolled');

  // Память дня.
  factory AnalyticsEvent.storyOpened({
    required OpenSource source,
    required int dayOffset,
    required bool hasIcon,
  }) => AnalyticsEvent._('story_opened', {
    'source': source,
    'day_offset': dayOffset,
    'has_icon': hasIcon,
  });
  factory AnalyticsEvent.storyClosed({
    required int pagesSeen,
    required int pagesTotal,
    required bool finished,
  }) => AnalyticsEvent._('story_closed', {
    'pages_seen': pagesSeen,
    'pages_total': pagesTotal,
    'finished': finished,
  });

  // Главная и навигация.
  factory AnalyticsEvent.tabOpened(AnalyticsTab tab) =>
      AnalyticsEvent._('tab_opened', {'tab': tab});

  /// Уход приложения в фон: экран, который юзер видел последним. [page] —
  /// номер страницы читалки с единицы, [pagesTotal] — все её страницы,
  /// включая итог.
  factory AnalyticsEvent.appBackgrounded({
    required AppScreen screen,
    required AnalyticsTab tab,
    int? page,
    int? pagesTotal,
  }) => AnalyticsEvent._('app_backgrounded', {
    'screen': screen,
    'tab': tab,
    'page': page,
    'pages_total': pagesTotal,
  });

  // Библия.
  factory AnalyticsEvent.bibleChapterOpened({
    required String book,
    required int chapter,
    required BibleOpenSource source,
  }) => AnalyticsEvent._('bible_chapter_opened', {
    'book': book,
    'chapter': chapter,
    'source': source,
  });
  factory AnalyticsEvent.bibleChapterCompleted({
    required String book,
    required int chapter,
  }) => AnalyticsEvent._('bible_chapter_completed', {
    'book': book,
    'chapter': chapter,
  });

  // Закладки.
  factory AnalyticsEvent.bookmarkAdded({
    required String kind,
    String? content,
  }) => AnalyticsEvent._('bookmark_added', {'kind': kind, 'content': content});
  factory AnalyticsEvent.bookmarkRemoved({
    required String kind,
    required BookmarkPlacement placement,
  }) => AnalyticsEvent._('bookmark_removed', {
    'kind': kind,
    'placement': placement,
  });
  factory AnalyticsEvent.bookmarksOpened({required int count}) =>
      AnalyticsEvent._('bookmarks_opened', {'count': count});
  factory AnalyticsEvent.bookmarkOpened({required String kind}) =>
      AnalyticsEvent._('bookmark_opened', {'kind': kind});

  // Поделиться.
  factory AnalyticsEvent.contentShared({
    required SharedContent content,
    required ShareMethod method,
    required ShareOutcome result,
  }) => AnalyticsEvent._('content_shared', {
    'content': content,
    'method': method,
    'result': result,
  });

  // Напоминания.
  factory AnalyticsEvent.reminderPromptShown(ReminderPromptTrigger trigger) =>
      AnalyticsEvent._('reminder_prompt_shown', {'trigger': trigger});
  factory AnalyticsEvent.reminderPromptAnswered({
    required ReminderPromptChoice choice,
    bool? osGranted,
  }) => AnalyticsEvent._('reminder_prompt_answered', {
    'choice': choice,
    'os_granted': osGranted,
  });
  factory AnalyticsEvent.notificationOpened({
    required AnalyticsSection section,
    required ReminderSlot slot,
    required bool coldStart,
  }) => AnalyticsEvent._('notification_opened', {
    'section': section,
    'slot': slot,
    'cold_start': coldStart,
  });
  factory AnalyticsEvent.daytimeRemindersScheduled({
    required bool story,
    required bool course,
  }) => AnalyticsEvent._('daytime_reminders_scheduled', {
    'story': story,
    'course': course,
  });
  factory AnalyticsEvent.remindersToggled({
    required bool enabled,
    bool? osGranted,
  }) => AnalyticsEvent._('reminders_toggled', {
    'enabled': enabled,
    'os_granted': osGranted,
  });

  // Профиль.
  factory AnalyticsEvent.reviewRequested(ReviewTrigger trigger) =>
      AnalyticsEvent._('review_requested', {'trigger': trigger});
  factory AnalyticsEvent.themeChanged(String theme) =>
      AnalyticsEvent._('theme_changed', {'theme': theme});

  // Ошибки контента.
  /// [plan] — у главы плана по книге: какой план не загрузился.
  factory AnalyticsEvent.contentLoadFailed({
    required LoadedContent content,
    required String kind,
    String? plan,
  }) => AnalyticsEvent._('content_load_failed', {
    'content': content,
    'kind': kind,
    if (plan != null) 'plan': _snakePlan(plan),
  });
  factory AnalyticsEvent.contentRetryTapped(LoadedContent content) =>
      AnalyticsEvent._('content_retry_tapped', {'content': content});

  @override
  String toString() => '$name $params';
}

/// Вид сбоя для `content_load_failed`: у [AppFailure] он есть, остальное
/// считаем неизвестным.
String failureKindOf(Object? error) =>
    error is AppFailure ? error.kind.name : FailureKind.unknown.name;

String _snakePlan(String id) => id.replaceAll('-', '_');

String _snake(String camel) =>
    camel.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

enum OnboardingStep { time, reader }

/// `onboarding` больше не отправляется: после приветствия юзер попадает на
/// главную. Старые события с ним остаются в истории AppMetrica.
enum OpenSource { tile, notification }

/// Что зажгло сегодняшнюю «Лампадку»: итог «Мудрости дня», тема курса,
/// дочитанный рассказ «Памяти дня», глава Библии или глава плана по книге.
enum LampSource { wisdom, course, story, bible, plan }

/// Раздел дня; повторяет `DaySection`, но core не зависит от фич.
enum AnalyticsSection { wisdom, story, course }

enum ReminderSlot { morning, evening, afterWisdom }

/// Когда спросили про напоминания: первый закрытый раздел или вход на
/// следующий день (`next_day`), где сразу показывается системное окно.
enum ReminderPromptTrigger { wisdom, course, story, bible, nextDay }

/// Ответ на запрос напоминаний. `system` — показали сразу системное окно,
/// без нашего экрана; ответ системы лежит в `os_granted`.
enum ReminderPromptChoice { allow, later, dismissed, system }

enum AnalyticsTab { home, bible, profile }

/// Экран для `app_backgrounded`. Шторки, которые юзер может читать долго,
/// считаются отдельными экранами.
enum AppScreen {
  home,
  wisdom,
  reading,
  story,
  dayMemories,
  courseReader,
  planReader,
  courseDetail,
  courseContents,
  planContents,
  fullText,
  lampLit,
  streak,
  bible,
  bibleViewer,
  bibleCatalog,
  bibleInfo,
  interpretation,
  profile,
  bookmarks,
  bookmarkDetail,
  reminderPermission,
}

enum BibleOpenSource {
  firstOpen,
  tab,
  catalog,
  next,
  dailyReading,
  bookmark,
  verseOfDay,
}

enum BookmarkPlacement { reader, listSwipe, detail }

enum SharedContent {
  quote,
  advice,
  parable,
  reading,
  basics,
  planChapter,
  bibleVerse,
  interpretation,
  story,
  bookmark,
  app,
}

enum ShareMethod { button, selection }

enum ShareOutcome { success, dismissed, unavailable }

/// Откуда запрос оценки: кнопка в профиле, первый закрытый раздел,
/// первый закрытый раздел в один из дней после первого (`next_day`; до
/// версии 1.8.0 так отмечался сам вход) или вход в один из дней после
/// первого (`app_open`). `first_completion` (первый итог «Мудрости дня»)
/// больше не отправляется и остался в старых данных.
enum ReviewTrigger { profile, firstReading, nextDay, appOpen }

enum CourseInfoScreen { courseDetail, contents }

enum LoadedContent {
  day,
  gospel,
  story,
  courseTopic,
  planChapter,
  bibleChapter,
}
