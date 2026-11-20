import '../../../../core/result/result.dart';
import '../entities/day_card.dart';
import '../repositories/course_progress_repository.dart';

/// Карточка текущей темы плана чтения: место, где юзер остановился, а если
/// тему дочитали — следующая непрочитанная. Откуда берётся текст темы,
/// решает конкретный план в [forTopic].
abstract class GetPlanTopic {
  const GetPlanTopic(this._progress, {required this.topicCount});

  final CourseProgressRepository _progress;
  final int topicCount;

  Future<Result<DayCard>> call({bool forceRefresh = false}) async {
    switch (await currentTopicNumber()) {
      case Failure(failure: final failure):
        return Failure(failure);
      case Success(value: final topic):
        return forTopic(topic, forceRefresh: forceRefresh);
    }
  }

  /// Номер текущей темы без загрузки её текста: плитке плана на главной
  /// хватает номера и названия из оглавления.
  Future<Result<int>> currentTopicNumber() async {
    final topicResult = await _progress.currentTopic();
    switch (topicResult) {
      case Failure(failure: final f):
        return Failure(f);
      case Success(value: final topic):
        final pageResult = await _progress.currentPage(topic);
        switch (pageResult) {
          case Failure(failure: final failure):
            return Failure(failure);
          case Success(value: final page):
            // Точная сохранённая страница важнее выбора следующей темы,
            // включая карточку завершения уже прочитанной темы.
            if (page != null) return Success(topic);
        }
        final completedResult = await _progress.completedTopics();
        switch (completedResult) {
          case Failure(failure: final failure):
            return Failure(failure);
          case Success(value: final completed):
            // Сохраняем непрочитанную позицию, в том числе из старой схемы.
            // После прочитанной темы продолжаем вперёд, затем закрываем пробелы.
            for (var next = topic; next <= topicCount; next++) {
              if (!completed.contains(next)) return Success(next);
            }
            for (var next = 1; next < topic; next++) {
              if (!completed.contains(next)) return Success(next);
            }
            // Завершённый план остаётся доступным для повторного чтения.
            return Success(topic);
        }
    }
  }

  /// Карточка явно запрошенной темы плана.
  Future<Result<DayCard>> forTopic(int topic, {bool forceRefresh = false});
}
