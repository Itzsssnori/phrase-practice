import 'package:material_ui/material_ui.dart';
import '../content/privacy_copy.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Plain-language Privacy screen explaining what the app stores and how to delete it.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const _sectionIcons = <IconData>[
    Icons.person_outline_rounded,
    Icons.cloud_outlined,
    Icons.delete_outline_rounded,
    Icons.lock_outline_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkText : AppColors.lightText;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Scaffold(
      appBar: AppBar(
        title: const Text(PrivacyCopy.screenTitle),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          children: [
            // Atmospheric Iris-Lavender Privacy Hero Card
            Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? const [
                          AppColors.darkHeroGradientStart,
                          AppColors.darkHeroGradientMid,
                          AppColors.darkHeroGradientEnd,
                        ]
                      : const [
                          AppColors.ctaGradientEnd,
                          AppColors.heroGradientStart,
                          AppColors.heroGradientMid,
                        ],
                ),
                boxShadow: AppColors.cardShadow(isDark),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -28,
                    right: -20,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: isDark ? 0.06 : 0.14),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -36,
                    right: 48,
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: isDark ? 0.04 : 0.10),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  PrivacyCopy.introTitle,
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.4,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                PrivacyCopy.introBody,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontWeight: FontWeight.w500,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.20),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: isDark ? 0.18 : 0.28),
                              width: 1,
                            ),
                          ),
                          child: const Icon(
                            Icons.verified_user_outlined,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            for (var i = 0; i < PrivacyCopy.sections.length; i++) ...[
              Builder(
                builder: (context) {
                  final section = PrivacyCopy.sections[i];
                  final icon = _sectionIcons[i % _sectionIcons.length];
                  return Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          theme.colorScheme.primaryContainer
                              .withValues(alpha: isDark ? 0.24 : 0.30),
                          theme.colorScheme.surface,
                        ],
                        stops: const [0.0, 0.7],
                      ),
                      border: Border.all(
                        color: theme.colorScheme.primary
                            .withValues(alpha: isDark ? 0.20 : 0.14),
                        width: 1,
                      ),
                      boxShadow: AppColors.cardShadow(isDark),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                icon,
                                size: 18,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  section.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: primaryText,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          section.body,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: secondaryText,
                            height: 1.45,
                          ),
                        ),
                        if (section.bullets.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          for (final bullet in section.bullets)
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 16,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      bullet,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: primaryText,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
