import 'package:html/dom.dart';

/// Толкование, привязанное к последнему стиху своего блока.
typedef AzbykaInterpretation = ({String text, String range});

/// Разбор святоотеческих толкований Азбуки: общий для чтения дня и Библии.
abstract final class AzbykaInterpretations {
  /// Страница толкования главы у первого из [interpreters], кто толкует
  /// книгу [book]. Порядок [interpreters] — приоритет.
  ///
  /// Раньше ссылку давала страница главы в azbyka.ru/biblia/, но этот
  /// раздел закрыт проверкой браузера. Страницы толкователей открыты,
  /// поэтому адреса собраны здесь (сверены с Азбукой 18.12.2026).
  static ({Uri uri, String author})? pageFor(
    String book,
    int chapter,
    List<Interpreter> interpreters,
  ) {
    for (final interpreter in interpreters) {
      final work = interpreter._works[book];
      if (work == null) continue;
      // Толкование одной страницей: адрес главы перенаправляет на неё же.
      final single = work.endsWith('/');
      return (
        uri: Uri.parse(
          'https://azbyka.ru/otechnik/${interpreter._slug}/'
          '${single ? work : '$work/$chapter'}',
        ),
        author: interpreter.author,
      );
    }
    return null;
  }

  /// Группирует `p.h5`/`p.txt` и привязывает комментарий к последнему стиху
  /// группы [chapter] книги [book]; [abbreviation] подписывает отрывок.
  ///
  /// `p.h5` без ссылки — подзаголовок следующего фрагмента того же стиха
  /// («раб», «Иисуса Христа»). Если стих разбит на фрагменты, каждый
  /// комментарий подписан своим фрагментом: без подписи было бы неясно,
  /// к каким словам он относится.
  static Map<int, AzbykaInterpretation> byVerse(
    Document doc, {
    required String book,
    required int chapter,
    required String abbreviation,
  }) {
    final result = <int, AzbykaInterpretation>{};
    var group = <int>[];
    var segments = <_Segment>[];
    var split = false;

    void flush() {
      final paragraphs = [
        for (final segment in segments)
          if (segment.paragraphs.isNotEmpty) ...[
            if (split && segment.fragment.isNotEmpty) '«${segment.fragment}»',
            ...segment.paragraphs,
          ],
      ];
      if (group.isNotEmpty && segments.any((s) => s.paragraphs.isNotEmpty)) {
        final range = group.length == 1
            ? '$abbreviation.$chapter:${group.first}'
            : '$abbreviation.$chapter:${group.first}–${group.last}';
        result[group.last] = (text: paragraphs.join('\n\n'), range: range);
      }
      group = [];
      segments = [];
      split = false;
    }

    for (final p in doc.querySelectorAll('p.h5, p.txt')) {
      if (p.classes.contains('txt')) {
        final text = _clean(p.text);
        if (group.isNotEmpty && text.isNotEmpty) {
          segments.last.paragraphs.add(text);
        }
        continue;
      }

      final ref = _verseRefOf(p);
      final fragment = _fragmentOf(p);
      if (ref == null) {
        // Подзаголовок до первого стиха — вступление к главе, не к стиху.
        if (group.isEmpty) continue;
        split = true;
        segments.add(_Segment(fragment));
        continue;
      }
      if (segments.any((s) => s.paragraphs.isNotEmpty)) flush();
      if (ref.book != book || ref.chapter != chapter) {
        // Блок на чужую главу: его комментарий не должен дописаться к
        // последнему стиху нашей.
        flush();
        continue;
      }
      group.add(ref.verse);
      // Подряд идущие стихи без комментария между ними — один фрагмент.
      if (segments.isNotEmpty && segments.last.paragraphs.isEmpty) {
        segments.last.fragment = '${segments.last.fragment} $fragment'.trim();
      } else {
        segments.add(_Segment(fragment));
      }
    }
    flush();

    return result;
  }

  static ({String book, int chapter, int verse})? _verseRefOf(
    Element paragraph,
  ) {
    for (final a in paragraph.querySelectorAll('a[href]')) {
      final m = RegExp(
        r'\?([A-Za-z0-9]+)\.(\d+):(\d+)',
      ).firstMatch(a.attributes['href']!);
      if (m == null) continue;
      return (
        book: m.group(1)!,
        chapter: int.parse(m.group(2)!),
        verse: int.parse(m.group(3)!),
      );
    }
    return null;
  }

