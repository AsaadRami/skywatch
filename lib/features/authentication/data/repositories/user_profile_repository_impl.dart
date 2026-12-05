import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/user_profile_repository.dart';
import '../datasources/user_profile_remote_data_source.dart';

/// [UserProfileRepository] backed by [UserProfileRemoteDataSource] (Firestore).
class UserProfileRepositoryImpl implements UserProfileRepository {
  UserProfileRepositoryImpl(this._dataSource);

  final UserProfileRemoteDataSource _dataSource;

  @override
  Future<UserProfile?> getUserProfile(String uid) =>
      _dataSource.getUserProfile(uid);

  @override
  Stream<UserProfile?> watchUserProfile(String uid) =>
      _dataSource.watchUserProfile(uid);

  @override
  Future<void> createOrUpdateProfile(UserProfile profile) =>
      _dataSource.createOrUpdateProfile(profile);

  @override
  Future<void> updateProfile(String uid, {String? name, String? photoUrl}) =>
      _dataSource.updateProfile(uid, name: name, photoUrl: photoUrl);
}
