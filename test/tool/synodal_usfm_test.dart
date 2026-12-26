import 'package:flutter_test/flutter_test.dart';

import '../../tool/src/synodal_usfm.dart';

void main() {
  test('глава разбивается на стихи без разметки и сносок', () {
    final chapters = parseSynodalUsfm(r'''
\id MAT, only.bible
\mt От Матфея
\c 1
\p \v 1 \f + \fr 1.1 \ft * Сноска. \f* Родословие Иисуса Христа,
\v 2 Авраам родил \add Исаака\add*; \wj Слово\wj*
продолжение строки.
\c 2
\m \v 1 Когда же Иисус родился,
''');

    expect(chapters, hasLength(2));
    expect(chapters[0], [
      (number: 1, text: 'Родословие Иисуса Христа,'),
      (number: 2, text: 'Авраам родил Исаака; Слово продолжение строки.'),
    ]);
    expect(chapters[1], [(number: 1, text: 'Когда же Иисус родился,')]);
  });

  test('вложенные метки и пробел от сноски не попадают в стих', () {
    // Внутри слов Христа (`\wj`) USFM пишет вложенные метки с плюсом.
    final chapters = parseSynodalUsfm(r'''
\c 15
\p \v 12 \wj дай мне следующую \+add мне\+add* часть\wj* \f + \ft Сноска.\f*; и разделил.
''');

    expect(chapters.single, [
      (number: 12, text: 'дай мне следующую мне часть; и разделил.'),
    ]);
  });

  test('короткий заголовок псалма до первого стиха не входит в стих', () {
    final chapters = parseSynodalUsfm(r'''
\c 1
\m Псалом Давида.
\p \v 1 Господь — Пастырь мой;
''');

    expect(chapters.single, [(number: 1, text: 'Господь — Пастырь мой;')]);
  });

  test('печатный номер \\va заменяет номер \\v', () {
    // Дан. 3: песнь трёх отроков вставлена между еврейскими стихами 23 и 24,
    // в Синодальном переводе нумерация сквозная.
    final chapters = parseSynodalUsfm(r'''
\c 3
\p \v 23 А сии три мужа упали.
\va 24\va* [И ходили посреди пламени.]
\p \v 24 \va 91\va* Навуходоносор царь изумился.
''');

    expect(chapters.single, [
      (number: 23, text: 'А сии три мужа упали.'),
      (number: 24, text: '[И ходили посреди пламени.]'),
      (number: 91, text: 'Навуходоносор царь изумился.'),
    ]);
  });
}
