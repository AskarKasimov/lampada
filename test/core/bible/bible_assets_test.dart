import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('в текстах Библии нет разметки USFM и пробелов перед знаками', () {
    // JSON пишет `\` как `\\`; других обратных косых в тексте быть не должно.
    final dirty = RegExp(r'\\| [,.;:!?]');
    final files = Directory(
      'assets/bible',
    ).listSync().whereType<File>().where((f) => f.path.endsWith('.json'));

    expect(files, isNotEmpty);
    expect([
      for (final file in files)
        if (dirty.hasMatch(file.readAsStringSync())) file.path,
    ], isEmpty);
  });
}
