import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/day_card.dart';
import '../theme/card_type_style.dart';
import 'frosted_fade.dart';

/// Плитка главной: иллюстрация на всю плитку и небольшое название внизу на
/// полосе матового стекла от края до края. Стекло держит название читаемым
/// поверх иконы и всё же даёт её видеть. Плитки дня стоят по две в ряд,
/// курс той же анатомии, но широкий и ниже ([minimumHeight]).
class HomeGridTile extends StatelessWidget {
  const HomeGridTile({
    required this.title,
    required this.type,
    required this.semanticsLabel,
    required this.onTap,
    required this.background,
    this.titleTrailing,
    this.minimumHeight = minHeight,
    this.caption,
    this.wrapTitle = false,
    super.key,
  });

  final String title;

  /// Мелкая подпись над названием: у плана по книге — название книги.
  final String? caption;

  /// Длинное название переносится на вторую строку, а не уменьшается до
  /// нечитаемого кегля. Плиткам дня в половину ширины перенос не нужен.
  final bool wrapTitle;

  /// Цвета плитки берутся из стиля этого типа карточки.
  final CardType type;

  /// Иллюстрация под названием во всю плитку.
  final Widget Function(CardTypeStyle style) background;

  /// Отметка прочтения или индикатор загрузки справа от названия.
  final Widget? titleTrailing;

  /// Нижняя граница высоты; крупный текст может сделать плитку выше.
  final double minimumHeight;

  final String semanticsLabel;

  /// `null` выключает нажатие, например пока материалы дня грузятся.
  final VoidCallback? onTap;

  /// В половину ширины телефона плитка дня почти квадратная: иллюстрации
  /// нужно место.
  static const minHeight = 176.0;

  static const _radius = 24.0;

  /// Матовость стекла под названием: формы под ним угадываются, детали
  /// размыты, как у стекла «glossiness 0.8» из референса.
  static const _frostBlur = 10.0;
  static const _frostTint = 0.5;

  /// Потолок ширины для отметки справа (у курса вместе со счётчиком).
  static const _trailingMaxWidth = 120.0;

  @override
  Widget build(BuildContext context) {
    final style = type.styleFor(Theme.of(context).brightness);
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: semanticsLabel,
      onTap: _withHaptic(onTap),
      // Тень снаружи обрезки: внутри ClipRRect её бы срезало.
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_radius),
          boxShadow: AppTheme.cardShadow(context),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: ColoredBox(
            color: style.tagBackground,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: double.infinity,
                minHeight: minimumHeight,
              ),
              // Всё нужное скринридеру уже в подписи плитки.
              child: ExcludeSemantics(
                child: Stack(
                  // Название прижато к низу; высоту плитки задаёт минимум или
                  // ряд, а при крупном тексте само название.
                  alignment: AlignmentDirectional.bottomStart,
                  children: [
                    Positioned.fill(child: background(style)),
                    SizedBox(
                      width: double.infinity,
                      child: _label(context, style),
                    ),
                    // Нажатие поверх иллюстрации: иначе волна от тапа
                    // пряталась бы под иконой.
                    Positioned.fill(
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(onTap: _withHaptic(onTap)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(BuildContext context) {
    // Цвет текста как у приветствия, а не цвет плитки.
    final style = AppTheme.cardTitleStyle(context);
    final Widget title = wrapTitle
        ? Text(
            this.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          )
        // Название дня в одну строку: если половины ширины мало, оно чуть
        // уменьшается, а не переносится.
        : FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(this.title, maxLines: 1, softWrap: false, style: style),
          );
    final caption = this.caption;
    if (caption == null) return title;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.cardCaptionStyle(
            context,
          ).copyWith(color: AppColorsExtension.of(context).ink),
        ),
        const SizedBox(height: 2),
        title,
      ],
    );
  }

  /// Лёгкая отдача на нажатие плитки; выключенная плитка не вибрирует.
  static VoidCallback? _withHaptic(VoidCallback? onTap) => onTap == null
      ? null
      : () {
          HapticFeedback.lightImpact();
          onTap();
        };

  Widget _label(BuildContext context, CardTypeStyle style) {
    final tint = style.tagBackground.withValues(alpha: _frostTint);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Верхний край стекла растворяется, а не обрывается линией.
        FrostedFade(color: tint, blur: _frostBlur, fadesDown: false),
        _strip(context, tint),
      ],
    );
  }

  Widget _strip(BuildContext context, Color tint) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _frostBlur, sigmaY: _frostBlur),
        child: DecoratedBox(
          decoration: BoxDecoration(color: tint),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
            // Отметка всегда справа, а не на новой строке под названием.
            child: Row(
              children: [
                Expanded(child: _title(context)),
                if (titleTrailing case final trailing?) ...[
                  const SizedBox(width: 6),
                  // Правая часть не шире потолка: при крупном тексте на
                  // узкой плитке она уменьшается, а не вылезает. Доля от
                  // ширины через LayoutBuilder не подходит: ряд плиток дня
                  // меряет высоту заранее (IntrinsicHeight).
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _trailingMaxWidth,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: trailing,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
