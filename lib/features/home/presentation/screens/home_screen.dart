import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/router.dart';
import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/widgets/app_background.dart';
import 'package:skywatch/core/widgets/gradient_button.dart';
import 'package:skywatch/core/widgets/skywatch_logo.dart';
import 'package:skywatch/features/authentication/presentation/controllers/auth_controller.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';

/// Temporary authenticated home screen (Phase 2 placeholder for Phase 3).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(currentUserProfileProvider).value;
    final isSigningOut = ref.watch(authControllerProvider).isLoading;

    final displayName = profile?.name?.trim().isNotEmpty == true
        ? profile!.name!.trim()
        : (user?.nameOrEmail ?? AppConstants.appName);
    final email = profile?.email ?? user?.email ?? '';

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
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const Center(child: SkyWatchLogo(size: 96)),
                          const SizedBox(height: AppSpacing.lg),
                          Center(
                            child: Text(
                              AppConstants.appName,
                              style: AppTextStyles.wordmark,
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Welcome back',
                                  style: AppTextStyles.labelMedium,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  displayName,
                                  style: AppTextStyles.headlineMedium,
                                ),
                                if (email.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    email,
                                    style: AppTextStyles.bodyMedium,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          GradientButton(
                            label: 'Logout',
                            isLoading: isSigningOut,
                            icon: const Icon(Icons.logout_rounded, size: 20),
                            onPressed: () => _onLogout(context, ref),
                          ),
                        ],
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

  Future<void> _onLogout(BuildContext context, WidgetRef ref) async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (!context.mounted) return;
    // Router reacts to auth-state change; explicitly go to login as well.
    context.go(AppRoutes.login);
  }
}
