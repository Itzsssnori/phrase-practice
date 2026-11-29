import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../models/language.dart';
import '../services/browse_data_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_loading_indicator.dart';
import '../widgets/app_primary_button.dart';
import '../widgets/app_settings_scope.dart';
import '../widgets/stretch_language_box.dart';

/// Onboarding screen allowing language selection before entering the app.
///
/// Uses a horizontal stretch-gallery box strip for each language role
/// (inspired by interactive dock/stretch galleries: active boxes expand
/// along their midline while neighbors gently compress and dim).
/// Fully scrollable across all screen sizes (320px to 1280px) and extreme
/// text scale factors (up to 2.0x).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const List<Language> _fallbackLanguages = [
    Language(code: 'en', name: 'English', nativeName: 'English'),
    Language(code: 'es', name: 'Spanish', nativeName: 'Español'),
    Language(code: 'fil', name: 'Filipino', nativeName: 'Filipino'),
    Language(code: 'fr', name: 'French', nativeName: 'Français'),
  ];

  List<Language> _availableLanguages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRealLanguages();
  }

  Future<void> _loadRealLanguages() async {
    final result = await BrowseDataService.instance.getLanguages();
    if (mounted && result.isSuccess && result.dataOrNull != null) {
      setState(() {
        _availableLanguages = result.dataOrNull!;
        _isLoading = false;
      });
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Language> get _displayLanguages {
    final active = _availableLanguages.where((l) => l.isActive).toList()
      ..sort((a, b) => a.effectiveSortOrder.compareTo(b.effectiveSortOrder));
    if (active.isNotEmpty) return active;
    if (_availableLanguages.isNotEmpty) return _availableLanguages;
    return _fallbackLanguages;
  }

  Language _findLang(String code, String fallbackCode) {
    final languages = _displayLanguages;
    return languages.firstWhere(
      (l) => l.code == code,
      orElse: () => languages.firstWhere(
        (l) => l.code == fallbackCode,
        orElse: () => Language(code: code, name: code, nativeName: code),
      ),
    );
  }

  Future<void> _selectNativeLanguage(Language selected) async {
    final settings = AppSettingsScope.of(context);
    await settings.setNativeLanguage(selected.code);
  }

  Future<void> _selectTargetLanguage(Language selected) async {
    final settings = AppSettingsScope.of(context);
    await settings.setTargetLanguage(selected.code);
  }

  Future<void> _completeOnboarding() async {
    final settings = AppSettingsScope.of(context);
    await settings.completeOnboarding();
    if (mounted) {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final settings = AppSettingsScope.of(context);

    final languages = _displayLanguages;
    final nativeLang = _findLang(settings.nativeLanguageCode, 'en');
    final targetLang = _findLang(settings.targetLanguageCode, 'es');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Setup Your Practice'),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: AppLoadingIndicator())
            : LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                      vertical: AppSpacing.lg,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: 640,
                          minHeight: constraints.maxHeight - (AppSpacing.lg * 2),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Personalize Your Reading',
                                  style: theme.textTheme.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? AppColors.darkText : AppColors.lightText,
                                  ),
                                  softWrap: true,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Phrase Practice emphasizes immersive sentence exposure and crystal-clear translations.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                    height: 1.45,
                                  ),
                                  softWrap: true,
                                ),
                                const SizedBox(height: AppSpacing.xl),

                                // Stretch Gallery Box 1: "I speak"
                                StretchLanguageBox(
                                  title: 'I speak',
                                  subtitle: 'Your native language',
                                  languages: languages,
                                  selectedLanguage: nativeLang,
                                  onSelect: _selectNativeLanguage,
                                ),

                                const SizedBox(height: AppSpacing.lg),

                                // Stretch Gallery Box 2: "I'm learning"
                                StretchLanguageBox(
                                  title: "I'm learning",
                                  subtitle: 'Language you want to practice',
                                  languages: languages,
                                  selectedLanguage: targetLang,
                                  onSelect: _selectTargetLanguage,
                                ),
                              ],
                            ),

                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: AppSpacing.xl),
                                AppPrimaryButton(
                                  label: 'Start Practicing',
                                  icon: Icons.arrow_forward_rounded,
                                  onPressed: _completeOnboarding,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Center(
                                  child: TextButton(
                                    onPressed: () => context.push('/login'),
                                    child: const Text('Already have an account? Sign in'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
