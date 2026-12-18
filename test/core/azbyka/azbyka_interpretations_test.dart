import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:lampada/core/azbyka/azbyka_interpretations.dart';
import 'package:lampada/features/bible/domain/entities/bible_book.dart';

/// Заголовок блока со ссылкой на стих — так его верстает Азбука.
String _h5(String book, int chapter, int verse, String abbr, String text) =>
    '<p class="h5"><span class="bibText1">'
    '<a href="https://azbyka.ru/biblia/?$book.$chapter:$verse">'
    '$abbr.$chapter:$verse</a>.</span> '
    '<span class="quote synodal">$text</span></p>';

/// Подзаголовок: следующий фрагмент того же стиха, без ссылки.
String _sub(String text) =>
    '<p class="h5"> <span class="quote synodal">$text</span></p>';

String _txt(String text) => '<p class="txt">$text</p>';

Map<int, AzbykaInterpretation> _parse(
  List<String> body, {
  String book = 'Rom',
  int chapter = 1,
  String abbreviation = 'Рим',
}) => AzbykaInterpretations.byVerse(
  html_parser.parse('<html><body>${body.join()}</body></html>'),
  book: book,
  chapter: chapter,
  abbreviation: abbreviation,
);

void main() {
  group('толкование по стихам', () {
    test('подпись отрывка строится по переданному сокращению книги', () {
      final result = _parse(
        [
          _h5('Gen', 1, 1, 'Быт', 'В начале'),
          _h5('Gen', 1, 2, 'Быт', 'Земля же была'),
          _txt('ОБЩИЙ КОММЕНТАРИЙ'),
        ],
        book: 'Gen',
        abbreviation: 'Быт',
      );

      expect(result.keys, [2]);
      expect(result[2]!.range, 'Быт.1:1–2');
      expect(result[2]!.text, 'ОБЩИЙ КОММЕНТАРИЙ');
    });

    test('комментарий после подзаголовка остаётся у того же стиха', () {
      // Феофилакт на Послания и Лопухин делят стих на фрагменты: «Павел,»,
      // «раб», «Иисуса Христа». Без подзаголовков терялось всё, кроме
      // комментария к первому фрагменту.
      final result = _parse([
        _h5('Rom', 1, 1, 'Рим', 'Павел,'),
        _txt('О ПАВЛЕ'),
        _sub('раб'),
        _txt('О РАБСТВЕ'),
        _h5('Rom', 1, 2, 'Рим', 'которое Бог прежде обещал'),
        _txt('О ВТОРОМ СТИХЕ'),
      ]);

      expect(result[1]!.text, '«Павел»\n\nО ПАВЛЕ\n\n«раб»\n\nО РАБСТВЕ');
      expect(result[1]!.range, 'Рим.1:1');
      // Целый стих без фрагментов подписывать нечем и незачем.
      expect(result[2]!.text, 'О ВТОРОМ СТИХЕ');
    });

    test('вступление до первого стиха ни к чему не привязывается', () {
      final result = _parse([
        _sub('Глава 1. Надписание послания'),
        _txt('ВСТУПЛЕНИЕ'),
        _h5('Rom', 1, 1, 'Рим', 'Павел,'),
        _txt('О ПАВЛЕ'),
      ]);

      expect(result.keys, [1]);
      expect(result[1]!.text, 'О ПАВЛЕ');
    });

    test('блок на стих другой главы не дописывается к предыдущему', () {
      final result = _parse([
        _h5('Rom', 1, 32, 'Рим', 'Они знают праведный суд'),
        _txt('О 32 СТИХЕ'),
        _h5('Rom', 2, 1, 'Рим', 'Итак, неизвинителен'),
        _txt('УЖЕ ВТОРАЯ ГЛАВА'),
      ]);

      expect(result.keys, [32]);
      expect(result[32]!.text, 'О 32 СТИХЕ');
    });
  });

  group('страница толкования', () {
    const both = [Interpreter.feofilakt, Interpreter.lopuhin];

    test('Феофилакт на главу Евангелия', () {
      final page = AzbykaInterpretations.pageFor('Mt', 5, both);

      expect(
        page?.uri.toString(),
        'https://azbyka.ru/otechnik/Feofilakt_Bolgarskij/'
        'tolkovanie-na-evangelie-ot-matfeja/5',
      );
      expect(page?.author, 'Феофилакт Болгарский, блж.');
    });

    test('без Феофилакта на книгу берётся Лопухин', () {
      final page = AzbykaInterpretations.pageFor('Ps', 22, both);

      expect(
        page?.uri.toString(),
        'https://azbyka.ru/otechnik/Lopuhin/tolkovaja_biblija_22/22',
      );
      expect(page?.author, 'Толковая Библия А.П. Лопухина');
    });

    test('неканоническая книга — свой адрес у Лопухина', () {
      expect(
        AzbykaInterpretations.pageFor('Sir', 7, both)?.uri.toString(),
        'https://azbyka.ru/otechnik/Lopuhin/'
        'tolkovanie-na-knigu-premudrosti-iisusa-syna-sirahova/7',
      );
    });

    test('толкование одной страницей — адрес без номера главы', () {
      // Одноглавые книги и Феофилакт на Иакова вёрстаны одной страницей,
      // адрес с номером главы перенаправляет на неё же.
      expect(
        AzbykaInterpretations.pageFor('Juda', 1, both)?.uri.toString(),
        'https://azbyka.ru/otechnik/Feofilakt_Bolgarskij/'
        'tolkovanie-na-poslanie-svjatogo-apostola-iudy/',
      );
      expect(
        AzbykaInterpretations.pageFor('Jac', 3, both)?.uri.toString(),
        'https://azbyka.ru/otechnik/Feofilakt_Bolgarskij/'
        'tolkovanie-na-pervoe-sobornoe-poslanie-apostola-iakova/',
      );
      expect(
        AzbykaInterpretations.pageFor('Avd', 1, both)?.uri.toString(),
        'https://azbyka.ru/otechnik/Lopuhin/tolkovaja_biblija_38/',
      );
    });

    test('у каждой книги каталога есть толкование', () {
      for (final book in bibleBooks) {
        expect(
          AzbykaInterpretations.pageFor(book.code, 1, both),
          isNotNull,
          reason: book.code,
        );
      }
    });

    test('нет толкования у выбранных толкователей — null', () {
      expect(
        AzbykaInterpretations.pageFor('Gen', 1, const [Interpreter.feofilakt]),
        isNull,
      );
    });
  });
}
