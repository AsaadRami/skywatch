import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Riverpod controller tracking the current onboarding page index.
class OnboardingController extends Notifier<int> {
  @override
  int build() => 0;

  /// Updates the current page index.
  void setPage(int page) {
    if (page == state) return;
    state = page;
  }

  /// Resets back to the first page.
  void reset() => state = 0;
}

/// Provides the [OnboardingController].
final onboardingControllerProvider =
    NotifierProvider<OnboardingController, int>(
      OnboardingController.new,
      name: 'onboardingControllerProvider',
      // Fresh state each time the onboarding screen is mounted; replaces
      // mutating provider state during widget initialization.
      isAutoDispose: true,
    );
