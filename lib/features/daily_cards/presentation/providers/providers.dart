// Единственное место, где presentation видит data: тут repository → usecase
// и провайдер прогресса склеиваются в DI-граф.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/format/date_key.dart';
import '../../../../core/log/net_log.dart';
import '../../../../core/network/network_status_provider.dart';
import '../../../../core/result/result.dart';
import '../../../../core/storage/shared_preferences_provider.dart';
import '../../data/datasources/book_chapter_remote_datasource.dart';
import '../../data/datasources/day_cards_remote_datasource.dart';
import '../../data/repositories/azbyka_book_chapter_repository.dart';
import '../../data/repositories/azbyka_day_cards_repository.dart';
import '../../data/repositories/prefs_course_hint_repository.dart';
import '../../data/repositories/prefs_course_progress_repository.dart';
import '../../data/repositories/prefs_day_progress_repository.dart';
import '../../data/repositories/prefs_day_wisdom_position_repository.dart';
import '../../data/repositories/prefs_plan_read_day_repository.dart';
import '../../data/repositories/prefs_streak_hint_repository.dart';
import '../../data/repositories/prefs_wisdom_hint_repository.dart';
import '../../domain/entities/day_card.dart';
import '../../domain/entities/day_progress.dart';
import '../../domain/entities/day_section.dart';
import '../../domain/entities/reading_plan.dart';
import '../../domain/entities/today_cards.dart';
import '../../domain/reading_plans.dart';
import '../../domain/repositories/book_chapter_repository.dart';
import '../../domain/repositories/course_hint_repository.dart';
import '../../domain/repositories/course_progress_repository.dart';
import '../../domain/repositories/day_cards_repository.dart';
import '../../domain/repositories/day_progress_repository.dart';
import '../../domain/repositories/day_wisdom_position_repository.dart';
import '../../domain/repositories/plan_read_day_repository.dart';
import '../../domain/repositories/streak_hint_repository.dart';
import '../../domain/repositories/wisdom_hint_repository.dart';
import '../../domain/usecases/complete_book_chapter.dart';
import '../../domain/usecases/complete_course_topic.dart';
import '../../domain/usecases/complete_day_wisdom.dart';
import '../../domain/usecases/complete_plan_topic.dart';
import '../../domain/usecases/explain_streak_freeze.dart';
import '../../domain/usecases/get_book_chapter.dart';
import '../../domain/usecases/get_completed_course_topics.dart';
import '../../domain/usecases/get_course_page.dart';
import '../../domain/usecases/get_course_topic.dart';
import '../../domain/usecases/get_plan_topic.dart';
import '../../domain/usecases/get_today_cards.dart';
import '../../domain/usecases/has_started_course.dart';
import '../../domain/usecases/is_plan_read_on.dart';
import '../../domain/usecases/light_day_lamp.dart';
import '../../domain/usecases/load_day_progress.dart';
import '../../domain/usecases/load_day_wisdom_position.dart';
import '../../domain/usecases/record_card_read.dart';
import '../../domain/usecases/save_course_topic.dart';
import '../../domain/usecases/save_day_wisdom_position.dart';
import '../../domain/usecases/should_hint_day_wisdom.dart';

final dayCardsRepositoryProvider = Provider<DayCardsRepository>(
  (ref) => AzbykaDayCardsRepository(
    AzbykaDayCardsRemoteDatasource(),
    ref.watch(sharedPreferencesProvider),
    networkStatus: ref.watch(networkStatusProvider),
  ),
);

final getTodayCardsProvider = Provider<GetTodayCards>(
  (ref) => GetTodayCards(ref.watch(dayCardsRepositoryProvider)),
);

/// Карточки произвольного дня. Ключ — `yyyy-MM-dd`, а не DateTime: у family
/// ключ сравнивается по значению, а два DateTime одной даты с разным временем
/// дали бы два разных запроса.
final dayCardsProvider = FutureProvider.family<TodayCards, String>((
  ref,
  dateKey,
) async {
  final result = await ref.watch(getTodayCardsProvider)(
    DateTime.parse(dateKey),
  );
  return switch (result) {
    Success(value: final day) => day,
    Failure(failure: final f) => throw f,
  };
});

