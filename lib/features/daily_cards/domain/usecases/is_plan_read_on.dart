import '../../../../core/format/date_key.dart';
import '../../../../core/result/result.dart';
import '../repositories/plan_read_day_repository.dart';

/// Дочитана ли в плане книги глава в календарный день [date]: по этому
/// горят галочки его плитки на главной.
class IsPlanReadOn {
  const IsPlanReadOn(this._days);

  final PlanReadDayRepository _days;

  Future<Result<bool>> call(String planId, DateTime date) async {
    switch (await _days.lastReadDay(planId)) {
      case Failure(failure: final failure):
        return Failure(failure);
      case Success(value: final day):
        return Success(day != null && dateKey(day) == dateKey(date));
    }
  }
}
