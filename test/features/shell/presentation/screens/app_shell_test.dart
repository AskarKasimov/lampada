import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/analytics/analytics_event.dart';
import 'package:lampada/core/analytics/analytics_provider.dart';
import 'package:lampada/core/format/date_key.dart';
import 'package:lampada/core/result/result.dart';
import 'package:lampada/core/storage/shared_preferences_provider.dart';
import 'package:lampada/core/theme/app_theme.dart';
import 'package:lampada/features/bible/domain/entities/bible_book.dart';
import 'package:lampada/features/bible/domain/entities/bible_chapter.dart';
import 'package:lampada/features/bible/presentation/navigation/open_bible_viewer.dart';
import 'package:lampada/features/bible/presentation/providers/providers.dart';
import 'package:lampada/features/bible/presentation/screens/bible_reader_screen.dart';
import 'package:lampada/features/bible/presentation/screens/bible_tab_screen.dart';
import 'package:lampada/features/bookmarks/presentation/screens/bookmark_detail_screen.dart';
import 'package:lampada/features/bookmarks/presentation/screens/bookmarks_screen.dart';
import 'package:lampada/features/daily_cards/data/repositories/prefs_course_progress_repository.dart';
import 'package:lampada/features/daily_cards/domain/entities/day_card.dart';
import 'package:lampada/features/daily_cards/domain/entities/day_progress.dart';
import 'package:lampada/features/daily_cards/domain/entities/today_cards.dart';
import 'package:lampada/features/daily_cards/domain/repositories/course_progress_repository.dart';
import 'package:lampada/features/daily_cards/domain/repositories/day_cards_repository.dart';
import 'package:lampada/features/daily_cards/domain/repositories/day_progress_repository.dart';
import 'package:lampada/features/daily_cards/presentation/providers/providers.dart';
import 'package:lampada/features/daily_cards/presentation/screens/course_reader_screen.dart';
import 'package:lampada/features/daily_cards/presentation/screens/day_wisdom_screen.dart';
import 'package:lampada/features/daily_cards/presentation/screens/today_screen.dart';
import 'package:lampada/features/daily_cards/presentation/widgets/course_progress_header.dart';
import 'package:lampada/features/daily_cards/presentation/widgets/day_wisdom_tile.dart';
import 'package:lampada/features/profile/presentation/providers/providers.dart';
import 'package:lampada/features/profile/presentation/screens/profile_screen.dart';
import 'package:lampada/features/profile/presentation/services/profile_actions_service.dart';
import 'package:lampada/features/reading/domain/entities/daily_reading.dart';
import 'package:lampada/features/reading/domain/repositories/reading_repository.dart';
import 'package:lampada/features/reading/presentation/providers/providers.dart';
import 'package:lampada/features/reminders/data/services/notification_service.dart';
import 'package:lampada/features/reminders/domain/entities/planned_reminder.dart';
import 'package:lampada/features/reminders/presentation/providers/providers.dart';
import 'package:lampada/features/reminders/presentation/screens/reminder_permission_screen.dart';
import 'package:lampada/features/shell/presentation/providers/shell_providers.dart';
import 'package:lampada/features/shell/presentation/screens/app_shell.dart';
import 'package:lampada/features/shell/presentation/widgets/floating_nav_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../support/fake_analytics.dart';

class _FakeCardsRepository implements DayCardsRepository {
  @override
  Future<Result<TodayCards>> getCardsFor(
    DateTime date, {
    bool forceRefresh = false,
  }) async => Success(
    TodayCards(
      cards: const [
        DayCard(
          id: 'quote',
          type: CardType.quote,
          body: 'Мысль дня',
          source: 'Источник',
        ),
        DayCard(
          id: 'reading',
          type: CardType.reading,
          body: 'Ин.10:1–9',
          source: 'Азбука веры',
          reference: 'Jn.10:1-9',
        ),
        DayCard(
          id: 'basics-topic-1',
          type: CardType.basics,
          body: 'Первая тема курса',
          title: 'О вере и жизни христианина',
          source: 'Источник',
        ),
      ],
    ),
  );
}

class _FakeProgressRepository implements DayProgressRepository {
  Set<CardType> _read = {};
  Set<String> _visited = {};
  Map<String, Set<CardType>> _history = {};

  DayProgress get _current => DayProgress(
    readTypes: _read,
    visitedDays: _visited,
    readTypesByDate: _history,
  );

  @override
  Future<Result<DayProgress>> loadToday() async => Success(_current);

  @override
  Future<Result<DayProgress>> markRead(
    CardType type, {
    DateTime? date,
    bool markVisited = true,
  }) async {
    _read = {..._read, type};
    final key = dateKey(date ?? DateTime.now());
    _history = {
      ..._history,
      key: {...?_history[key], type},
    };
    _visited = {..._visited, dateKey(DateTime.now())};
    return Success(_current);
  }

  @override
  Future<Result<DayProgress>> completeWisdom({
    DateTime? date,
    bool markVisited = true,
  }) async {
    if (markVisited) {
      _visited = {..._visited, dateKey(date ?? DateTime.now())};
    }
    return Success(_current);
  }

  @override
  Future<Result<DayProgress>> markVisited({DateTime? date}) async {
    _visited = {..._visited, dateKey(date ?? DateTime.now())};
    return Success(_current);
  }
}

/// Евангелие дня не должно ходить в сеть: иначе плитка «Мудрость дня»
/// остаётся в загрузке и не открывается.
class _FakeNotifications implements NotificationService {
  _FakeNotifications({this.permitted = true});

  /// По умолчанию система уже разрешила уведомления: запрос при входе на
  /// следующий день не мешает остальным тестам.
  final bool permitted;
  int requests = 0;