/// Карточки сегодняшнего дня. Обёртка над [dayCardsProvider], а не свой
/// запрос: иначе «Сегодня» и прогресс тянули бы одну и ту же дату дважды.
final todayCardsProvider = FutureProvider<TodayCards>(
  (ref) => ref.watch(dayCardsProvider(dateKey(DateTime.now())).future),
);

/// Разовая просьба открыть раздел сегодняшнего дня, как только он готов.
/// Её оставляет нажатие на напоминание: оно зовёт в конкретный раздел.
final openDaySectionRequestProvider =
    NotifierProvider<OpenDaySectionRequestNotifier, SectionRequest?>(
      OpenDaySectionRequestNotifier.new,
    );

/// Кто попросил открыть раздел. Значение переходит в `source` событий
/// открытия по имени (`OpenSource.values.byName`), поэтому имена совпадают.
enum SectionRequestOrigin { notification }

typedef SectionRequest = ({DaySection section, SectionRequestOrigin origin});

class OpenDaySectionRequestNotifier extends Notifier<SectionRequest?> {
  @override
  SectionRequest? build() => null;

  void request(DaySection section, {required SectionRequestOrigin origin}) =>
      state = (section: section, origin: origin);

  /// Снимает просьбу о [section] и возвращает её источник, если она была:
  /// раздел должен открыть ровно один экран.
  SectionRequestOrigin? consume(DaySection section) {
    final pending = state;
    if (pending == null || pending.section != section) return null;
    state = null;
    return pending.origin;
  }
}

final dayProgressRepositoryProvider = Provider<DayProgressRepository>(
  (ref) => PrefsDayProgressRepository(ref.watch(sharedPreferencesProvider)),
);

final recordCardReadProvider = Provider<RecordCardRead>(
  (ref) => RecordCardRead(ref.watch(dayProgressRepositoryProvider)),
);

final completeDayWisdomProvider = Provider<CompleteDayWisdom>(
  (ref) => CompleteDayWisdom(ref.watch(dayProgressRepositoryProvider)),
);

final lightDayLampProvider = Provider<LightDayLamp>(
  (ref) => LightDayLamp(ref.watch(dayProgressRepositoryProvider)),
);

final streakHintRepositoryProvider = Provider<StreakHintRepository>(
  (ref) => PrefsStreakHintRepository(ref.watch(sharedPreferencesProvider)),
);

final explainStreakFreezeProvider = Provider<ExplainStreakFreeze>(
  (ref) => ExplainStreakFreeze(ref.watch(streakHintRepositoryProvider)),
);

final wisdomHintRepositoryProvider = Provider<WisdomHintRepository>(
  (ref) => PrefsWisdomHintRepository(ref.watch(sharedPreferencesProvider)),
);

final shouldHintDayWisdomProvider = Provider<ShouldHintDayWisdom>(
  (ref) => ShouldHintDayWisdom(ref.watch(wisdomHintRepositoryProvider)),
);

final loadDayProgressProvider = Provider<LoadDayProgress>(
  (ref) => LoadDayProgress(ref.watch(dayProgressRepositoryProvider)),
);

final dayWisdomPositionRepositoryProvider =
    Provider<DayWisdomPositionRepository>(
      (ref) => PrefsDayWisdomPositionRepository(
        ref.watch(sharedPreferencesProvider),
      ),
    );

final loadDayWisdomPositionProvider = Provider<LoadDayWisdomPosition>(
  (ref) =>
      LoadDayWisdomPosition(ref.watch(dayWisdomPositionRepositoryProvider)),
);

final saveDayWisdomPositionProvider = Provider<SaveDayWisdomPosition>(
  (ref) =>
      SaveDayWisdomPosition(ref.watch(dayWisdomPositionRepositoryProvider)),
);

final courseProgressRepositoryProvider = Provider<CourseProgressRepository>(
  (ref) => PrefsCourseProgressRepository(ref.watch(sharedPreferencesProvider)),
);

final hasStartedCourseUseCaseProvider = Provider<HasStartedCourse>(
  (ref) => HasStartedCourse(ref.watch(courseProgressRepositoryProvider)),
);

final hasStartedCourseProvider = FutureProvider<bool>((ref) async {
  final result = await ref.watch(hasStartedCourseUseCaseProvider)();
  return switch (result) {
    Success(value: final started) => started,
    Failure(failure: final failure) => throw failure,
  };
});

final getCourseTopicProvider = Provider<GetCourseTopic>(
  (ref) => GetCourseTopic(
    ref.watch(courseProgressRepositoryProvider),
    ref.watch(dayCardsRepositoryProvider),
  ),
);

