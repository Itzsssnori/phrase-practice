import 'package:material_ui/material_ui.dart';

/// Semantic colors for Phrase Practice with a warm, editorial named-token system.
class AppColors {
  AppColors._();

  // --- Light Palette (Soft Lavender & Royal Iris) ---
  static const Color lightBackground = Color(0xFFF6F5FC);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFEFECFA); // Subtle lavender surface
  static const Color lightText = Color(0xFF1E1B2E);
  static const Color lightTextSecondary = Color(0xFF7D7896);
  static const Color lightTextTertiary = Color(0xFFACA7C2);
  static const Color lightBorder = Color(0xFFE8E4F4);
  static const Color lightDivider = Color(0xFFEBE7F6);
  static const Color lightPrimary = Color(0xFF6D4AFF);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFEDE8FF); // Chips, selected states
  static const Color lightOnPrimaryContainer = Color(0xFF5B38E8);
  static const Color lightAccent = Color(0xFFF59E0B); // Amber, favorites ONLY
  static const Color lightAccentContainer = Color(0xFFFDF1D6);
  static const Color lightOnAccent = Color(0xFF78350F);
  static const Color lightSuccess = Color(0xFF16A34A);
  static const Color lightSuccessBackground = Color(0xFFF0FDF4);
  static const Color lightError = Color(0xFFDC2626);
  static const Color lightErrorBackground = Color(0xFFFEF2F2);
  static const Color lightWarning = Color(0xFFD97706);

  // --- Atmospheric Hero & CTA Gradients ---
  static const Color heroGradientStart = Color(0xFF7E5BFF);
  static const Color heroGradientMid = Color(0xFFB39DFF);
  static const Color heroGradientEnd = Color(0xFFE8E1FF);
  static const Color darkHeroGradientStart = Color(0xFF5B3EE8);
  static const Color darkHeroGradientMid = Color(0xFF3B2898);
  static const Color darkHeroGradientEnd = Color(0xFF1F194D);
  static const Color ctaGradientStart = Color(0xFF8B6EFF);
  static const Color ctaGradientEnd = Color(0xFF6D4AFF);

  // --- Dark Palette (Obsidian Slate & Luminous Iris) ---
  static const Color darkBackground = Color(0xFF0C0E14);
  static const Color darkCard = Color(0xFF141722);
  static const Color darkSurface = Color(0xFF1C2030); // Elevated surface
  static const Color darkText = Color(0xFFF3F4F8);
  static const Color darkTextSecondary = Color(0xFFA2A8BD);
  static const Color darkTextTertiary = Color(0xFF6F768E);
  static const Color darkBorder = Color(0xFF272C3F);
  static const Color darkDivider = Color(0xFF212638);
  static const Color darkPrimary = Color(0xFF9378FF);
  static const Color darkOnPrimary = Color(0xFFFFFFFF);
  static const Color darkPrimaryContainer = Color(0xFF241F44);
  static const Color darkOnPrimaryContainer = Color(0xFFDCD3FF);
  static const Color darkAccent = Color(0xFFFBBF24); // Warm Amber
  static const Color darkAccentContainer = Color(0xFF2E2411);
  static const Color darkOnAccent = Color(0xFFFDE68A);
  static const Color darkSuccess = Color(0xFF34D399);
  static const Color darkSuccessBackground = Color(0xFF0E2921);
  static const Color darkError = Color(0xFFF87171);
  static const Color darkErrorBackground = Color(0xFF2D1519);
  static const Color darkWarning = Color(0xFFFBBF24);

  // --- Category icon tint pairs (harmonized with lavender-iris system) ---
  static const Color catTealLight = Color(0xFFEDE8FF);
  static const Color catTealDark = Color(0xFF231E42);

  static const Color catAmberLight = Color(0xFFFCE8F6);
  static const Color catAmberDark = Color(0xFF331A35);

  static const Color catClayLight = Color(0xFFE5F6FA);
  static const Color catClayDark = Color(0xFF132D38);

  static const Color catOliveLight = Color(0xFFEDF3DA);
  static const Color catOliveDark = Color(0xFF162C22);

  static const Color catSlateLight = Color(0xFFE8ECF8);
  static const Color catSlateDark = Color(0xFF1B2440);

  // Category tint foreground colors
  static const Color catTealFgLight = Color(0xFF6D4AFF);
  static const Color catTealFgDark = Color(0xFFB8A6FF);

  static const Color catAmberFgLight = Color(0xFFC026D3);
  static const Color catAmberFgDark = Color(0xFFF0ABFC);

  static const Color catClayFgLight = Color(0xFF0891B2);
  static const Color catClayFgDark = Color(0xFF67E8F9);

  static const Color catOliveFgLight = Color(0xFF4D6613);
  static const Color catOliveFgDark = Color(0xFF6EE7B7);

  static const Color catSlateFgLight = Color(0xFF4F46E5);
  static const Color catSlateFgDark = Color(0xFF93C5FD);

  // --- Icon color tokens ---
  static const Color lightIconPrimary = Color(0xFF6D4AFF);
  static const Color lightIconSecondary = Color(0xFF7D7896);
  static const Color lightIconMuted = Color(0xFFACA7C2);

  static const Color darkIconPrimary = Color(0xFFA18CFF);
  static const Color darkIconSecondary = Color(0xFF9AA1B8);
  static const Color darkIconMuted = Color(0xFF6B728A);

  /// Soft diffused elevation shadow tuned for light and dark surfaces.
  static List<BoxShadow> cardShadow(bool isDark) {
    return [
      BoxShadow(
        color: (isDark ? Colors.black : const Color(0xFF5846A0))
            .withValues(alpha: isDark ? 0.38 : 0.08),
        blurRadius: isDark ? 20 : 24,
        spreadRadius: 0,
        offset: Offset(0, isDark ? 6 : 8),
      ),
    ];
  }

  /// Helper to get category tint background and foreground pair by index (0-4).
  static CategoryTint getCategoryTint(int index, bool isDark) {
    final i = (index % 5 + 5) % 5;
    switch (i) {
      case 0:
        return CategoryTint(
          background: isDark ? catTealDark : catTealLight,
          foreground: isDark ? catTealFgDark : catTealFgLight,
        );
      case 1:
        return CategoryTint(
          background: isDark ? catAmberDark : catAmberLight,
          foreground: isDark ? catAmberFgDark : catAmberFgLight,
        );
      case 2:
        return CategoryTint(
          background: isDark ? catClayDark : catClayLight,
          foreground: isDark ? catClayFgDark : catClayFgLight,
        );
      case 3:
        return CategoryTint(
          background: isDark ? catOliveDark : catOliveLight,
          foreground: isDark ? catOliveFgDark : catOliveFgLight,
        );
      case 4:
      default:
        return CategoryTint(
          background: isDark ? catSlateDark : catSlateLight,
          foreground: isDark ? catSlateFgDark : catSlateFgLight,
        );
    }
  }

  /// Helper to resolve category ID into colorIndex (0-4) and return tint.
  static CategoryTint getCategoryTintById(String id, bool isDark) {
    return getCategoryTint(categoryIdToIndex(id), isDark);
  }

  /// Maps standard category IDs to consistent indices (0-4).
  static int categoryIdToIndex(String id) {
    switch (id.toLowerCase()) {
      case 'travel':
        return 0; // Teal
      case 'dining':
        return 1; // Amber
      case 'daily':
        return 2; // Clay
      case 'emergency':
        return 3; // Olive
      case 'shopping':
        return 4; // Slate
      default:
        return id.hashCode.abs() % 5;
    }
  }
}

