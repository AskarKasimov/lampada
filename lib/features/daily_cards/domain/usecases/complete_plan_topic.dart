import '../../../../core/result/result.dart';
import '../entities/day_progress.dart';

/// Явное завершение темы плана чтения: засчитывает её в прогресс плана и
/// активность дня. Возвращает прогресс дня после записи.
abstract interface class CompletePlanTopic {
  Future<Result<DayProgress>> call(int topic);
}
