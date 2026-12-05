import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:skywatch/core/services/shared_preferences_service.dart';
import '../../data/datasources/onboarding_local_data_source.dart';
import '../../data/repositories/onboarding_repository_impl.dart';
import '../../domain/entities/onboarding_page_entity.dart';
import '../../domain/repositories/onboarding_repository.dart';

/// Provides the [OnboardingRepository] implementation.
final onboardingRepositoryProvider = Provider<OnboardingRepository>(
  (ref) => OnboardingRepositoryImpl(
    sharedPreferences: ref.watch(sharedPreferencesProvider),
    localDataSource: const OnboardingLocalDataSource(),
  ),
  name: 'onboardingRepositoryProvider',
);

/// Provides the ordered onboarding pages.
final onboardingPagesProvider = Provider<List<OnboardingPageEntity>>(
  (ref) => ref.watch(onboardingRepositoryProvider).getPages(),
  name: 'onboardingPagesProvider',
);
