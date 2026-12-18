import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/analytics/analytics_provider.dart';
import 'package:lampada/core/format/date_key.dart';
import 'package:lampada/core/result/result.dart';
import 'package:lampada/core/storage/shared_preferences_provider.dart';
import 'package:lampada/core/theme/app_theme.dart';
import 'package:lampada/features/daily_cards/domain/entities/day_card.dart';
import 'package:lampada/features/daily_cards/domain/entities/day_progress.dart';
import 'package:lampada/features/daily_cards/domain/entities/today_cards.dart';
import 'package:lampada/features/daily_cards/domain/reading_plans.dart';
import 'package:lampada/features/daily_cards/domain/repositories/book_chapter_repository.dart';
import 'package:lampada/features/daily_cards/domain/repositories/day_progress_repository.dart';
import 'package:lampada/features/daily_cards/domain/usecases/get_book_chapter.dart';
import 'package:lampada/features/daily_cards/presentation/providers/providers.dart';
import 'package:lampada/features/daily_cards/presentation/screens/course_reader_screen.dart';
import 'package:lampada/features/daily_cards/presentation/widgets/contents_pill_button.dart';
import 'package:lampada/features/daily_cards/presentation/widgets/course_contents_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../support/fake_analytics.dart';

class _Chapters implements BookChapterRepository {
  final requested = <int>[];

  @override
  Future<Result<String>> chapterText(
    int page, {
    bool forceRefresh = false,
  }) async {
    requested.add(page);
    return Success('Страница $page');
  }
}

class _DayProgress implements DayProgressRepository {
  final markReadCalls = <CardType>[];
  final visited = <String>{};

  DayProgress get _state =>
      DayProgress(readTypes: const {}, visitedDays: {...visited});

  @override
  Future<Result<DayProgress>> loadToday() async => Success(_state);

  @override
  Future<Result<DayProgress>> markRead(
    CardType type, {
    DateTime? date,
    bool markVisited = true,
  }) async {
    markReadCalls.add(type);
    return Success(_state);
  }

  @override
  Future<Result<DayProgress>> completeWisdom({
    DateTime? date,
    bool markVisited = true,
  }) async => Success(_state);

  @override
  Future<Result<DayProgress>> markVisited({DateTime? date}) async {
    visited.add(dateKey(date ?? DateTime.now()));
    return Success(_state);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final plan = zakonBozhijPlans.first;
  late SharedPreferences prefs;
  late _Chapters chapters;
  late _DayProgress days;
  late FakeAnalytics analytics;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    chapters = _Chapters();
    days = _DayProgress();
    analytics = FakeAnalytics();
  });

  DayCard chapter(int number) => DayCard(
    id: plan.topicCardId(number),
    type: CardType.basics,
    body: 'Страница ${plan.bookPages[number - 1]}',
    source: GetBookChapter.source,
    title: plan.topicTitles[number - 1],
  );

  Future<void> pumpReader(
    WidgetTester tester, {
    int topic = 2,
    bool fromHome = false,
  }) async {
    final reader = CourseReaderScreen(currentTopic: chapter(topic), plan: plan);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          analyticsProvider.overrideWithValue(analytics),
          bookChapterRepositoryProvider.overrideWithValue(chapters),
          dayProgressRepositoryProvider.overrideWithValue(days),
          dayCardsProvider(
            dateKey(DateTime.now()),
          ).overrideWithValue(const AsyncData(TodayCards(cards: []))),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          // С главной читалка выезжает поверх, как модальный экран.
          home: fromHome
              ? Builder(
                  builder: (context) => TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        fullscreenDialog: true,
                        builder: (_) => reader,
                      ),
                    ),
                    child: const Text('Открыть план'),
                  ),
                )
              : reader,
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (fromHome) {
      await tester.tap(find.text('Открыть план'));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('плашка называет книгу и главу, справки курса нет', (
    tester,
  ) async {
    await pumpReader(tester);

    expect(find.text('Страница 2'), findsOneWidget);
    expect(
      tester.widget<ContentsPillButton>(find.byType(ContentsPillButton)).label,
      'Закон Божий · Глава №2',
    );
    expect(find.byTooltip('О курсе'), findsNothing);
    // Предыдущая глава подгружается заранее, как тема курса.
    expect(chapters.requested, contains(1));
  });

  testWidgets('свайп с последней страницы засчитывает главу в своём плане', (
    tester,
  ) async {
    await pumpReader(tester);

    await tester.drag(find.byType(PageView), const Offset(0, -500));
    await tester.pumpAndSettle();

    // Первое за день зажжение показывает итог главы поверх читалки.
    expect(find.text('Глава «Закона Божия» прочитана'), findsOneWidget);
    expect(find.text('Страница 3', skipOffstage: false), findsOneWidget);
    final stored =
        jsonDecode(prefs.getString('reading_plan_progress_v1:${plan.id}')!)
            as Map<String, dynamic>;
    expect(stored['completedTopics'], [2]);
    expect(prefs.getString('course_progress_v4'), isNull);
    // Лампада зажглась, а «Основы веры» сегодня не отмечены.
    expect(days.visited, {dateKey(DateTime.now())});
    expect(days.markReadCalls, isEmpty);
    expect(analytics.single('reading_plan_topic_completed'), {
      'plan': 'zakon_bozhij_1',
      'topic': 2,
      'topics_completed': 1,
    });
    expect(analytics.single('lamp_lit')['source'], 'plan');
  });

  testWidgets('оглавление показывает главы плана и переносит к выбранной', (
    tester,
  ) async {
    await pumpReader(tester);

    await tester.tap(find.byType(ContentsPillButton));
    await tester.pumpAndSettle();

    final sheet = find.byType(CourseContentsSheet);
    expect(
      find.descendant(
        of: sheet,
        matching: find.text('Закон Божий. Предварительные понятия'),
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Свойства Божии')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Страница 3'), findsOneWidget);
    final stored =
        jsonDecode(prefs.getString('reading_plan_progress_v1:${plan.id}')!)
            as Map<String, dynamic>;
    expect(stored['topic'], 3);
  });

  testWidgets('оглавление и выбор главы пишут события плана, а не курса', (
    tester,
  ) async {
    await pumpReader(tester);

    await tester.tap(find.byType(ContentsPillButton));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CourseContentsSheet),
        matching: find.text('Свойства Божии'),
      ),
    );
    await tester.pumpAndSettle();

    expect(analytics.single('reading_plan_contents_opened'), {
      'plan': 'zakon_bozhij_1',
      'topic': 2,
    });
    expect(analytics.single('reading_plan_topic_selected'), {
      'plan': 'zakon_bozhij_1',
      'topic': 3,
      'from_topic': 2,
    });
    expect(
      analytics.events.where((e) => e.name == 'course_info_opened'),
      isEmpty,
    );
  });

  testWidgets('выход из плана сообщает главу и число дочитанных за заход', (
    tester,
  ) async {
    // Лампада уже горит: итог первого зажжения не накрывает читалку.
    days.visited.add(dateKey(DateTime.now()));
    await pumpReader(tester, fromHome: true);
    await tester.drag(find.byType(PageView), const Offset(0, -500));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Закрыть'));
    await tester.pumpAndSettle();

    expect(find.byType(CourseReaderScreen), findsNothing);
    expect(analytics.single('reading_plan_closed'), {
      'plan': 'zakon_bozhij_1',
      'topic': 3,
      'topics_completed': 1,
    });
  });
}
