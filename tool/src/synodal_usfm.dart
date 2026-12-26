/// Разбор USFM Синодального перевода в главы и стихи для ассетов Библии.
///
/// Номер стиха — печатный: `\va N\va*` важнее `\v`. В Дан. 3 и Притч.
/// источник хранит еврейскую нумерацию в `\v`, а Синодальное издание и
/// Азбука нумеруют сквозь вставки (Дан. 3:24–90).
///
/// Текст до первого стиха главы — короткий заголовок псалма («Псалом
/// Давида.»), в Синодальной нумерации он не входит ни в один стих.
///
/// Плюс в метке (`\+add`) — вложенность: так источник размечает вставки
/// внутри слов Христа (`\wj`).
List<List<({int number, String text})>> parseSynodalUsfm(String usfm) {
  final chapters = <List<({int number, String text})>>[];
  final bodies = usfm.split(RegExp(r'^\\c \d+\s*$', multiLine: true));
  for (final body in bodies.skip(1)) {
    final clean = body
        .replaceAll(RegExp(r'\\f .*?\\f\*', dotAll: true), '')
        .replaceAll(RegExp(r'\\\+?(add|wj|em)\*?'), '');
    final marker = RegExp(
      r'\\v (\d+)\s*(?:\\va (\d+)\\va\*)?|\\va (\d+)\\va\*',
    );
    final verses = <({int number, String text})>[];
    final matches = marker.allMatches(clean).toList();
    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      final end = i + 1 < matches.length ? matches[i + 1].start : clean.length;
      final number = int.parse(
        match.group(2) ?? match.group(1) ?? match.group(3)!,
      );
      final text = clean
          .substring(match.end, end)
          .replaceAll(RegExp(r'\\\+?[a-z0-9]+\*?'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          // Пробел остаётся от вырезанной перед знаком сноски.
          .replaceAllMapped(RegExp(r' ([,.;:!?])'), (m) => m[1]!)
          .trim();
      if (text.isNotEmpty) verses.add((number: number, text: text));
    }
    chapters.add(verses);
  }
  return chapters;
}
