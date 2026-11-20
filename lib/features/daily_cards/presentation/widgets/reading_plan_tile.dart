import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/day_card.dart';
import '../../domain/entities/reading_plan.dart';
import 'home_grid_tile.dart';
import 'read_status_checks.dart';

/// Вход в план по книге на главной. Анатомия плитки «Основ веры»: картина
/// во всю ширину, матовое стекло снизу, справа счётчик и галочки. Над
/// названием части стоит название книги, а длинное название части
/// переносится, а не сжимается.
class ReadingPlanTile extends StatelessWidget {
  const ReadingPlanTile({
    required this.plan,
    required this.topicNumber,
    required this.completedTopicCount,
    required this.onTap,
    this.isUnread = true,
    this.isOpening = false,
    super.key,
  });

  final ReadingPlan plan;

  /// Номер главы, с которой продолжится чтение.
  final int topicNumber;
  final int? completedTopicCount;
  final VoidCallback onTap;
  final bool isUnread;

  /// Текст главы грузится при нажатии: до открытия читалки вместо галочек
  /// крутится ожидание, чтобы нажатие не казалось потерянным.
  final bool isOpening;

  /// Картины общественного достояния с Wikimedia Commons, обрезанные до
  /// широкого кадра 1200×546, как обложка курса. Сюжет — о содержании части.
  static const _covers = {
    // И. И. Левитан, «Над вечным покоем» (1894): мир Божий и храм.
    'zakon-bozhij-1': (
      asset: 'assets/illustrations/zakon_bozhij_1.jpg',
      alignment: Alignment(0, -0.2),
    ),
    // И. Н. Крамской, «Христос в пустыне» (1872): молитва.
    'zakon-bozhij-2': (
      asset: 'assets/illustrations/zakon_bozhij_2.jpg',
      alignment: Alignment(0, -0.6),
    ),
    // А. А. Иванов, «Явление Христа народу» (1837–1857): Священная история.
    'zakon-bozhij-3': (
      asset: 'assets/illustrations/zakon_bozhij_3.jpg',
      alignment: Alignment(0, -0.3),
    ),
    // М. В. Нестеров, «На Руси (Душа народа)» (1914–1916): вера и жизнь.
    'zakon-bozhij-4': (
      asset: 'assets/illustrations/zakon_bozhij_4.jpg',
      alignment: Alignment(0, -0.4),
    ),
    // И. И. Левитан, «Вечерний звон» (1892): богослужение.
    'zakon-bozhij-5': (
      asset: 'assets/illustrations/zakon_bozhij_5.jpg',
      alignment: Alignment(0, -0.2),
    ),
  };

  static String coverOf(ReadingPlan plan) =>
      _covers[plan.id]?.asset ?? 'assets/illustrations/course_cover.jpg';

  /// Широкой плитке хватает меньшей высоты, чем квадратным плиткам дня.
  static const _height = 128.0;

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
    final tileTitle = plan.tileTitle ?? plan.title;
    return Padding(
      padding:
          AppSpacing.of(context).horizontal +
          const EdgeInsets.symmetric(vertical: 6),
      child: HomeGridTile(
        title: tileTitle,
        caption: plan.tileTitle == null ? null : plan.shortTitle,
        wrapTitle: true,
        type: CardType.basics,
        minimumHeight: _height,
        semanticsLabel: '${plan.title}. $progressLabel. $place',
        onTap: onTap,
        background: (_) => Image.asset(
          coverOf(plan),
          fit: BoxFit.cover,
          alignment: _covers[plan.id]?.alignment ?? Alignment.center,
          excludeFromSemantics: true,
        ),
        titleTrailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (count != null) ...[
              // Счётчик тёмный, как название: на стекле поверх картины
              // серая мелкая подпись терялась.
              Text(
                '$count/$total',
                style: AppTheme.cardCaptionStyle(context).copyWith(
                  fontSize: 16,
                  color: AppColorsExtension.of(context).ink,
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (isOpening)
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              ReadStatusChecks(isUnread: isUnread),
          ],
        ),
      ),
    );
  }
}
