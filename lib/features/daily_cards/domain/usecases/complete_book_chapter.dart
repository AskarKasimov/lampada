import '../../../../core/result/result.dart';
import '../entities/day_progress.dart';
import '../entities/reading_plan.dart';
import '../repositories/course_progress_repository.dart';
import '../repositories/day_progress_repository.dart';
import '../repositories/plan_read_day_repository.dart';
import 'complete_plan_topic.dart';

/// Дочитанная глава плана по книге зажигает лампаду дня, как тема курса, но
/// не отмечает прочитанными «Основы»: у каждого плана на главной свои
/// галочки, и они ведутся по [PlanReadDayRepository].
class CompleteBookChapter implements CompletePlanTopic {
  CompleteBookChapter(
    this._progress,
    this._readDays,
    this._days,
    this._plan, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final CourseProgressRepository _progress;
  final PlanReadDayRepository _readDays;
  final DayProgressRepository _days;
  final ReadingPlan _plan;
  final DateTime Function() _clock;

  @override
  Future<Result<DayProgress>> call(int topic) async {
    if (topic < 1 || topic > _plan.topicCount) {
      return const Failure(
        AppFailure('Некорректный номер главы', kind: FailureKind.unknown),
      );
    }
    final readOn = _clock();
    final saved = await _progress.completeTopic(topic);
    if (saved case Failure(failure: final failure)) return Failure(failure);

    // Записи не атомарны, как и у курса: повтор завершения безопасен и
    // восстанавливает отметки дня, если они не сохранились.
    final marked = await _readDays.markRead(_plan.id, readOn);
    if (marked case Failure(failure: final failure)) return Failure(failure);
    return _days.markVisited(date: readOn);
  }
}
