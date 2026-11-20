import '../../../../core/result/result.dart';
import '../course_calendar.dart';
import '../entities/day_card.dart';
import '../entities/today_cards.dart';
import '../repositories/day_cards_repository.dart';
import 'get_plan_topic.dart';

/// Карточка «Основы» для текущей темы курса, а не для сегодняшней даты.
///
/// Юзер, поставивший приложение в июле, раньше встречал «Тему 209» — курс
/// начинался с середины и читался как случайный факт. Теперь он начинает
/// с первой темы и идёт по одной, в своём темпе — сколько за раз читать,
/// решает сам.
class GetCourseTopic extends GetPlanTopic {
  const GetCourseTopic(super.progress, this._cards)
    : super(topicCount: courseTopicCount);

  final DayCardsRepository _cards;

  /// Карточка «Основы» для явно запрошенной темы курса.
  @override
  Future<Result<DayCard>> forTopic(int topic, {bool forceRefresh = false}) =>
      _topicCard(topic, forceRefresh: forceRefresh);

  Future<Result<DayCard>> _topicCard(
    int topic, {
    bool forceRefresh = false,
  }) async {
    // Тема живёт на странице дня, у которого день года равен её номеру —
    // отдельного эндпоинта по номеру у Азбуки нет. Идём через тот же
    // репозиторий дня: кэш, ретраи и бюджет уже там.
    final dayResult = await _cards.getCardsFor(
      dateForCourseTopic(topic),
      forceRefresh: forceRefresh,
    );

    // Типизированный switch, а не `as Success`: сырой каст без параметра типа
    // делает `.value` динамическим, и дальше extension-методы (`firstOrNull`)
    // перестают резолвиться — анализатор при этом молчит, а падает уже
    // в рантайме.
    switch (dayResult) {
      case Failure(failure: final f):
        return Failure(f);
      case Success(value: final TodayCards day):
        final basics = day.cards
            .where((c) => c.type == CardType.basics)
            .firstOrNull;
        if (basics == null) {
          return Failure(
            AppFailure(
              'У темы $topic нет раздела «Основы»',
              kind: FailureKind.unknown,
            ),
          );
        }
        // id завязываем на номер темы, а не на дату: иначе закладка на тему
        // выглядела бы закладкой на чужой день.
        return Success(basics.copyWith(id: 'basics-topic-$topic'));
    }
  }
}