  @override
  Future<void> init({void Function(NotificationTap tap)? onTap}) async {}
  @override
  Future<bool> requestPermission() async {
    requests++;
    return true;
  }

  @override
  Future<bool> isPermitted() async => permitted;

  @override
  Future<bool> isRequestBlocked() async => false;

  @override
  Future<void> openSettings() async {}
  @override
  Future<void> schedule(List<PlannedReminder> reminders) async {}
  @override
  Future<void> cancelAll() async {}
}

class _FakeProfileActions implements ProfileActionsService {
  int reviewRequests = 0;

  @override
  String get reviewLabel => 'Оставить отзыв';

  @override
  Future<void> openUrl(String url) async {}

  @override
  Future<ShareOutcome?> shareApp() async => null;

  @override
  Future<bool> openReview() async => true;

  @override
  Future<bool> requestReview() async {
    reviewRequests++;
    return true;
  }
}

class _FakeReadingRepository implements ReadingRepository {
  @override
  Future<Result<DailyReading>> getReading(
    String reference, {
    bool forceRefresh = false,
  }) async => const Success(
    DailyReading(
      label: 'Ин.10:1–9',
      verses: [Verse(number: 1, chapter: 10, text: 'Первый стих')],
    ),
  );
}

class _DelayedCourseProgress extends PrefsCourseProgressRepository {
  _DelayedCourseProgress(super.prefs);

  Completer<void>? saving;
  Completer<void>? completing;

  @override
  Future<Result<void>> saveCurrentTopic(int topic, {int page = 0}) async {
    if (saving case final pending?) await pending.future;
    return super.saveCurrentTopic(topic, page: page);
  }

  @override
  Future<Result<void>> completeTopic(int topic) async {
    if (completing case final pending?) await pending.future;
    return super.completeTopic(topic);
  }
}

