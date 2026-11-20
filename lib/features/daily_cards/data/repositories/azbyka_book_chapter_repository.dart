import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/log/net_log.dart';
import '../../../../core/network/remote_fetch_exception.dart';
import '../../../../core/result/result.dart';
import '../../../../core/storage/preference_write.dart';
import '../../domain/repositories/book_chapter_repository.dart';
import '../datasources/book_chapter_remote_datasource.dart';

/// Главы книги с Азбуки с кэшем в `SharedPreferences`. Текст книги не
/// меняется, поэтому кэш не устаревает и сеть нужна только первому
/// открытию главы.
class AzbykaBookChapterRepository implements BookChapterRepository {
  AzbykaBookChapterRepository(
    this._remote,
    this._prefs, {
    Duration budget = const Duration(seconds: 10),
    Duration attemptTimeout = const Duration(seconds: 5),
    List<Duration> retryDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 1),
    ],
    int maxCached = 40,
  }) : _budget = budget,
       _attemptTimeout = attemptTimeout,
       _retryDelays = retryDelays,
       _maxCached = maxCached;

  final BookChapterRemoteDatasource _remote;
  final SharedPreferences _prefs;
  final Duration _budget;
  final Duration _attemptTimeout;
  final List<Duration> _retryDelays;

  // Глава — несколько килобайт. Все главы книги раздули бы prefs, которые
  // читаются целиком при запуске, а перечитывают обычно соседние главы.
  final int _maxCached;

  static const _cachePrefix = 'book_chapter_cache_v1:';

  // Порядок — от давно открытой главы к недавней. SharedPreferences не
  // умеет перечислять ключи по префиксу.
  static const _cacheIndexKey = 'book_chapter_cached_pages_v1';

  /// Меньше этого остатка попытку не начинаем — она гарантированно не успеет.
  static const _minAttempt = Duration(milliseconds: 500);

  @override
  Future<Result<String>> chapterText(
    int page, {
    bool forceRefresh = false,
  }) async {
    final cached = _prefs.getString('$_cachePrefix$page');
    if (cached != null && !forceRefresh) return Success(cached);

    final elapsed = Stopwatch()..start();
    FailureKind lastKind = FailureKind.unknown;
    Object? lastCause;
    for (var attempt = 0; attempt <= _retryDelays.length; attempt++) {
      final left = _budget - elapsed.elapsed;
      if (left < _minAttempt) break;
      try {
        final text = await _remote.fetch(
          page,
          timeout: left < _attemptTimeout ? left : _attemptTimeout,
        );
        try {
          await _writeCache(page, text);
        } on Exception catch (e) {
          netLog('не удалось записать кэш главы $page: $e');
        }
        return Success(text);
      } on RemoteFetchException catch (e) {
        lastKind = e.kind;
        lastCause = e.cause;
        // Вёрстка поменялась — повтор даст ту же ошибку, только сожжёт бюджет.
        if (e.kind == FailureKind.unknown) break;
      } on Exception catch (e) {
        lastKind = FailureKind.unknown;
        lastCause = e;
        break;
      }
      if (attempt < _retryDelays.length) {
        await Future<void>.delayed(_retryDelays[attempt]);
      }
    }

    if (cached != null) return Success(cached);
    netLog('глава $page не загрузилась: ${lastKind.name}, $lastCause');
    return Failure(
      AppFailure(
        'Не удалось загрузить главу',
        kind: lastKind,
        cause: lastCause,
      ),
    );
  }

  Future<void> _writeCache(int page, String text) async {
    await requirePreferenceWrite(_prefs.setString('$_cachePrefix$page', text));
    final pages = <String>[
      for (final cached
          in _prefs.getStringList(_cacheIndexKey) ?? const <String>[])
        if (cached != '$page') cached,
      '$page',
    ];
    final stale = pages.length - _maxCached;
    for (final old in pages.take(stale > 0 ? stale : 0)) {
      await requirePreferenceWrite(_prefs.remove('$_cachePrefix$old'));
    }
    await requirePreferenceWrite(
      _prefs.setStringList(
        _cacheIndexKey,
        stale > 0 ? pages.sublist(stale) : pages,
      ),
    );
  }
}
