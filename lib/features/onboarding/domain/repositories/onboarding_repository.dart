import '../entities/onboarding_page_entity.dart';

/// Contract for onboarding content + completion persistence.
abstract class OnboardingRepository {
  /// Returns the ordered list of onboarding pages.
  List<OnboardingPageEntity> getPages();

  /// Whether the user has already completed onboarding.
  Future<bool> isOnboardingCompleted();

  /// Persists that onboarding has been completed.
  Future<void> completeOnboarding();
}
