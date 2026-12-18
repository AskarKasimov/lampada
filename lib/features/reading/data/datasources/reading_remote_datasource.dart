import 'dart:async';
import 'dart:io';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../../../../core/azbyka/azbyka_interpretations.dart';
import '../../../../core/bible/synodal_text.dart';
import '../../../../core/log/net_log.dart';
import '../../../../core/network/remote_fetch_exception.dart';
import '../../../../core/result/result.dart';
import '../dto/daily_reading_dto.dart';

/// Разобранная ссылка отрывка: `Jn.10:1-9`, `Mt.16:20-17:9`.
class PassageRef {
  const PassageRef({
    required this.book,
    required this.fromChapter,
    required this.fromVerse,
    required this.toChapter,
    required this.toVerse,
  });

  final String book;
  final int fromChapter;
  final int fromVerse;
  final int toChapter;
  final int toVerse;

  static final _pattern = RegExp(
    r'^([A-Za-z0-9]+)\.(\d+):(\d+)(?:-(?:(\d+):)?(\d+))?$',
  );

  /// null, если строка не похожа на ссылку — вызывающий переведёт это в сбой.
  static PassageRef? tryParse(String reference) {
    final m = _pattern.firstMatch(reference.trim());
    if (m == null) return null;
    final fromChapter = int.parse(m.group(2)!);
    final fromVerse = int.parse(m.group(3)!);
    // Межглавный отрывок `16:20-17:9` даёт вторую главу; `10:1-9` — нет.
    final toChapter = m.group(4) == null ? fromChapter : int.parse(m.group(4)!);
    final toVerse = m.group(5) == null ? fromVerse : int.parse(m.group(5)!);
    return PassageRef(
      book: m.group(1)!,
      fromChapter: fromChapter,
      fromVerse: fromVerse,
      toChapter: toChapter,
      toVerse: toVerse,
    );
  }

  bool contains(int chapter, int verse) {
    if (chapter < fromChapter || chapter > toChapter) return false;
    if (chapter == fromChapter && verse < fromVerse) return false;
    if (chapter == toChapter && verse > toVerse) return false;
    return true;
  }
}

abstract interface class ReadingRemoteDatasource {
  Future<DailyReadingDto> fetch(String reference, {required Duration timeout});
}

/// Отрывок из вшитого Синодального перевода и необязательное толкование
/// с Азбуки. Раздел azbyka.ru/biblia/ закрыт проверкой браузера, поэтому
/// по сети идёт только толкование.
class AzbykaReadingRemoteDatasource implements ReadingRemoteDatasource {
  AzbykaReadingRemoteDatasource({SynodalText? text, http.Client? client})
    : _text = text ?? AssetSynodalText(),
      _client = client ?? http.Client();

  final SynodalText _text;
  final http.Client _client;

  // Толкователь по умолчанию.
  static const _interpreters = [Interpreter.feofilakt];

  // URL использует латинский slug, страницы толкований — русские сокращения.
  static const _russianAbbr = {'Mt': 'Мф', 'Mk': 'Мк', 'Lk': 'Лк', 'Jn': 'Ин'};

  @override
  Future<DailyReadingDto> fetch(
    String reference, {
    required Duration timeout,
  }) async {
    final ref = PassageRef.tryParse(reference);
    if (ref == null) {
      netLog('ссылка "$reference" не разобралась → unknown');
      throw RemoteFetchException(
        FailureKind.unknown,
        FormatException('нераспознанная ссылка отрывка: $reference'),
      );
    }

    final elapsed = Stopwatch()..start();
    final verses = await _versesOf(ref);
    if (verses.isEmpty) {
      netLog('стихов отрывка нет во вшитом тексте → unknown');
      throw RemoteFetchException(
        FailureKind.unknown,
        FormatException('нет стихов отрывка $reference'),
      );
    }

    // Сбой толкования не должен скрывать само чтение.
    var withInterpretations = verses;
    String? author;
    final abbr = _russianAbbr[ref.book];
    final page = abbr == null
        ? null
        : AzbykaInterpretations.pageFor(
            ref.book,
            ref.fromChapter,
            _interpreters,
          );
    if (abbr != null && page != null) {
      final left = timeout - elapsed.elapsed;
      if (left > const Duration(milliseconds: 500)) {
        try {
          final byVerse = AzbykaInterpretations.byVerse(
            await _get(page.uri, left),
            book: ref.book,
            chapter: ref.fromChapter,
            abbreviation: abbr,
          );
          netLog('толкований по стихам: ${byVerse.length}');
          withInterpretations = [
            for (final v in verses)
              byVerse[v.number] == null
                  ? v
                  : v.copyWith(
                      interpretation: byVerse[v.number]!.text,
                      interpretationRange: byVerse[v.number]!.range,
                    ),
          ];
          author = page.author;
        } on Exception catch (e) {
          netLog('толкование не загрузилось, отдаём чтение без него: $e');
        }
      } else {
        netLog('на толкование не осталось времени — отдаём чтение без него');
      }
    }

    return DailyReadingDto(
      label: _labelFor(reference),
      verses: withInterpretations,
      interpretationAuthor: author,
    );
  }

  /// Стихи диапазона из глав отрывка; главы нет во вшитом тексте — её
  /// стихи просто не попадают в результат.
  Future<List<VerseDto>> _versesOf(PassageRef ref) async {
    final result = <VerseDto>[];
    for (var chapter = ref.fromChapter; chapter <= ref.toChapter; chapter++) {
      final List<SynodalVerse> verses;
      try {
        verses = await _text.chapter(ref.book, chapter);
      } on Object catch (e) {
        netLog('глава ${ref.book}.$chapter не прочиталась: $e');
        continue;
      }
      for (final verse in verses) {
        if (!ref.contains(chapter, verse.number)) continue;
        result.add(
          VerseDto(number: verse.number, chapter: chapter, text: verse.text),
        );
      }
    }
    return result;
  }

  Future<Document> _get(Uri uri, Duration timeout) async {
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
    return html_parser.parse(response.body);
  }

  // Преобразует URL-формат ссылки в подпись для интерфейса.
  static String _labelFor(String reference) {
    final ref = PassageRef.tryParse(reference);
    if (ref == null) return reference;
    final abbr = _russianAbbr[ref.book] ?? ref.book;
    final head = '$abbr.${ref.fromChapter}:${ref.fromVerse}';
    if (ref.fromChapter == ref.toChapter && ref.fromVerse == ref.toVerse) {
      return head;
    }
    return ref.fromChapter == ref.toChapter
        ? '$head–${ref.toVerse}'
        : '$head–${ref.toChapter}:${ref.toVerse}';
  }
}
