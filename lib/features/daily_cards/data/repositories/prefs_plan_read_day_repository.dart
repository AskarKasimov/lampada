import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/format/date_key.dart';
import '../../../../core/result/result.dart';
import '../../../../core/storage/preference_write.dart';
import '../../domain/repositories/plan_read_day_repository.dart';

/// День хранится ключом даты (`2026-11-20`), отдельной записью на план.
class PrefsPlanReadDayRepository implements PlanReadDayRepository {
  PrefsPlanReadDayRepository(this._prefs);

  final SharedPreferences _prefs;

  static String _key(String planId) => 'reading_plan_read_day_v1:$planId';

  @override
  Future<Result<DateTime?>> lastReadDay(String planId) async {
    try {
      final raw = _prefs.getString(_key(planId));
      return Success(raw == null ? null : DateTime.parse(raw));
    } on Object catch (e) {
      return Failure(
        AppFailure(
          'Не удалось прочитать день чтения плана',
          kind: FailureKind.unknown,
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> markRead(String planId, DateTime date) async {
    try {
      await requirePreferenceWrite(
        _prefs.setString(_key(planId), dateKey(date)),
      );
      return const Success(null);
    } on Object catch (e) {
      return Failure(
        AppFailure(
          'Не удалось сохранить день чтения плана',
          kind: FailureKind.unknown,
          cause: e,
        ),
      );
    }
  }
}
