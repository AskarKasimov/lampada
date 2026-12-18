import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lampada/core/network/remote_fetch_exception.dart';
import 'package:lampada/core/result/result.dart';
import 'package:lampada/features/daily_cards/data/datasources/book_chapter_remote_datasource.dart';

/// Разметка страницы главы Азбуки в сокращении: заголовок части в `<h1>`,
/// абзацы `p.txt` со ссылками на Писание, подзаголовок, звёздочки и сноски.
const _chapterPage = '''
<html><body>
<div id="selectable-content" class="book-view-wrapper">
  <div class="book">
    <h1>Часть третья <br> СВЯЩЕННАЯ ИСТОРИЯ <br> Беседа о первом дне</h1>
    <svg class="dummy"><style>.hr{display:block}</style></svg>
    <a id="47"></a>
    <div><p class="txt">Бог сотворил свет<a href="#note1"><sup>1</sup></a>
    (<span class="bg_data_title bg_bibrefs"><span class="bg_data_tooltip"></span><a href="https://azbyka.ru/biblia/?Gen.1:3">Быт.1:3</a></span>).</p>
    <p class="h6cc">Тропарь&nbsp;праздника</p>
    <p class="txt"><b>Первая строка,</b><br>вторая   строка.</p>
    <h4 class="title h4">* * *</h4>
    <p class="txt"><p class="txt">Вложенный абзац.</p></p>
    <p class="after-text-vignette">* * *</p>
    <p class="h2">Примечания</p>
    <div class="note"><a href="#note1_return"><sup>1</sup></a>
      <p class="txt">Текст сноски.</p></div>
    </div>
  </div>
</div>
<div id="book-chapters" class="book"></div>
</body></html>
''';

void main() {
  AzbykaBookChapterRemoteDatasource datasource(http.Client client) =>
      AzbykaBookChapterRemoteDatasource(
        bookUrl: AzbykaBookChapterRemoteDatasource.zakonBozhijUrl,
        client: client,
      );

  test(
    'глава собирается из абзацев без заголовка, сносок и звёздочек',
    () async {
      Uri? requested;
      final client = MockClient((request) async {
        requested = request.url;
        return http.Response(
          _chapterPage,
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      });

      final text = await datasource(
        client,
      ).fetch(47, timeout: const Duration(seconds: 1));

      expect(
        requested.toString(),
        'https://azbyka.ru/otechnik/Serafim_Slobodskoj/zakon-bozhij/47',
      );
      expect(
        text,
        'Бог сотворил свет (Быт.1:3).\n\n'
        'Тропарь праздника\n\n'
        'Первая строка,\nвторая строка.\n\n'
        'Вложенный абзац.',
      );
    },
  );

  test('страница без блока книги — сбой разметки, а не сети', () async {
    final client = MockClient(
      (_) async => http.Response('<html><body></body></html>', 200),
    );

    expect(
      () => datasource(client).fetch(1, timeout: const Duration(seconds: 1)),
      throwsA(
        isA<RemoteFetchException>().having(
          (e) => e.kind,
          'kind',
          FailureKind.unknown,
        ),
      ),
    );
  });

  test('ответ сервера с ошибкой повторяемый', () async {
    final client = MockClient((_) async => http.Response('', 503));

    expect(
      () => datasource(client).fetch(1, timeout: const Duration(seconds: 1)),
      throwsA(
        isA<RemoteFetchException>().having(
          (e) => e.kind,
          'kind',
          FailureKind.server,
        ),
      ),
    );
  });
}
