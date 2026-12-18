import 'package:flutter/material.dart';

import '../../domain/entities/day_card.dart';
import '../../domain/entities/reading_plan.dart';
import 'home_grid_tile.dart';

/// Карточка плана по книге в горизонтальном ряду главной. Анатомия плиток
/// «Памяти дня» и «Мудрости дня»: картина во всю карточку, внизу матовое
/// стекло с названием части. Галочек нет: справа от названия они отнимали
/// ширину у длинных названий частей. Высота плиток дня, ширина от экрана
/// ([widthFor]), чтобы рядом была видна половина следующей карточки.
class ReadingPlanTile extends StatelessWidget {
  const ReadingPlanTile({
    required this.plan,
    required this.topicNumber,
    required this.completedTopicCount,
    required this.onTap,
    required this.width,
    this.isOpening = false,
    super.key,
  });

  final ReadingPlan plan;

  /// Номер главы, с которой продолжится чтение.
  final int topicNumber;

  /// Прогресс звучит для скринридера и виден в оглавлении. На карточке
  /// счётчика нет: в узком стекле он отнял бы место у названия.
  final int? completedTopicCount;
  final VoidCallback onTap;

  /// Текст главы грузится при нажатии: до открытия читалки в углу картины
  /// крутится ожидание, чтобы нажатие не казалось потерянным.
  final bool isOpening;

  /// Ширина карточки; ряд задаёт её через [widthFor].
  final double width;

  /// Зазор между карточками в ряду.
  static const spacing = 12.0;

  /// Потолок ширины: на планшете карточка не растягивается на полэкрана.
  static const maxWidth = 320.0;

  /// Ширина карточки в ряду шириной [rowWidth] с полем [inset] слева: на
  /// экране целая карточка и половина следующей. В ряду, где карточки
  /// умещаются почти ровно, не видно, что он листается: третьей карточки
  /// не было видно совсем.
  static double widthFor(double rowWidth, {double inset = 16}) =>
      ((rowWidth - inset - spacing) / 1.5).clamp(0, maxWidth);

  /// Картины общественного достояния с Wikimedia Commons, обрезанные до
  /// кадра 840×600 с сюжетом в верхней половине, над стеклом. Сюжет — о
  /// содержании части.
  static const _covers = {
    // И. И. Левитан, «Над вечным покоем» (1894): мир Божий и храм.
    'zakon-bozhij-1': 'assets/illustrations/zakon_bozhij_1.jpg',
    // И. Н. Крамской, «Христос в пустыне» (1872): молитва.
    'zakon-bozhij-2': 'assets/illustrations/zakon_bozhij_2.jpg',
    // А. А. Иванов, «Явление Христа народу» (1837–1857): Священная история.
    'zakon-bozhij-3': 'assets/illustrations/zakon_bozhij_3.jpg',
    // М. В. Нестеров, «На Руси (Душа народа)» (1914–1916): вера и жизнь.
    'zakon-bozhij-4': 'assets/illustrations/zakon_bozhij_4.jpg',
    // И. И. Левитан, «Вечерний звон» (1892): богослужение.
    'zakon-bozhij-5': 'assets/illustrations/zakon_bozhij_5.jpg',
  };

  static String coverOf(ReadingPlan plan) =>
      _covers[plan.id] ?? 'assets/illustrations/course_cover.jpg';

  @override
  Widget build(BuildContext context) {
    final count = completedTopicCount;
    final total = plan.topicCount;
    final progressLabel = count == null
        ? '${plan.unit} $topicNumber из $total'
        : 'Прочитано $count из $total';
    final place = count == total
        ? 'План пройден'
        : '${plan.unit} $topicNumber. ${plan.topicTitles[topicNumber - 1]}';
    final tile = SizedBox(
      width: width,
      height: HomeGridTile.minHeight,
      child: HomeGridTile(
        title: plan.tileTitle ?? plan.title,
        wrapTitle: true,
        type: CardType.basics,
        minimumHeight: HomeGridTile.minHeight,
        semanticsLabel: '${plan.title}. $progressLabel. $place',
        onTap: onTap,
        background: (_) => Image.asset(
          coverOf(plan),
          fit: BoxFit.cover,
          // Сюжет в верхней части кадра: лишнее срезается снизу, под стеклом.
          alignment: Alignment.topCenter,
          excludeFromSemantics: true,
        ),
      ),
    );
    if (!isOpening) return tile;
    return Stack(
      children: [
        tile,
        // Над стеклом: ожидание в стекле сдвигало бы название.
        const Positioned(
          top: 12,
          right: 12,
          child: SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ],
    );
  }
}