final getCoursePageProvider = Provider<GetCoursePage>(
  (ref) => GetCoursePage(ref.watch(courseProgressRepositoryProvider)),
);

final coursePageProvider = FutureProvider.family<int, int>((ref, topic) async {
  final result = await ref.watch(getCoursePageProvider)(topic);
  return switch (result) {
    Success(value: final page) => page ?? 0,
    Failure(failure: final failure) => throw failure,
  };
});

final saveCourseTopicProvider = Provider<SaveCourseTopic>(
  (ref) => SaveCourseTopic(ref.watch(courseProgressRepositoryProvider)),
);

final getCompletedCourseTopicsProvider = Provider<GetCompletedCourseTopics>(
  (ref) =>
      GetCompletedCourseTopics(ref.watch(courseProgressRepositoryProvider)),
);

final completeCourseTopicProvider = Provider<CompleteCourseTopic>(
  (ref) => CompleteCourseTopic(
    ref.watch(courseProgressRepositoryProvider),
    ref.watch(dayProgressRepositoryProvider),
  ),
);

final completedCourseTopicsProvider = FutureProvider<Set<int>>((ref) async {
  final result = await ref.watch(getCompletedCourseTopicsProvider)();
  return switch (result) {
    Success(value: final topics) => topics,
    Failure(failure: final failure) => throw failure,
  };
});

final courseHintRepositoryProvider = Provider<CourseHintRepository>(
  (ref) => PrefsCourseHintRepository(ref.watch(sharedPreferencesProvider)),
);

/// Карточка «Основы» для текущей темы курса.
///
/// Null вместо ошибки: экран остаётся доступен, а в качестве запасного
/// содержимого экран дня показывает календарные «Основы».
final courseTopicProvider = FutureProvider<DayCard?>((ref) async {
  final result = await ref.watch(getCourseTopicProvider)();
  return switch (result) {
    Success(value: final card) => card,
    Failure(failure: final f) => () {
      netLog('курс не доехал, оставляем основы дня: $f');
      return null;
    }(),
  };
});

/// Карточка «Основы» для страницы с явно запрошенным номером темы.
///
/// Ошибку отдельной страницы оставляем локальной: одна недоступная старая
/// тема не должна подменяться карточкой другого дня.
final courseTopicByNumberProvider = FutureProvider.family<DayCard, int>(
  (ref, topic) async {
    final result = await ref.watch(getCourseTopicProvider).forTopic(topic);
    return switch (result) {
      Success(value: final card) => card,
      Failure(failure: final f) => () {
        netLog('тема курса $topic не доехала: $f');
        throw f;
      }(),
    };
  },
  // Здесь retry управляется кнопкой конкретной исторической страницы.
  retry: (_, _) => null,
);

// Планы чтения. Каждый план — семейство по id. Для «Основ веры» семейство
// лишь читает провайдеры курса выше: их подменяют тесты, а записи и кэш
// курса остаются прежними.

ReadingPlan _planById(String id) =>
    readingPlanById(id) ??
    (throw ArgumentError.value(id, 'planId', 'нет такого плана'));

final bookChapterRepositoryProvider = Provider<BookChapterRepository>(
  (ref) => AzbykaBookChapterRepository(
    AzbykaBookChapterRemoteDatasource(
      bookUrl: AzbykaBookChapterRemoteDatasource.zakonBozhijUrl,
    ),
    ref.watch(sharedPreferencesProvider),
  ),
);

final planReadDayRepositoryProvider = Provider<PlanReadDayRepository>(
  (ref) => PrefsPlanReadDayRepository(ref.watch(sharedPreferencesProvider)),
);

final planProgressRepositoryProvider =
    Provider.family<CourseProgressRepository, String>(
      (ref, planId) => planId == basicsPlanId
          ? ref.watch(courseProgressRepositoryProvider)
          : PrefsCourseProgressRepository(
              ref.watch(sharedPreferencesProvider),
              key: PrefsCourseProgressRepository.planKey(planId),
              topicCount: _planById(planId).topicCount,
            ),
    );

final getPlanTopicProvider = Provider.family<GetPlanTopic, String>(
  (ref, planId) => planId == basicsPlanId
      ? ref.watch(getCourseTopicProvider)
      : GetBookChapter(
          ref.watch(planProgressRepositoryProvider(planId)),
          _planById(planId),
          ref.watch(bookChapterRepositoryProvider),
        ),
);

