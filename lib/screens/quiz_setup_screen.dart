import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../models/category.dart';
import '../models/phrase.dart';
import '../models/quiz.dart';
import '../services/browse_data_service.dart';
import '../services/quiz_attempt_repository.dart';
import '../services/quiz_generator.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_auth_scope.dart';
import '../widgets/app_error_message.dart';
import '../widgets/app_loading_indicator.dart';
import '../widgets/app_primary_button.dart';
import '../widgets/app_quiz_scope.dart';
import '../widgets/app_settings_scope.dart';

/// Quiz setup configuration screen (Quiz tab root).
class QuizSetupScreen extends StatefulWidget {
  final QuizAttemptRepository? attemptRepository;

  const QuizSetupScreen({super.key, this.attemptRepository});

  @override
  State<QuizSetupScreen> createState() => _QuizSetupScreenState();
}

class _QuizSetupScreenState extends State<QuizSetupScreen> {
  final _browseService = BrowseDataService.instance;
  late final QuizAttemptRepository _attemptRepo;

  int _currentStep = 0;
  int _selectedCount = 5;
  String _selectedCategory = 'all';
  QuizDirection _selectedDirection = QuizDirection.nativeToTarget;

  bool _isLoadingData = true;
  String? _dataError;
  List<Category> _categories = [];
  List<Phrase> _allPhrases = [];

  bool _isLoadingRecent = false;
  String? _recentError;
  List<QuizAttempt> _recentAttempts = [];
  String? _lastLoadedUid;

  @override
  void initState() {
    super.initState();
    _attemptRepo = widget.attemptRepository ?? FirestoreQuizAttemptRepository();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadSetupData();

    final auth = AppAuthScope.maybeOf(context);
    final uid = auth?.user?.uid;
    if (auth != null && auth.isSignedIn && uid != null && uid != _lastLoadedUid) {
      _lastLoadedUid = uid;
      _loadRecentAttempts(uid);
    } else if (auth == null || !auth.isSignedIn) {
      _lastLoadedUid = null;
      _recentAttempts = [];
    }
  }

  Future<void> _loadSetupData() async {
    final settings = AppSettingsScope.maybeOf(context);
    final nativeCode = settings?.nativeLanguageCode ?? 'en';

    setState(() {
      _isLoadingData = true;
      _dataError = null;
    });

    final catRes = await _browseService.getCategories(nativeCode);
    final phraseRes = await _browseService.getAllPhrases();

    if (!mounted) return;

    if (phraseRes.isError) {
      setState(() {
        _isLoadingData = false;
        _dataError = phraseRes.errorMessageOrNull ?? 'Failed to load phrases.';
      });
      return;
    }

    setState(() {
      _categories = catRes.dataOrNull ?? [];
      _allPhrases = phraseRes.dataOrNull ?? [];
      _isLoadingData = false;
    });
  }

  Future<void> _loadRecentAttempts(String uid) async {
    setState(() {
      _isLoadingRecent = true;
      _recentError = null;
    });

    final res = await _attemptRepo.getRecentAttempts(uid, limit: 5);
    if (!mounted) return;

    setState(() {
      _isLoadingRecent = false;
      if (res.isSuccess) {
        _recentAttempts = res.dataOrNull ?? [];
      } else {
        _recentError = res.errorMessageOrNull ?? 'Could not load recent attempts.';
      }
    });
  }

  void _startQuiz() {
    final settings = AppSettingsScope.of(context);
    final quizCtrl = AppQuizScope.of(context);

    final success = quizCtrl.startQuiz(
      allPhrases: _allPhrases,
      nativeLanguageCode: settings.nativeLanguageCode,
      targetLanguageCode: settings.targetLanguageCode,
      categoryId: _selectedCategory,
      questionCount: _selectedCount,
      direction: _selectedDirection,
    );

    if (success && mounted) {
      context.push('/quiz/play');
    }
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final m = months[dt.month - 1];
    return '$m ${dt.day}, ${dt.year}';
  }

