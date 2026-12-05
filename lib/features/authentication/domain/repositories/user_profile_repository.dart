import '../entities/user_profile.dart';

/// Contract for Firestore user profiles at `users/{uid}`.
abstract class UserProfileRepository {
  /// Fetch a profile once; returns `null` if the document is missing.
  Future<UserProfile?> getUserProfile(String uid);

  /// Stream a profile; emits `null` when missing.
  Stream<UserProfile?> watchUserProfile(String uid);

  /// Create or merge profile data without overwriting unnecessarily.
  ///
  /// Sets `updatedAt`; sets `createdAt` only when creating. Existing profile
  /// fields not provided are preserved (`SetOptions(merge: true)`).
  Future<void> createOrUpdateProfile(UserProfile profile);

  /// Update mutable fields; always bumps `updatedAt`.
  Future<void> updateProfile(String uid, {String? name, String? photoUrl});
}
