import 'onboarding_icon.dart';

/// A single onboarding page's content.
class OnboardingPageEntity {
  const OnboardingPageEntity({
    required this.title,
    required this.description,
    required this.icon,
  });

  /// Page headline.
  final String title;

  /// Supporting copy.
  final String description;

  /// Semantic icon shown for the page.
  final OnboardingIcon icon;
}
