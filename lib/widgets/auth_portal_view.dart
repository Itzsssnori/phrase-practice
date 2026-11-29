import 'package:flutter/gestures.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../services/auth_validators.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_auth_scope.dart';
import 'auth_card_shell.dart';

/// Unified Sign In / Create Account view matching the clean white + soft
/// top-left lavender circle, pill-outlined inputs, and right-aligned purple
/// pill CTA design, with smooth slide transitions on mobile and desktop.
class AuthPortalView extends StatefulWidget {
  final bool initialIsSignUp;

  const AuthPortalView({
    super.key,
    this.initialIsSignUp = false,
  });

  @override
  State<AuthPortalView> createState() => _AuthPortalViewState();
}

class _AuthPortalViewState extends State<AuthPortalView> {
  static const Duration _slideDuration = Duration(milliseconds: 450);

  late bool _isSignUp;

  // Sign In state
  final _signInFormKey = GlobalKey<FormState>();
  final _signInEmailController = TextEditingController();
  final _signInPasswordController = TextEditingController();
  final _signInPasswordFocusNode = FocusNode();
  bool _signInObscurePassword = true;

  // Create Account state
  final _signUpFormKey = GlobalKey<FormState>();
  final _signUpNameController = TextEditingController();
  final _signUpEmailController = TextEditingController();
  final _signUpPasswordController = TextEditingController();
  final _signUpConfirmPasswordController = TextEditingController();
  final _signUpEmailFocusNode = FocusNode();
  final _signUpPasswordFocusNode = FocusNode();
  final _signUpConfirmPasswordFocusNode = FocusNode();
  bool _signUpObscurePassword = true;
  bool _signUpObscureConfirmPassword = true;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.initialIsSignUp;
  }

  @override
  void dispose() {
    _signInEmailController.dispose();
    _signInPasswordController.dispose();
    _signInPasswordFocusNode.dispose();
    _signUpNameController.dispose();
    _signUpEmailController.dispose();
    _signUpPasswordController.dispose();
    _signUpConfirmPasswordController.dispose();
    _signUpEmailFocusNode.dispose();
    _signUpPasswordFocusNode.dispose();
    _signUpConfirmPasswordFocusNode.dispose();
    super.dispose();
  }

  void _toggleMode() {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSignUp = !_isSignUp;
      _errorMessage = null;
    });
  }

  Future<void> _handleSignIn() async {
    if (_isLoading) return;
    setState(() => _errorMessage = null);

    if (!_signInFormKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    final authController = AppAuthScope.of(context);
    final result = await authController.signIn(
      email: _signInEmailController.text.trim(),
      password: _signInPasswordController.text,
    );

    if (!mounted) return;

    if (result.isError) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            result.errorMessageOrNull ?? 'Sign in failed. Please try again.';
      });
    } else {
      setState(() => _isLoading = false);
      context.go('/home');
    }
  }

  Future<void> _handleRegister() async {
    if (_isLoading) return;
    setState(() => _errorMessage = null);

    if (!_signUpFormKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    final authController = AppAuthScope.of(context);
    final result = await authController.register(
      email: _signUpEmailController.text.trim(),
      password: _signUpPasswordController.text,
      displayName: _signUpNameController.text.trim(),
    );

    if (!mounted) return;

    if (result.isError) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            result.errorMessageOrNull ?? 'Registration failed. Please try again.';
      });
    } else {
      setState(() => _isLoading = false);
      context.go('/home');
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkBackground : Colors.white;
    final iconColor = isDark ? AppColors.darkText : const Color(0xFF111827);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          const Positioned(
            top: -85,
            left: -45,
            child: AuthTopLavenderBlob(size: 340),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.xs,
                    AppSpacing.sm,
                    0,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(Icons.chevron_left_rounded, size: 28),
                      tooltip: 'Back',
                      color: iconColor,
                      onPressed: _handleBack,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                        vertical: AppSpacing.lg,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: AnimatedSwitcher(
                          duration: _slideDuration,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final isSignUp =
                                child.key == const ValueKey('form_signup');
                            final beginOffset = isSignUp
                                ? const Offset(0.24, 0)
                                : const Offset(-0.24, 0);
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: beginOffset,
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: _isSignUp
                              ? _buildSignUpForm()
                              : _buildSignInForm(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeHeader({
    required String title,
    required String promptPrefix,
    required String actionText,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final headingColor = isDark ? AppColors.darkText : const Color(0xFF111827);
    final mutedColor =
        isDark ? AppColors.darkTextSecondary : AuthDesignTokens.lightMutedText;
    final accentColor =
        isDark ? AuthDesignTokens.darkViolet : AuthDesignTokens.lightViolet;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: headingColor,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        RichText(
          text: TextSpan(
            style: theme.textTheme.bodySmall?.copyWith(
              color: mutedColor,
              fontSize: 13.5,
            ),
            children: [
              TextSpan(text: promptPrefix),
              TextSpan(
                text: actionText,
                style: TextStyle(
                  color: accentColor,
                  fontWeight: FontWeight.w600,
                ),
                recognizer: TapGestureRecognizer()..onTap = _toggleMode,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSignInForm() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor =
        isDark ? AuthDesignTokens.darkViolet : AuthDesignTokens.lightViolet;

    return Form(
      key: _signInFormKey,
      child: Column(
        key: const ValueKey('form_signin'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildModeHeader(
            title: 'Login',
            promptPrefix: "Don't have an account? ",
            actionText: 'sign up',
          ),
          const SizedBox(height: AppSpacing.xl),

          if (_errorMessage != null) ...[
            AuthErrorBanner(message: _errorMessage!),
            const SizedBox(height: AppSpacing.md),
          ],

          AuthMinimalField(
            controller: _signInEmailController,
            hintText: 'Email',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => _signInPasswordFocusNode.requestFocus(),
            autofillHints: const [AutofillHints.email],
            enabled: !_isLoading,
            validator: AuthValidators.validateEmail,
            prefixIcon: const Icon(Icons.mail_outline_rounded),
          ),
          const SizedBox(height: AppSpacing.md),

          AuthMinimalField(
            controller: _signInPasswordController,
            focusNode: _signInPasswordFocusNode,
            hintText: 'Password',
            obscureText: _signInObscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleSignIn(),
            autofillHints: const [AutofillHints.password],
            enabled: !_isLoading,
            validator: (val) {
              if (val == null || val.isEmpty) {
                return 'Please enter your password.';
              }
              return null;
            },
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => context.push('/forgot-password'),
                    style: TextButton.styleFrom(
                      foregroundColor: accentColor,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    child: const Text('FORGOT'),
                  ),
                  IconButton(
                    icon: Icon(
                      _signInObscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 19,
                    ),
                    tooltip: _signInObscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    onPressed: () => setState(
                      () => _signInObscurePassword = !_signInObscurePassword,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          Align(
            alignment: Alignment.centerRight,
            child: AuthActionButton(
              label: 'Sign In',
              isLoading: _isLoading,
              onPressed: _isLoading ? null : _handleSignIn,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignUpForm() {
    return Form(
      key: _signUpFormKey,
      child: Column(
        key: const ValueKey('form_signup'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildModeHeader(
            title: 'Create account',
            promptPrefix: 'Already have an account? ',
            actionText: 'sign in',
          ),
          const SizedBox(height: AppSpacing.xl),

          if (_errorMessage != null) ...[
            AuthErrorBanner(message: _errorMessage!),
            const SizedBox(height: AppSpacing.md),
          ],

          AuthMinimalField(
            controller: _signUpNameController,
            hintText: 'Name',
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => _signUpEmailFocusNode.requestFocus(),
            autofillHints: const [AutofillHints.name],
            enabled: !_isLoading,
            validator: AuthValidators.validateDisplayName,
          ),
          const SizedBox(height: AppSpacing.md),

          AuthMinimalField(
            controller: _signUpEmailController,
            focusNode: _signUpEmailFocusNode,
            hintText: 'Email',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => _signUpPasswordFocusNode.requestFocus(),
            autofillHints: const [AutofillHints.email],
            enabled: !_isLoading,
            validator: AuthValidators.validateEmail,
          ),
          const SizedBox(height: AppSpacing.md),

          AuthMinimalField(
            controller: _signUpPasswordController,
            focusNode: _signUpPasswordFocusNode,
            hintText: 'Password (8+ characters)',
            obscureText: _signUpObscurePassword,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) =>
                _signUpConfirmPasswordFocusNode.requestFocus(),
            autofillHints: const [AutofillHints.newPassword],
            enabled: !_isLoading,
            validator: AuthValidators.validatePassword,
            suffixIcon: IconButton(
              icon: Icon(
                _signUpObscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 19,
              ),
              tooltip:
                  _signUpObscurePassword ? 'Show password' : 'Hide password',
              onPressed: () => setState(
                () => _signUpObscurePassword = !_signUpObscurePassword,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          AuthMinimalField(
            controller: _signUpConfirmPasswordController,
            focusNode: _signUpConfirmPasswordFocusNode,
            hintText: 'Confirm Password',
            obscureText: _signUpObscureConfirmPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleRegister(),
            autofillHints: const [AutofillHints.newPassword],
            enabled: !_isLoading,
            validator: (val) => AuthValidators.validateConfirmPassword(
              val,
              _signUpPasswordController.text,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _signUpObscureConfirmPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 19,
              ),
              tooltip: _signUpObscureConfirmPassword
                  ? 'Show password'
                  : 'Hide password',
              onPressed: () => setState(
                () => _signUpObscureConfirmPassword =
                    !_signUpObscureConfirmPassword,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          Align(
            alignment: Alignment.centerRight,
            child: AuthActionButton(
              label: 'Create Account',
              isLoading: _isLoading,
              onPressed: _isLoading ? null : _handleRegister,
            ),
          ),
        ],
      ),
    );
  }
}
