import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/result/result.dart';
import 'package:lampada/features/daily_cards/data/repositories/prefs_plan_read_day_repository.dart';
import 'package:lampada/features/daily_cards/domain/usecases/is_plan_read_on.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'план прочитан только в тот календарный день, когда дочитали главу',
    () async {
      SharedPreferences.setMockInitialValues({});
      final days = PrefsPlanReadDayRepository(
        await SharedPreferences.getInstance(),
      );
      final isReadOn = IsPlanReadOn(days);
      await days.markRead('zakon-bozhij-1', DateTime(2026, 11, 20, 7));

      bool valueOf(Result<bool> result) => (result as Success<bool>).value;
      expect(
        valueOf(await isReadOn('zakon-bozhij-1', DateTime(2026, 11, 20, 23))),
        isTrue,
      );
      expect(
        valueOf(await isReadOn('zakon-bozhij-1', DateTime(2026, 11, 21, 0, 5))),
        isFalse,
      );
      expect(
        valueOf(await isReadOn('zakon-bozhij-2', DateTime(2026, 11, 20, 23))),
        isFalse,
      );
    },
  );
}
