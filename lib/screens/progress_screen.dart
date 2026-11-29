import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../models/category.dart';
import '../models/language.dart';
import '../models/phrase.dart';
import '../models/quiz_attempt.dart';
import '../services/browse_data_service.dart';
import '../services/progress_calculator.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_auth_scope.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_message.dart';
import '../widgets/app_loading_indicator.dart';
import '../widgets/app_primary_button.dart';
import '../widgets/app_progress_scope.dart';
import '../widgets/app_secondary_button.dart';
import '../widgets/app_settings_scope.dart';
import '../widgets/app_user_phrase_scope.dart';
import '../widgets/phrase_card.dart';

/// Progress overview screen displaying real per-language learning progress,
/// category breakdown, recent quiz results (from up to the last 20 attempts),
/// and recently studied phrases.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final _browseService = BrowseDataService.instance;

  bool _isLoadingCatalog = true;
  String? _catalogError;
  List<Category> _categories = const [];
  List<Phrase> _allPhrases = const [];
  List<Language> _languages = const [];
  String? _requestedUid;

  String? _loadedNativeLang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nativeCode = AppSettingsScope.of(context).nativeLanguageCode;
    if (_loadedNativeLang != nativeCode) {
      _loadedNativeLang = nativeCode;
      _loadCatalog(nativeLanguageCode: nativeCode);
    }
  }

  Future<void> _loadCatalog({
    String? nativeLanguageCode,
    bool forceRefresh = false,
  }) async {
    final nativeCode = nativeLanguageCode ?? _loadedNativeLang ?? 'en';
    setState(() {
      _isLoadingCatalog = true;
      _catalogError = null;
    });

    final results = await Future.wait([
      _browseService.getCategories(nativeCode, forceRefresh: forceRefresh),
      _browseService.getAllPhrases(forceRefresh: forceRefresh),
      _browseService.getLanguages(forceRefresh: forceRefresh),
    ]);

    if (!mounted) return;

    final catRes = results[0];
    final phraseRes = results[1];
    final langRes = results[2];

    if (catRes.isError || phraseRes.isError) {
      setState(() {
        _isLoadingCatalog = false;
        _catalogError =
            catRes.errorMessageOrNull ?? phraseRes.errorMessageOrNull ?? 'Could not load study data.';
      });
      return;
    }

    setState(() {
      _categories = (catRes.dataOrNull as List<Category>?) ?? const [];
      _allPhrases = (phraseRes.dataOrNull as List<Phrase>?) ?? const [];
      _languages = (langRes.dataOrNull as List<Language>?) ?? const [];
      _isLoadingCatalog = false;
    });
  }

  String _languageName(String code) {
    for (final lang in _languages) {
      if (lang.code == code) return lang.name;
    }
    return code.toUpperCase();
  }

  String _categoryName(String? categoryId, String nativeCode) {
    if (categoryId == null || categoryId.isEmpty) return 'All';
    for (final cat in _categories) {
      if (cat.id == categoryId) return cat.nameFor(nativeCode);
    }
    return categoryId;
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkText : AppColors.lightText;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final auth = AppAuthScope.of(context);
    final settings = AppSettingsScope.of(context);
    final userPhrases = AppUserPhraseScope.maybeOf(context);
    final progressCtrl = AppProgressScope.maybeOf(context);

    // 1. Auth loading
    if (auth.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Your Progress')),
        body: const Center(child: AppLoadingIndicator()),
      );
    }

    // 2. Guest state
    if (!auth.isSignedIn || auth.user == null) {
      _requestedUid = null;
      return Scaffold(
        appBar: AppBar(title: const Text('Your Progress')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkPrimaryContainer
                            : AppColors.lightPrimaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.trending_up_rounded,
                        size: AppSpacing.iconLg,
                        color: isDark
                            ? AppColors.darkOnPrimaryContainer
                            : AppColors.lightOnPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Track Your Progress',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Sign in or create an account to see how many phrases you have learned, track category progress, and review your quiz scores.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: secondaryText,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      width: double.infinity,
                      child: AppPrimaryButton(
                        label: 'Sign In',
                        onPressed: () => context.push('/login'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: AppSecondaryButton(
                        label: 'Create Account',
                        onPressed: () => context.push('/register'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Trigger lazy one-time load of last 20 quiz attempts for this signed-in user
    final uid = auth.user!.uid;
    if (progressCtrl != null && _requestedUid != uid) {
      _requestedUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          progressCtrl.ensureLoaded(uid);
        }
      });
    }

    // 3. Initial loading state
    final isUserPhrasesLoading = userPhrases?.isLoading ?? false;
    final isAttemptsInitialLoading =
        progressCtrl != null && progressCtrl.isLoading && !progressCtrl.hasLoaded;
    if (_isLoadingCatalog || isUserPhrasesLoading || isAttemptsInitialLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Your Progress')),
        body: const Center(child: AppLoadingIndicator()),
      );
    }

    // 4. Fatal catalog or user-phrase error state with retry
    if (_catalogError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Your Progress')),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: AppErrorMessage(
                title: 'Could Not Load Progress',
                message: _catalogError!,
                retryLabel: 'Try Again',
                onRetry: () {
                  _loadCatalog(forceRefresh: true);
                  progressCtrl?.loadForUser(uid, force: true);
                },
              ),
            ),
          ),
        ),
      );
    }

    if (userPhrases != null && userPhrases.errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Your Progress')),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: AppErrorMessage(
                title: 'Could Not Load Study Progress',
                message: userPhrases.errorMessage!,
                retryLabel: 'Try Again',
                onRetry: () {
                  userPhrases.loadForUser(uid);
                  progressCtrl?.loadForUser(uid, force: true);
                },
              ),
            ),
          ),
        ),
      );
    }

    final nativeCode = settings.nativeLanguageCode;
    final targetCode = settings.targetLanguageCode;
    final targetLangName = _languageName(targetCode);

    bool isLearnedFn(String phraseId, String lang) =>
        userPhrases?.isLearned(phraseId, lang) ?? false;

    final overview = ProgressCalculator.computeLanguageProgress(
      allPhrases: _allPhrases,
      targetLanguageCode: targetCode,
      isLearned: isLearnedFn,
    );

    final categoryItems = ProgressCalculator.computeCategoryProgress(
      categories: _categories,
      allPhrases: _allPhrases,
      targetLanguageCode: targetCode,
      isLearned: isLearnedFn,
    );

    final quizStats = progressCtrl?.quizStats ??
        ProgressCalculator.computeQuizStats(const []);
    final quizError = progressCtrl?.errorMessage;

    // Resolve recently studied phrases from in-memory catalog
    final phraseById = <String, Phrase>{
      for (final p in _allPhrases) p.id: p,
    };
    final recentPhrases = <Phrase>[];
    if (userPhrases != null) {
      for (final id in userPhrases.recentPhraseIds) {
        final p = phraseById[id];
        if (p != null) recentPhrases.add(p);
      }
    }

    final isCompletelyEmpty = overview.learnedCount == 0 &&
        quizStats.quizzesTaken == 0 &&
        quizError == null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Progress'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          children: [
            if (isCompletelyEmpty) ...[
              AppEmptyState(
                icon: Icons.auto_stories_outlined,
                title: 'No Progress Yet',
                message:
                    'Mark phrases as learned while studying $targetLangName, or take a practice quiz to see your progress here.',
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.center,
                children: [
                  AppPrimaryButton(
                    label: 'Browse Phrases',
                    icon: Icons.menu_book_rounded,
                    onPressed: () => context.go('/categories'),
                  ),
                  AppSecondaryButton(
                    label: 'Take a Quiz',
                    icon: Icons.quiz_outlined,
                    onPressed: () => context.go('/quiz'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
            ] else ...[
              // --- 1. Overview Hero Card ---
              _OverviewHeroCard(
                targetLangName: targetLangName,
                learnedCount: overview.learnedCount,
                totalCount: overview.totalCount,
                percentage: overview.percentage,
                ratio: overview.ratio,
              ),
              const SizedBox(height: AppSpacing.xl),

              // --- 2. By Category Section ---
              if (categoryItems.isNotEmpty) ...[
                _buildSectionHeader(theme, primaryText, 'By Category'),
                const SizedBox(height: AppSpacing.sm),
                for (var i = 0; i < categoryItems.length; i++) ...[
                  _CategoryProgressRow(
                    name: categoryItems[i].category.nameFor(nativeCode),
                    learned: categoryItems[i].learnedCount,
                    total: categoryItems[i].totalCount,
                    ratio: categoryItems[i].ratio,
                  ),
                  if (i < categoryItems.length - 1)
                    const SizedBox(height: AppSpacing.sm),
                ],
                const SizedBox(height: AppSpacing.xl),
              ],

              // --- 3. Quiz Results Section ---
              _buildSectionHeader(theme, primaryText, 'Quiz Results'),
              const SizedBox(height: 2),
              Text(
                'Based on your last ${quizStats.windowLimit} quizzes',
                style: theme.textTheme.bodySmall?.copyWith(color: secondaryText),
              ),
              const SizedBox(height: AppSpacing.sm),

              if (quizError != null)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: _cardDecoration(theme, isDark),
                  child: AppErrorMessage(
                    title: 'Could Not Load Quiz Results',
                    message: quizError,
                    retryLabel: 'Retry',
                    onRetry: () => progressCtrl?.loadForUser(uid, force: true),
                  ),
                )
              else if (quizStats.quizzesTaken == 0)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: _cardDecoration(theme, isDark),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No quizzes taken yet.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Complete a practice quiz to see your scores and history here.',
                        style: theme.textTheme.bodySmall?.copyWith(color: secondaryText),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppSecondaryButton(
                        label: 'Start a Quiz',
                        icon: Icons.quiz_outlined,
                        onPressed: () => context.go('/quiz'),
                      ),
                    ],
                  ),
                )
              else ...[
                // Summary stats row (responsive Wrap so narrow widths & 1.5x scale never overflow)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = (constraints.maxWidth - (AppSpacing.sm * 2)) / 3;
                    final useColumn = cardWidth < 96;
                    final statsCards = [
                      _QuizMetricTile(
                        label: 'Quizzes',
                        value: '${quizStats.quizzesTaken}',
                      ),
                      _QuizMetricTile(
                        label: 'Average',
                        value: '${quizStats.averagePercentRounded}%',
                      ),
                      _QuizMetricTile(
                        label: 'Best',
                        value: '${quizStats.bestPercentRounded}%',
                      ),
                    ];

                    if (useColumn) {
                      return Column(
                        children: [
                          for (var i = 0; i < statsCards.length; i++) ...[
                            SizedBox(width: double.infinity, child: statsCards[i]),
                            if (i < statsCards.length - 1)
                              const SizedBox(height: AppSpacing.sm),
                          ],
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(child: statsCards[0]),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: statsCards[1]),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: statsCards[2]),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                // Last 10 attempts list
                Container(
                  decoration: _cardDecoration(theme, isDark),
                  child: Column(
                    children: [
                      for (var i = 0; i < quizStats.recentAttempts.length; i++) ...[
                        _AttemptRow(
                          attempt: quizStats.recentAttempts[i],
                          dateLabel: _formatDate(quizStats.recentAttempts[i].takenAt),
                          categoryLabel: _categoryName(
                            quizStats.recentAttempts[i].categoryId,
                            nativeCode,
                          ),
                        ),
                        if (i < quizStats.recentAttempts.length - 1)
                          Divider(
                            height: 1,
                            color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
                          ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
            ],

            // --- 4. Recently Studied Section (hidden when empty) ---
            if (recentPhrases.isNotEmpty) ...[
              Semantics(
                header: true,
                child: Text(
                  'Recently Studied',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (var i = 0; i < recentPhrases.length; i++) ...[
                PhraseCard(
                  phrase: recentPhrases[i],
                  onTap: () {
                    final p = recentPhrases[i];
                    context.push('/phrase-study/${p.id}?category=${p.categoryId}');
                  },
                ),
                if (i < recentPhrases.length - 1)
                  const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration(ThemeData theme, bool isDark) {
    return BoxDecoration(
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
        color: theme.colorScheme.primary.withValues(alpha: isDark ? 0.20 : 0.14),
        width: 1,
      ),
      boxShadow: AppColors.cardShadow(isDark),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, Color textColor, String title) {
    return Semantics(
      header: true,
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryProgressRow extends StatelessWidget {
  final String name;
  final int learned;
  final int total;
  final double ratio;

  const _CategoryProgressRow({
    required this.name,
    required this.learned,
    required this.total,
    required this.ratio,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final clampedRatio = ratio.clamp(0.0, 1.0);
    final primary = theme.colorScheme.primary;
    final primaryText = isDark ? AppColors.darkText : AppColors.lightText;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    // Frosted glass-inspired surface sheen using the system's lavender/indigo palette.
    final glassGradientColors = isDark
        ? [
            AppColors.darkSurface.withValues(alpha: 0.92),
            AppColors.darkCard.withValues(alpha: 0.96),
            AppColors.darkPrimaryContainer.withValues(alpha: 0.55),
          ]
        : [
            AppColors.lightCard,
            AppColors.lightSurface.withValues(alpha: 0.65),
            AppColors.lightPrimaryContainer.withValues(alpha: 0.55),
          ];

    // Luminous pill gradient derived strictly from the app's theme tokens.
    final fillGradientColors = isDark
        ? const [
            AppColors.darkPrimary,
            AppColors.heroGradientMid,
            AppColors.darkOnPrimaryContainer,
          ]
        : const [
            AppColors.lightPrimary,
            AppColors.ctaGradientStart,
            AppColors.heroGradientMid,
          ];

    return Semantics(
      label: '$name: $learned of $total learned',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: glassGradientColors,
            stops: const [0.0, 0.55, 1.0],
          ),
          border: Border.all(
            color: primary.withValues(alpha: isDark ? 0.28 : 0.16),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black : const Color(0xFF5846A0))
                  .withValues(alpha: isDark ? 0.26 : 0.06),
              blurRadius: 16,
              spreadRadius: 0,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: primaryText,
                    ),
                    softWrap: true,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '$learned of $total learned',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: secondaryText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                const trackHeight = 10.0;
                final maxWidth = constraints.maxWidth;

                return TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: clampedRatio),
                  duration: const Duration(milliseconds: 550),
                  curve: Curves.easeOutCubic,
                  builder: (context, animatedRatio, _) {
                    final rawWidth = maxWidth * animatedRatio;
                    final fillWidth = animatedRatio <= 0
                        ? 0.0
                        : math.max(trackHeight, rawWidth).clamp(0.0, maxWidth);

                    return Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.centerLeft,
                      children: [
                        // Frosted pill track rail
                        Container(
                          width: maxWidth,
                          height: trackHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: theme.colorScheme.primaryContainer.withValues(
                              alpha: isDark ? 0.42 : 0.72,
                            ),
                            border: Border.all(
                              color: primary.withValues(
                                alpha: isDark ? 0.18 : 0.10,
                              ),
                              width: 0.75,
                            ),
                          ),
                        ),
                        // Active theme-gradient pill with soft ambient glow
                        if (fillWidth > 0)
                          Container(
                            width: fillWidth,
                            height: trackHeight,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: fillGradientColors,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withValues(
                                    alpha: isDark ? 0.45 : 0.30,
                                  ),
                                  blurRadius: 10,
                                  spreadRadius: 0,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QuizMetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _QuizMetricTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Semantics(
      label: '$label: $value',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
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
            color: theme.colorScheme.primary.withValues(alpha: isDark ? 0.20 : 0.14),
            width: 1,
          ),
          boxShadow: AppColors.cardShadow(isDark),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkText : AppColors.lightText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttemptRow extends StatelessWidget {
  final QuizAttempt attempt;
  final String dateLabel;
  final String categoryLabel;

  const _AttemptRow({
    required this.attempt,
    required this.dateLabel,
    required this.categoryLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Semantics(
      label: '$categoryLabel on $dateLabel, score ${attempt.score} of ${attempt.total}',
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    categoryLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.darkText : AppColors.lightText,
                    ),
                    softWrap: true,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dateLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(
              '${attempt.score} / ${attempt.total}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Radial progress hero card inspired by the clean centered donut-ring design,
/// styled with the app's lavender-iris system theme.
class _OverviewHeroCard extends StatelessWidget {
  final String targetLangName;
  final int learnedCount;
  final int totalCount;
  final int percentage;
  final double ratio;

  const _OverviewHeroCard({
    required this.targetLangName,
    required this.learnedCount,
    required this.totalCount,
    required this.percentage,
    required this.ratio,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isCompleted = totalCount > 0 && learnedCount >= totalCount;

    final primary = theme.colorScheme.primary;
    final primaryText = isDark ? AppColors.darkText : AppColors.lightText;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final starColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;

    // Atmospheric radial backdrop matching the reference's soft center glow,
    // adapted to the system lavender/indigo palette.
    final radialColors = isDark
        ? [
            AppColors.darkSurface,
            AppColors.darkCard,
            AppColors.darkHeroGradientEnd,
          ]
        : [
            AppColors.lightCard,
            AppColors.lightPrimaryContainer,
            AppColors.heroGradientEnd,
          ];

    return Semantics(
      label:
          'Learning $targetLangName: $learnedCount of $totalCount phrases learned, $percentage percent',
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: RadialGradient(
            center: const Alignment(0, -0.15),
            radius: 1.05,
            colors: radialColors,
            stops: const [0.0, 0.58, 1.0],
          ),
          border: Border.all(
            color: primary.withValues(alpha: isDark ? 0.24 : 0.16),
            width: 1,
          ),
          boxShadow: AppColors.cardShadow(isDark),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Soft-focus bokeh accents around the perimeter
            Positioned(
              top: -26,
              left: -18,
              child: _BokehCircle(
                size: 88,
                color: primary.withValues(alpha: isDark ? 0.08 : 0.07),
              ),
            ),
            Positioned(
              top: 14,
              right: -24,
              child: _BokehCircle(
                size: 104,
                color: primary.withValues(alpha: isDark ? 0.07 : 0.08),
              ),
            ),
            Positioned(
              bottom: -30,
              left: 36,
              child: _BokehCircle(
                size: 76,
                color: Colors.white.withValues(alpha: isDark ? 0.04 : 0.35),
              ),
            ),
            if (isCompleted)
              Positioned.fill(
                child: CustomPaint(
                  painter: _CompletionConfettiPainter(
                    colors: [
                      primary,
                      starColor,
                      isDark ? AppColors.darkSuccess : AppColors.lightSuccess,
                      isDark ? AppColors.catAmberFgDark : AppColors.catAmberFgLight,
                      isDark ? AppColors.catClayFgDark : AppColors.catClayFgLight,
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.xxl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isCompleted)
                    Container(
                      width: 112,
                      height: 112,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: starColor.withValues(alpha: isDark ? 0.28 : 0.24),
                            blurRadius: 28,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.star_rounded,
                        size: 76,
                        color: starColor,
                      ),
                    )
                  else
                    SizedBox(
                      width: 116,
                      height: 116,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: ratio.clamp(0.0, 1.0)),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (context, animatedRatio, child) {
                          return CustomPaint(
                            painter: _RadialProgressRingPainter(
                              progress: animatedRatio,
                              activeColor: primary,
                              activeGlowColor:
                                  primary.withValues(alpha: isDark ? 0.45 : 0.28),
                              trackColor:
                                  primary.withValues(alpha: isDark ? 0.20 : 0.16),
                              trackHighlightColor: Colors.white
                                  .withValues(alpha: isDark ? 0.08 : 0.45),
                              strokeWidth: 11,
                            ),
                            child: child,
                          );
                        },
                        child: Center(
                          child: Text(
                            '$percentage%',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: primaryText,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    isCompleted
                        ? 'COURSE COMPLETED!'
                        : 'LEARNING ${targetLangName.toUpperCase()}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isCompleted ? starColor : primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$learnedCount of $totalCount learned',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isCompleted ? primaryText : secondaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BokehCircle extends StatelessWidget {
  final double size;
  final Color color;

  const _BokehCircle({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}

class _RadialProgressRingPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color activeGlowColor;
  final Color trackColor;
  final Color trackHighlightColor;
  final double strokeWidth;

  const _RadialProgressRingPainter({
    required this.progress,
    required this.activeColor,
    required this.activeGlowColor,
    required this.trackColor,
    required this.trackHighlightColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Translucent circular track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Subtle rim highlight inside the track for depth
    final rimPaint = Paint()
      ..color = trackHighlightColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, radius - strokeWidth * 0.35, rimPaint);

    if (progress <= 0) return;

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);

    // Soft ambient glow beneath the active arc
    final glowPaint = Paint()
      ..color = activeGlowColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 3
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);

    // Solid rounded-cap active arc
    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, startAngle, sweepAngle, false, activePaint);
  }

  @override
  bool shouldRepaint(_RadialProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}

class _CompletionConfettiPainter extends CustomPainter {
  final List<Color> colors;

  const _CompletionConfettiPainter({required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    if (colors.isEmpty) return;

    final cx = size.width / 2;
    final cy = size.height * 0.38;

    // Radiating arc of soft pastel confetti accents around the completion star
    const offsets = <Offset>[
      Offset(-92, -38),
      Offset(-74, -56),
      Offset(-52, -68),
      Offset(-24, -74),
      Offset(26, -72),
      Offset(54, -64),
      Offset(76, -50),
      Offset(94, -30),
      Offset(-104, 6),
      Offset(104, 10),
    ];

    for (var i = 0; i < offsets.length; i++) {
      final pos = Offset(cx + offsets[i].dx, cy + offsets[i].dy);
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8);

      if (i.isEven) {
        canvas.drawCircle(pos, 3.6, paint);
      } else {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate((i * 0.45) - 0.5);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-4, -2.25, 8, 4.5),
            const Radius.circular(1.5),
          ),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_CompletionConfettiPainter oldDelegate) => false;
}
