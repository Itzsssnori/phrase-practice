import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../models/category.dart';
import '../models/language.dart';
import '../models/phrase.dart';
import '../services/browse_data_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_auth_scope.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_message.dart';
import '../widgets/app_loading_indicator.dart';
import '../widgets/app_settings_scope.dart';
import '../widgets/app_user_phrase_scope.dart';
import '../widgets/category_card.dart';

/// Categories directory screen displaying curated thematic collections of phrases.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _browseService = BrowseDataService.instance;

  bool _isLoading = true;
  bool _initialLoadStarted = false;
  String? _errorMessage;
  List<Category> _categories = [];
  List<Language> _languages = [];
  List<Phrase> _allPhrases = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialLoadStarted) {
      _initialLoadStarted = true;
      _loadCategories();
    }
  }

  Future<void> _loadCategories({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final settings = AppSettingsScope.maybeOf(context);
    final nativeCode = settings?.nativeLanguageCode ?? 'en';

    // Load active languages for the header chip
    final langResult = await _browseService.getLanguages(forceRefresh: forceRefresh);
    if (langResult.isSuccess && langResult.dataOrNull != null) {
      _languages = langResult.dataOrNull!;
    }

    final result = await _browseService.getCategories(nativeCode, forceRefresh: forceRefresh);
    final phraseResult = await _browseService.getAllPhrases(forceRefresh: forceRefresh);
    if (phraseResult.isSuccess && phraseResult.dataOrNull != null) {
      _allPhrases = phraseResult.dataOrNull!;
    }

    if (mounted) {
      if (result.isError) {
        setState(() {
          _isLoading = false;
          _errorMessage = result.errorMessageOrNull ?? 'Failed to load categories.';
        });
      } else {
        setState(() {
          _categories = result.dataOrNull ?? [];
          _isLoading = false;
        });
      }
    }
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

    // Read settings directly in build so CategoriesScreen updates immediately when settings change
    final settings = AppSettingsScope.of(context);
    final targetLang = _findLanguage(settings.targetLanguageCode, 'es');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Phrase Categories'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search phrases',
            onPressed: () => context.push('/search'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadCategories(forceRefresh: true),
          child: _buildBody(theme, isDark, targetLang),
        ),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    bool isDark,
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
            title: 'Unable to Load Categories',
            message: _errorMessage!,
            retryLabel: 'Try Again',
            onRetry: () => _loadCategories(forceRefresh: true),
          ),
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      children: [
        // Atmospheric Iris-Lavender Topic Hero Card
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
                            'Browse by Topic',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              height: 1.15,
                            ),
                            softWrap: true,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Phrases organized by everyday travel, dining, and social scenarios.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w500,
                            ),
                            softWrap: true,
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
                        Icons.grid_view_rounded,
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

        // Grouped Category Sections ("Everyday Conversations", "Travel & Navigation", "Safety & Essential Needs")
        if (_categories.where((c) => c.isActive).isEmpty)
          const AppEmptyState(
            icon: Icons.folder_open_rounded,
            title: 'No Categories Available',
            message: 'No categories were found. Pull down to refresh.',
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final useSingleColumn = constraints.maxWidth < 520 || textScale >= 1.35;
              final crossAxisCount = constraints.maxWidth > 800 ? 3 : 2;
              final tileHeight = 184.0 * textScale.clamp(1.0, 1.35);

              final auth = AppAuthScope.maybeOf(context);
              final userPhraseCtrl = AppUserPhraseScope.maybeOf(context);
              final isSignedIn = auth != null && auth.isSignedIn;

              final sections = <Widget>[];

              for (final groupKey in Category.groupOrder) {
                final groupCats = Category.activeInGroup(_categories, groupKey);
                if (groupCats.isEmpty) continue;

                sections.add(
                  Padding(
                    padding: EdgeInsets.only(
                      top: sections.isEmpty ? 0 : AppSpacing.xl,
                      bottom: AppSpacing.md,
                    ),
                    child: Semantics(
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
                              Category.groupTitleFor(groupKey),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isDark ? AppColors.darkText : AppColors.lightText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );

                if (useSingleColumn) {
                  sections.add(
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: groupCats.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final cat = groupCats[index];
                        final learnedCount = isSignedIn && userPhraseCtrl != null
                            ? userPhraseCtrl.getLearnedCountForCategory(
                                cat.id,
                                _allPhrases,
                                targetLang.code,
                              )
                            : null;
                        return CategoryCard(
                          category: cat,
                          learnedCount: learnedCount,
                          onTap: () => context.push('/categories/${cat.id}'),
                        );
                      },
                    ),
                  );
                } else {
                  sections.add(
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: AppSpacing.md,
                        mainAxisSpacing: AppSpacing.md,
                        mainAxisExtent: tileHeight,
                      ),
                      itemCount: groupCats.length,
                      itemBuilder: (context, index) {
                        final cat = groupCats[index];
                        final learnedCount = isSignedIn && userPhraseCtrl != null
                            ? userPhraseCtrl.getLearnedCountForCategory(
                                cat.id,
                                _allPhrases,
                                targetLang.code,
                              )
                            : null;
                        return CategoryCard(
                          category: cat,
                          learnedCount: learnedCount,
                          onTap: () => context.push('/categories/${cat.id}'),
                        );
                      },
                    ),
                  );
                }
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: sections,
              );
            },
          ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}
