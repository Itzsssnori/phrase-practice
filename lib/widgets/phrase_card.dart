import 'package:material_ui/material_ui.dart';
import '../models/language.dart';
import '../models/phrase.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_auth_scope.dart';
import 'app_favorite_button.dart';
import 'app_settings_scope.dart';
import 'app_user_phrase_scope.dart';
import 'localized_phrase_text.dart';
import 'require_sign_in.dart';

/// Minimalist, approachable phrase card prioritizing legibility and context.
///
/// Displays target-language translation as the main text, native-language phrase
/// below it, and pronunciation in small italic text.
class PhraseCard extends StatefulWidget {
  final Phrase phrase;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onFavoriteToggle;
  final String? targetLanguageCode;
  final String? nativeLanguageCode;
  final bool showCategory;

  const PhraseCard({
    super.key,
    required this.phrase,
    this.onTap,
    this.onFavoriteToggle,
    this.targetLanguageCode,
    this.nativeLanguageCode,
    this.showCategory = true,
  });

  @override
  State<PhraseCard> createState() => _PhraseCardState();
}

class _PhraseCardState extends State<PhraseCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Read active language codes from settings scope if not explicitly passed
    final settings = AppSettingsScope.maybeOf(context);
    final targetCode = widget.targetLanguageCode ?? settings?.targetLanguageCode ?? 'es';
    final nativeCode = widget.nativeLanguageCode ?? settings?.nativeLanguageCode ?? 'en';

    final userPhraseCtrl = AppUserPhraseScope.maybeOf(context);
    final isFavorite = userPhraseCtrl?.isFavorite(widget.phrase.id) ?? widget.phrase.isFavorite;
    final isLearned = userPhraseCtrl?.isLearned(widget.phrase.id, targetCode) ?? false;

    // Resolve target and native translations
    final targetTrans = widget.phrase.translationFor(targetCode);
    final nativeTrans = widget.phrase.translationFor(nativeCode);

    final mainText = targetTrans?.text ?? widget.phrase.translatedText;
    final subText = nativeTrans?.text ?? widget.phrase.originalText;
    final pronunciation = targetTrans?.pronunciation ?? widget.phrase.phonetic;
    // Notes explain meaning — always show in the native language.
    final note = nativeTrans?.meaningNote ?? widget.phrase.contextNote;

    return Semantics(
      button: true,
      label: 'Phrase: $mainText. Translation: $subText. Tap to study.',
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeInOut,
        child: Container(
          width: double.infinity,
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
                    // Top Row: Category Chip on left (if showCategory), Actions on top-right
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (widget.showCategory)
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.only(right: AppSpacing.sm),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  widget.phrase.categoryId.toUpperCase(),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                    color: theme.colorScheme.onPrimaryContainer,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isLearned) ...[
                              Tooltip(
                                message: 'Learned in ${targetCode.toUpperCase()}',
                                child: Semantics(
                                  label: 'Learned',
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primaryContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.check_rounded,
                                      size: 13,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                            ],
                            AppFavoriteButton(
                              isFavorite: isFavorite,
                              onToggle: (fav) async {
                                if (widget.onFavoriteToggle != null) {
                                  widget.onFavoriteToggle!(fav);
                                  return;
                                }
                                if (userPhraseCtrl != null) {
                                  final auth = AppAuthScope.maybeOf(context);
                                  if (auth == null || !auth.isSignedIn) {
                                    final signedIn = await requireSignIn(context);
                                    if (!signedIn) return;
                                  }
                                  final wasFav = userPhraseCtrl.isFavorite(widget.phrase.id);
                                  final res = await userPhraseCtrl.toggleFavorite(widget.phrase.id);
                                  if (!context.mounted) return;
                                  if (res.isError) {
                                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(res.errorMessageOrNull ?? 'Could not update favorite.'),
                                        backgroundColor: Theme.of(context).colorScheme.error,
                                      ),
                                    );
                                  } else if (wasFav && res.isSuccess) {
                                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text('Removed from favorites'),
                                        duration: const Duration(seconds: 4),
                                        persist: false,
                                        action: SnackBarAction(
                                          label: 'Undo',
                                          onPressed: () {
                                            if (!userPhraseCtrl.isFavorite(widget.phrase.id)) {
                                              userPhraseCtrl.toggleFavorite(widget.phrase.id);
                                            }
                                          },
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Main Text: Target Language Translation (largest focus) + subtle chevron
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: LocalizedPhraseText(
                            mainText,
                            languageCode: targetCode,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: theme.colorScheme.primary.withValues(alpha: 0.60),
                        ),
                      ],
                    ),

                    // Sub Text: Native Language Phrase
                    if (subText.isNotEmpty && subText != mainText) ...[
                      const SizedBox(height: AppSpacing.xs),
                      LocalizedPhraseText(
                        subText,
                        languageCode: nativeCode,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: theme.colorScheme.onSurface,
                          height: 1.35,
                        ),
                      ),
                    ],

                    // Pronunciation in small text labeled with target language's pronunciationSystem
                    if (pronunciation != null && pronunciation.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(
                            Icons.record_voice_over_outlined,
                            size: 13,
                            color: theme.colorScheme.primary.withValues(alpha: 0.75),
                          ),
                          Text(
                            '${Language.defaultPronunciationSystemFor(targetCode)}:',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                              fontSize: 11.0,
                            ),
                          ),
                          Text(
                            pronunciation,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 12.0,
                            ),
                            softWrap: true,
                          ),
                        ],
                      ),
                    ],

                    // Meaning / Context Note if available
                    if (note != null && note.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer
                              .withValues(alpha: isDark ? 0.28 : 0.45),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: Icon(
                                Icons.lightbulb_outline_rounded,
                                size: 14,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                note,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 12.0,
                                  color: theme.colorScheme.onSurfaceVariant,
                                  height: 1.35,
                                ),
                                softWrap: true,
                              ),
                            ),
                          ],
                        ),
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
