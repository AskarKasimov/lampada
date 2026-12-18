import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/bible/synodal_text.dart';
import 'package:lampada/features/bible/domain/entities/bible_book.dart';
import 'package:lampada/features/bible/domain/verse_of_day.dart';

class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);

  final Map<String, String> files;
  final loads = <String>[];

  @override
  Future<ByteData> load(String key) async {
    loads.add(key);
    final file = files[key];
    if (file == null) throw FlutterError('нет ассета $key');
    return ByteData.sublistView(utf8.encode(file));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      utf8.decode((await load(key)).buffer.asUint8List());
}

void main() {
  final jn = jsonEncode([
    [
      [1, 'В начале было Слово,'],
      [2, 'Оно было в начале у Бога.'],
    ],
    [
      [1, 'На третий день был брак в Кане Галилейской,'],
    ],
  ]);

  test('глава берётся из ассета книги', () async {
    final text = AssetSynodalText(
      bundle: _Bundle({'assets/bible/Jn.json': jn}),
    );

    expect(await text.chapter('Jn', 2), [
      (number: 1, text: 'На третий день был брак в Кане Галилейской,'),
    ]);
  });

  test('книга читается из ассета один раз', () async {
    final bundle = _Bundle({'assets/bible/Jn.json': jn});
    final text = AssetSynodalText(bundle: bundle);

    await text.chapter('Jn', 1);
    await text.chapter('Jn', 2);

    expect(bundle.loads, ['assets/bible/Jn.json']);
  });

  test('главы вне книги нет — ошибка формата', () async {
    final text = AssetSynodalText(
      bundle: _Bundle({'assets/bible/Jn.json': jn}),
    );

    await expectLater(text.chapter('Jn', 3), throwsFormatException);
    await expectLater(text.chapter('Jn', 0), throwsFormatException);
  });

  _bundledAssets();
}

/// Проверка настоящих ассетов: подборка стиха дня и каталог книг сверены
/// с Азбукой, вшитый текст должен с ними совпадать.
void _bundledAssets() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('вшитый перевод', () {
    test('в нём есть каждый стих подборки «Стих дня»', () async {
      final text = AssetSynodalText();
      for (final ref in verseOfDayRefs) {
        final numbers = {
          for (final verse in await text.chapter(ref.book, ref.chapter))
            verse.number,
        };
        for (var verse = ref.verse; verse <= ref.to; verse++) {
          expect(numbers, contains(verse), reason: '$ref');
        }
      }
    });

    test('в каждой книге столько глав, сколько в каталоге', () async {
      final text = AssetSynodalText();
      for (final book in bibleBooks) {
        expect(
          (await text.chapter(book.code, book.chapterCount)),
          isNotEmpty,
          reason: book.code,
        );
        await expectLater(
          text.chapter(book.code, book.chapterCount + 1),
          throwsFormatException,
          reason: book.code,
        );
      }
    });
  });
}
