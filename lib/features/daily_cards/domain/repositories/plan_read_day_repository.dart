import '../../../../core/result/result.dart';

/// Последний день, когда в плане книги дочитали главу. По нему горят
/// галочки плитки плана. У «Основ веры» эту роль играет прогресс дня.
abstract interface class PlanReadDayRepository {
  /// Дата без времени или null, если в плане ещё ничего не дочитали.
  Future<Result<DateTime?>> lastReadDay(String planId);

  Future<Result<void>> markRead(String planId, DateTime date);
}
