import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/datasources/user_profile_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/user_profile_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/user_profile_repository.dart';

/// Firebase Auth data source.
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSource(),
  name: 'authRemoteDataSourceProvider',
);

/// Firestore user-profile data source.
final userProfileRemoteDataSourceProvider =
    Provider<UserProfileRemoteDataSource>(
      (ref) => UserProfileRemoteDataSource(),
      name: 'userProfileRemoteDataSourceProvider',
    );

/// Firestore user-profile repository.
final userProfileRepositoryProvider = Provider<UserProfileRepository>(
  (ref) =>
      UserProfileRepositoryImpl(ref.watch(userProfileRemoteDataSourceProvider)),
  name: 'userProfileRepositoryProvider',
);

/// Authentication repository (Firebase is the source of truth).
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
    userProfileRepository: ref.watch(userProfileRepositoryProvider),
  ),
  name: 'authRepositoryProvider',
);

/// Reactive Firebase authentication state. Emits `null` when signed out.
final authStateProvider = StreamProvider<UserEntity?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
  name: 'authStateProvider',
);

/// Convenience: currently authenticated user (or `null`), non-async snapshot.
final currentUserProvider = Provider<UserEntity?>(
  (ref) => ref.watch(authStateProvider).value,
  name: 'currentUserProvider',
);

/// Firestore profile for the signed-in user; `null` when signed out / missing.
final currentUserProfileProvider = StreamProvider<UserProfile?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream<UserProfile?>.value(null);
  }
  return ref.watch(userProfileRepositoryProvider).watchUserProfile(user.uid);
}, name: 'currentUserProfileProvider');
