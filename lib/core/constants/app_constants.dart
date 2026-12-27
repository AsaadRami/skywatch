/// App-wide constant values.
abstract final class AppConstants {
  /// Display name of the application.
  static const String appName = 'SkyWatch';

  /// Marketing tagline shown on the splash screen.
  static const String appTagline = 'Explore The Sky. Track Every Flight.';

  /// Android application id / package name.
  static const String packageName = 'com.asaadrami.skywatch';

  /// SharedPreferences key recording that onboarding was completed.
  static const String onboardingCompletedKey = 'onboarding_completed';

  /// SharedPreferences key for followed flight ICAO24 addresses.
  /// Device-local persistence (no Firestore schema change; see Phase 4 notes).
  static const String followedFlightsKey = 'followed_flights_v1';

  /// SharedPreferences key for favourite areas (JSON list).
  static const String favouriteAreasKey = 'favourite_areas_v1';
}
