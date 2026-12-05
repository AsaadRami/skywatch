import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/router.dart';
import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/utils/validators.dart';
import 'package:skywatch/core/widgets/app_background.dart';
import 'package:skywatch/core/widgets/gradient_button.dart';
import 'package:skywatch/core/widgets/skywatch_logo.dart';
import 'package:skywatch/features/authentication/domain/entities/auth_failure.dart';
import 'package:skywatch/features/authentication/presentation/controllers/auth_controller.dart';

/// Firebase email/password + Google sign-in screen.
///
/// Preserves the Phase 1 dark-aviation visual design; adds real Firebase
/// Authentication. No fake authentication. Loading indicators prevent
/// duplicate submissions; errors are clear and non-technical.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _passwordFocusNode = FocusNode();

  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _togglePasswordVisibility() {
    setState(() => _obscurePassword = !_obscurePassword);
  }

  Future<void> _onSignIn() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    if (ref.read(authControllerProvider).isLoading) {
      return; // prevent duplicate submissions
    }
    FocusScope.of(context).unfocus();

    await ref
        .read(authControllerProvider.notifier)
        .signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    // On success GoRouter redirects to Home; errors shown via ref.listen.
  }

  Future<void> _onGoogleSignIn() async {
    if (ref.read(authControllerProvider).isLoading) return;
    FocusScope.of(context).unfocus();
    await ref.read(authControllerProvider.notifier).signInWithGoogle();
  }

  void _onForgotPassword() => context.go(AppRoutes.forgotPassword);
  void _onCreateAccount() => context.go(AppRoutes.signUp);

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final locale = Localizations.localeOf(context).languageCode;

    ref.listen<AsyncValue<void>>(authControllerProvider, (prev, next) {
      final error = next.error;
      if (error == null) return;
      if (error is AuthFailure && error.code == AuthFailureCode.cancelled) {
        return; // cancellation handled gracefully (no error shown)
      }
      _showSnack(error.toUserMessage(locale));
    });

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pagePadding,
                  vertical: AppSpacing.xl,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - AppSpacing.xl * 2,
                    maxWidth: AppSpacing.maxContentWidth,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSpacing.maxContentWidth,
                      ),
                      child: _LoginForm(
                        formKey: _formKey,
                        emailController: _emailController,
                        passwordController: _passwordController,
                        passwordFocusNode: _passwordFocusNode,
                        obscurePassword: _obscurePassword,
                        isSubmitting: isLoading,
                        onTogglePasswordVisibility: _togglePasswordVisibility,
                        onSignIn: _onSignIn,
                        onGoogleSignIn: _onGoogleSignIn,
                        onForgotPassword: _onForgotPassword,
                        onCreateAccount: _onCreateAccount,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.passwordFocusNode,
    required this.obscurePassword,
    required this.isSubmitting,
    required this.onTogglePasswordVisibility,
    required this.onSignIn,
    required this.onGoogleSignIn,
    required this.onForgotPassword,
    required this.onCreateAccount,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final FocusNode passwordFocusNode;
  final bool obscurePassword;
  final bool isSubmitting;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onSignIn;
  final VoidCallback onGoogleSignIn;
  final VoidCallback onForgotPassword;
  final VoidCallback onCreateAccount;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Center(child: SkyWatchLogo(size: 88)),
          const SizedBox(height: AppSpacing.lg),
          const Center(
            child: Text(AppConstants.appName, style: AppTextStyles.wordmark),
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: Text(
              'Welcome back. Sign in to track every flight.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: AppColors.surfaceGradient,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.email],
                  validator: Validators.email,
                  enabled: !isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'you@example.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  onFieldSubmitted: (_) => passwordFocusNode.requestFocus(),
                ),
                const SizedBox(height: AppSpacing.md + 2),
                TextFormField(
                  controller: passwordController,
                  focusNode: passwordFocusNode,
                  obscureText: obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.password],
                  validator: Validators.password,
                  enabled: !isSubmitting,
                  onFieldSubmitted: (_) => onSignIn(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Enter your password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: obscurePassword
                          ? 'Show password'
                          : 'Hide password',
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: isSubmitting
                          ? null
                          : onTogglePasswordVisibility,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isSubmitting ? null : onForgotPassword,
                    child: const Text('Forgot Password?'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GradientButton(
                  label: 'Sign In',
                  isLoading: isSubmitting,
                  onPressed: isSubmitting ? null : onSignIn,
                  icon: const Icon(Icons.login_rounded, size: 20),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const _OrDivider(label: 'or'),
          const SizedBox(height: AppSpacing.xl),
          OutlinedButton(
            onPressed: isSubmitting ? null : onGoogleSignIn,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const _GoogleMark(),
                const SizedBox(width: AppSpacing.md),
                Text(
                  'Continue with Google',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: AppColors.primaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  "Don't have an account? ",
                  style: AppTextStyles.bodyMedium,
                ),
                GestureDetector(
                  onTap: isSubmitting ? null : onCreateAccount,
                  child: Text(
                    'Create Account',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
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
}

class _OrDivider extends StatelessWidget {
  const _OrDivider({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Expanded(child: Divider(height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(label, style: AppTextStyles.labelSmall),
        ),
        const Expanded(child: Divider(height: 1)),
      ],
    );
  }
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryText,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: const Text(
        'G',
        style: TextStyle(
          color: AppColors.background,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }
}
