import '../../../../core/result/result.dart';
import '../entities/day_card.dart';
import '../entities/reading_plan.dart';
import '../repositories/book_chapter_repository.dart';
import 'get_plan_topic.dart';

/// Карточка главы для плана по книге: тема N плана — глава со страницы
/// `plan.bookPages[N - 1]`. Читалка курса показывает её так же, как тему
/// «Основ веры», поэтому тип карточки тот же.
class GetBookChapter extends GetPlanTopic {
  GetBookChapter(super.progress, this._plan, this._chapters)
    : super(topicCount: _plan.topicCount);

  final ReadingPlan _plan;
  final BookChapterRepository _chapters;

  static const source = 'Протоиерей Серафим Слободской. Закон Божий';

  @override
  Future<Result<DayCard>> forTopic(
    int topic, {
    bool forceRefresh = false,
  }) async {
    if (topic < 1 || topic > _plan.topicCount) {
      return Failure(
        AppFailure(
          'В плане «${_plan.title}» нет главы $topic',
          kind: FailureKind.unknown,
        ),
      );
    }
    final text = await _chapters.chapterText(
      _plan.bookPages[topic - 1],
      forceRefresh: forceRefresh,
    );
    switch (text) {
      case Failure(failure: final failure):
        return Failure(failure);
      case Success(value: final body):
        return Success(
          DayCard(
            id: _plan.topicCardId(topic),
            type: CardType.basics,
            body: body,
            source: source,
            title: _plan.topicTitles[topic - 1],
          ),
        );
    }
  }
}
