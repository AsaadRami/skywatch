import '../../domain/entities/onboarding_icon.dart';
import '../../domain/entities/onboarding_page_entity.dart';

/// Local source of onboarding page content.
///
/// Content is bundled with the app; no network is required.
class OnboardingLocalDataSource {
  const OnboardingLocalDataSource();

  List<OnboardingPageEntity> getPages() => const <OnboardingPageEntity>[
    OnboardingPageEntity(
      title: 'See Planes Live',
      description:
          'Explore aircraft flying across the world with live tracking.',
      icon: OnboardingIcon.flight,
    ),
    OnboardingPageEntity(
      title: 'Follow Any Flight',
      description:
          'Track your favorite aircraft and stay updated on their journey.',
      icon: OnboardingIcon.trackChanges,
    ),
    OnboardingPageEntity(
      title: 'Discover Aviation',
      description: 'Learn aviation terminology and explore flight statistics.',
      icon: OnboardingIcon.insights,
    ),
  ];
}
