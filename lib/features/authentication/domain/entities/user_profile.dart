/// Firestore user profile stored at `users/{uid}`.
///
/// Field names match Firestore. `createdAt` / `updatedAt` are populated with
/// server timestamps. All fields except [uid] are optional so incomplete or
/// legacy documents are handled safely.
class UserProfile {
  const UserProfile({
    required this.uid,
    this.name,
    this.email,
    this.photoUrl,
    this.provider,
    this.createdAt,
    this.updatedAt,
  });

  /// Document id / Firebase uid.
  final String uid;

  /// Display name.
  final String? name;

  /// Email address.
  final String? email;

  /// Photo URL.
  final String? photoUrl;

  /// Sign-in provider used to create the account (`password`, `google.com`).
  final String? provider;

  /// When the profile was created (server timestamp), if known.
  final DateTime? createdAt;

  /// When the profile was last updated (server timestamp), if known.
  final DateTime? updatedAt;

  /// Creates a profile from a Firestore document map, tolerating missing
  /// fields. [uid] falls back to [documentId] when absent in the payload.
  factory UserProfile.fromFirestore(
    Map<String, dynamic>? data, {
    required String documentId,
  }) {
    final d = data ?? const <String, dynamic>{};
    return UserProfile(
      uid: (d['uid'] as String?)?.trim().isNotEmpty == true
          ? d['uid'] as String
          : documentId,
      name: d['name'] as String?,
      email: d['email'] as String?,
      photoUrl: d['photoUrl'] as String?,
      provider: d['provider'] as String?,
      createdAt: _parseTimestamp(d['createdAt']),
      updatedAt: _parseTimestamp(d['updatedAt']),
    );
  }

  /// Firestore field map (excluding server timestamps, which the data source
  /// injects). `uid` is always written.
  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'uid': uid,
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'provider': provider,
    };
  }

  UserProfile copyWith({
    String? name,
    String? email,
    String? photoUrl,
    String? provider,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      provider: provider ?? this.provider,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseTimestamp(Object? value) {
    // Firestore returns `Timestamp`; avoid a hard dependency in the entity by
    // accepting anything exposing `toDate()`, plus ISO strings / null.
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    try {
      final dynamic v = value;
      final DateTime result = v.toDate() as DateTime;
      return result;
    } on NoSuchMethodError {
      // fall through
    } catch (_) {
      // fall through
    }
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
