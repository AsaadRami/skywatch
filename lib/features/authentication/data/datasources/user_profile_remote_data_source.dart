import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/user_profile.dart';

/// Cloud Firestore data source for `users/{uid}` profiles.
class UserProfileRemoteDataSource {
  UserProfileRemoteDataSource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const String collectionPath = 'users';

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(collectionPath);

  Future<UserProfile?> getUserProfile(String uid) async {
    final snapshot = await _users.doc(uid).get();
    if (!snapshot.exists) return null;
    return UserProfile.fromFirestore(snapshot.data(), documentId: snapshot.id);
  }

  Stream<UserProfile?> watchUserProfile(String uid) {
    return _users.doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return UserProfile.fromFirestore(
        snapshot.data(),
        documentId: snapshot.id,
      );
    });
  }

  Future<void> createOrUpdateProfile(UserProfile profile) async {
    final reference = _users.doc(profile.uid);
    final existing = await reference.get();

    // Only write non-null fields; merge so existing data isn't overwritten.
    final payload = profile.toFirestore()
      ..removeWhere((_, value) => value == null)
      ..['uid'] = profile.uid
      ..['updatedAt'] = FieldValue.serverTimestamp();

    if (!existing.exists) {
      payload['createdAt'] = FieldValue.serverTimestamp();
    }

    await reference.set(payload, SetOptions(merge: true));
  }

  Future<void> updateProfile(
    String uid, {
    String? name,
    String? photoUrl,
  }) async {
    final reference = _users.doc(uid);
    final payload = <String, dynamic>{
      'uid': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (name != null) payload['name'] = name;
    if (photoUrl != null) payload['photoUrl'] = photoUrl;

    await reference.set(payload, SetOptions(merge: true));
  }
}
