import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lampada/core/bible/synodal_text.dart';
import 'package:lampada/features/bible/data/datasources/bible_remote_datasource.dart';

class _Text implements SynodalText {
  @override
  Future<List<SynodalVerse>> chapter(String book, int chapter) async {
    if (book != 'Gen' || chapter != 1) {
      throw FormatException('нет главы $book.$chapter');
    }
    return const [(number: 1, text: 'В начале'), (number: 2, text: 'Земля же')];
  }
}

const _interpretationPage =
    '<p class="h5"><span class="bibText1">'
    '<a href="https://azbyka.ru/biblia/?Gen.1:2">Быт.1:2</a>.</span> '
    '<span class="quote synodal">Земля же</span></p>'
    '<p class="txt">О ЗЕМЛЕ</p>';

AzbykaBibleRemoteDatasource _serving({int status = 200, List<Uri>? requests}) =>
    AzbykaBibleRemoteDatasource(
      text: _Text(),
      client: MockClient((request) async {
        requests?.add(request.url);
        return http.Response.bytes(utf8.encode(_interpretationPage), status);
      }),
    );

void main() {
  test('текст главы берётся из вшитого Синодального перевода', () async {
    final chapter = await _serving().fetchChapter('Gen', 1);

    expect(chapter.book, 'Gen');
    expect(chapter.number, 1);
    expect(chapter.verses.map((verse) => verse.number), [1, 2]);
    expect(chapter.verses.map((verse) => verse.text), ['В начале', 'Земля же']);
  });

  test('нет главы во вшитом тексте — ошибка, а не пустая глава', () async {
    await expectLater(
      _serving().fetchChapter('Gen', 99),
      throwsFormatException,
    );
  });

  group('толкование', () {
    test('запрашивается прямо со страницы толкователя', () async {
      final requests = <Uri>[];
      await _serving(requests: requests).fetchChapter('Gen', 1);

      expect(requests, [
        Uri.parse('https://azbyka.ru/otechnik/Lopuhin/tolkovaja_biblija_01/1'),
      ]);
    });

    test('привязывается к стиху и подписывается сокращением книги', () async {
      final chapter = await _serving().fetchChapter('Gen', 1);

      expect(chapter.verses[0].interpretation, isNull);
      expect(chapter.verses[1].interpretation, 'О ЗЕМЛЕ');
      expect(chapter.verses[1].interpretationRange, 'Быт.1:2');
      expect(chapter.interpretationAuthor, 'Толковая Библия А.П. Лопухина');
      expect(chapter.interpretationsChecked, isTrue);
    });

    test(
      'сбой толкования не скрывает главу и оставляет её на перепроверку',
      () async {
        final chapter = await _serving(status: 500).fetchChapter('Gen', 1);

        expect(chapter.verses, hasLength(2));
        expect(chapter.verses.every((v) => v.interpretation == null), isTrue);
        expect(chapter.interpretationAuthor, isNull);
        expect(chapter.interpretationsChecked, isFalse);
      },
    );

    test('нет сети — глава всё равно открывается', () async {
      final source = AzbykaBibleRemoteDatasource(
        text: _Text(),
        client: MockClient((_) async => throw http.ClientException('офлайн')),
      );

      final chapter = await source.fetchChapter('Gen', 1);

      expect(chapter.verses, hasLength(2));
      expect(chapter.interpretationsChecked, isFalse);
    });
  });
}
