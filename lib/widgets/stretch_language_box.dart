import 'package:material_ui/material_ui.dart';
import '../models/language.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Editorial canvas container with a horizontal stretch-gallery strip of language boxes.
class StretchLanguageBox extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<Language> languages;
  final Language selectedLanguage;
  final ValueChanged<Language> onSelect;

  const StretchLanguageBox({
    super.key,
    required this.title,
    required this.subtitle,
    required this.languages,
    required this.selectedLanguage,
    required this.onSelect,
  });

  @override
  State<StretchLanguageBox> createState() => _StretchLanguageBoxState();
}

class _StretchLanguageBoxState extends State<StretchLanguageBox> {
  int? _hoveredIndex;

  double _weightFor(int index, int focusIndex) {
    final distance = (index - focusIndex).abs();
    if (distance == 0) return 2.5;
    if (distance == 1) return 1.3;
    return 0.85;
  }

  double _heightFor(int index, int focusIndex, double maxHeight) {
    final distance = (index - focusIndex).abs();
    if (distance == 0) return maxHeight;
    if (distance == 1) return maxHeight - 12;
    return maxHeight - 22;
  }

  double _opacityFor(int index, int focusIndex, bool isSelected) {
    if (isSelected) return 1.0;
    final distance = (index - focusIndex).abs();
    if (distance == 0) return 1.0;
    if (distance == 1) return 0.85;
    return 0.62;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final canvasColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final primaryColor = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final selectedIndex = widget.languages.indexWhere(
      (l) => l.code == widget.selectedLanguage.code,
    );
    final focusIndex = _hoveredIndex ?? (selectedIndex >= 0 ? selectedIndex : 0);
    final stripHeight = (108.0 * textScale.clamp(1.0, 1.6)).clamp(108.0, 176.0);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: canvasColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.darkText : AppColors.lightText,
                      ),
                    ),
                    Text(
                      widget.subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  '${widget.selectedLanguage.flag} ${widget.selectedLanguage.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 4.0;
              final count = widget.languages.length;
              final totalGap = count > 1 ? (count - 1) * gap : 0.0;
              final usableWidth = constraints.maxWidth - totalGap;
              final minItemWidth = 50.0 * textScale.clamp(1.0, 1.4);

              final fitsInRow = count > 0 && (usableWidth / count) >= minItemWidth;

              final weights = List<double>.generate(
                count,
                (i) => _weightFor(i, focusIndex),
              );
              final totalWeight = weights.fold<double>(0.0, (a, b) => a + b);

              final stripRow = SizedBox(
                height: stripHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List.generate(count, (i) {
                    final lang = widget.languages[i];
                    final isSelected = lang.code == widget.selectedLanguage.code;
                    final isFocused = i == focusIndex;

                    final boxWidth = fitsInRow
                        ? (usableWidth * (weights[i] / totalWeight))
                        : (i == focusIndex
                            ? 136.0 * textScale.clamp(1.0, 1.35)
                            : ((i - focusIndex).abs() == 1
                                ? 88.0 * textScale.clamp(1.0, 1.3)
                                : 68.0 * textScale.clamp(1.0, 1.25)));

                    final boxHeight = _heightFor(i, focusIndex, stripHeight);
                    final opacity = _opacityFor(i, focusIndex, isSelected);

                    return Padding(
                      padding: EdgeInsets.only(right: i < count - 1 ? gap : 0),
                      child: MouseRegion(
                        onEnter: (_) => setState(() => _hoveredIndex = i),
                        onExit: (_) => setState(() => _hoveredIndex = null),
                        child: _StretchGalleryItem(
                          language: lang,
                          roleLabel: widget.title,
                          width: boxWidth,
                          height: boxHeight,
                          opacity: opacity,
                          isSelected: isSelected,
                          isExpanded: isFocused || isSelected,
                          onTap: () => widget.onSelect(lang),
                        ),
                      ),
                    );
                  }),
                ),
              );

              if (fitsInRow) {
                return stripRow;
              }
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: stripRow,
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Single animated rectangular box inside the stretch gallery strip.
class _StretchGalleryItem extends StatelessWidget {
  final Language language;
  final String roleLabel;
  final double width;
  final double height;
  final double opacity;
  final bool isSelected;
  final bool isExpanded;
  final VoidCallback onTap;

  const _StretchGalleryItem({
    required this.language,
    required this.roleLabel,
    required this.width,
    required this.height,
    required this.opacity,
    required this.isSelected,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final selectedBg = isDark ? AppColors.darkPrimaryContainer : AppColors.lightPrimaryContainer;
    final idleBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final selectedBorder = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final idleBorder = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final textColor = isSelected
        ? (isDark ? AppColors.darkOnPrimaryContainer : AppColors.lightOnPrimaryContainer)
        : (isDark ? AppColors.darkText : AppColors.lightText);

    final showCaption = isExpanded || width >= 76;
    final showNative = isExpanded &&
        width >= 104 &&
        language.nativeName.isNotEmpty &&
        language.nativeName != language.name;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$roleLabel: ${language.name}',
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        opacity: opacity,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: isSelected ? selectedBg : idleBg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isSelected ? selectedBorder : idleBorder,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(4),
              child: ClipRect(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.sm,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            language.flag,
                            style: TextStyle(fontSize: isExpanded ? 24 : 20),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        showCaption ? language.name : language.code.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: textColor,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                      if (showNative)
                        Text(
                          language.nativeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: textColor.withValues(alpha: 0.72),
                            fontSize: 10,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
