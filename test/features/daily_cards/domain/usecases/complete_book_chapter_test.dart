import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/result/result.dart';
import 'package:lampada/features/daily_cards/data/repositories/prefs_course_progress_repository.dart';
import 'package:lampada/features/daily_cards/data/repositories/prefs_day_progress_repository.dart';
import 'package:lampada/features/daily_cards/data/repositories/prefs_plan_read_day_repository.dart';
import 'package:lampada/features/daily_cards/domain/entities/day_card.dart';
import 'package:lampada/features/daily_cards/domain/entities/day_progress.dart';
import 'package:lampada/features/daily_cards/domain/reading_plans.dart';
import 'package:lampada/features/daily_cards/domain/usecases/complete_book_chapter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  final plan = zakonBozhijPlans.first;
  final now = DateTime(2026, 11, 20, 9);

  PrefsCourseProgressRepository progress() => PrefsCourseProgressRepository(
    prefs,
    key: 'reading_plan_progress_v1:${plan.id}',
    topicCount: plan.topicCount,
  );

  CompleteBookChapter complete() => CompleteBookChapter(
    progress(),
    PrefsPlanReadDayRepository(prefs),
    PrefsDayProgressRepository(prefs, clock: () => now),
    plan,
    clock: () => now,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('глава засчитывается в плане, отмечает день плана и зажигает '
      'лампаду', () async {
    final result = await complete()(2);

    final day = (result as Success<DayProgress>).value;
    expect(day.isLit(now), isTrue);
    // Тема «Основ веры» сегодня не прочитана: у курса свои галочки.
    expect(day.isReadOn(now, CardType.basics), isFalse);
    expect((await progress().completedTopics() as Success<Set<int>>).value, {
      2,
    });
    expect(
      (await PrefsPlanReadDayRepository(prefs).lastReadDay(plan.id)
              as Success<DateTime?>)
          .value,
      DateTime(2026, 11, 20),
    );
  });

  test('прогресс курса «Основы веры» глава книги не трогает', () async {
    await complete()(2);

    expect(prefs.getString('course_progress_v4'), isNull);
  });

  test('номер вне плана отклоняется без записи', () async {
    final result = await complete()(plan.topicCount + 1);

    expect(result, isA<Failure<DayProgress>>());
    expect(
      (await progress().completedTopics() as Success<Set<int>>).value,
      isEmpty,
    );
  });
}