  /// Слова стиха, к которым написан комментарий, без ссылки и хвостовой
  /// запятой: «Павел,» → «Павел».
  static String _fragmentOf(Element paragraph) {
    final quote = paragraph.querySelector('.quote');
    final raw = quote != null
        ? quote.text
        : paragraph.text.replaceFirst(RegExp(r'^\s*\S+\.\d+:\d+\.?'), '');
    return _clean(raw).replaceFirst(RegExp(r'[\s,;:–—-]+$'), '');
  }

  static String _clean(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

class _Segment {
  _Segment(this.fragment);

  String fragment;
  final paragraphs = <String>[];
}

/// Толкователи Азбуки с покниговыми адресами. Работа с `/` на конце
/// свёрстана одной страницей на всю книгу.
enum Interpreter {
  feofilakt('Feofilakt_Bolgarskij', 'Феофилакт Болгарский, блж.', {
    'Mt': 'tolkovanie-na-evangelie-ot-matfeja',
    'Mk': 'tolkovanie-na-evangelie-ot-marka',
    'Lk': 'tolkovanie-na-evangelie-ot-luki',
    'Jn': 'tolkovanie-na-evangelie-ot-ioanna',
    'Act': 'tolkovanie-na-dejanija-svjatykh-apostolov',
    'Jac': 'tolkovanie-na-pervoe-sobornoe-poslanie-apostola-iakova/',
    '1Pet': 'tolkovanie-na-pervoe-poslanie-apostola-petra',
    '2Pet': 'tolkovanie-na-vtoroe-poslanie-svjatogo-apostola-petra',
    '1Jn': 'tolkovanie-na-pervoe-poslanie-svjatogo-apostola-ioanna',
    '2Jn': 'tolkovanie-na-vtoroe-poslanie-svjatogo-apostola-ioanna/',
    '3Jn': 'tolkovanie-na-trete-poslanie-svjatogo-apostola-ioanna/',
    'Juda': 'tolkovanie-na-poslanie-svjatogo-apostola-iudy/',
    'Rom': 'tolkovanie-na-poslanie-k-rimljanam-svjatogo-apostola-pavla',
    '1Cor': 'tolkovanie-na-pervoe-poslanie-k-korinfjanam',
    '2Cor': 'tolkovanie-na-vtoroe-poslanie-k-korinfjanam',
    'Gal': 'tolkovanie-na-poslanie-k-galatam',
    'Eph': 'tolkovanie-na-poslanie-k-efesjanam',
    'Phil': 'tolkovanie-na-poslanie-k-filippijtsam',
    'Col': 'tolkovanie-na-poslanie-k-kolossjanam',
    '1Thes': 'tolkovanie-na-pervoe-poslanie-k-fessalonikijtsam',
    '2Thes': 'tolkovanie-na-vtoroe-poslanie-k-fessalonikijtsam',
    '1Tim': 'tolkovanie-na-pervoe-poslanie-k-timofeju',
    '2Tim': 'tolkovanie-na-vtoroe-poslanie-k-timofeju',
    'Tit': 'tolkovanie-na-poslanie-k-titu',
    'Phlm': 'tolkovanie-na-poslanie-sv-apostola-pavla-k-filimonu/',
    'Hebr': 'tolkovanie-na-poslanie-k-evrejam',
  }),
  lopuhin('Lopuhin', 'Толковая Библия А.П. Лопухина', {
    'Gen': 'tolkovaja_biblija_01',
    'Ex': 'tolkovaja_biblija_02',
    'Lev': 'tolkovaja_biblija_03',
    'Num': 'tolkovaja_biblija_04',
    'Deut': 'tolkovaja_biblija_05',
    'Nav': 'tolkovaja_biblija_06',
    'Judg': 'tolkovaja_biblija_07',
    'Rth': 'tolkovaja_biblija_08',
    '1Sam': 'tolkovaja_biblija_09',
    '2Sam': 'tolkovaja_biblija_10',
    '1King': 'tolkovaja_biblija_11',
    '2King': 'tolkovaja_biblija_12',
    '1Chron': 'tolkovaja_biblija_13',
    '2Chron': 'tolkovaja_biblija_14',
    'Ezr': 'tolkovaja_biblija_15',
    '2Ezr': 'tolkovanie-na-vtoruyu-knigu-ezdry',
    'Nehem': 'tolkovaja_biblija_16',
    'Tov': 'tolkovanie-na-knigu-tovita',
    'Judf': 'tolkovanie-na-knigu-iudifi',
    'Est': 'tolkovaja_biblija_20',
    '1Mac': 'tolkovanie-na-pervuyu-knigu-makkavejskuyu',
    '2Mac': 'tolkovanie-na-vtoruyu-knigu-makkavejskuyu',
    '3Mac': 'tolkovanie-na-tretyu-knigu-makkavejskuyu',
    'Job': 'tolkovaja_biblija_21',
    'Ps': 'tolkovaja_biblija_22',
    'Prov': 'tolkovaja_biblija_23',
    'Eccl': 'tolkovaja_biblija_24',
    'Song': 'tolkovaja_biblija_25',
    'Solom': 'tolkovanie-na-knigu-premudrosti-solomona',
    'Sir': 'tolkovanie-na-knigu-premudrosti-iisusa-syna-sirahova',
    'Is': 'tolkovaja_biblija_28',
    'Jer': 'tolkovaja_biblija_29',
    'Lam': 'tolkovaja_biblija_30',
    'pJer': 'tolkovanie-na-poslanie-ieremii/',
    'Bar': 'tolkovanie-na-knigu-proroka-varuha',
    'Ezek': 'tolkovaja_biblija_33',
    'Dan': 'tolkovaja_biblija_34',
    'Hos': 'tolkovaja_biblija_35',
    'Joel': 'tolkovaja_biblija_36',
    'Am': 'tolkovaja_biblija_37',
    'Avd': 'tolkovaja_biblija_38/',
    'Jona': 'tolkovaja_biblija_39',
    'Mic': 'tolkovaja_biblija_40',
    'Naum': 'tolkovaja_biblija_41',
    'Habak': 'tolkovaja_biblija_42',
    'Sofon': 'tolkovaja_biblija_43',
    'Hag': 'tolkovaja_biblija_44',
    'Zah': 'tolkovaja_biblija_45',
    'Mal': 'tolkovaja_biblija_46',
    '3Ezr': 'tolkovanie-na-tretyu-knigu-ezdry',
    'Mt': 'tolkovaja_biblija_51',
    'Mk': 'tolkovaja_biblija_52',
    'Lk': 'tolkovaja_biblija_53',
    'Jn': 'tolkovaja_biblija_54',
    'Act': 'tolkovaja_biblija_55',
    'Jac': 'tolkovaja_biblija_56',
    '1Pet': 'tolkovaja_biblija_57',
    '2Pet': 'tolkovaja_biblija_58',
    '1Jn': 'tolkovaja_biblija_59',
    '2Jn': 'tolkovaja_biblija_60/',
    '3Jn': 'tolkovaja_biblija_61/',
    'Juda': 'tolkovaja_biblija_62/',
    'Rom': 'tolkovaja_biblija_63',
    '1Cor': 'tolkovaja_biblija_64',
    '2Cor': 'tolkovaja_biblija_65',
    'Gal': 'tolkovaja_biblija_66',
    'Eph': 'tolkovaja_biblija_67',
    'Phil': 'tolkovaja_biblija_68',
    'Col': 'tolkovaja_biblija_69',
    '1Thes': 'tolkovaja_biblija_70',
    '2Thes': 'tolkovaja_biblija_71',
    '1Tim': 'tolkovaja_biblija_72',
    '2Tim': 'tolkovaja_biblija_73',
    'Tit': 'tolkovaja_biblija_74',
    'Phlm': 'tolkovaja_biblija_75/',
    'Hebr': 'tolkovaja_biblija_76',
    'Apok': 'tolkovaja_biblija_77',
  });

  const Interpreter(this._slug, this.author, this._works);

  final String _slug;

  /// Подпись толкования в интерфейсе.
  final String author;

  final Map<String, String> _works;
}
