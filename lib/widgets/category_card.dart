import 'package:material_ui/material_ui.dart';
import '../models/category.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_settings_scope.dart';

/// Minimalist, rounded category card showcasing topic details and learning progress
/// with 0.98 scale press animation and earthy icon tints.
class CategoryCard extends StatefulWidget {
  final Category category;
  final VoidCallback? onTap;
  final int? colorIndex;
  final int? learnedCount;

  const CategoryCard({
    super.key,
    required this.category,
    this.onTap,
    this.colorIndex,
    this.learnedCount,
  });

  @override
  State<CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<CategoryCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Read native language dynamically from settings scope so card title updates immediately
    final settings = AppSettingsScope.maybeOf(context);
    final nativeCode = settings?.nativeLanguageCode ?? 'en';
    final categoryTitle = widget.category.nameFor(nativeCode);

    final progressText = widget.learnedCount != null
        ? '${widget.learnedCount} of ${widget.category.phraseCount} learned'
        : '${widget.category.phraseCount} phrases';

    return Semantics(
      button: true,
      label: '$categoryTitle category, $progressText',
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeInOut,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.primaryContainer
                    .withValues(alpha: isDark ? 0.28 : 0.35),
                theme.colorScheme.surface,
              ],
              stops: const [0.0, 0.7],
            ),
            border: Border.all(
              color: theme.colorScheme.primary
                  .withValues(alpha: isDark ? 0.22 : 0.14),
              width: 1,
            ),
            boxShadow: AppColors.cardShadow(isDark),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (highlighted) {
                setState(() => _isPressed = highlighted);
              },
              borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
              hoverColor: theme.colorScheme.primaryContainer
                  .withValues(alpha: isDark ? 0.20 : 0.35),
              highlightColor: theme.colorScheme.primaryContainer
                  .withValues(alpha: isDark ? 0.30 : 0.50),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Full-width Wrap pushes the progress pill to the right while preventing overflow
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          SizedBox(
                            width: 46,
                            height: 46,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (widget.learnedCount != null &&
                                    widget.category.phraseCount > 0)
                                  SizedBox(
                                    width: 46,
                                    height: 46,
                                    child: CircularProgressIndicator(
                                      value: (widget.learnedCount! /
                                              widget.category.phraseCount)
                                          .clamp(0.0, 1.0),
                                      strokeWidth: 2.5,
                                      backgroundColor: theme.colorScheme.primary
                                          .withValues(alpha: 0.14),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        theme.colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    widget.category.icon,
                                    color: theme.colorScheme.onPrimaryContainer,
                                    size: AppSpacing.iconSm,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer
                                  .withValues(alpha: isDark ? 0.45 : 0.75),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              progressText,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Category Title in native language + subtle chevron
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            categoryTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                              height: 1.3,
                            ),
                            softWrap: true,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: theme.colorScheme.primary
                              .withValues(alpha: 0.65),
                        ),
                      ],
                    ),

                    if (widget.category.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        widget.category.description,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                        softWrap: true,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
