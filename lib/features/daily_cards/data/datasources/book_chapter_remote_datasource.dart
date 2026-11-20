import 'dart:async';
import 'dart:io';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../../../../core/log/net_log.dart';
import '../../../../core/network/remote_fetch_exception.dart';
import '../../../../core/result/result.dart';

/// Источник текста глав книги. Абстракция позволяет подменить сеть в тестах
/// репозитория.
abstract interface class BookChapterRemoteDatasource {
  /// Текст главы со страницы [page], абзацы разделены пустой строкой.
  Future<String> fetch(int page, {required Duration timeout});
}

/// Скрейпит страницу главы книги на Азбуке: `<bookUrl><page>`.
class AzbykaBookChapterRemoteDatasource implements BookChapterRemoteDatasource {
  AzbykaBookChapterRemoteDatasource({
    required String bookUrl,
    http.Client? client,
  }) : _bookUrl = bookUrl,
       _client = client ?? http.Client();

  /// «Закон Божий» прот. Серафима Слободского.
  static const zakonBozhijUrl =
      'https://azbyka.ru/otechnik/Serafim_Slobodskoj/zakon-bozhij/';

  final String _bookUrl;
  final http.Client _client;

  @override
  Future<String> fetch(int page, {required Duration timeout}) async {
    final uri = Uri.parse('$_bookUrl$page');
    netLog('GET $uri (отведено ${timeout.inMilliseconds}мс)');
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(timeout);
    } on TimeoutException catch (e) {
      throw RemoteFetchException(FailureKind.network, e);
    } on SocketException catch (e) {
      throw RemoteFetchException(FailureKind.network, e);
    } on http.ClientException catch (e) {
      throw RemoteFetchException(FailureKind.network, e);
    }
    if (response.statusCode != 200) {
      throw RemoteFetchException(
        FailureKind.server,
        HttpException('azbyka.ru вернул ${response.statusCode}', uri: uri),
      );
    }
    try {
      return chapterTextOf(html_parser.parse(response.body));
    } on Object catch (e) {
      // Вёрстка поменялась — ретраить бессмысленно.
      netLog('глава $page не разобралась → unknown: $e');
      throw RemoteFetchException(FailureKind.unknown, e);
    }
  }

  /// Текст главы со страницы книги.
  ///
  /// Глава лежит в `#selectable-content .book`: заголовок `<h1>` с номером
  /// части, затем абзацы `p.txt`, подзаголовки (`p.h6cc` «Тропарь
  /// праздника») и в конце сноски `div.note` под «Примечаниями». Заголовок
  /// уже есть в оглавлении плана, а сноски на телефоне оторваны от своих
  /// номеров, поэтому их и маркеры `<sup>` убираем. Звёздочки-разделители
  /// («* * *») — оформление, не текст.
  static String chapterTextOf(Document doc) {
    final book = doc.querySelector('#selectable-content .book');
    if (book == null) throw const FormatException('нет блока книги');
    for (final noise in book.querySelectorAll(
      'h1, svg, style, script, img, sup, div.note, .after-text-vignette',
    )) {
      noise.remove();
    }
    final paragraphs = <String>[];
    for (final el in book.querySelectorAll('p, li, h2, h3, h4, h5, h6')) {
      // У Азбуки встречается `<p><p>…</p></p>`: без отсечки текст задвоится.
      if (el.querySelector('p, li, ul, ol') != null) continue;
      final text = _textWithBreaks(el);
      if (text.isEmpty || RegExp(r'^[\s*]+$').hasMatch(text)) continue;
      if (el.classes.contains('h2') && text == 'Примечания') continue;
      paragraphs.add(text);
    }
    if (paragraphs.isEmpty) throw const FormatException('глава без текста');
    return paragraphs.join('\n\n');
  }

  static String _textWithBreaks(Element el) {
    // Переносы строк в исходнике HTML — просто пробелы, строку рвёт `<br>`.
    final withBreaks = el.innerHtml
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    final text = html_parser.parseFragment(withBreaks).text ?? '';
    return text
        .replaceAll(' ', ' ')
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
        .where((line) => line.isNotEmpty)
        .join('\n');
  }
}
