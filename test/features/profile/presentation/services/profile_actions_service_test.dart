import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/features/profile/presentation/services/profile_actions_service.dart';

void main() {
  test('текст шаринга содержит ссылки на оба магазина', () {
    expect(shareText, contains('https://clck.su/gXEhl'));
    expect(shareText, contains('https://clck.su/hdeZJ'));
  });

  test('на Android подпись отзыва называет RuStore', () {
    final actions = PlatformProfileActionsService(isAndroid: true);

    expect(actions.reviewLabel, 'Оставить отзыв в RuStore');
  });

  test('на iOS подпись отзыва называет App Store', () {
    final actions = PlatformProfileActionsService(isAndroid: false);

    expect(actions.reviewLabel, 'Оставить отзыв в App Store');
  });

  test('на Android отзыв запрашивается через RuStore', () async {
    final calls = <String>[];
    final actions = PlatformProfileActionsService(
      isAndroid: true,
      requestAppStoreReview: () async => calls.add('app-store'),
      requestRustoreReview: () async => calls.add('rustore'),
    );

    expect(await actions.requestReview(), isTrue);

    expect(calls, ['rustore']);
  });

  test('на Android недоступный RuStore возвращает неуспех', () async {
    final actions = PlatformProfileActionsService(
      isAndroid: true,
      requestRustoreReview: () async => throw StateError('RuStore not found'),
    );

    expect(await actions.requestReview(), isFalse);
  });

  test('на iOS недоступный StoreKit возвращает неуспех', () async {
    final actions = PlatformProfileActionsService(
      isAndroid: false,
      requestAppStoreReview: () async => throw StateError('StoreKit error'),
    );

    expect(await actions.requestReview(), isFalse);
  });

  test('кнопка на Android открывает страницу в RuStore, а не SDK', () async {
    // Форма SDK показывается не чаще раза в сутки и только авторизованным:
    // кнопка с ней часто ничего бы не делала.
    final calls = <String>[];
    final actions = PlatformProfileActionsService(
      isAndroid: true,
      requestRustoreReview: () async => calls.add('sdk'),
      openStorePage: (url) async {
        calls.add(url);
        return true;
      },
    );

    expect(await actions.openReview(), isTrue);
    expect(calls, ['https://www.rustore.ru/catalog/app/ru.lampada.lampada']);
  });

  test('неоткрывшаяся страница RuStore возвращает неуспех', () async {
    final actions = PlatformProfileActionsService(
      isAndroid: true,
      openStorePage: (_) async => throw StateError('нет браузера'),
    );

    expect(await actions.openReview(), isFalse);
  });

  test('кнопка на iOS просит отзыв через StoreKit', () async {
    final calls = <String>[];
    final actions = PlatformProfileActionsService(
      isAndroid: false,
      requestAppStoreReview: () async => calls.add('app-store'),
      openStorePage: (url) async {
        calls.add(url);
        return true;
      },
    );

    expect(await actions.openReview(), isTrue);
    expect(calls, ['app-store']);
  });
}
