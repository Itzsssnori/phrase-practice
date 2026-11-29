import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Design tokens matching the clean white + soft top-left lavender circle,
/// pill-outlined inputs, and vivid purple pill CTA aesthetic.
class AuthDesignTokens {
  AuthDesignTokens._();

  static const double cardRadius = 24.0;
  static const double pillRadius = 30.0;

  static const Color lightViolet = Color(0xFF9353D3);
  static const Color lightVioletSoft = Color(0xFFD8B4FE);
  static const Color lightVioletMist = Color(0xFFE9D5FF);
  static const Color darkViolet = Color(0xFF8B6EFF);

  static const Color lightInputBorder = Color(0xFFD1D5DB);
  static const Color lightMutedText = Color(0xFF6B7280);

  static List<BoxShadow> cardShadow(bool isDark) {
    return [
      BoxShadow(
        color: (isDark ? Colors.black : const Color(0xFF6D4AFF))
            .withValues(alpha: isDark ? 0.35 : 0.08),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ];
  }
}

/// Soft top-left lavender-purple circular gradient glow used as the signature
/// header backdrop on auth screens, profile card, and logout dialog.
class AuthTopLavenderBlob extends StatelessWidget {
  final double size;

  const AuthTopLavenderBlob({
    super.key,
    this.size = 320,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topColor = isDark
        ? AppColors.darkPrimary.withValues(alpha: 0.28)
        : const Color(0xFFD6B4FC).withValues(alpha: 0.65);
    final midColor = isDark
        ? AppColors.darkPrimary.withValues(alpha: 0.10)
        : const Color(0xFFEDE0FE).withValues(alpha: 0.45);
    final endColor = isDark
        ? AppColors.darkBackground.withValues(alpha: 0.0)
        : Colors.white.withValues(alpha: 0.0);

    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topColor, midColor, endColor],
            stops: const [0.0, 0.55, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Pill-shaped outlined input field matching the reference screenshot.
class AuthMinimalField extends StatelessWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hintText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final String? Function(String?)? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;

  const AuthMinimalField({
    super.key,
    this.controller,
    this.focusNode,
    required this.hintText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onFieldSubmitted,
    this.autofillHints,
    this.enabled = true,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor =
        isDark ? AppColors.darkBorder : AuthDesignTokens.lightInputBorder;
    final focusColor =
        isDark ? AuthDesignTokens.darkViolet : AuthDesignTokens.lightViolet;
    final hintColor =
        isDark ? AppColors.darkTextTertiary : const Color(0xFF9CA3AF);

    const pillRadius = BorderRadius.all(
      Radius.circular(AuthDesignTokens.pillRadius),
    );

    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      autofillHints: autofillHints,
      enabled: enabled,
      validator: validator,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: isDark ? AppColors.darkText : const Color(0xFF111827),
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: theme.textTheme.bodyMedium?.copyWith(
          color: hintColor,
          fontSize: 14,
        ),
        filled: true,
        fillColor: isDark ? AppColors.darkCard : Colors.white,
        prefixIcon: prefixIcon != null
            ? Padding(
                padding: const EdgeInsets.only(left: 16, right: 8),
                child: IconTheme(
                  data: IconThemeData(color: hintColor, size: 19),
                  child: prefixIcon!,
                ),
              )
            : null,
        prefixIconConstraints: const BoxConstraints(
          minWidth: 42,
          minHeight: 42,
        ),
        suffixIcon: suffixIcon,
        contentPadding: EdgeInsets.symmetric(
          horizontal: prefixIcon != null ? 12 : 20,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: pillRadius,
          borderSide: BorderSide(color: borderColor, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: pillRadius,
          borderSide: BorderSide(color: borderColor, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: pillRadius,
          borderSide: BorderSide(color: focusColor, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: pillRadius,
          borderSide: BorderSide(color: theme.colorScheme.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: pillRadius,
          borderSide: BorderSide(color: theme.colorScheme.error, width: 1.6),
        ),
      ),
    );
  }
}

/// Purple pill CTA button with trailing icon matching the reference screenshot.
class AuthActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData icon;

  const AuthActionButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon = Icons.login_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor =
        isDark ? AuthDesignTokens.darkViolet : AuthDesignTokens.lightViolet;

    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: bgColor,
        foregroundColor: Colors.white,
        minimumSize: const Size(132, 46),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AuthDesignTokens.pillRadius),
        ),
        textStyle: theme.textTheme.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label),
                const SizedBox(width: 8),
                Icon(icon, size: 18),
              ],
            ),
    );
  }
}

/// Inline validation/auth error banner styled with pill-friendly rounded corners.
class AuthErrorBanner extends StatelessWidget {
  final String message;

  const AuthErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkErrorBackground
            : AppColors.lightErrorBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.error),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: theme.colorScheme.error,
            size: 18,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
