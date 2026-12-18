import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/result/result.dart';
import '../../../../core/storage/preference_write.dart';
import '../../domain/course_calendar.dart';
import '../../domain/repositories/course_progress_repository.dart';

/// Место чтения и отметки завершения хранятся отдельно в одной записи.
/// Один класс ведёт и курс «Основы веры», и планы по книге: у каждого
/// плана своя запись [key] и своё число тем [topicCount].
class PrefsCourseProgressRepository implements CourseProgressRepository {
  PrefsCourseProgressRepository(
    this._prefs, {
    String key = courseKey,
    int topicCount = courseTopicCount,
  }) : _key = key,
       _topicCount = topicCount;

  final SharedPreferences _prefs;
  final String _key;
  final int _topicCount;

  // Старый номер — только место чтения. Отсутствие completedTopics не даёт
  // оснований засчитывать все предыдущие темы: они могли быть пролистаны.
  static const courseKey = 'course_progress_v4';

  /// Запись прогресса плана по книге.
  static String planKey(String planId) => 'reading_plan_progress_v1:$planId';

  bool _cacheNeedsReload = false;

  Future<Map<String, dynamic>> _read() async {
    if (_cacheNeedsReload) {
      await _prefs.reload();
      _cacheNeedsReload = false;
    }
    final raw = _prefs.getString(_key);
    return raw == null ? {} : jsonDecode(raw) as Map<String, dynamic>;
  }

  Set<int> _completedFrom(Map<String, dynamic> json) {
    final topics = (json['completedTopics'] as List<dynamic>? ?? [])
        .cast<int>()
        .toSet();
    if (topics.any((topic) => topic < 1 || topic > _topicCount)) {
      throw const FormatException('Некорректный номер завершённой темы');
    }
    return Set.unmodifiable(topics);
  }

  Future<void> _write(Map<String, dynamic> json) async {
    // SharedPreferences меняет кэш до ответа платформы. После ошибки читаем
    // подтверждённое состояние; сбой reload оставляет повторную попытку.
    _cacheNeedsReload = true;
    await requirePreferenceWrite(_prefs.setString(_key, jsonEncode(json)));
    _cacheNeedsReload = false;
  }

  @override
  Future<Result<bool>> hasStarted() async {
    await _writing;
    // Старое сохранённое место — уже начатый курс. Новый курс не создаёт
    // запись, пока пользователь сам не нажмёт «Начать».
    return _guard(() async {
      final json = await _read();
      return json.containsKey('topic') || _completedFrom(json).isNotEmpty;
    });
  }

  @override
  Future<Result<int>> currentTopic() async {
    await _writing;
    return _guard(
      () async => _normalize((await _read())['topic'] as int? ?? 1),
    );
  }

  @override
  Future<Result<int?>> currentPage(int topic) async {
    await _writing;
    return _guard(() async {
      final json = await _read();
      if (_normalize(json['topic'] as int? ?? 1) != topic) {
        return null;
      }
      final page = json['page'] as int?;
      if (page != null && page < 0) {
        throw const FormatException('Некорректная страница курса');
      }
      return page;
    });
  }

  @override
  Future<Result<Set<int>>> completedTopics() async {
    await _writing;
    return _guard(() async => _completedFrom(await _read()));
  }

  /// Записи выстраиваются в очередь, поэтому быстрые свайпы сохраняют тему
  /// в том же порядке, в котором юзер их видел.
  Future<Result<void>> _writing = Future.value(const Success(null));

  @override
  Future<Result<void>> saveCurrentTopic(int topic, {int page = 0}) =>
      _writing = _writing.then(
        (_) => _guard(
          () async => _write({
            ...await _read(),
            'topic': _normalize(topic),
            'page': page,
          }),
        ),
      );

  @override
  Future<Result<void>> completeTopic(int topic) => _writing = _writing.then(
    (_) => _guard(() async {
      final json = await _read();
      final completed = {..._completedFrom(json), topic}.toList()..sort();
      return _write({...json, 'completedTopics': completed});
    }),
  );

  int _normalize(int topic) => topic.clamp(1, _topicCount);

  Future<Result<T>> _guard<T>(Future<T> Function() op) async {
    try {
      return Success(await op());
    } on Object catch (e) {
      return Failure(
        AppFailure(
          'Не удалось загрузить или сохранить прогресс курса',
          kind: FailureKind.unknown,
          cause: e,
        ),
      );
    }
  }
}
