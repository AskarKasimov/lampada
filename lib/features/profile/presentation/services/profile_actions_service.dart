import 'dart:io';

import 'package:flutter_rustore_review/flutter_rustore_review.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/format/app_download_links.dart';
import '../../../../core/log/net_log.dart';
import '../../../../core/widgets/app_share_button.dart' show shareOutcomeOf;

/// Ссылки на карточки приложения в магазинах нужны получателю, чтобы он мог
/// установить Лампаду прямо из текста системного листа «Поделиться».
const shareText =
    'Лампада - приложение с ежедневным изучением Православия: цитата дня, '
    'совет и притча, Евангелие с толкованием и последовательный курс «Основы веры»\n\n'
    '$appDownloadLinks';

/// Действия Профиля, ведущие за пределы приложения: браузер, системный лист
/// «поделиться», запрос отзыва в магазине приложений.
///
/// Отдельный интерфейс не ради архитектурной чистоты — сами пакеты дёргают
/// платформенные каналы, которых в `flutter test` нет, и без него виджетные
/// тесты кнопок падали бы с MissingPluginException.
abstract interface class ProfileActionsService {
  String get reviewLabel;

  Future<void> openUrl(String url);

  /// Исход системного листа; null — исход неизвестен.
  Future<ShareOutcome?> shareApp();

  /// Просьба об оценке от самого приложения. Покажет ли магазин форму,
  /// решает он сам.
  Future<bool> requestReview();

  /// Кнопка «Оставить отзыв»: нажатие обязано что-то открыть.
  Future<bool> openReview();
}

class PlatformProfileActionsService implements ProfileActionsService {
  PlatformProfileActionsService({
    bool? isAndroid,
    Future<void> Function()? requestAppStoreReview,
    Future<void> Function()? requestRustoreReview,
    Future<bool> Function(String url)? openStorePage,
  }) : _isAndroid = isAndroid ?? Platform.isAndroid,
       _requestAppStoreReview = requestAppStoreReview ?? _requestAppStore,
       _requestRustoreReview = requestRustoreReview ?? _requestRustore,
       _openStorePage = openStorePage ?? _launchExternal;

  /// Прямая ссылка: её открывает само приложение RuStore, а если его нет,
  /// браузер.
  static const _rustorePageUrl =
      'https://www.rustore.ru/catalog/app/ru.lampada.lampada';

  final bool _isAndroid;
  final Future<void> Function() _requestAppStoreReview;
  final Future<void> Function() _requestRustoreReview;
  final Future<bool> Function(String url) _openStorePage;

  @override
  String get reviewLabel =>
      _isAndroid ? 'Оставить отзыв в RuStore' : 'Оставить отзыв в App Store';

  @override
  Future<void> openUrl(String url) => _launchExternal(url);

  static Future<bool> _launchExternal(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Future<ShareOutcome?> shareApp() async => shareOutcomeOf(
    await SharePlus.instance.share(ShareParams(text: shareText)),
  );

  @override
  Future<bool> requestReview() async {
    try {
      await (_isAndroid ? _requestRustoreReview() : _requestAppStoreReview());
      return true;
    } catch (e) {
      netLog('магазин не показал форму отзыва: $e');
      return false;
    }
  }

  /// На Android кнопка ведёт на страницу в RuStore, а не в его SDK: форму SDK
  /// показывает не чаще раза в сутки, только авторизованным и только тем,
  /// кто ещё не оценил, поэтому сам RuStore не советует вешать её на кнопку.
  @override
  Future<bool> openReview() async {
    if (!_isAndroid) return requestReview();
    try {
      return await _openStorePage(_rustorePageUrl);
    } catch (_) {
      return false;
    }
  }

  /// StoreKit сам лимитирует частоту показа, поэтому кнопка не гарантирует
  /// диалог при каждом нажатии.
  static Future<void> _requestAppStore() =>
      InAppReview.instance.requestReview();

  /// RuStore может быть не установлен, устареть или не иметь авторизованного
  /// пользователя. В этих случаях оставляем профиль рабочим без ошибки.
  static Future<void> _requestRustore() async {
    await RustoreReviewClient.initialize();
    await RustoreReviewClient.request();
    await RustoreReviewClient.review();
  }
}