/// Represents background and foreground tint pair for category indicators.
class CategoryTint {
  final Color background;
  final Color foreground;

  const CategoryTint({
    required this.background,
    required this.foreground,
  });
}

/// Extension on ColorScheme to access theme-wide semantic tokens cleanly.
extension AppColorScheme on ColorScheme {
  Color get accent => brightness == Brightness.dark ? AppColors.darkAccent : AppColors.lightAccent;
  Color get accentContainer =>
      brightness == Brightness.dark ? AppColors.darkAccentContainer : AppColors.lightAccentContainer;
  Color get onAccent => brightness == Brightness.dark ? AppColors.darkOnAccent : AppColors.lightOnAccent;
  Color get success => brightness == Brightness.dark ? AppColors.darkSuccess : AppColors.lightSuccess;
  Color get successBackground =>
      brightness == Brightness.dark ? AppColors.darkSuccessBackground : AppColors.lightSuccessBackground;
  Color get errorBackground =>
      brightness == Brightness.dark ? AppColors.darkErrorBackground : AppColors.lightErrorBackground;
  Color get warning => brightness == Brightness.dark ? AppColors.darkWarning : AppColors.lightWarning;
  Color get surfaceSubtle => brightness == Brightness.dark ? AppColors.darkSurface : AppColors.lightSurface;
  Color get textTertiary =>
      brightness == Brightness.dark ? AppColors.darkTextTertiary : AppColors.lightTextTertiary;
  Color get iconPrimary => brightness == Brightness.dark ? AppColors.darkIconPrimary : AppColors.lightIconPrimary;
  Color get iconSecondary =>
      brightness == Brightness.dark ? AppColors.darkIconSecondary : AppColors.lightIconSecondary;
  Color get iconMuted => brightness == Brightness.dark ? AppColors.darkIconMuted : AppColors.lightIconMuted;
}