/// Стих дня без сети: оболочке он не нужен, а настоящая загрузка оставила бы
/// таймеры повторов после теста.
Never _noVerse() =>
    throw const AppFailure('Нет сети', kind: FailureKind.network);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late FakeAnalytics analytics;

  /// Разрешение на напоминания спрашивается после первой закрытой карточки
  /// и накрывает шелл своим маршрутом. Тестам про навигацию это мешает,
  /// поэтому считаем, что спросили раньше.
  setUp(() async {
    analytics = FakeAnalytics();
    SharedPreferences.setMockInitialValues({'flutter.reminders_asked': true});
    prefs = await SharedPreferences.getInstance();
  });

  /// IndexedStack строит все четыре вкладки сразу, поэтому Профиль читает
  /// настройку темы уже на старте — prefs нужны даже тесту про «Главную».
  Widget buildApp({
    TargetPlatform? platform,
    CourseProgressRepository? courseProgress,
    bool stubBibleChapter = false,
    bool lampLit = false,
    ProfileActionsService? profileActions,
    NotificationService? notifications,
  }) => ProviderScope(
    overrides: [
      notificationServiceProvider.overrideWithValue(
        notifications ?? _FakeNotifications(),
      ),
      profileActionsServiceProvider.overrideWithValue(
        profileActions ?? _FakeProfileActions(),
      ),
      if (courseProgress != null)
        courseProgressRepositoryProvider.overrideWithValue(courseProgress),
      dayCardsRepositoryProvider.overrideWithValue(_FakeCardsRepository()),
      dayProgressRepositoryProvider.overrideWithValue(
        _FakeProgressRepository()
          .._visited = {if (lampLit) dateKey(DateTime.now())},
      ),
      readingRepositoryProvider.overrideWithValue(_FakeReadingRepository()),
      sharedPreferencesProvider.overrideWithValue(prefs),
      analyticsProvider.overrideWithValue(analytics),
      verseOfDayProvider.overrideWith((ref, key) async => _noVerse()),
      if (stubBibleChapter)
        bibleChapterProvider.overrideWith(
          (ref, key) async => BibleChapter(
            book: key.$1,
            number: key.$2,
            verses: [
              BibleVerse(number: 1, text: 'Просмотр ${key.$1}.${key.$2}:1'),
              BibleVerse(number: 2, text: 'Просмотр ${key.$1}.${key.$2}:2'),
            ],
          ),
        ),
    ],
    child: MaterialApp(
      theme: AppTheme.light.copyWith(platform: platform),
      home: const AppShell(),
    ),
  );

  /// Иконка закладки живёт и в навигации, и кнопкой сохранения на карточке —
  /// искать её по всему дереву неоднозначно.
  Finder tabIcon(IconData icon) => find.descendant(
    of: find.byType(FloatingNavBar),
    matching: find.byIcon(icon),
  );

  Finder homeIcon({required bool filled}) =>
      tabIcon(filled ? CupertinoIcons.house_fill : CupertinoIcons.house);

  // Прокачиваем вручную и с запасом: переходы маршрутов длиннее анимации карточки,
  // а недокачанный переход держит AbsorbPointer и тапы не доходят.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('Библия открывается вкладкой, а не модальным экраном', (
    tester,
  ) async {
    await prefs.setString(
      'bible_chapter_v1:Jn.1',
      '{"book":"Jn","number":1,"verses":[{"number":1,"text":"Первый стих Иоанна"}],"interpretationsChecked":true}',
    );
    await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
    await settle(tester);
    await tester.tap(tabIcon(CupertinoIcons.book));
    await settle(tester);
    final reader = find.byType(BibleTabScreen);
    expect(reader, findsOneWidget);
    expect(ModalRoute.of(tester.element(reader))!.fullscreenDialog, isFalse);
    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(tabIcon(CupertinoIcons.book_fill), findsOneWidget);
    expect(find.byTooltip('Закрыть'), findsNothing);
  });

  testWidgets('кнопки читалки Библии не уходят под навбар', (tester) async {
    await prefs.setString(
      'bible_chapter_v1:Jn.1',
      '{"book":"Jn","number":1,"verses":[{"number":1,"text":"Первый стих Иоанна"}],"interpretationsChecked":true}',
    );
    tester.view.padding = const FakeViewPadding(bottom: 34 * 3);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
    await settle(tester);
    await tester.tap(tabIcon(CupertinoIcons.book));
    await settle(tester);
    final navTop = tester.getTopLeft(find.byType(FloatingNavBar)).dy;
    final share = find.ancestor(
      of: find.byIcon(CupertinoIcons.share),
      matching: find.byType(IconButton),
    );
    expect(share, findsOneWidget);
    expect(tester.getBottomLeft(share).dy, lessThanOrEqualTo(navTop));
  });

  testWidgets('каталог Библии открывается под видимым навбаром', (
    tester,
  ) async {
    await prefs.setString(
      'bible_chapter_v1:Jn.1',
      '{"book":"Jn","number":1,"verses":[{"number":1,"text":"Первый стих Иоанна"}],"interpretationsChecked":true}',
    );
    await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
    await settle(tester);
    await tester.tap(tabIcon(CupertinoIcons.book));
    await settle(tester);
    await tester.tap(find.byTooltip('Книги и главы'));
    await settle(tester);
    expect(find.text('Новый Завет'), findsOneWidget);
    expect(find.byType(FloatingNavBar), findsOneWidget);
  });

  testWidgets('уход с вкладки Библии спрашивает про напоминания', (
    tester,
  ) async {
    await prefs.setBool('reminders_asked', false);
    await prefs.setString(
      'bible_chapter_v1:Jn.1',
      '{"book":"Jn","number":1,"verses":[{"number":1,"text":"Первый стих Иоанна"}],"interpretationsChecked":true}',
    );
    await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
    await settle(tester);
    await tester.tap(tabIcon(CupertinoIcons.book));
    await settle(tester);
    expect(find.byType(ReminderPermissionScreen), findsNothing);

    await tester.tap(homeIcon(filled: false));
    await settle(tester);

    expect(find.byType(ReminderPermissionScreen), findsOneWidget);
    expect(analytics.single('reminder_prompt_shown'), {'trigger': 'bible'});
  });

  group('запросы при входе в следующие дни', () {
    /// Уход в фон и возврат: фреймворк требует переходов по порядку.
    void backgroundAndReturn(WidgetTester tester) {
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    testWidgets('в день первого входа оценку не просим', (tester) async {
      final actions = _FakeProfileActions();
      await tester.pumpWidget(buildApp(profileActions: actions));
      await settle(tester);

      expect(actions.reviewRequests, 0);
      expect(prefs.getString('review_first_open_day'), dateKey(DateTime.now()));
    });

    /// Открыть «Мудрость дня» и закрыть крестиком, не дочитав.
    Future<void> openAndCloseWisdom(WidgetTester tester) async {
      await tester.tap(find.text('Мудрость дня'));
      await settle(tester);
      await tester.tap(find.byIcon(CupertinoIcons.xmark));
      await settle(tester);
    }

    testWidgets('на следующий день оценку просим сразу при входе', (
      tester,
    ) async {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await prefs.setString('review_first_open_day', dateKey(yesterday));
      await prefs.setStringList('review_requested', ['firstReading']);
      final actions = _FakeProfileActions();
      await tester.pumpWidget(
        buildApp(profileActions: actions, platform: TargetPlatform.iOS),
      );
      await settle(tester);
      expect(actions.reviewRequests, 1);
      expect(analytics.single('review_requested'), {'trigger': 'app_open'});

      // Возврат из фона и закрытие раздела в тот же день больше не просят.
      backgroundAndReturn(tester);
      await settle(tester);
      await openAndCloseWisdom(tester);
      expect(actions.reviewRequests, 1);
    });

    testWidgets('в день запроса уведомлений оценка ждёт закрытия раздела', (
      tester,
    ) async {
      final yesterday = dateKey(
        DateTime.now().subtract(const Duration(days: 1)),
      );
      await prefs.setString('review_first_open_day', yesterday);
      await prefs.setStringList('review_requested', ['firstReading']);
      await prefs.setString('reminders_first_open_day', yesterday);
      final notifications = _FakeNotifications(permitted: false);
      final actions = _FakeProfileActions();
      await tester.pumpWidget(
        buildApp(
          profileActions: actions,
          notifications: notifications,
          platform: TargetPlatform.iOS,
        ),
      );
      await settle(tester);

      expect(notifications.requests, 1);
      expect(analytics.single('reminder_prompt_shown'), {
        'trigger': 'next_day',
      });
      expect(analytics.single('reminder_prompt_answered'), {
        'choice': 'system',
        'os_granted': true,
      });
      expect(prefs.getBool('reminders_enabled'), isTrue);
      // Оценка не идёт вторым системным окном подряд. Само окно на iOS
      // переводит приложение в inactive и обратно, это не новый вход.
      expect(actions.reviewRequests, 0);
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester);
      expect(actions.reviewRequests, 0);

      await openAndCloseWisdom(tester);
      expect(actions.reviewRequests, 1);
      expect(analytics.single('review_requested'), {'trigger': 'next_day'});
    });

    testWidgets('включённые напоминания повторно не запрашиваем', (
      tester,
    ) async {
      final yesterday = dateKey(
        DateTime.now().subtract(const Duration(days: 1)),
      );
      await prefs.setString('review_first_open_day', yesterday);
      await prefs.setString('reminders_first_open_day', yesterday);
      await prefs.setBool('reminders_enabled', true);
      final notifications = _FakeNotifications(permitted: false);
      final actions = _FakeProfileActions();
      await tester.pumpWidget(
        buildApp(profileActions: actions, notifications: notifications),
      );
      await settle(tester);

      expect(notifications.requests, 0);
      expect(analytics.names, isNot(contains('reminder_prompt_shown')));
    });

    testWidgets('в день первого входа системный запрос не показываем', (
      tester,
    ) async {
      final notifications = _FakeNotifications(permitted: false);
      await tester.pumpWidget(buildApp(notifications: notifications));
      await settle(tester);

      expect(notifications.requests, 0);
      expect(prefs.getString('reminders_first_open_day'), isNotNull);
    });

    testWidgets('приложение, висевшее в фоне со вчера, просит при возврате', (
      tester,
    ) async {
      await prefs.setStringList('review_requested', ['firstReading']);
      final actions = _FakeProfileActions();
      await tester.pumpWidget(
        buildApp(profileActions: actions, platform: TargetPlatform.iOS),
      );
      await settle(tester);
      expect(actions.reviewRequests, 0);

      // Приложение висело в фоне со вчерашнего дня.
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await prefs.setString('review_first_open_day', dateKey(yesterday));
      backgroundAndReturn(tester);
      await settle(tester);
      expect(actions.reviewRequests, 1);
    });
  });

  group('уход в фон', () {
    void toBackground(WidgetTester tester) {
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    void toForeground(WidgetTester tester) {
      for (final state in const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    testWidgets('с главной пишет экран и вкладку', (tester) async {
      await tester.pumpWidget(buildApp());
      await settle(tester);

      toBackground(tester);

      expect(analytics.single('app_backgrounded'), {
        'screen': 'home',
        'tab': 'home',
      });
    });

    testWidgets('из Мудрости дня пишет читалку и страницу', (tester) async {
      await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
      await settle(tester);
      await tester.tap(find.text('Мудрость дня'));
      await settle(tester);

      toBackground(tester);

      final params = analytics.single('app_backgrounded');
      expect(params['screen'], 'wisdom');
      expect(params['tab'], 'home');
      expect(params['page'], 1);
      expect(params['pages_total'], isA<int>());
    });

    testWidgets('открытая на другой вкладке читалка не мешает', (tester) async {
      await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
      await settle(tester);
      await tester.tap(find.text('Мудрость дня'));
      await settle(tester);
      await tester.tap(tabIcon(CupertinoIcons.person));
      await settle(tester);

      toBackground(tester);

      expect(analytics.single('app_backgrounded'), {
        'screen': 'profile',
        'tab': 'profile',
      });
    });

    testWidgets('одно событие на каждый уход в фон', (tester) async {
      await tester.pumpWidget(buildApp());
      await settle(tester);

      toBackground(tester);
      toForeground(tester);
      await settle(tester);
      toBackground(tester);

      expect(
        analytics.names.where((n) => n == 'app_backgrounded'),
        hasLength(2),
      );
    });
  });

  testWidgets('из Библии навбар переключает на Профиль', (tester) async {
    await prefs.setString(
      'bible_chapter_v1:Jn.1',
      '{"book":"Jn","number":1,"verses":[{"number":1,"text":"Первый стих Иоанна"}],"interpretationsChecked":true}',
    );
    await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
    await settle(tester);
    await tester.tap(tabIcon(CupertinoIcons.book));
    await settle(tester);
    await tester.tap(tabIcon(CupertinoIcons.person));
    await settle(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byType(BibleTabScreen), findsNothing);
    expect(tabIcon(CupertinoIcons.person_fill), findsOneWidget);
  });

  testWidgets('Библия впервые открывает Иоанна и возвращает последний стих', (
    tester,
  ) async {
    await prefs.setString(
      'bible_chapter_v1:Jn.1',
      '{"book":"Jn","number":1,"verses":[{"number":1,"text":"Первый стих Иоанна"},{"number":2,"text":"Второй стих Иоанна"}],"interpretationsChecked":true}',
    );
    await tester.pumpWidget(buildApp());
    await settle(tester);
    await tester.tap(tabIcon(CupertinoIcons.book));
    await settle(tester);
    expect(find.text('Первый стих Иоанна'), findsOneWidget);
    expect(analytics.single('tab_opened'), {'tab': 'bible'});
    expect(analytics.single('bible_chapter_opened'), {
      'book': 'Jn',
      'chapter': 1,
      'source': 'first_open',
    });
    expect(find.byType(FloatingNavBar), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(0, -500));
    await settle(tester);
    expect(find.text('Второй стих Иоанна'), findsOneWidget);
    await tester.tap(homeIcon(filled: false));
    await settle(tester);
    await tester.tap(tabIcon(CupertinoIcons.book));
    await settle(tester);
    expect(find.text('Второй стих Иоанна'), findsOneWidget);
  });

  testWidgets(
    'после перезапуска Библия открывает сохранённую книгу, главу и стих',
    (tester) async {
      await prefs.setString(
        'bible_chapter_v1:Jn.3',
        '{"book":"Jn","number":3,"verses":[{"number":1,"text":"Первый стих Иоанна"},{"number":2,"text":"Сохранённый стих Иоанна"}],"interpretationsChecked":true}',
      );
      await prefs.setString(
        'bible_progress_v1:Jn.3',
        '{"verse":2,"fraction":1}',
      );
      await prefs.setString('bible_last_chapter_v1', 'Jn.3');
      await tester.pumpWidget(buildApp());
      await settle(tester);
      await tester.tap(tabIcon(CupertinoIcons.book));
      await settle(tester);
      expect(find.text('Сохранённый стих Иоанна'), findsOneWidget);
      expect(find.text('Ин. 3:2'), findsOneWidget);
      await tester.tap(homeIcon(filled: false));
      await settle(tester);
      expect(find.byType(TodayScreen), findsOneWidget);
    },
  );

  testWidgets('внешняя ссылка открывает просмотр без переключения вкладки', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildApp(platform: TargetPlatform.iOS, stubBibleChapter: true),
    );
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppShell)),
    );
    final context = tester.element(find.byType(AppShell));
    unawaited(
      openBibleViewer(
        context,
        book: bibleBooks.firstWhere((book) => book.code == 'Jn'),
        chapter: 10,
        verse: 1,
        source: BibleOpenSource.dailyReading,
      ),
    );
    unawaited(
      openBibleViewer(
        context,
        book: bibleBooks.firstWhere((book) => book.code == 'Jn'),
        chapter: 10,
        verse: 1,
        source: BibleOpenSource.dailyReading,
      ),
    );
    await settle(tester);

    final reader = tester.widget<BibleReaderScreen>(
      find.byType(BibleReaderScreen),
    );
    expect(reader.sessionMode, BibleReadingSessionMode.viewer);
    expect(reader.openSource, BibleOpenSource.dailyReading);
    expect(find.byType(BibleReaderScreen, skipOffstage: false), findsOneWidget);
    expect(find.text('Просмотр Jn.10:1').hitTestable(), findsOneWidget);
    expect(container.read(selectedTabProvider), ShellTab.today);
    expect(find.byTooltip('Закрыть'), findsOneWidget);
    expect(find.byType(FloatingNavBar).hitTestable(), findsNothing);
    expect(analytics.single('bible_chapter_opened')['source'], 'daily_reading');
    expect(analytics.names, isNot(contains('tab_opened')));
  });

  testWidgets('первый просмотр переносит старую позицию до общей записи', (
    tester,
  ) async {
    await prefs.setString('bible_last_chapter_v1', 'Jn.3');
    await prefs.setString('bible_progress_v1:Jn.3', '{"verse":2,"fraction":1}');
    await tester.pumpWidget(
      buildApp(platform: TargetPlatform.iOS, stubBibleChapter: true),
    );
    await settle(tester);

    unawaited(
      openBibleViewer(
        tester.element(find.byType(AppShell)),
        book: bibleBooks.firstWhere((book) => book.code == 'Jn'),
        chapter: 3,
        verse: 1,
        source: BibleOpenSource.verseOfDay,
      ),
    );
    await settle(tester);
    expect(prefs.getString('bible_reading_position_v1'), contains('"verse":2'));
    expect(prefs.getString('bible_progress_v1:Jn.3'), contains('"verse":1'));
    await tester.tap(find.byTooltip('Закрыть'));
    await settle(tester);

    // Новое окно провайдеров моделирует следующий запуск приложения.
    await tester.pumpWidget(
      buildApp(platform: TargetPlatform.iOS, stubBibleChapter: true),
    );
    await settle(tester);
    await tester.tap(tabIcon(CupertinoIcons.book));
    await settle(tester);

    final reader = tester.widget<BibleReaderScreen>(
      find.byType(BibleReaderScreen),
    );
    expect(reader.sessionMode, BibleReadingSessionMode.main);
    expect(
      (reader.book.code, reader.chapter, reader.initialVerse),
      ('Jn', 3, 2),
    );
    expect(find.text('Просмотр Jn.3:2').hitTestable(), findsOneWidget);
  });

  testWidgets('стартует на «Главной» с кнопкой Мудрость дня', (tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    // Вариант А: дашборда между запуском и контентом нет вовсе.
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(find.text('Мудрость дня'), findsOneWidget);
  });

  testWidgets('в навигации Главная, Библия и Профиль', (tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(homeIcon(filled: true), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(FloatingNavBar),
        matching: find.text('Библия'),
      ),
      findsOneWidget,
    );
    expect(tabIcon(CupertinoIcons.bookmark), findsNothing);
    expect(tabIcon(CupertinoIcons.person), findsOneWidget);
  });

  testWidgets('в нижней навигации три вкладки без Планов', (tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    final labels = find.descendant(
      of: find.byType(FloatingNavBar),
      matching: find.byType(Text),
    );
    expect(
      tester.widgetList<Text>(labels).map((widget) => widget.data).toList(),
      ['Главная', 'Библия', 'Профиль'],
    );
    expect(ShellTab.values, hasLength(3));
  });

  testWidgets('стеклянная рамка плавно переезжает к выбранной вкладке', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    final selectionFinder = find.descendant(
      of: find.byType(FloatingNavBar),
      matching: find.byType(AnimatedPositioned),
    );
    expect(selectionFinder, findsOneWidget);

    final selection = tester.widget<AnimatedPositioned>(selectionFinder);
    final decoration =
        (selection.child as DecoratedBox).decoration as BoxDecoration;
    expect(decoration.border, isNotNull);
    expect(decoration.borderRadius, BorderRadius.circular(25));

    final startLeft = tester.getRect(selectionFinder).left;
    await tester.tap(tabIcon(CupertinoIcons.person));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final movingLeft = tester.getRect(selectionFinder).left;
    await tester.pump(const Duration(milliseconds: 300));
    final endLeft = tester.getRect(selectionFinder).left;

    expect(movingLeft, greaterThan(startLeft));
    expect(movingLeft, lessThan(endLeft));
  });

  testWidgets('перетаскивание рамки выбирает вкладку под пальцем', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    final selectionFinder = find.descendant(
      of: find.byType(FloatingNavBar),
      matching: find.byType(AnimatedPositioned),
    );
    final startLeft = tester.getRect(selectionFinder).left;
    final gesture = await tester.startGesture(
      tester.getCenter(selectionFinder),
    );
    await gesture.moveBy(const Offset(500, 0));
    await tester.pump();

    expect(tester.getRect(selectionFinder).left, greaterThan(startLeft));

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 350));

    expect(tabIcon(CupertinoIcons.person_fill), findsOneWidget);
  });

  testWidgets('на iOS навигацию рисует Flutter-капсула', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.pumpWidget(buildApp());

      expect(find.byType(FloatingNavBar), findsOneWidget);
      expect(find.byType(UiKitView), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Мудрость дня выезжает снизу внутри Главной под навбаром', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
    await settle(tester);
    await tester.tap(find.text('Мудрость дня'));
    await settle(tester);
    final wisdom = find.byType(DayWisdomScreen);
    expect(wisdom, findsOneWidget);
    // Снизу, как рассказ «Памяти дня», но навбар остаётся виден.
    expect(ModalRoute.of(tester.element(wisdom))!.fullscreenDialog, isTrue);
    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(homeIcon(filled: true), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.arrow_left), findsNothing);
    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await settle(tester);
    expect(find.byType(DayWisdomScreen), findsNothing);
    expect(find.text('Мудрость дня'), findsOneWidget);
  });

  group('прыжок «Мудрости дня» для новичка', () {
    bool hops(WidgetTester tester) =>
        tester.widget<DayWisdomTile>(find.byType(DayWisdomTile)).hop;

    testWidgets('прыгает, пока её ни разу не открывали', (tester) async {
      await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
      await settle(tester);
      expect(hops(tester), isTrue);

      await tester.tap(find.text('Мудрость дня'));
      await settle(tester);
      await tester.tap(find.byIcon(CupertinoIcons.xmark));
      await settle(tester);

      expect(hops(tester), isFalse);
      expect(prefs.getBool('day_wisdom_opened'), isTrue);
    });

    testWidgets('после первого открытия больше не прыгает', (tester) async {
      await prefs.setBool('day_wisdom_opened', true);
      await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
      await settle(tester);

      expect(hops(tester), isFalse);
    });
  });

  testWidgets('кнопки Мудрости дня не уходят под навбар', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 34 * 3);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
    await settle(tester);
    await tester.tap(find.text('Мудрость дня'));
    await settle(tester);
    final navTop = tester.getTopLeft(find.byType(FloatingNavBar)).dy;
    final share = find.ancestor(
      of: find.byIcon(CupertinoIcons.share),
      matching: find.byType(IconButton),
    );
    expect(share, findsOneWidget);
    expect(tester.getBottomLeft(share).dy, lessThanOrEqualTo(navTop));
  });

  testWidgets('Основы веры открываются снизу внутри Главной под навбаром', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
    await settle(tester);
    await tester.tap(find.byType(CourseProgressHeader));
    await settle(tester);
    final reader = find.byType(CourseReaderScreen);
    expect(reader, findsOneWidget);
    expect(ModalRoute.of(tester.element(reader))!.fullscreenDialog, isTrue);
    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.arrow_left), findsNothing);
    final close = find.byIcon(CupertinoIcons.xmark);
    final info = find.byTooltip('О курсе');
    expect(close, findsOneWidget);
    expect(info, findsOneWidget);
    final width = tester.getSize(reader).width;
    expect(tester.getCenter(close).dx, greaterThan(width / 2));
    expect(tester.getCenter(info).dx, lessThan(width / 2));
  });

  testWidgets('уход на другую вкладку сохраняет открытую Мудрость дня', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
    await settle(tester);
    await tester.tap(find.text('Мудрость дня'));
    await settle(tester);
    await tester.tap(tabIcon(CupertinoIcons.person));
    await settle(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);
    await tester.tap(homeIcon(filled: false));
    await settle(tester);
    expect(find.byType(DayWisdomScreen), findsOneWidget);
  });

  testWidgets('повторный тап по Главной возвращает к началу вкладки', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
    await settle(tester);
    await tester.tap(find.text('Мудрость дня'));
    await settle(tester);
    await tester.tap(homeIcon(filled: true));
    await settle(tester);
    expect(find.byType(DayWisdomScreen), findsNothing);
    expect(find.text('Мудрость дня'), findsOneWidget);
  });

  for (final waitForCompletion in [false, true]) {
    testWidgets(
      'повторный тап Главная ожидает ${waitForCompletion ? "завершения темы" : "сохранения позиции"}',
      (tester) async {
        final course = _DelayedCourseProgress(prefs);
        // Лампада уже горит: итог её зажжения перекрыл бы читалку курса.
        await tester.pumpWidget(
          buildApp(courseProgress: course, lampLit: true),
        );
        await settle(tester);
        await tester.tap(find.byType(CourseProgressHeader));
        await settle(tester);
        final pending = Completer<void>();
        if (waitForCompletion) {
          course.completing = pending;
        } else {
          course.saving = pending;
        }
        await tester.drag(find.byType(PageView), const Offset(0, -500));
        await settle(tester);
        // Справка над ридером тоже должна закрыться при возврате к корню.
        await tester.tap(find.byTooltip('О курсе'));
        await settle(tester);
        await tester.tap(homeIcon(filled: true));
        await settle(tester);
        await tester.tap(homeIcon(filled: true));
        await settle(tester);
        expect(find.byType(CourseReaderScreen), findsOneWidget);
        // Пока выход ждёт запись, новый экран не должен перехватить pop.
        await tester.tap(find.byTooltip('О курсе'), warnIfMissed: false);
        await settle(tester);
        expect(find.byType(CourseReaderScreen), findsOneWidget);
        pending.complete();
        await settle(tester);
        expect(find.byType(CourseReaderScreen), findsNothing);
        expect(find.text('Мудрость дня'), findsOneWidget);
        expect((await course.currentTopic() as Success<int>).value, 2);
        expect((await course.completedTopics() as Success<Set<int>>).value, {
          1,
        });
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('вход в курс с главной сразу открывает читалку', (tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);
    final plan = find.byType(CourseProgressHeader);
    expect(plan, findsOneWidget);
    await tester.tap(plan);
    await settle(tester);
    expect(find.byType(CourseReaderScreen), findsOneWidget);
    expect(find.text('О курсе'), findsNothing);
    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await settle(tester);
    expect(plan, findsOneWidget);
  });

  testWidgets('начатый курс не увеличивает navbar и нижний отступ', (
    tester,
  ) async {
    await prefs.setString('course_progress_v4', '{"topic":1,"page":0}');
    await tester.pumpWidget(buildApp());
    await settle(tester);

    for (final label in ['Главная', 'Библия', 'Профиль']) {
      await tester.tap(
        find.descendant(
          of: find.byType(FloatingNavBar),
          matching: find.text(label),
        ),
      );
      await settle(tester);
      expect(
        find.descendant(
          of: find.byType(FloatingNavBar),
          matching: find.byType(CourseProgressHeader),
        ),
        findsNothing,
      );
      expect(
        tester.widget<FloatingNavInset>(find.byType(FloatingNavInset)).inset,
        kFloatingNavInset,
      );
    }
  });

  testWidgets('начатый курс продолжается с главной', (tester) async {
    await prefs.setString('course_progress_v4', '{"topic":3,"page":1}');
    await tester.pumpWidget(buildApp());
    await settle(tester);
    await tester.tap(find.byType(CourseProgressHeader));
    await settle(tester);
    expect(find.byType(CourseReaderScreen), findsOneWidget);
    expect(find.text('Тема прочитана'), findsNothing);
    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await settle(tester);
    expect(find.byType(CourseProgressHeader), findsOneWidget);
  });

  testWidgets('чистая установка активирует курс только при входе в читалку', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);
    final navbarCourse = find.descendant(
      of: find.byType(FloatingNavBar),
      matching: find.byType(CourseProgressHeader),
    );
    expect(navbarCourse, findsNothing);
    expect(prefs.getString('course_progress_v4'), isNull);
    final plan = find.byType(CourseProgressHeader);
    expect(prefs.getString('course_progress_v4'), isNull);
    await tester.tap(plan);
    await settle(tester);
    expect(find.byType(CourseReaderScreen), findsOneWidget);
    expect(prefs.getString('course_progress_v4'), isNotNull);
    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await settle(tester);
    expect(navbarCourse, findsNothing);
    expect(plan, findsOneWidget);
  });

  testWidgets('подписи видны у всех вкладок, не только у активной', (
    tester,
  ) async {
    // Без ярлыков неочевидно, куда ведут иконки; активную вкладку отличает
    // акцентный цвет и насыщенность, а не наличие подписи.
    await tester.pumpWidget(buildApp());
    await settle(tester);

    for (final label in ['Главная', 'Библия', 'Профиль']) {
      expect(
        find.descendant(
          of: find.byType(FloatingNavBar),
          matching: find.text(label),
        ),
        findsOneWidget,
        reason: 'нет подписи $label',
      );
    }
  });

  testWidgets('навигация плавает поверх контента, а не режет экран', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    // Глухая полоса снизу отрезала у экрана заметный кусок; теперь капсула
    // лежит в Stack над контентом и не сдвигает его вверх.
    expect(find.byType(NavigationBar), findsNothing);
    expect(
      find.ancestor(
        of: find.byType(FloatingNavBar),
        matching: find.byType(Stack),
      ),
      findsWidgets,
    );

    // Мерим саму капсулу, а не FloatingNavBar: тот на всю ширину, отступы
    // и скругление живут внутри него.
    final capsule = tester.getRect(
      find
          .descendant(
            of: find.byType(FloatingNavBar),
            matching: find.byType(ClipRRect),
          )
          .first,
    );
    final screen = tester.getSize(find.byType(AppShell));
    expect(capsule.left, greaterThan(0), reason: 'капсула прижата к краю');
    expect(capsule.right, lessThan(screen.width));
    expect(
      capsule.bottom,
      lessThan(screen.height),
      reason: 'капсула не в самом низу',
    );
  });

  testWidgets('переключение вкладки открывает профиль', (tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    await tester.tap(tabIcon(CupertinoIcons.person));
    await settle(tester);
    // Тумблер «Тёмная тема» заменён выбором из трёх: система / светлая / тёмная.
    expect(find.text('Тема'), findsOneWidget);
    expect(find.text('Система'), findsOneWidget);
  });

  testWidgets('копилка сохраняет навбар и своё место при смене вкладки', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);
    expect(find.text('Закладки').hitTestable(), findsNothing);
    await tester.tap(tabIcon(CupertinoIcons.person));
    await settle(tester);
    final button = find.text('Закладки').hitTestable();
    expect(button, findsOneWidget);

    await tester.tap(button);
    await settle(tester);

    expect(find.byType(BookmarksScreen), findsOneWidget);
    expect(tabIcon(CupertinoIcons.person_fill).hitTestable(), findsOneWidget);
    await tester.tap(homeIcon(filled: false));
    await settle(tester);
    expect(find.byType(BookmarksScreen), findsNothing);
    expect(homeIcon(filled: true).hitTestable(), findsOneWidget);
    await tester.tap(tabIcon(CupertinoIcons.person));
    await settle(tester);
    expect(find.byType(BookmarksScreen), findsOneWidget);
    final closeButton = find.descendant(
      of: find.byType(BookmarksScreen),
      matching: find.byTooltip('Закрыть'),
    );
    expect(closeButton, findsOneWidget);
    await tester.tap(closeButton);
    await settle(tester);

    expect(find.byType(BookmarksScreen), findsNothing);
    expect(find.text('Закладки').hitTestable(), findsOneWidget);
    expect(find.text('Тема').hitTestable(), findsOneWidget);
  });

  for (final systemBack in [false, true]) {
    testWidgets(
      'чтение закладки сохраняет навбар, возврат через ${systemBack ? "Android Back" : "крестик"} ведёт в список',
      (tester) async {
        await prefs.setString(
          'bookmarks',
          '[{"id":"verse-Jn.1:1","kind":"verse",'
              '"text":"Сохранённый стих","source":"Ин. 1:1",'
              '"label":"Стих","savedAt":"2026-10-24T10:00:00.000"}]',
        );
        await tester.pumpWidget(
          buildApp(platform: TargetPlatform.android, stubBibleChapter: true),
        );
        await settle(tester);
        await tester.tap(tabIcon(CupertinoIcons.person));
        await settle(tester);
        await tester.tap(find.text('Закладки').hitTestable());
        await settle(tester);
        await tester.tap(find.text('Сохранённый стих').hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 70));
        final opening = tester.getRect(find.byType(BookmarkDetailScreen));
        expect(opening.top, greaterThan(0));
        expect(opening.left, closeTo(0, 0.01));
        await settle(tester);

        expect(find.byType(BookmarkDetailScreen), findsOneWidget);
        expect(
          tester.getRect(find.byType(BookmarkDetailScreen)).top,
          lessThan(opening.top),
        );
        expect(
          ModalRoute.of(
            tester.element(find.byType(BookmarkDetailScreen)),
          )!.fullscreenDialog,
          isTrue,
          reason: 'закладка открывается снизу, как остальные модальные читалки',
        );
        expect(
          tabIcon(CupertinoIcons.person_fill).hitTestable(),
          findsOneWidget,
        );
        final share = find.byTooltip('Поделиться').hitTestable();
        expect(share, findsOneWidget);
        expect(
          tester.getRect(share).bottom,
          lessThan(tester.getRect(find.byType(FloatingNavBar)).top),
        );

        if (!systemBack) {
          await tester.tap(find.byTooltip('Открыть главу'));
          await settle(tester);
          expect(find.byType(BibleReaderScreen), findsOneWidget);
          expect(
            tabIcon(CupertinoIcons.person_fill).hitTestable(),
            findsOneWidget,
          );
          await tester.tap(find.byTooltip('Закрыть'));
          await settle(tester);
          expect(find.byType(BookmarkDetailScreen), findsOneWidget);
          expect(
            tabIcon(CupertinoIcons.person_fill).hitTestable(),
            findsOneWidget,
          );
        }

        await tester.tap(homeIcon(filled: false));
        await settle(tester);
        expect(find.byType(BookmarkDetailScreen), findsNothing);
        await tester.tap(tabIcon(CupertinoIcons.person));
        await settle(tester);
        expect(find.byType(BookmarkDetailScreen), findsOneWidget);

        if (systemBack) {
          await tester.binding.handlePopRoute();
        } else {
          await tester.tap(find.byTooltip('Закрыть закладку'));
        }
        await settle(tester);
        expect(find.byType(BookmarkDetailScreen), findsNothing);
        expect(find.byType(BookmarksScreen), findsOneWidget);

        if (systemBack) {
          await tester.binding.handlePopRoute();
        } else {
          // Повторный тап по профилю возвращает к корню его стека.
          await tester.tap(tabIcon(CupertinoIcons.person_fill));
        }
        await settle(tester);
        expect(find.byType(BookmarksScreen), findsNothing);
        expect(find.text('Тема').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('selectedTabProvider переключает вкладку снаружи', (
    tester,
  ) async {
    // На этом держится FR-015: тап по пушу обязан открыть «Главную»,
    // где бы юзер ни был в прошлый раз.
    await prefs.setString(
      'bible_chapter_v1:Jn.1',
      '{"book":"Jn","number":1,"verses":[{"number":1,"text":"Первый стих Иоанна"}],"interpretationsChecked":true}',
    );
    final container = ProviderContainer(
      overrides: [
        dayCardsRepositoryProvider.overrideWithValue(_FakeCardsRepository()),
        dayProgressRepositoryProvider.overrideWithValue(
          _FakeProgressRepository(),
        ),
        sharedPreferencesProvider.overrideWithValue(prefs),
        verseOfDayProvider.overrideWith((ref, key) async => _noVerse()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.light, home: const AppShell()),
      ),
    );
    await settle(tester);

    container.read(selectedTabProvider.notifier).select(ShellTab.profile);
    await settle(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);

    container.read(selectedTabProvider.notifier).select(ShellTab.today);
    await settle(tester);
    expect(find.text('Мудрость дня'), findsOneWidget);

    container.read(selectedTabProvider.notifier).select(ShellTab.bible);
    await settle(tester);
    expect(find.byType(BibleTabScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Книги и главы'));
    await settle(tester);
    container.read(selectedTabProvider.notifier).select(ShellTab.today);
    await settle(tester);
    expect(find.byType(BibleTabScreen), findsNothing);
    expect(find.text('Новый Завет'), findsNothing);
    expect(find.text('Мудрость дня'), findsOneWidget);
  });
}
