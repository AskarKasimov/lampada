import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../../../../core/azbyka/azbyka_interpretations.dart';
import '../../../../core/bible/synodal_text.dart';
import '../../../../core/log/net_log.dart';
import '../../../../core/network/remote_fetch_exception.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/bible_book.dart';
import '../dto/bible_chapter_dto.dart';

abstract interface class BibleRemoteDatasource {
  Future<BibleChapterDto> fetchChapter(String book, int chapter);
}

/// Глава из вшитого Синодального перевода и толкование к ней с Азбуки.
/// По сети идёт только толкование, поэтому глава открывается и без неё.
class AzbykaBibleRemoteDatasource implements BibleRemoteDatasource {
  AzbykaBibleRemoteDatasource({SynodalText? text, http.Client? client})
    : _text = text ?? AssetSynodalText(),
      _client = client ?? http.Client();

  final SynodalText _text;
  final http.Client _client;

  // Толкование приходит вместе с главой, поэтому на медленной сети ждём
  // его недолго: текст уже есть, держать экран загрузки незачем.
  static const _interpretationTimeout = Duration(seconds: 6);

  // Феофилакт — как в чтении дня; у Ветхого Завета и Откровения его нет,
  // а Толковая Библия Лопухина покрывает все книги.
  static const _interpreters = [Interpreter.feofilakt, Interpreter.lopuhin];

  @override
  Future<BibleChapterDto> fetchChapter(String book, int chapter) async {
    final verses = [
      for (final verse in await _text.chapter(book, chapter))
        BibleVerseDto(number: verse.number, text: verse.text),
    ];
    if (verses.isEmpty) {
      throw FormatException('в главе $book.$chapter нет стихов');
    }
    final dto = BibleChapterDto(
      book: book,
      number: chapter,
      verses: verses,
      interpretationsChecked: true,
    );

    final page = AzbykaInterpretations.pageFor(book, chapter, _interpreters);
    if (page == null) return dto;
    try {
      final byVerse = AzbykaInterpretations.byVerse(
        await _get(page.uri),
        book: book,
        chapter: chapter,
        abbreviation:
            bibleBooks
                .where((item) => item.code == book)
                .firstOrNull
                ?.abbreviation ??
            book,
      );
      return dto.copyWith(
        verses: [
          for (final verse in verses)
            byVerse[verse.number] == null
                ? verse
                : verse.copyWith(
                    interpretation: byVerse[verse.number]!.text,
                    interpretationRange: byVerse[verse.number]!.range,
                  ),
        ],
        interpretationAuthor: page.author,
      );
    } on Exception catch (error) {
      // Сбой толкования не должен скрывать саму главу.
      netLog('толкование $book.$chapter не загрузилось: $error');
      return dto.copyWith(interpretationsChecked: false);
    }
  }

  Future<Document> _get(Uri uri) async {
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(_interpretationTimeout);
    } on TimeoutException catch (error) {
      throw RemoteFetchException(FailureKind.network, error);
    } on SocketException catch (error) {
      throw RemoteFetchException(FailureKind.network, error);
    } on http.ClientException catch (error) {
      throw RemoteFetchException(FailureKind.network, error);
    }
    if (response.statusCode != 200) {
      throw RemoteFetchException(
        FailureKind.server,
        HttpException('azbyka.ru вернул ${response.statusCode}', uri: uri),
      );
    }
    return html_parser.parse(utf8.decode(response.bodyBytes));
  }
}
