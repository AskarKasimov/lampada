// Собирает `assets/bible/<код>.json` из USFM Синодального перевода
// (https://github.com/onlydotbible/rst, каталог `usfm/rst78`).
//
//   dart run tool/build_bible_assets.dart <путь к usfm/rst78>
//
// Коды книг — как в каталоге `bibleBooks` (коды Азбуки). Формат файла:
// список глав, глава — список пар `[номер стиха, текст]`.
import 'dart:convert';
import 'dart:io';

import 'package:lampada/features/bible/domain/entities/bible_book.dart';

import 'src/synodal_usfm.dart';

/// USFM-идентификатор книги → код Азбуки. Молитва Манассии (MAN) в
/// каталоге Азбуки отдельной книгой не идёт, поэтому не переносится.
const _codes = {
  'GEN': 'Gen',
  'EXO': 'Ex',
  'LEV': 'Lev',
  'NUM': 'Num',
  'DEU': 'Deut',
  'JOS': 'Nav',
  'JDG': 'Judg',
  'RUT': 'Rth',
  '1SA': '1Sam',
  '2SA': '2Sam',
  '1KI': '1King',
  '2KI': '2King',
  '1CH': '1Chron',
  '2CH': '2Chron',
  'EZR': 'Ezr',
  '1ES': '2Ezr',
  'NEH': 'Nehem',
  'TOB': 'Tov',
  'JDT': 'Judf',
  'EST': 'Est',
  '1MA': '1Mac',
  '2MA': '2Mac',
  '3MA': '3Mac',
  'JOB': 'Job',
  'PSA': 'Ps',
  'PRO': 'Prov',
  'ECC': 'Eccl',
  'SNG': 'Song',
  'WIS': 'Solom',
  'SIR': 'Sir',
  'ISA': 'Is',
  'JER': 'Jer',
  'LAM': 'Lam',
  'LJE': 'pJer',
  'BAR': 'Bar',
  'EZK': 'Ezek',
  'DAN': 'Dan',
  'HOS': 'Hos',
  'JOL': 'Joel',
  'AMO': 'Am',
  'OBA': 'Avd',
  'JON': 'Jona',
  'MIC': 'Mic',
  'NAM': 'Naum',
  'HAB': 'Habak',
  'ZEP': 'Sofon',
  'HAG': 'Hag',
  'ZEC': 'Zah',
  'MAL': 'Mal',
  '2ES': '3Ezr',
  'MAT': 'Mt',
  'MRK': 'Mk',
  'LUK': 'Lk',
  'JHN': 'Jn',
  'ACT': 'Act',
  'JAS': 'Jac',
  '1PE': '1Pet',
  '2PE': '2Pet',
  '1JN': '1Jn',
  '2JN': '2Jn',
  '3JN': '3Jn',
  'JUD': 'Juda',
  'ROM': 'Rom',
  '1CO': '1Cor',
  '2CO': '2Cor',
  'GAL': 'Gal',
  'EPH': 'Eph',
  'PHP': 'Phil',
  'COL': 'Col',
  '1TH': '1Thes',
  '2TH': '2Thes',
  '1TI': '1Tim',
  '2TI': '2Tim',
  'TIT': 'Tit',
  'PHM': 'Phlm',
  'HEB': 'Hebr',
  'REV': 'Apok',
};

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('usage: dart run tool/build_bible_assets.dart <usfm dir>');
    exit(64);
  }
  final out = Directory('assets/bible')..createSync(recursive: true);
  final written = <String>{};
  for (final file in Directory(args.single).listSync().whereType<File>()) {
    if (!file.path.endsWith('.usfm')) continue;
    final usfm = file.readAsStringSync();
    final id = RegExp(r'^\\id (\w+)', multiLine: true).firstMatch(usfm)!;
    final code = _codes[id.group(1)];
    if (code == null) continue;
    final chapters = parseSynodalUsfm(usfm);
    final book = bibleBooks.firstWhere((b) => b.code == code);
    if (chapters.length != book.chapterCount) {
      throw StateError(
        '$code: ${chapters.length} глав, в каталоге ${book.chapterCount}',
      );
    }
    File('${out.path}/$code.json').writeAsStringSync(
      jsonEncode([
        for (final chapter in chapters)
          [
            for (final verse in chapter) [verse.number, verse.text],
          ],
      ]),
    );
    written.add(code);
  }
  final missing = bibleBooks.map((b) => b.code).toSet().difference(written);
  if (missing.isNotEmpty) throw StateError('нет книг: $missing');
  stdout.writeln('книг: ${written.length}');
}