  String _resolveCategoryTitle(String? categoryId) {
    if (categoryId == null || categoryId == 'all') return 'All Topics';
    final match = _categories.where((c) => c.id == categoryId).firstOrNull;
    if (match != null) return match.title;
    return categoryId[0].toUpperCase() + categoryId.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final settings = AppSettingsScope.maybeOf(context);
    final nativeCode = settings?.nativeLanguageCode ?? 'en';
    final targetCode = settings?.targetLanguageCode ?? 'es';

    final auth = AppAuthScope.maybeOf(context);
    final isSignedIn = auth != null && auth.isSignedIn;

    if (_isLoadingData) {
      return Scaffold(
        appBar: AppBar(title: const Text('Practice Quiz')),
        body: const Center(child: AppLoadingIndicator()),
      );
    }

    if (_dataError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Practice Quiz')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: AppErrorMessage(
              title: 'Unable to Load Practice Questions',
              message: _dataError!,
              retryLabel: 'Retry',
              onRetry: _loadSetupData,
            ),
          ),
        ),
      );
    }

    // Evaluate eligible question pool
    final eligiblePool = QuizGenerator.getEligiblePhrases(
      _allPhrases,
      nativeLanguageCode: nativeCode,
      targetLanguageCode: targetCode,
      categoryId: _selectedCategory,
    );
    final canStart = eligiblePool.length >= 4;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Practice Quiz'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Atmospheric Iris-Lavender Quiz Hero Card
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Recall Practice',
                                  style: theme.textTheme.headlineMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Short, thoughtful recall drills designed to cement phrase meaning without gamified stress.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.86),
                                    fontWeight: FontWeight.w500,
                                    height: 1.35,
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
                              Icons.quiz_rounded,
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

              // Step-by-Step Quiz Configuration Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: _cardDecoration(theme, isDark),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Step header + 3-segment progress bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Step ${_currentStep + 1} of 3',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            _stepTitle(_currentStep),
                            textAlign: TextAlign.end,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: List.generate(3, (index) {
                        final isCompletedOrActive = index <= _currentStep;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: index < 2 ? AppSpacing.xs : 0,
                            ),
                            child: Semantics(
                              button: true,
                              label: 'Step ${index + 1}: ${_stepTitle(index)}',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => setState(() => _currentStep = index),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    height: 6,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      color: isCompletedOrActive
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.primary.withValues(
                                              alpha: isDark ? 0.20 : 0.14,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Divider(
                        height: 1,
                        color: theme.dividerColor.withValues(alpha: 0.65),
                      ),
                    ),

                    // Active Step Body
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: KeyedSubtree(
                        key: ValueKey<int>(_currentStep),
                        child: _buildStepBody(theme, isDark),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Summary of current selections
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _buildSummaryChip(
                          theme,
                          isDark,
                          label: '$_selectedCount Qs',
                          isActive: _currentStep == 0,
                          onTap: () => setState(() => _currentStep = 0),
                        ),
                        _buildSummaryChip(
                          theme,
                          isDark,
                          label: _resolveCategoryTitle(_selectedCategory),
                          isActive: _currentStep == 1,
                          onTap: () => setState(() => _currentStep = 1),
                        ),
                        _buildSummaryChip(
                          theme,
                          isDark,
                          label: _directionLabel(_selectedDirection),
                          isActive: _currentStep == 2,
                          onTap: () => setState(() => _currentStep = 2),
                        ),
                      ],
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Divider(
                        height: 1,
                        color: theme.dividerColor.withValues(alpha: 0.65),
                      ),
                    ),

                    // Step Navigation Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (_currentStep > 0)
                          Flexible(
                            child: OutlinedButton.icon(
                              onPressed: () => setState(() => _currentStep--),
                              icon: const Icon(Icons.arrow_back_rounded, size: 18),
                              label: const Text('Back'),
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        if (_currentStep < 2)
                          Flexible(
                            child: FilledButton.icon(
                              onPressed: () => setState(() => _currentStep++),
                              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                              label: const Text('Next'),
                            ),
                          )
                        else
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Flexible(
                                  child: Text(
                                    'Ready to start',
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Format Info Card
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: _cardDecoration(theme, isDark),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkPrimaryContainer
                            : AppColors.lightPrimaryContainer,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                      ),
                      child: Icon(
                        Icons.timer_outlined,
                        color: isDark
                            ? AppColors.darkOnPrimaryContainer
                            : AppColors.lightOnPrimaryContainer,
                        size: AppSpacing.iconSm,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Untimed, calm format',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isDark ? AppColors.darkText : AppColors.lightText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Immediate feedback with pronunciation and context notes.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Pool size warning if < 4 phrases
              if (!canStart) ...[
                const SizedBox(height: AppSpacing.lg),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkError.withValues(alpha: 0.15)
                        : AppColors.lightErrorBackground,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                    border: Border.all(
                      color: isDark ? AppColors.darkError : AppColors.lightError,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: isDark ? AppColors.darkError : AppColors.lightError,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Only ${eligiblePool.length} phrase(s) available in this topic with active translations. At least 4 phrases are needed to generate quiz options.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark ? AppColors.darkError : AppColors.lightError,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.xl),

              // Start button
              AppPrimaryButton(
                label: 'Begin Practice Session',
                icon: Icons.play_arrow_rounded,
                onPressed: canStart ? _startQuiz : null,
              ),

              // --- Signed-In: Recent Quizzes ---
              if (isSignedIn) ...[
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  'RECENT QUIZZES',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_isLoadingRecent) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Center(child: AppLoadingIndicator()),
                  ),
                ] else if (_recentError != null) ...[
                  AppErrorMessage(
                    title: 'Could not load recent quizzes',
                    message: _recentError!,
                    retryLabel: 'Retry',
                    onRetry: () {
                      final u = auth.user?.uid;
                      if (u != null) _loadRecentAttempts(u);
                    },
                  ),
                ] else if (_recentAttempts.isNotEmpty) ...[
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _recentAttempts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final attempt = _recentAttempts[index];
                      return Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                          border: Border.all(
                            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkPrimaryContainer
                                    : AppColors.lightPrimaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check_circle_outline_rounded,
                                size: 16,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _resolveCategoryTitle(attempt.categoryId),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? AppColors.darkText : AppColors.lightText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _formatDate(attempt.takenAt),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.lightTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${attempt.score} / ${attempt.total}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],

              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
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

  String _stepTitle(int step) {
    switch (step) {
      case 0:
        return 'Questions';
      case 1:
        return 'Topic Focus';
      default:
        return 'Drill Direction';
    }
  }

  String _directionLabel(QuizDirection direction) {
    switch (direction) {
      case QuizDirection.nativeToTarget:
        return 'Native to Target';
      case QuizDirection.targetToNative:
        return 'Target to Native';
      case QuizDirection.mixed:
        return 'Mixed';
    }
  }

  String _questionCountSubtitle(int count) {
    switch (count) {
      case 5:
        return 'Quick warm-up session';
      case 10:
        return 'Balanced practice round';
      default:
        return 'Extended deep-focus drill';
    }
  }

  String _directionSubtitle(QuizDirection direction) {
    switch (direction) {
      case QuizDirection.nativeToTarget:
        return 'See native phrase, pick target translation';
      case QuizDirection.targetToNative:
        return 'See target phrase, pick native meaning';
      case QuizDirection.mixed:
        return 'Alternates both directions each round';
    }
  }

  Widget _buildDropdownSelectorCard(
    ThemeData theme,
    bool isDark, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(
                alpha: isDark ? 0.30 : 0.22,
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkPrimaryContainer
                      : AppColors.lightPrimaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.darkText : AppColors.lightText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody(ThemeData theme, bool isDark) {
    switch (_currentStep) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel(
              theme,
              icon: Icons.format_list_numbered_rounded,
              label: 'Questions',
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Choose how many questions to practice.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildDropdownSelectorCard(
              theme,
              isDark,
              icon: Icons.format_list_numbered_rounded,
              title: '$_selectedCount questions',
              subtitle: _questionCountSubtitle(_selectedCount),
              onTap: () => _showQuestionCountPickerSheet(theme, isDark),
            ),
          ],
        );
      case 1:
        final selectedTitle = _selectedCategory == 'all'
            ? 'All Topics (Mixed)'
            : _resolveCategoryTitle(_selectedCategory);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel(
              theme,
              icon: Icons.topic_outlined,
              label: 'Topic Focus',
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Focus on a specific category or mix all topics.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildDropdownSelectorCard(
              theme,
              isDark,
              icon: _selectedCategory == 'all'
                  ? Icons.auto_awesome_rounded
                  : Icons.folder_outlined,
              title: selectedTitle,
              subtitle: _selectedCategory == 'all'
                  ? 'Mix phrases across ${_categories.length} topics'
                  : 'Tap to change topic',
              onTap: () => _showTopicPickerSheet(theme, isDark),
            ),
            if (_selectedCategory != 'all') ...[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _selectedCategory = 'all'),
                  icon: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: const Text('Reset to All Topics'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel(
              theme,
              icon: Icons.swap_calls_rounded,
              label: 'Drill Direction',
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pick the translation direction for each prompt.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildDropdownSelectorCard(
              theme,
              isDark,
              icon: Icons.swap_calls_rounded,
              title: _directionLabel(_selectedDirection),
              subtitle: _directionSubtitle(_selectedDirection),
              onTap: () => _showDirectionPickerSheet(theme, isDark),
            ),
          ],
        );
    }
  }

  Future<void> _showQuestionCountPickerSheet(ThemeData theme, bool isDark) async {
    final picked = await _showSimpleOptionPickerSheet<int>(
      theme,
      isDark,
      title: 'Choose Question Count',
      subtitle: 'Pick how long you want this practice session to be',
      selectedValue: _selectedCount,
      options: const [5, 10, 20]
          .map(
            (count) => (
              value: count,
              title: '$count questions',
              subtitle: _questionCountSubtitle(count),
              icon: Icons.format_list_numbered_rounded,
            ),
          )
          .toList(),
    );

    if (picked != null && mounted) {
      setState(() => _selectedCount = picked);
    }
  }

  Future<void> _showDirectionPickerSheet(ThemeData theme, bool isDark) async {
    final picked = await _showSimpleOptionPickerSheet<QuizDirection>(
      theme,
      isDark,
      title: 'Choose Drill Direction',
      subtitle: 'Select how each question prompts you',
      selectedValue: _selectedDirection,
      options: QuizDirection.values
          .map(
            (dir) => (
              value: dir,
              title: _directionLabel(dir),
              subtitle: _directionSubtitle(dir),
              icon: Icons.swap_calls_rounded,
            ),
          )
          .toList(),
    );

    if (picked != null && mounted) {
      setState(() => _selectedDirection = picked);
    }
  }

  Future<T?> _showSimpleOptionPickerSheet<T>(
    ThemeData theme,
    bool isDark, {
    required String title,
    required String subtitle,
    required T selectedValue,
    required List<({T value, String title, String subtitle, IconData icon})> options,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm + 2,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? AppColors.darkText
                                      : AppColors.lightText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close_rounded, size: 20),
                          tooltip: 'Close',
                          style: IconButton.styleFrom(
                            backgroundColor: theme
                                .colorScheme.surfaceContainerHighest
                                .withValues(alpha: isDark ? 0.35 : 0.55),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < options.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpacing.sm),
                      _buildSheetOptionTile(
                        theme,
                        isDark,
                        icon: options[i].icon,
                        title: options[i].title,
                        subtitle: options[i].subtitle,
                        isSelected: options[i].value == selectedValue,
                        onTap: () =>
                            Navigator.of(sheetContext).pop(options[i].value),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSheetOptionTile(
    ThemeData theme,
    bool isDark, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected
          ? (isDark
              ? AppColors.darkPrimaryContainer
              : AppColors.lightPrimaryContainer)
          : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 4,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: isSelected
                      ? theme.colorScheme.primary.withValues(
                          alpha: isDark ? 0.25 : 0.14,
                        )
                      : theme.colorScheme.surfaceContainerHighest.withValues(
                          alpha: isDark ? 0.40 : 0.60,
                        ),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : (isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected
                            ? theme.colorScheme.primary
                            : (isDark ? AppColors.darkText : AppColors.lightText),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryChip(
    ThemeData theme,
    bool isDark, {
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: isActive
              ? theme.colorScheme.primary.withValues(alpha: isDark ? 0.22 : 0.12)
              : theme.colorScheme.surface,
          border: Border.all(
            color: isActive
                ? theme.colorScheme.primary
                : theme.colorScheme.primary.withValues(alpha: isDark ? 0.22 : 0.16),
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            color: isActive
                ? theme.colorScheme.primary
                : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
          ),
        ),
      ),
    );
  }

  Future<void> _showTopicPickerSheet(ThemeData theme, bool isDark) async {
    final settings = AppSettingsScope.maybeOf(context);
    final nativeCode = settings?.nativeLanguageCode ?? 'en';
    final targetCode = settings?.targetLanguageCode ?? 'es';
    final searchController = TextEditingController();
    String query = '';

    // Precompute eligible phrase count per category for helpful badges
    final totalEligible = QuizGenerator.getEligiblePhrases(
      _allPhrases,
      nativeLanguageCode: nativeCode,
      targetLanguageCode: targetCode,
      categoryId: 'all',
    ).length;
    final categoryCounts = <String, int>{
      for (final cat in _categories)
        cat.id: QuizGenerator.getEligiblePhrases(
          _allPhrases,
          nativeLanguageCode: nativeCode,
          targetLanguageCode: targetCode,
          categoryId: cat.id,
        ).length,
    };

    final picked = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final normalizedQuery = query.trim().toLowerCase();
            final showAllOption = normalizedQuery.isEmpty ||
                'all topics (mixed)'.contains(normalizedQuery);
            final filteredCategories = _categories.where((cat) {
              if (normalizedQuery.isEmpty) return true;
              return cat.title.toLowerCase().contains(normalizedQuery);
            }).toList();

            final entries = <({String id, String title, int count, bool isAll})>[
              if (showAllOption)
                (
                  id: 'all',
                  title: 'All Topics (Mixed)',
                  count: totalEligible,
                  isAll: true,
                ),
              ...filteredCategories.map(
                (c) => (
                  id: c.id,
                  title: c.title,
                  count: categoryCounts[c.id] ?? 0,
                  isAll: false,
                ),
              ),
            ];

            return DraggableScrollableSheet(
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              expand: false,
              builder: (context, scrollController) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Fixed Header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.sm + 2,
                          AppSpacing.lg,
                          AppSpacing.md,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Container(
                                width: 40,
                                height: 4,
                                margin: const EdgeInsets.only(
                                  bottom: AppSpacing.md,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.darkBorder
                                      : AppColors.lightBorder,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Choose Topic Focus',
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? AppColors.darkText
                                              : AppColors.lightText,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Pick a category or mix all topics',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: isDark
                                              ? AppColors.darkTextSecondary
                                              : AppColors.lightTextSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      Navigator.of(sheetContext).pop(),
                                  icon: const Icon(Icons.close_rounded, size: 20),
                                  tooltip: 'Close',
                                  style: IconButton.styleFrom(
                                    backgroundColor: theme
                                        .colorScheme.surfaceContainerHighest
                                        .withValues(alpha: isDark ? 0.35 : 0.55),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextField(
                              controller: searchController,
                              onChanged: (val) =>
                                  setSheetState(() => query = val),
                              decoration: InputDecoration(
                                hintText: 'Search topics...',
                                prefixIcon:
                                    const Icon(Icons.search_rounded, size: 20),
                                suffixIcon: query.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.clear_rounded,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          searchController.clear();
                                          setSheetState(() => query = '');
                                        },
                                      )
                                    : null,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm + 2,
                                ),
                                filled: true,
                                fillColor: theme
                                    .colorScheme.surfaceContainerHighest
                                    .withValues(alpha: isDark ? 0.35 : 0.45),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: isDark
                            ? AppColors.darkDivider
                            : AppColors.lightDivider,
                      ),
                      // Scrollable Topic List
                      Expanded(
                        child: entries.isEmpty
                            ? Center(
                                child: Text(
                                  'No matching topics',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                controller: scrollController,
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.lg,
                                  AppSpacing.md,
                                  AppSpacing.lg,
                                  AppSpacing.xl,
                                ),
                                itemCount: entries.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: AppSpacing.sm),
                                itemBuilder: (context, index) {
                                  final item = entries[index];
                                  final isSelected =
                                      _selectedCategory == item.id;
                                  return Material(
                                    color: isSelected
                                        ? (isDark
                                            ? AppColors.darkPrimaryContainer
                                            : AppColors.lightPrimaryContainer)
                                        : theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () => Navigator.of(sheetContext)
                                          .pop(item.id),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.md,
                                          vertical: AppSpacing.sm + 4,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: isSelected
                                                ? theme.colorScheme.primary
                                                : (isDark
                                                    ? AppColors.darkBorder
                                                    : AppColors.lightBorder),
                                            width: isSelected ? 1.5 : 1,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                color: isSelected || item.isAll
                                                    ? theme.colorScheme.primary
                                                        .withValues(
                                                        alpha:
                                                            isDark ? 0.25 : 0.14,
                                                      )
                                                    : theme.colorScheme
                                                        .surfaceContainerHighest
                                                        .withValues(
                                                        alpha:
                                                            isDark ? 0.40 : 0.60,
                                                      ),
                                              ),
                                              child: Icon(
                                                item.isAll
                                                    ? Icons.auto_awesome_rounded
                                                    : Icons.folder_outlined,
                                                size: 18,
                                                color: isSelected || item.isAll
                                                    ? theme.colorScheme.primary
                                                    : (isDark
                                                        ? AppColors
                                                            .darkTextSecondary
                                                        : AppColors
                                                            .lightTextSecondary),
                                              ),
                                            ),
                                            const SizedBox(width: AppSpacing.md),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.title,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: theme
                                                        .textTheme.bodyMedium
                                                        ?.copyWith(
                                                      fontWeight: isSelected
                                                          ? FontWeight.w700
                                                          : FontWeight.w600,
                                                      color: isSelected
                                                          ? theme
                                                              .colorScheme.primary
                                                          : (isDark
                                                              ? AppColors
                                                                  .darkText
                                                              : AppColors
                                                                  .lightText),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '${item.count} phrase${item.count == 1 ? '' : 's'}',
                                                    style: theme
                                                        .textTheme.labelSmall
                                                        ?.copyWith(
                                                      color: isDark
                                                          ? AppColors
                                                              .darkTextSecondary
                                                          : AppColors
                                                              .lightTextSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: AppSpacing.sm),
                                            if (isSelected)
                                              Icon(
                                                Icons.check_circle_rounded,
                                                size: 20,
                                                color:
                                                    theme.colorScheme.primary,
                                              )
                                            else
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                size: 18,
                                                color: isDark
                                                    ? AppColors.darkTextSecondary
                                                    : AppColors
                                                        .lightTextSecondary,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );

    searchController.dispose();

    if (picked != null && mounted) {
      setState(() => _selectedCategory = picked);
    }
  }

  Widget _buildSectionLabel(
    ThemeData theme, {
    required IconData icon,
    required String label,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.primary,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}
