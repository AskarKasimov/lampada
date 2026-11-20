import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/result/result.dart';
import 'package:lampada/features/daily_cards/data/repositories/prefs_plan_read_day_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../support/shared_preferences_stores.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<PrefsPlanReadDayRepository> repo() async {
    SharedPreferences.setMockInitialValues({});
    return PrefsPlanReadDayRepository(await SharedPreferences.getInstance());
  }

  DateTime? valueOf(Result<DateTime?> result) =>
      (result as Success<DateTime?>).value;

  test('у непрочитанного плана дня чтения нет', () async {
    expect(valueOf(await (await repo()).lastReadDay('zakon-bozhij-1')), isNull);
  });

  test('день чтения хранится отдельно для каждого плана', () async {
    final days = await repo();

    await days.markRead('zakon-bozhij-1', DateTime(2026, 11, 19, 23, 59));
    await days.markRead('zakon-bozhij-2', DateTime(2026, 11, 20, 8));

    expect(
      valueOf(await days.lastReadDay('zakon-bozhij-1')),
      DateTime(2026, 11, 19),
    );
    expect(
      valueOf(await days.lastReadDay('zakon-bozhij-2')),
      DateTime(2026, 11, 20),
    );
  });

  test('отклонённая запись возвращает ошибку', () async {
    SharedPreferences.resetStatic();
    installSharedPreferencesStore(RejectingWriteStore());
    addTearDown(() => SharedPreferences.setMockInitialValues({}));
    final days = PrefsPlanReadDayRepository(
      await SharedPreferences.getInstance(),
    );

    expect(
      await days.markRead('zakon-bozhij-1', DateTime(2026, 11, 20)),
      isA<Failure<void>>(),
    );
  });
}
