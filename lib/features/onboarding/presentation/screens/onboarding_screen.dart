import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/router.dart';
import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/widgets/app_background.dart';
import 'package:skywatch/core/widgets/gradient_button.dart';
import '../controllers/onboarding_controller.dart';
import '../providers/onboarding_providers.dart';
import '../widgets/onboarding_indicator.dart';
import '../widgets/onboarding_page.dart';

/// Three-page animated onboarding flow.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final PageController _pageController;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    // Only set up our own PageController here. Provider state is never
    // mutated during initState/build; the controller starts at page 0 and
    // `onPageChanged` keeps it in sync after the first frame.
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    try {
      await ref.read(onboardingRepositoryProvider).completeOnboarding();
      if (!mounted) return;
      context.go(AppRoutes.login);
    } finally {
      if (mounted) setState(() => _isCompleting = false);
    }
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: AppDurations.medium,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = ref.watch(onboardingPagesProvider);
    final currentPage = ref.watch(onboardingControllerProvider);
    final pageCount = pages.length;
    final isLastPage = currentPage >= pageCount - 1;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              _Header(
                showSkip: !isLastPage,
                onSkip: _isCompleting ? null : _completeOnboarding,
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  physics: const BouncingScrollPhysics(),
                  itemCount: pageCount,
                  onPageChanged: (index) => ref
                      .read(onboardingControllerProvider.notifier)
                      .setPage(index),
                  itemBuilder: (context, index) =>
                      OnboardingPage(page: pages[index]),
                ),
              ),
              _Footer(
                pageCount: pageCount,
                currentPage: currentPage,
                isLastPage: isLastPage,
                isCompleting: _isCompleting,
                onDotTapped: _goToPage,
                onNext: () => _goToPage(currentPage + 1),
                onGetStarted: _completeOnboarding,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.showSkip, required this.onSkip});

  final bool showSkip;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pagePadding,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: SizedBox(
        height: 44,
        child: Row(
          children: <Widget>[
            const Spacer(),
            AnimatedOpacity(
              opacity: showSkip ? 1.0 : 0.0,
              duration: AppDurations.fast,
              child: IgnorePointer(
                ignoring: !showSkip,
                child: TextButton(
                  onPressed: onSkip,
                  child: const Text('Skip', style: AppTextStyles.labelMedium),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.pageCount,
    required this.currentPage,
    required this.isLastPage,
    required this.isCompleting,
    required this.onDotTapped,
    required this.onNext,
    required this.onGetStarted,
  });

  final int pageCount;
  final int currentPage;
  final bool isLastPage;
  final bool isCompleting;
  final ValueChanged<int> onDotTapped;
  final VoidCallback onNext;
  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pagePadding,
        AppSpacing.md,
        AppSpacing.pagePadding,
        AppSpacing.xl,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            OnboardingIndicator(
              pageCount: pageCount,
              currentPage: currentPage,
              onDotTapped: isCompleting ? null : onDotTapped,
            ),
            const SizedBox(height: AppSpacing.xl),
            if (isLastPage)
              GradientButton(
                label: 'Get Started',
                isLoading: isCompleting,
                onPressed: onGetStarted,
                icon: const Icon(Icons.arrow_forward_rounded, size: 20),
              )
            else
              GradientButton(
                label: 'Next',
                onPressed: isCompleting ? null : onNext,
                icon: const Icon(Icons.arrow_forward_rounded, size: 20),
              ),
            const SizedBox(height: AppSpacing.sm),
            // Quiet hint line keeps footer height stable across pages.
            Text(
              'Page ${currentPage + 1} of $pageCount',
              style: AppTextStyles.labelSmall.copyWith(color: AppColors.hint),
            ),
          ],
        ),
      ),
    );
  }
}
