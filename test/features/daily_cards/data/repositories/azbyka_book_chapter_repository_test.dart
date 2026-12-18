import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/network/remote_fetch_exception.dart';
import 'package:lampada/core/result/result.dart';
import 'package:lampada/features/daily_cards/data/datasources/book_chapter_remote_datasource.dart';
import 'package:lampada/features/daily_cards/data/repositories/azbyka_book_chapter_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Отдаёт ответы по очереди: строку как текст главы, исключение как сбой.
class _ScriptedDatasource implements BookChapterRemoteDatasource {
  _ScriptedDatasource(this._answers);

  final List<Object> _answers;
  final requested = <int>[];

  @override
  Future<String> fetch(int page, {required Duration timeout}) async {
    requested.add(page);
    final answer = _answers.length > 1 ? _answers.removeAt(0) : _answers.first;
    if (answer is Exception) throw answer;
    return answer as String;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  AzbykaBookChapterRepository repo(
    BookChapterRemoteDatasource remote, {
    int maxCached = 40,
  }) => AzbykaBookChapterRepository(
    remote,
    prefs,
    retryDelays: const [Duration.zero, Duration.zero],
    maxCached: maxCached,
  );

  String textOf(Result<String> result) => (result as Success<String>).value;

  test('загруженная глава кэшируется: повторное открытие без сети', () async {
    final remote = _ScriptedDatasource(['Текст главы.']);

    expect(textOf(await repo(remote).chapterText(7)), 'Текст главы.');
    expect(textOf(await repo(remote).chapterText(7)), 'Текст главы.');

    expect(remote.requested, [7]);
  });

  test('сбой сети повторяется, пока не кончатся попытки', () async {
    final remote = _ScriptedDatasource([
      const RemoteFetchException(FailureKind.network, 'нет сети'),
      'Текст главы.',
    ]);

    expect(textOf(await repo(remote).chapterText(3)), 'Текст главы.');
    expect(remote.requested, [3, 3]);
  });

  test('непонятная разметка не повторяется и отдаётся как ошибка', () async {
    final remote = _ScriptedDatasource([
      const RemoteFetchException(FailureKind.unknown, 'вёрстка'),
    ]);

    final result = await repo(remote).chapterText(3);

    expect((result as Failure<String>).failure.kind, FailureKind.unknown);
    expect(remote.requested, [3]);
  });

  test('при неудачном обновлении остаётся кэшированный текст', () async {
    await repo(_ScriptedDatasource(['Старый текст.'])).chapterText(5);
    final offline = _ScriptedDatasource([
      const RemoteFetchException(FailureKind.network, 'нет сети'),
    ]);

    final result = await repo(offline).chapterText(5, forceRefresh: true);

    expect(textOf(result), 'Старый текст.');
  });

  test('кэш не растёт без предела: вытесняются давние главы', () async {
    final remote = _ScriptedDatasource(['Текст.']);
    for (final page in [1, 2, 3]) {
      await repo(remote, maxCached: 2).chapterText(page);
    }
    remote.requested.clear();

    await repo(remote, maxCached: 2).chapterText(3);
    await repo(remote, maxCached: 2).chapterText(1);

    expect(remote.requested, [1]);
  });
}
