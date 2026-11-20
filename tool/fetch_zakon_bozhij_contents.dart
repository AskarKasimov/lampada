import 'dart:io';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

/// Собирает оглавление «Закона Божия» прот. Серафима Слободского для пяти
/// планов чтения, по одному на часть книги.
///
/// Каждая глава лежит на Азбуке своей страницей `…/zakon-bozhij/N`, а
/// оглавление книги ссылается на них по порядку и делит их заголовками
/// частей (`p.h2`). Пишем Dart-константу: оглавления планов открываются без
/// сети, а текст главы приложение загружает по номеру страницы.
///
/// Запуск: `dart run tool/fetch_zakon_bozhij_contents.dart`, затем
/// `dart format lib/features/daily_cards/domain/zakon_bozhij_contents.dart`.
Future<void> main() async {
  const target = 'lib/features/daily_cards/domain/zakon_bozhij_contents.dart';
  final response = await http
      .get(Uri.parse(_bookUrl))
      .timeout(const Duration(seconds: 30));
  if (response.statusCode != 200) {
    throw HttpException('оглавление: ответ ${response.statusCode}');
  }
  final parts = _partsOf(response.body);
  _validate(parts);

  final buffer = StringBuffer()
    ..writeln(
      '// Сгенерировано tool/fetch_zakon_bozhij_contents.dart, '
      'не править руками.',
    )
    ..writeln()
    ..writeln(
      '/// Части «Закона Божия» прот. Серафима Слободского по порядку книги.',
    )
    ..writeln('/// `page` — номер страницы главы на Азбуке: `$_bookUrl<page>`.')
    ..writeln('/// Сверено с Азбукой ${_today()}.')
    ..writeln(
      'const zakonBozhijParts = <({String title, '
      'List<({int page, String title})> chapters})>[',
    );
  for (final part in parts) {
    buffer
      ..writeln('  (')
      ..writeln('    title: ${_literal(part.title)},')
      ..writeln('    chapters: [');
    for (final chapter in part.chapters) {
      buffer.writeln(
        '      (page: ${chapter.page}, title: ${_literal(chapter.title)}),',
      );
    }
    buffer
      ..writeln('    ],')
      ..writeln('  ),');
  }
  buffer.writeln('];');
  File(target).writeAsStringSync(buffer.toString());
  for (final part in parts) {
    stdout.writeln('${part.title}: ${part.chapters.length} глав');
  }
  stdout.writeln('Записано в $target');
}

const _bookUrl = 'https://azbyka.ru/otechnik/Serafim_Slobodskoj/zakon-bozhij/';

typedef _Chapter = ({int page, String title});
typedef _Part = ({String title, List<_Chapter> chapters});

List<_Part> _partsOf(String body) {
  final doc = html_parser.parse(body);
  final parts = <_Part>[];
  // querySelectorAll отдаёт элементы в порядке документа, поэтому глава
  // попадает в последнюю встреченную перед ней часть. Предисловие стоит до
  // первой части и ссылается якорем (`#0_1`), а не страницей.
  for (final el in doc.querySelectorAll('p.h2, a[href]')) {
    if (el.localName == 'p') {
      final heading = _cleaned(el.text);
      final match = RegExp(r'^Часть \S+\.\s*(.+)$').firstMatch(heading);
      if (match != null) {
        parts.add((title: match.group(1)!, chapters: <_Chapter>[]));
      }
      continue;
    }
    final page = RegExp(
      r'^\./(\d+)$',
    ).firstMatch(el.attributes['href'] ?? '')?.group(1);
    if (page == null || parts.isEmpty) continue;
    final number = int.parse(page);
    final title = _cleaned(el.text);
    if (_skippedPages.containsKey(number)) {
      // Сдвиг нумерации выкинул бы из плана текстовую главу.
      if (_skippedPages[number] != title) {
        throw FormatException(
          'на странице $number не «${_skippedPages[number]}»',
        );
      }
      continue;
    }
    parts.last.chapters.add((page: number, title: _titleOf(title)));
  }
  return parts;
}

/// Страницы без текста для читалки: азбука картинками и ссылка на внешнюю
/// таблицу. Читалка плана показывает только текст, поэтому их нет в плане.
const _skippedPages = {
  43: 'Церковнославянские буквы',
  44: 'Сравнительная таблица чисел',
};

/// Заголовки разделов Азбука набирает прописными. В оглавлении приложения
/// они выглядели бы криком среди обычных глав, а общее правило регистра
/// потеряло бы заглавные в церковных словах, поэтому строчные заданы явно.
const _capsTitles = {
  'ВЕТХИЙ ЗАВЕТ': 'Ветхий Завет',
  'НОВЫЙ ЗАВЕТ. Рождество Пресвятой Девы Марии':
      'Новый Завет. Рождество Пресвятой Девы Марии',
  'КРАТКИЕ СВЕДЕНИЯ О ВСЕЛЕНСКИХ СОБОРАХ':
      'Краткие сведения о Вселенских Соборах',
  'СОВРЕМЕННЫЕ УЧЕНЫЕ И ВЕРА В БОГА': 'Современные ученые и вера в Бога',
  'БОЖЕСТВЕННАЯ ЛИТУРГИЯ': 'Божественная литургия',
  'КРАТКИЕ СВЕДЕНИЯ ОБ ОСОБЕННОСТЯХ БОГОСЛУЖЕНИЙ ГОДОВОГО КРУГА':
      'Краткие сведения об особенностях богослужений годового круга',
  'ПРАЗДНИК ПАСХИ – СВЕТЛОЕ ВОСКРЕСЕНИЕ ХРИСТОВО':
      'Праздник Пасхи – Светлое Воскресение Христово',
};

String _titleOf(String raw) {
  final title = _capsTitles[raw] ?? raw;
  // Новый заголовок прописными без правила лучше заметить при сборке.
  if (RegExp(r'[А-ЯЁ]{4,}').hasMatch(title)) {
    throw FormatException('заголовок прописными без правила: «$title»');
  }
  return title;
}

/// Планы держатся на номерах страниц: пропуск или повтор сдвинул бы главы.
void _validate(List<_Part> parts) {
  if (parts.length != 5) {
    throw FormatException('ожидали 5 частей, нашли ${parts.length}');
  }
  var expected = 1;
  for (final part in parts) {
    if (part.chapters.isEmpty) {
      throw FormatException('в части «${part.title}» нет глав');
    }
    for (final chapter in part.chapters) {
      while (_skippedPages.containsKey(expected)) {
        expected++;
      }
      if (chapter.page != expected) {
        throw FormatException(
          'после страницы ${expected - 1} идёт ${chapter.page}',
        );
      }
      if (chapter.title.isEmpty) {
        throw FormatException('у страницы ${chapter.page} нет названия');
      }
      expected++;
    }
  }
}

String _cleaned(String text) =>
    text.replaceAll(' ', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

String _literal(String text) =>
    "'${text.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$')}'";

String _today() {
  final now = DateTime.now();
  return '${now.day.toString().padLeft(2, '0')}.'
      '${now.month.toString().padLeft(2, '0')}.${now.year}';
}
