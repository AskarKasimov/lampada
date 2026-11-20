import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/theme/app_theme.dart';
import 'package:lampada/features/daily_cards/domain/reading_plans.dart';
import 'package:lampada/features/daily_cards/presentation/widgets/home_grid_tile.dart';
import 'package:lampada/features/daily_cards/presentation/widgets/read_status_checks.dart';
import 'package:lampada/features/daily_cards/presentation/widgets/reading_plan_tile.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: ListView(children: [child])),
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
          onTap: () {},
        ),
      ),
    );

    final tile = tester.getRect(find.byType(HomeGridTile));
    expect(tester.getRect(_cover(ReadingPlanTile.coverOf(history))), tile);
    expect(tile.width, greaterThan(tile.height * 2));
  });

  testWidgets('длинное название части не сжимается в одну строку', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        ReadingPlanTile(
          plan: history,
          topicNumber: 4,
          completedTopicCount: 3,
          isUnread: false,
          onTap: () {},
        ),
      ),
    );

    expect(find.text('Закон Божий'), findsOneWidget);
    final title = find.text('Священная история Ветхого и Нового Завета');
    expect(title, findsOneWidget);
    // Кегль названия как у других плиток, без уменьшения под ширину.
    final size = tester.getSize(title);
    expect(size.height, greaterThan(40));
    expect(find.text('3/174'), findsOneWidget);
    expect(
      tester.widget<ReadStatusChecks>(find.byType(ReadStatusChecks)).isUnread,
      isFalse,
    );
    expect(
      tester.getSemantics(find.byType(HomeGridTile)).label,
      'Закон Божий. Священная история Ветхого и Нового Завета. '
      'Прочитано 3 из 174. Глава 4. Сотворение земли – видимого мира',
    );
    semantics.dispose();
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

  testWidgets('пока глава открывается, вместо галочек ожидание', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ReadingPlanTile(
          plan: history,
          topicNumber: 1,
          completedTopicCount: 0,
          isOpening: true,
          onTap: () {},
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(ReadStatusChecks), findsNothing);
  });
}
