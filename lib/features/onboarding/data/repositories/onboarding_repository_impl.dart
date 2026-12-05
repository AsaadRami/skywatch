import 'package:shared_preferences/shared_preferences.dart';

import 'package:skywatch/core/constants/app_constants.dart';
import '../../domain/entities/onboarding_page_entity.dart';
import '../../domain/repositories/onboarding_repository.dart';
import '../datasources/onboarding_local_data_source.dart';

/// [OnboardingRepository] backed by a [OnboardingLocalDataSource] for content
/// and [SharedPreferences] for completion persistence.
class OnboardingRepositoryImpl implements OnboardingRepository {
  OnboardingRepositoryImpl({
    required SharedPreferences sharedPreferences,
    OnboardingLocalDataSource localDataSource =
        const OnboardingLocalDataSource(),
    String completionKey = AppConstants.onboardingCompletedKey,
  }) : _sharedPreferences = sharedPreferences,
       _localDataSource = localDataSource,
       _completionKey = completionKey;

  final SharedPreferences _sharedPreferences;
  final OnboardingLocalDataSource _localDataSource;
  final String _completionKey;

  @override
  List<OnboardingPageEntity> getPages() => _localDataSource.getPages();

  @override
  Future<bool> isOnboardingCompleted() async =>
      _sharedPreferences.getBool(_completionKey) ?? false;

  @override
  Future<void> completeOnboarding() async {
    await _sharedPreferences.setBool(_completionKey, true);
  }
}
