import 'package:skywatch/features/authentication/domain/entities/user_profile.dart';
import 'package:skywatch/features/authentication/domain/repositories/user_profile_repository.dart';

/// Test fake [UserProfileRepository].
class FakeUserProfileRepository implements UserProfileRepository {
  FakeUserProfileRepository({UserProfile? profile}) : _profile = profile;

  UserProfile? _profile;
  final List<UserProfile> createdOrUpdated = <UserProfile>[];
  final List<({String uid, String? name, String? photoUrl})> updates =
      <({String uid, String? name, String? photoUrl})>[];

  @override
  Future<UserProfile?> getUserProfile(String uid) async => _profile;

  @override
  Stream<UserProfile?> watchUserProfile(String uid) =>
      Stream<UserProfile?>.value(_profile);

  @override
  Future<void> createOrUpdateProfile(UserProfile profile) async {
    createdOrUpdated.add(profile);
    _profile = profile;
  }

  @override
  Future<void> updateProfile(
    String uid, {
    String? name,
    String? photoUrl,
  }) async {
    updates.add((uid: uid, name: name, photoUrl: photoUrl));
  }
}