/// Номер текущей темы плана. Плитке плана книги хватает его и оглавления:
/// текст главы грузится только при входе в читалку.
final planTopicNumberProvider = FutureProvider.family<int, String>((
  ref,
  planId,
) async {
  final result = await ref
      .watch(getPlanTopicProvider(planId))
      .currentTopicNumber();
  return switch (result) {
    Success(value: final topic) => topic,
    Failure(failure: final failure) => throw failure,
  };
});

typedef PlanTopicRef = ({String planId, int topic});

/// Карточка темы [PlanTopicRef.topic] плана [PlanTopicRef.planId].
final planTopicByNumberProvider = FutureProvider.family<DayCard, PlanTopicRef>(
  (ref, key) async {
    if (key.planId == basicsPlanId) {
      return ref.watch(courseTopicByNumberProvider(key.topic).future);
    }
    final result = await ref
        .watch(getPlanTopicProvider(key.planId))
        .forTopic(key.topic);
    return switch (result) {
      Success(value: final card) => card,
      Failure(failure: final f) => () {
        netLog('глава ${key.topic} плана ${key.planId} не доехала: $f');
        throw f;
      }(),
    };
  },
  // Повтор запускает кнопка «Повторить» на странице читалки.
  retry: (_, _) => null,
);

final getPlanPageProvider = Provider.family<GetCoursePage, String>(
  (ref, planId) => planId == basicsPlanId
      ? ref.watch(getCoursePageProvider)
      : GetCoursePage(ref.watch(planProgressRepositoryProvider(planId))),
);

final savePlanTopicProvider = Provider.family<SaveCourseTopic, String>(
  (ref, planId) => planId == basicsPlanId
      ? ref.watch(saveCourseTopicProvider)
      : SaveCourseTopic(ref.watch(planProgressRepositoryProvider(planId))),
);

final hasStartedPlanProvider = FutureProvider.family<bool, String>((
  ref,
  planId,
) async {
  if (planId == basicsPlanId) {
    return ref.watch(hasStartedCourseProvider.future);
  }
  final result = await HasStartedCourse(
    ref.watch(planProgressRepositoryProvider(planId)),
  )();
  return switch (result) {
    Success(value: final started) => started,
    Failure(failure: final failure) => throw failure,
  };
});

final completedPlanTopicsProvider = FutureProvider.family<Set<int>, String>((
  ref,
  planId,
) async {
  if (planId == basicsPlanId) {
    return ref.watch(completedCourseTopicsProvider.future);
  }
  final result = await GetCompletedCourseTopics(
    ref.watch(planProgressRepositoryProvider(planId)),
  )();
  return switch (result) {
    Success(value: final topics) => topics,
    Failure(failure: final failure) => throw failure,
  };
});

final completePlanTopicProvider = Provider.family<CompletePlanTopic, String>(
  (ref, planId) => planId == basicsPlanId
      ? ref.watch(completeCourseTopicProvider)
      : CompleteBookChapter(
          ref.watch(planProgressRepositoryProvider(planId)),
          ref.watch(planReadDayRepositoryProvider),
          ref.watch(dayProgressRepositoryProvider),
          _planById(planId),
        ),
);

final isPlanReadOnProvider = Provider<IsPlanReadOn>(
  (ref) => IsPlanReadOn(ref.watch(planReadDayRepositoryProvider)),
);

/// Дочитана ли сегодня глава плана книги. У «Основ веры» это отметка темы
/// в прогрессе дня, её главная читает из [dayProgressProvider].
final planReadTodayProvider = FutureProvider.family<bool, String>((
  ref,
  planId,
) async {
  final result = await ref.watch(isPlanReadOnProvider)(planId, DateTime.now());
  return switch (result) {
    Success(value: final read) => read,
    Failure(failure: final failure) => throw failure,
  };
});

/// Сбрасывает загруженную тему для повторной загрузки. У курса семейство
/// плана лишь читает [courseTopicByNumberProvider] и без его сброса отдало бы
/// ту же ошибку.
void invalidatePlanTopic(
  void Function(ProviderOrFamily provider) invalidate,
  PlanTopicRef topic,
) {
  if (topic.planId == basicsPlanId) {
    invalidate(courseTopicByNumberProvider(topic.topic));
  }
  invalidate(planTopicByNumberProvider(topic));
}

