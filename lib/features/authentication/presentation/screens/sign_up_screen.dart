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

/// Registration screen: full name, email, password, confirm password,
/// Create Account, Google Sign-Up, back to Login.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateConfirmPassword(String? value) =>
      Validators.confirmPassword(value, _passwordController.text);

  Future<void> _onCreateAccount() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    await ref
        .read(authControllerProvider.notifier)
        .registerWithEmailAndPassword(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    // Errors are surfaced via ref.listen; on success GoRouter redirects home.
  }

  Future<void> _onGoogleSignUp() async {
    FocusScope.of(context).unfocus();
    await ref.read(authControllerProvider.notifier).signInWithGoogle();
    // Errors are surfaced via ref.listen.
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final locale = Localizations.localeOf(context).languageCode;

    // Surface async errors once when emitted.
    ref.listen<AsyncValue<void>>(authControllerProvider, (prev, next) {
      final error = next.error;
      if (error != null && error is AuthFailure) {
        if (error.code == AuthFailureCode.cancelled) return; // graceful
        _showSnack(error.localizedMessage(locale));
      }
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
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            const Center(child: SkyWatchLogo(size: 72)),
                            const SizedBox(height: AppSpacing.md),
                            Center(
                              child: Text(
                                'Create account',
                                style: AppTextStyles.headlineMedium,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Center(
                              child: Text(
                                'Join ${AppConstants.appName} and track every flight.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodyMedium,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              decoration: BoxDecoration(
                                gradient: AppColors.surfaceGradient,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  TextFormField(
                                    controller: _nameController,
                                    textInputAction: TextInputAction.next,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    autofillHints: const [AutofillHints.name],
                                    validator: _validateName,
                                    decoration: const InputDecoration(
                                      labelText: 'Full name',
                                      hintText: 'Your name',
                                      prefixIcon: Icon(Icons.person_outline),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md + 2),
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    validator: Validators.email,
                                    decoration: const InputDecoration(
                                      labelText: 'Email',
                                      hintText: 'you@example.com',
                                      prefixIcon: Icon(Icons.email_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md + 2),
                                  TextFormField(
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
                                    ],
                                    validator: Validators.password,
                                    onChanged: (_) =>
                                        _formKey.currentState?.validate(),
                                    decoration: InputDecoration(
                                      labelText: 'Password',
                                      hintText: 'At least 8 characters',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                      ),
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Show password'
                                            : 'Hide password',
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md + 2),
                                  TextFormField(
                                    controller: _confirmPasswordController,
                                    obscureText: _obscureConfirmPassword,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
                                    ],
                                    validator: _validateConfirmPassword,
                                    onFieldSubmitted: (_) => _onCreateAccount(),
                                    decoration: InputDecoration(
                                      labelText: 'Confirm password',
                                      hintText: 'Re-enter password',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                      ),
                                      suffixIcon: IconButton(
                                        tooltip: _obscureConfirmPassword
                                            ? 'Show password'
                                            : 'Hide password',
                                        icon: Icon(
                                          _obscureConfirmPassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscureConfirmPassword =
                                              !_obscureConfirmPassword,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  GradientButton(
                                    label: 'Create Account',
                                    isLoading: isLoading,
                                    onPressed: isLoading
                                        ? null
                                        : _onCreateAccount,
                                    icon: const Icon(
                                      Icons.person_add_rounded,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            const _OrDivider(label: 'or'),
                            const SizedBox(height: AppSpacing.xl),
                            OutlinedButton(
                              onPressed: isLoading ? null : _onGoogleSignUp,
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  _GoogleMark(),
                                  SizedBox(width: AppSpacing.md),
                                  Text('Continue with Google'),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            Center(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  Text(
                                    'Already have an account? ',
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                  GestureDetector(
                                    onTap: () => context.go(AppRoutes.login),
                                    child: Text(
                                      'Sign In',
                                      style: AppTextStyles.labelMedium.copyWith(
                                        color: AppColors.accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Center(
                              child: TextButton.icon(
                                onPressed: () => context.go(AppRoutes.login),
                                icon: const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 18,
                                ),
                                label: const Text('Back to Login'),
                              ),
                            ),
                          ],
                        ),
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

  String? _validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter your full name.';
    if (trimmed.length < 2) return 'Please enter a valid name.';
    return null;
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
