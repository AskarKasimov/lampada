import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/result/result.dart';
import 'package:lampada/features/daily_cards/data/repositories/prefs_course_progress_repository.dart';
import 'package:lampada/features/daily_cards/domain/entities/day_card.dart';
import 'package:lampada/features/daily_cards/domain/reading_plans.dart';
import 'package:lampada/features/daily_cards/domain/repositories/book_chapter_repository.dart';
import 'package:lampada/features/daily_cards/domain/usecases/get_book_chapter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Chapters implements BookChapterRepository {
  final requested = <int>[];
  Result<String>? failure;

  @override
  Future<Result<String>> chapterText(
    int page, {
    bool forceRefresh = false,
  }) async {
    requested.add(page);
    return failure ?? Success('Текст страницы $page.');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late _Chapters chapters;
  final prayers = zakonBozhijPlans[1];

  PrefsCourseProgressRepository progress() => PrefsCourseProgressRepository(
    prefs,
    key: 'reading_plan_progress_v1:${prayers.id}',
    topicCount: prayers.topicCount,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    chapters = _Chapters();
  });

  test('глава плана берётся со своей страницы книги', () async {
    final result = await GetBookChapter(
      progress(),
      prayers,
      chapters,
    ).forTopic(3);

    // Третья глава «Молитв» — 22-я страница книги.
    expect(chapters.requested, [22]);
    final card = (result as Success<DayCard>).value;
    expect(card.id, 'zakon-bozhij-2-topic-3');
    expect(card.type, CardType.basics);
    expect(card.title, 'Молитва мытаря');
    expect(card.body, 'Текст страницы 22.');
    expect(card.source, 'Протоиерей Серафим Слободской. Закон Божий');
  });

  test('новый план начинается с первой главы', () async {
    final result = await GetBookChapter(progress(), prayers, chapters)();

    expect((result as Success<DayCard>).value.id, 'zakon-bozhij-2-topic-1');
    expect(chapters.requested, [20]);
  });

  test('после прочитанной главы план продолжается со следующей', () async {
    await progress().saveCurrentTopic(4);
    await progress().completeTopic(4);
    // Без сохранённой страницы место чтения выбирается по завершённым.
    await prefs.setString(
      'reading_plan_progress_v1:${prayers.id}',
      '{"topic":4,"completedTopics":[4]}',
    );

    final result = await GetBookChapter(progress(), prayers, chapters)();

    expect((result as Success<DayCard>).value.id, 'zakon-bozhij-2-topic-5');
  });

  test('номер текущей главы для плитки читается без загрузки текста', () async {
    await prefs.setString(
      'reading_plan_progress_v1:${prayers.id}',
      '{"topic":2,"completedTopics":[2]}',
    );

    final result = await GetBookChapter(
      progress(),
      prayers,
      chapters,
    ).currentTopicNumber();

    expect((result as Success<int>).value, 3);
    expect(chapters.requested, isEmpty);
  });

  test('глава за пределами плана не запрашивается', () async {
    final result = await GetBookChapter(
      progress(),
      prayers,
      chapters,
    ).forTopic(prayers.topicCount + 1);

    expect(result, isA<Failure<DayCard>>());
    expect(chapters.requested, isEmpty);
  });

  test('ошибка загрузки текста доходит до читалки', () async {
    chapters.failure = const Failure(
      AppFailure('Нет сети', kind: FailureKind.network),
    );

    final result = await GetBookChapter(progress(), prayers, chapters)();

    expect((result as Failure<DayCard>).failure.kind, FailureKind.network);
  });
}