/// Сбрасывает прогресс плана после записи. У курса сбрасываем провайдеры
/// курса: семейство плана для него лишь читает их кэш.
void invalidatePlanProgress(
  void Function(ProviderOrFamily provider) invalidate,
  String planId,
) {
  if (planId == basicsPlanId) {
    invalidate(courseTopicProvider);
    invalidate(completedCourseTopicsProvider);
    invalidate(hasStartedCourseProvider);
  }
  invalidate(planTopicNumberProvider(planId));
  invalidate(completedPlanTopicsProvider(planId));
  invalidate(hasStartedPlanProvider(planId));
  invalidate(planReadTodayProvider(planId));
}

/// Прогресс дня: экраны вызывают markRead, репозиторий напрямую не трогают.
final dayProgressProvider =
    AsyncNotifierProvider<DayProgressNotifier, DayProgress>(
      DayProgressNotifier.new,
    );

class DayProgressNotifier extends AsyncNotifier<DayProgress> {
  /// Набор, по которому сейчас идёт сессия. Null — карточки ещё не загрузились
  /// или упали; записывать в прогресс тогда нечего.
  ///
  /// Читаем инстанс family напрямую, а не обёртку [todayCardsProvider]:
  /// обёртку никто не watch-ит, поэтому она вечно висела бы в loading,
  /// и прогресс молча не записывался бы.
  TodayCards? get _session =>
      ref.read(dayCardsProvider(dateKey(DateTime.now()))).value;

  @override
  Future<DayProgress> build() async {
    final result = await ref.read(loadDayProgressProvider)();
    return switch (result) {
      Success(value: final p) => p,
      Failure(failure: final f) => throw f,
    };
  }

  Future<bool> _apply(Future<Result<DayProgress>> op) async {
    switch (await op) {
      case Success(value: final p):
        state = AsyncData(p);
        return true;
      case Failure(failure: final f):
        netLog('не удалось сохранить прогресс дня: $f');
        return false;
    }
  }

  /// Решение «засчитывать ли сессию» — за usecase, не нотифаером: доменное
  /// правило должно жить там, где его можно проверить без Riverpod.
  Future<bool> markRead(
    CardType type, {
    DateTime? date,
    bool markVisited = true,
  }) async {
    if (markVisited && _session == null) return false;
    final day = date ?? DateTime.now();
    final wasRead = state.value?.isReadOn(day, type) ?? true;
    final saved = await _apply(
      ref.read(recordCardReadProvider)(
        type,
        date: date,
        markVisited: markVisited,
      ),
    );
    // Тема курса пишет своё событие; здесь только карточки «Мудрости».
    if (saved && !wasRead && type != CardType.basics) {
      ref
          .read(analyticsProvider)
          .log(
            AnalyticsEvent.cardRead(
              cardType: type.name,
              dayOffset: dayOffset(day),
            ),
          );
    }
    return saved;
  }

  /// Отмечает «Мудрость дня» дочитанной и, при [markVisited], зажигает
  /// «Лампадку». Сессия здесь не проверяется: экран итога открывается только
  /// из уже показанных карточек.
  Future<bool> completeWisdom({DateTime? date, bool markVisited = true}) =>
      _apply(
        ref.read(completeDayWisdomProvider)(
          date: date,
          markVisited: markVisited,
        ),
      );

  /// Зажигает сегодняшнюю «Лампадку» после дочитанного до конца раздела и
  /// пишет `lamp_lit`, если день загорелся именно сейчас. Засчитывать ли
  /// день, решает [LightDayLamp]: [contentDate] прошлого дня лампаду не
  /// зажигает. Null — запись не удалась.
  Future<DayLampResult?> lightLamp(
    LampSource source, {
    DateTime? contentDate,
  }) async {
    switch (await ref.read(lightDayLampProvider)(contentDate: contentDate)) {
      case Failure(failure: final f):
        netLog('не удалось зажечь лампаду: $f');
        return null;
      case Success(value: final result):
        state = AsyncData(result.progress);
        if (result.litNow) {
          ref
              .read(analyticsProvider)
              .log(
                AnalyticsEvent.lampLit(
                  source: source,
                  streak: result.progress.streakOn(DateTime.now()),
                  restarted: result.restarted,
                ),
              );
        }
        return result;
    }
  }
}
