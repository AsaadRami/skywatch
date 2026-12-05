/// Application-level authenticated user (Firebase Auth is the source of truth).
class UserEntity {
  const UserEntity({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    this.emailVerified = false,
    this.provider,
  });

  /// Firebase user id.
  final String uid;

  /// Verified email address, if available.
  final String? email;

  /// Display name from Firebase / Google, if available.
  final String? displayName;

  /// Photo URL from Firebase / Google, if available.
  final String? photoUrl;

  /// Whether the email has been verified.
  final bool emailVerified;

  /// Primary sign-in provider id (e.g. `password`, `google.com`), if known.
  final String? provider;

  /// Best-effort display name falling back to email.
  String get nameOrEmail => (displayName?.trim().isNotEmpty ?? false)
      ? displayName!.trim()
      : (email ?? 'SkyWatch user');

  UserEntity copyWith({
    String? email,
    String? displayName,
    String? photoUrl,
    bool? emailVerified,
    String? provider,
  }) {
    return UserEntity(
      uid: uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      emailVerified: emailVerified ?? this.emailVerified,
      provider: provider ?? this.provider,
    );
  }
}
