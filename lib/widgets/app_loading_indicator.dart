import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_brand_logo.dart';

/// Polished Phrase Practice loading indicator with the official brand orb,
/// concentric ripple animation, hairline pill progress bar, and status label.
class AppLoadingIndicator extends StatelessWidget {
  final String? message;
  final bool showLogo;

  const AppLoadingIndicator({
    super.key,
    this.message,
    this.showLogo = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final trackColor = isDark
        ? AppColors.darkPrimaryContainer.withValues(alpha: 0.7)
        : AppColors.lightPrimaryContainer;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showLogo) ...[
                const AppBrandLogo(
                  size: 64,
                  animatePulse: true,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              SizedBox(
                width: 128,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 3.5,
                    backgroundColor: trackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                message ?? 'Loading...',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: secondaryColor,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.25,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
