import 'dart:convert';

import 'package:flutter/services.dart';

typedef SynodalVerse = ({int number, String text});

/// Текст Синодального перевода, вшитый в приложение. Общий для вкладки
/// «Библия», стиха дня и чтения дня: раздел azbyka.ru/biblia/ закрыт
/// проверкой браузера, и без своего текста все они остаются пустыми.
abstract interface class SynodalText {
  /// Стихи главы по порядку. [FormatException], если такой главы нет.
  Future<List<SynodalVerse>> chapter(String book, int chapter);
}

/// Читает `assets/bible/<код>.json`, собранные `tool/build_bible_assets.dart`.
class AssetSynodalText implements SynodalText {
  AssetSynodalText({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  // Последняя книга: читалка листает главы подряд, а разобранный JSON
  // большой книги (Псалтирь) держать для всех книг сразу незачем.
  String? _book;
  Future<List<List<SynodalVerse>>>? _chapters;

  @override
  Future<List<SynodalVerse>> chapter(String book, int chapter) async {
    if (_book != book || _chapters == null) {
      _book = book;
      _chapters = _load(book);
    }
    final Future<List<List<SynodalVerse>>> loading = _chapters!;
    final List<List<SynodalVerse>> chapters;
    try {
      chapters = await loading;
    } on Object {
      // Неудачная загрузка не должна залипнуть до смены книги.
      if (identical(_chapters, loading)) _chapters = null;
      rethrow;
    }
    if (chapter < 1 || chapter > chapters.length) {
      throw FormatException('в книге $book нет главы $chapter');
    }
    return chapters[chapter - 1];
  }

  Future<List<List<SynodalVerse>>> _load(String book) async {
    final raw = jsonDecode(await _bundle.loadString('assets/bible/$book.json'));
    return [
      for (final chapter in raw as List)
        [
          for (final verse in chapter as List)
            (number: (verse as List)[0] as int, text: verse[1] as String),
        ],
    ];
  }
}
