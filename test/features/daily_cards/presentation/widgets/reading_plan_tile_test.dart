import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/theme/app_theme.dart';
import 'package:lampada/features/daily_cards/domain/reading_plans.dart';
import 'package:lampada/features/daily_cards/presentation/widgets/home_grid_tile.dart';
import 'package:lampada/features/daily_cards/presentation/widgets/read_status_checks.dart';
import 'package:lampada/features/daily_cards/presentation/widgets/reading_plan_tile.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  // В ряду главной карточка сама задаёт свой размер.
  home: Scaffold(
    body: Align(alignment: Alignment.topLeft, child: child),
  ),
);

Finder _cover(String asset) => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName == asset,
);

void main() {
  final history = zakonBozhijPlans[2];

  testWidgets('у каждого плана «Закона Божия» своя картина', (tester) async {
    final covers = zakonBozhijPlans.map(ReadingPlanTile.coverOf).toSet();
    expect(covers, hasLength(5));

    await tester.pumpWidget(
      _app(
        ReadingPlanTile(
          plan: history,
          topicNumber: 4,
          completedTopicCount: 3,
          width: 240,
          onTap: () {},
        ),
      ),
    );

    final tile = tester.getRect(find.byType(HomeGridTile));
    expect(tester.getRect(_cover(ReadingPlanTile.coverOf(history))), tile);
    // Высота плиток «Мудрости дня», ширину задаёт ряд.
    expect(tile.size, const Size(240, HomeGridTile.minHeight));
  });

  testWidgets('в стекле только название части, без галочек и счётчика', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        ReadingPlanTile(
          plan: history,
          topicNumber: 4,
          completedTopicCount: 3,
          width: 240,
          onTap: () {},
        ),
      ),
    );

    // Название книги стоит заголовком над группой планов, а не в стекле:
    // лишняя строка закрывала бы картину.
    expect(find.text('Закон Божий'), findsNothing);
    final title = find.text('Священная история Ветхого и Нового Завета');
    expect(title, findsOneWidget);
    // Кегль названия как у других плиток, без уменьшения под ширину.
    final size = tester.getSize(title);
    expect(size.height, greaterThan(40));
    // Счётчика глав на карточке нет: узкой карточке он оставил бы под
    // название пару слов. Прогресс звучит для скринридера и виден в
    // оглавлении.
    expect(find.text('3/174'), findsNothing);
    // Галочки отнимали у названия ширину, а без них карточка уже.
    expect(find.byType(ReadStatusChecks), findsNothing);
    expect(
      tester.getSemantics(find.byType(HomeGridTile)).label,
      'Закон Божий. Священная история Ветхого и Нового Завета. '
      'Прочитано 3 из 174. Глава 4. Сотворение земли – видимого мира',
    );
    semantics.dispose();
  });

  test('в ряду видна целая карточка и половина следующей', () {
    for (final screen in [320.0, 375.0, 393.0, 402.0, 430.0]) {
      final width = ReadingPlanTile.widthFor(screen);
      // Поле экрана, карточка, зазор и половина следующей карточки.
      expect(
        16 + width + ReadingPlanTile.spacing + width / 2,
        closeTo(screen, 0.01),
        reason: 'экран $screen',
      );
    }
    // На планшете карточки не растягиваются на полэкрана.
    expect(ReadingPlanTile.widthFor(1024), ReadingPlanTile.maxWidth);
  });

  testWidgets('пройденный план сообщает об этом скринридеру', (tester) async {
    final semantics = tester.ensureSemantics();
    final prayers = zakonBozhijPlans[1];
    await tester.pumpWidget(
      _app(
        ReadingPlanTile(
          plan: prayers,
          topicNumber: prayers.topicCount,
          completedTopicCount: prayers.topicCount,
          width: 240,
          onTap: () {},
        ),
      ),
    );

    expect(
      tester.getSemantics(find.byType(HomeGridTile)).label,
      'Закон Божий. Молитвы. Прочитано 23 из 23. План пройден',
    );
    semantics.dispose();
  });

  testWidgets('пока глава открывается, в углу картины ожидание', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ReadingPlanTile(
          plan: history,
          topicNumber: 1,
          completedTopicCount: 0,
          isOpening: true,
          width: 240,
          onTap: () {},
        ),
      ),
    );

    final spinner = tester.getRect(find.byType(CircularProgressIndicator));
    final tile = tester.getRect(find.byType(HomeGridTile));
    // Над стеклом, чтобы не сдвигать название.
    expect(spinner.top - tile.top, lessThan(tile.height / 4));
    expect(tile.right - spinner.right, lessThan(tile.width / 4));
  });
}
