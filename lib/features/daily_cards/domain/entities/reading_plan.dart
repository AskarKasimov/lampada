import 'package:freezed_annotation/freezed_annotation.dart';

part 'reading_plan.freezed.dart';

/// План чтения из раздела «Планы» на главной: курс «Основы веры» или часть
/// книги. Темы плана читаются по порядку в своём темпе, без привязки к дню.
@freezed
abstract class ReadingPlan with _$ReadingPlan {
  const ReadingPlan._();

  const factory ReadingPlan({
    /// Ключ прогресса плана в хранилище: менять нельзя, иначе юзер потеряет
    /// место чтения.
    required String id,

    /// Название в оглавлении и для скринридера: «Закон Божий. Молитвы».
    required String title,

    /// Короткое название в плашке читалки: «Закон Божий · Глава №3».
    required String shortTitle,

    /// Как называется единица плана: «Тема» у курса, «Глава» у книги.
    required String unit,

    /// Названия тем по порядку: индекс 0 — тема 1.
    required List<String> topicTitles,

    /// Название на плитке главной, если оно короче [title]: у части книги
    /// только название части, а «Закон Божий» стоит подписью над ним.
    String? tileTitle,

    /// Номера страниц глав книги на Азбуке, по одному на тему. Пусто у курса:
    /// его темы лежат на страницах дня.
    @Default(<int>[]) List<int> bookPages,
  }) = _ReadingPlan;

  int get topicCount => topicTitles.length;

  /// Текст тем берётся из книги по страницам, а не со страниц дня.
  bool get isBook => bookPages.isNotEmpty;

  /// План конечный: некорректный номер не должен начинать его заново.
  int normalizeTopic(int topic) => topic.clamp(1, topicCount);

  /// id карточки темы. У курса это прежний `basics-topic-N`: на него
  /// завязаны закладки.
  String topicCardId(int topic) => '$id-topic-$topic';
}

/// Номер темы из id карточки, собранного [ReadingPlan.topicCardId].
int planTopicNumberOf(String cardId) {
  final match = RegExp(r'-topic-(\d+)$').firstMatch(cardId);
  return int.tryParse(match?.group(1) ?? '') ?? 1;
}
