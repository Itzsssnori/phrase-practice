import 'dart:math';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../models/category.dart';
import '../models/language.dart';
import '../models/phrase.dart';
import '../services/browse_data_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_message.dart';
import '../widgets/app_favorite_button.dart';
import '../widgets/app_loading_indicator.dart';
import '../widgets/app_search_bar.dart';
import '../widgets/app_settings_scope.dart';
import '../widgets/app_auth_scope.dart';
import '../widgets/app_user_phrase_scope.dart';
import '../widgets/localized_phrase_text.dart';
import '../widgets/phrase_card.dart';
import '../widgets/require_sign_in.dart';

/// Main home screen focusing on daily study focus, search, language context,
/// and categorized phrase browsing.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _browseService = BrowseDataService.instance;

  bool _isLoading = true;
  bool _initialLoadStarted = false;
  String? _errorMessage;
  List<Language> _languages = [];
  List<Category> _categories = [];
  List<Phrase> _allPhrases = [];
  Phrase? _dailyPhrase;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialLoadStarted) {
      _initialLoadStarted = true;
      _loadData();
    }
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final settings = AppSettingsScope.maybeOf(context);
    final nativeCode = settings?.nativeLanguageCode ?? 'en';

    // 1. Load active languages
    final langResult = await _browseService.getLanguages(forceRefresh: forceRefresh);
    if (langResult.isError) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = langResult.errorMessageOrNull ?? 'Failed to load languages.';
        });
      }
      return;
    }
    _languages = langResult.dataOrNull ?? [];

    // 2. Load categories
    final catResult = await _browseService.getCategories(nativeCode, forceRefresh: forceRefresh);
    if (catResult.isError) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = catResult.errorMessageOrNull ?? 'Failed to load categories.';
        });
      }
      return;
    }
    _categories = catResult.dataOrNull ?? [];

    // 3. Load phrases to select the daily focus phrase
    final phraseResult = await _browseService.getAllPhrases(forceRefresh: forceRefresh);
    if (phraseResult.isSuccess && phraseResult.dataOrNull != null) {
      _allPhrases = phraseResult.dataOrNull!;
      _pickDailyPhrase();
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  /// Deterministically picks a daily phrase from the loaded phrase collection
  /// using the current date as a seed so it remains consistent throughout the day.
  void _pickDailyPhrase() {
    if (_allPhrases.isEmpty) return;
    final now = DateTime.now();
    final daySeed = now.year * 10000 + now.month * 100 + now.day;
    final index = Random(daySeed).nextInt(_allPhrases.length);
    _dailyPhrase = _allPhrases[index];
  }

  Language _findLanguage(String code, String fallback) {
    return _languages.firstWhere(
      (l) => l.code == code,
      orElse: () => _languages.firstWhere(
        (l) => l.code == fallback,
        orElse: () => Language(code: code, name: code, nativeName: code),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final settings = AppSettingsScope.of(context);
    final nativeLang = _findLanguage(settings.nativeLanguageCode, 'en');
    final targetLang = _findLanguage(settings.targetLanguageCode, 'es');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Phrase Practice',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadData(forceRefresh: true),
          child: _buildBody(theme, isDark, nativeLang, targetLang),
        ),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    bool isDark,
    Language nativeLang,
    Language targetLang,
  ) {
    if (_isLoading) {
      return const Center(child: AppLoadingIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: AppErrorMessage(
            title: 'Unable to Load Data',
            message: _errorMessage!,
            retryLabel: 'Try Again',
            onRetry: () => _loadData(forceRefresh: true),
          ),
        ),
      );
    }

    final nativeCode = nativeLang.code;
    final targetCode = targetLang.code;

    final auth = AppAuthScope.maybeOf(context);
    final userPhraseCtrl = AppUserPhraseScope.maybeOf(context);
    final isSignedIn = auth != null && auth.isSignedIn;

    final recentPhrases = <Phrase>[];
    if (isSignedIn && userPhraseCtrl != null && userPhraseCtrl.recentPhraseIds.isNotEmpty) {
      final phraseMap = {for (final p in _allPhrases) if (p.isActive) p.id: p};
      for (final id in userPhraseCtrl.recentPhraseIds) {
        final phrase = phraseMap[id];
        if (phrase != null) {
          recentPhrases.add(phrase);
          if (recentPhrases.length >= 5) break;
        }
      }
    }

    final rawDisplayName = auth?.displayName?.trim();
    final emailPrefix = isSignedIn && auth.email != null
        ? auth.email!.split('@').first.trim()
        : null;
    final displayName = (rawDisplayName != null && rawDisplayName.isNotEmpty)
        ? rawDisplayName
        : emailPrefix;
    final greeting = (displayName != null && displayName.isNotEmpty)
        ? 'Hello $displayName,'
        : 'Ready to practice,';

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Atmospheric Iris-Lavender Greeting Card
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
                            Text(
                              greeting,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.90),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Continue ${targetLang.name}!',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Build your confidence one phrase at a time.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w500,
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
                          Icons.waving_hand_rounded,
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

          // 2. Search Bar (navigates to real search screen)
          Semantics(
            button: true,
            label: 'Search phrases in ${targetLang.name} or ${nativeLang.name}',
            child: InkWell(
              onTap: () => context.push('/search'),
              borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
              child: IgnorePointer(
                child: AppSearchBar(
                  hintText: 'Search in ${targetLang.name} or ${nativeLang.name}...',
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // 3. Featured Daily Phrase (only shown if a real phrase was loaded)
          if (_dailyPhrase != null) ...[
            _buildDailyPhraseCard(theme, isDark, nativeCode, targetCode),
            const SizedBox(height: AppSpacing.lg),
          ],

          // 4. Continue Studying (only for signed-in users with history, max 5)
          if (isSignedIn && recentPhrases.isNotEmpty) ...[
            _buildRecentPhrasesSection(theme, isDark, nativeCode, targetCode, recentPhrases),
            const SizedBox(height: AppSpacing.lg),
          ],

          // 5. Practice by Category (compact 2-per-row grid of real categories)
          _buildCategorySection(theme, isDark, nativeCode, targetCode, isSignedIn, userPhraseCtrl),
          const SizedBox(height: AppSpacing.xl),

          // 6. Favorites (directly below the list or grid of categories)
          _buildFavoritesSection(theme, isDark, nativeCode, targetCode, auth, userPhraseCtrl, isSignedIn),

          const SizedBox(height: AppSpacing.xl),

          // 7. Translate a phrase entry point (below Favorites so existing layout is untouched)
          _buildTranslatorEntryCard(theme, isDark, nativeLang, targetLang),

          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  // ─── Featured Daily Phrase ────────────────────────────────────────────

  Widget _buildDailyPhraseCard(
    ThemeData theme,
    bool isDark,
    String nativeCode,
    String targetCode,
  ) {
    final phrase = _dailyPhrase!;
    final targetTranslation = phrase.translationFor(targetCode);
    final nativeTranslation = phrase.translationFor(nativeCode);
    final categoryName = _categories
        .where((c) => c.id == phrase.categoryId)
        .map((c) => c.nameFor(nativeCode).toUpperCase())
        .firstOrNull;

    final tint = AppColors.getCategoryTintById(phrase.categoryId, isDark);

    final userPhraseCtrl = AppUserPhraseScope.maybeOf(context);
    final isFav = userPhraseCtrl?.isFavorite(phrase.id) ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FEATURED DAILY PHRASE',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.primaryContainer
                    .withValues(alpha: isDark ? 0.35 : 0.42),
                theme.colorScheme.surface,
              ],
              stops: const [0.0, 0.55],
            ),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.65),
              width: 1,
            ),
            boxShadow: AppColors.cardShadow(isDark),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => context.push(
                '/phrase-study/${phrase.id}?category=${phrase.categoryId}',
              ),
              borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row: Category badge and Favorite icon
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (categoryName != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: tint.background,
                              borderRadius: BorderRadius.circular(AppSpacing.xs),
                            ),
                            child: Text(
                              categoryName,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: tint.foreground,
                                letterSpacing: 0.5,
                                fontSize: 10,
                              ),
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        AppFavoriteButton(
                          isFavorite: isFav,
                          onToggle: (_) async {
                            if (userPhraseCtrl != null) {
                              final auth = AppAuthScope.maybeOf(context);
                              if (auth == null || !auth.isSignedIn) {
                                final signedIn = await requireSignIn(context);
                                if (!signedIn) return;
                              }
                              await userPhraseCtrl.toggleFavorite(phrase.id);
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Target language phrase (large)
                    if (targetTranslation != null)
                      LocalizedPhraseText(
                        targetTranslation.text,
                        languageCode: targetCode,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                          height: 1.3,
                        ),
                      ),
                    if (targetTranslation?.pronunciation != null &&
                        targetTranslation!.pronunciation!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${Language.defaultPronunciationSystemFor(targetCode)}:',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            targetTranslation.pronunciation!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),

                    // Native language translation
                    if (nativeTranslation != null)
                      LocalizedPhraseText(
                        '"${nativeTranslation.text}"',
                        languageCode: nativeCode,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                      ),

                    // Usage note
                    if (nativeTranslation?.meaningNote != null &&
                        nativeTranslation!.meaningNote!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        nativeTranslation.meaningNote!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],

                    const SizedBox(height: AppSpacing.md),

                    // Bottom row: "View phrase details →"
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'View phrase details →',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Continue Studying Section ────────────────────────────────────────

  Widget _buildRecentPhrasesSection(
    ThemeData theme,
    bool isDark,
    String nativeCode,
    String targetCode,
    List<Phrase> recentPhrases,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CONTINUE STUDYING',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: recentPhrases.length,
          separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final phrase = recentPhrases[index];
            final targetTrans = phrase.translationFor(targetCode);
            final nativeTrans = phrase.translationFor(nativeCode);
            final mainText = targetTrans?.text ?? phrase.translatedText;
            final subText = nativeTrans?.text ?? phrase.originalText;
            final tint = AppColors.getCategoryTintById(phrase.categoryId, isDark);

            return Material(
              color: theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                side: BorderSide(color: theme.dividerColor),
              ),
              child: InkWell(
                onTap: () => context.push(
                  '/phrase-study/${phrase.id}?category=${phrase.categoryId}',
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: tint.background,
                          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                        ),
                        child: Text(
                          phrase.categoryId.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: tint.foreground,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mainText,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (subText.isNotEmpty && subText != mainText) ...[
                              const SizedBox(height: 2),
                              Text(
                                subText,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ─── Favorites Section ───────────────────────────────────────────────

  Widget _buildFavoritesSection(
    ThemeData theme,
    bool isDark,
    String nativeCode,
    String targetCode,
    dynamic auth,
    dynamic userPhraseCtrl,
    bool isSignedIn,
  ) {
    final headingStyle = theme.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 0.8,
      color: theme.colorScheme.onSurfaceVariant,
    );

    Widget buildHeading({bool showSeeAll = false}) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text('FAVORITES', style: headingStyle)),
          if (showSeeAll)
            Semantics(
              button: true,
              label: 'See all favorites',
              child: GestureDetector(
                onTap: () => context.push('/favorites'),
                child: Text(
                  'See all',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    // --- Guest ---
    if (!isSignedIn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeading(),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            label: 'Sign in to save favorite phrases',
            child: Material(
              color: theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                side: BorderSide(color: theme.dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Icon(
                      Icons.favorite_border_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                      size: AppSpacing.iconMd,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Sign in to save phrases',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    FilledButton(
                      onPressed: () async => requireSignIn(context),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Sign In'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    // --- Signed in: loading ---
    if (userPhraseCtrl != null && (userPhraseCtrl.isLoading as bool) == true) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeading(),
          const SizedBox(height: AppSpacing.sm),
          const Center(child: AppLoadingIndicator()),
        ],
      );
    }

    // --- Signed in: error ---
    if (userPhraseCtrl != null && (userPhraseCtrl.errorMessage as String?) != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeading(),
          const SizedBox(height: AppSpacing.sm),
          AppErrorMessage(
            title: 'Could not load favorites',
            message: userPhraseCtrl.errorMessage as String,
            retryLabel: 'Retry',
            onRetry: () {
              final uid = (auth?.user?.uid) as String?;
              if (uid != null) {
                (userPhraseCtrl).loadForUser(uid);
              }
            },
          ),
        ],
      );
    }

    // Resolve only 1 most-recently-added favorite from loaded phrases
    final phraseMap = {for (final p in _allPhrases) if (p.isActive) p.id: p};
    final favIds = userPhraseCtrl != null
        ? (userPhraseCtrl.favoritePhraseIds as List<String>)
        : const <String>[];
    final favPhrases = <Phrase>[];
    for (final id in favIds) {
      final p = phraseMap[id];
      if (p != null) {
        favPhrases.add(p);
        break;
      }
    }

    // --- Signed in: empty ---
    if (favPhrases.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeading(),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            label: 'No favorites yet. Tap the heart on any phrase to save it here.',
            child: Material(
              color: theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                side: BorderSide(color: theme.dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.favorite_border_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                      size: AppSpacing.iconMd,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Flexible(
                      child: Text(
                        'Tap the heart on any phrase to save it here',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    // --- Signed in: populated (up to 5) ---
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildHeading(showSeeAll: true),
        const SizedBox(height: AppSpacing.md),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: favPhrases.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            final phrase = favPhrases[index];
            return PhraseCard(
              phrase: phrase,
              targetLanguageCode: targetCode,
              nativeLanguageCode: nativeCode,
              onTap: () => context.push(
                '/phrase-study/${phrase.id}?category=${phrase.categoryId}',
              ),
            );
          },
        ),
      ],
    );
  }

  // ─── Compact Category Grid ────────────────────────────────────────────

  Widget _buildCategorySection(
    ThemeData theme,
    bool isDark,
    String nativeCode,
    String targetCode,
    bool isSignedIn,
    dynamic userPhraseCtrl,
  ) {
    final homeCategories = Category.selectForHome(_categories, maxCount: 6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'PRACTICE BY CATEGORY',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (homeCategories.isNotEmpty)
              GestureDetector(
                onTap: () => context.go('/categories'),
                child: Text(
                  'See all',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        if (homeCategories.isEmpty)
          const AppEmptyState(
            icon: Icons.folder_open_rounded,
            title: 'No Categories',
            message: 'Check back soon for curated phrase categories.',
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              // Single column on extreme text scales to prevent overflow
              final crossAxisCount = textScale >= 1.5 ? 1 : (constraints.maxWidth > 600 ? 3 : 2);
              final spacing = AppSpacing.md;
              final tileHeight = crossAxisCount == 1
                  ? 112.0 * textScale.clamp(1.0, 2.0)
                  : 140.0 * textScale.clamp(1.0, 1.5);

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing,
                  mainAxisExtent: tileHeight,
                ),
                itemCount: homeCategories.length,
                itemBuilder: (context, index) {
                  final cat = homeCategories[index];
                  final learnedCount = isSignedIn && userPhraseCtrl != null
                      ? userPhraseCtrl.getLearnedCountForCategory(cat.id, _allPhrases, targetCode) as int
                      : null;

                  return _CompactCategoryTile(
                    category: cat,
                    nativeCode: nativeCode,
                    isDark: isDark,
                    colorIndex: index,
                    learnedCount: learnedCount,
                    onTap: () => context.push('/categories/${cat.id}'),
                  );
                },
              );
            },
          ),
      ],
    );
  }

  Widget _buildTranslatorEntryCard(
    ThemeData theme,
    bool isDark,
    Language nativeLang,
    Language targetLang,
  ) {
    return Semantics(
      button: true,
      label: 'Translate a phrase from ${nativeLang.name} to ${targetLang.name}',
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          side: BorderSide(
            color: theme.dividerColor,
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/translator'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                  ),
                  child: Icon(
                    Icons.translate_rounded,
                    color: theme.colorScheme.onPrimaryContainer,
                    size: AppSpacing.iconMd,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Translate a phrase',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Get a ${targetLang.name} translation, pronunciation, and example',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        softWrap: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Compact category tile for the Home 2×N grid
// ═══════════════════════════════════════════════════════════════════════════

class _CompactCategoryTile extends StatelessWidget {
  final Category category;
  final String nativeCode;
  final bool isDark;
  final int colorIndex;
  final int? learnedCount;
  final VoidCallback? onTap;

  const _CompactCategoryTile({
    required this.category,
    required this.nativeCode,
    required this.isDark,
    required this.colorIndex,
    this.learnedCount,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = AppSettingsScope.maybeOf(context);
    final effectiveNativeCode = settings?.nativeLanguageCode ?? nativeCode;
    final title = category.nameFor(effectiveNativeCode);

    final progressText = learnedCount != null
        ? '$learnedCount of ${category.phraseCount} learned'
        : '${category.phraseCount} phrases';

    return Semantics(
      button: true,
      label: '$title, $progressText',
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
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
            hoverColor: theme.colorScheme.primaryContainer
                .withValues(alpha: isDark ? 0.20 : 0.35),
            highlightColor: theme.colorScheme.primaryContainer
                .withValues(alpha: isDark ? 0.30 : 0.50),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                    ),
                    child: Icon(
                      category.icon,
                      color: theme.colorScheme.onPrimaryContainer,
                      size: AppSpacing.iconMd,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    title,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    progressText,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
