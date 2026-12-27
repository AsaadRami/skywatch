import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/features/authentication/domain/entities/user_entity.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';
import 'package:skywatch/features/authentication/presentation/screens/forgot_password_screen.dart';
import 'package:skywatch/features/authentication/presentation/screens/login_screen.dart';
import 'package:skywatch/features/authentication/presentation/screens/sign_up_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/area_picker_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/aviation_glossary_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/favourite_areas_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/followed_flights_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/statistics_screen.dart';
import 'package:skywatch/features/profile/presentation/screens/profile_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/flight_details_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/flights_list_screen.dart';
import 'package:skywatch/features/home/presentation/screens/home_screen.dart';
import 'package:skywatch/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:skywatch/features/splash/presentation/screens/splash_screen.dart';

/// Named navigation routes for SkyWatch.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signUp = '/signup';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String flightsList = '/flights';
  static const String areaPicker = '/area-picker';
  static const String followedFlights = '/followed-flights';
  static const String statistics = '/statistics';
  static const String glossary = '/glossary';
  static const String favouriteAreas = '/favourite-areas';
  static const String profile = '/profile';

  /// Flight Details route for an ICAO24 address, e.g. `/flight/abc123`.
  static String flightDetailsPath(String icao24) =>
      '/flight/${Uri.encodeComponent(icao24)}';
}

/// Provides the app-wide [GoRouter].
final routerProvider = Provider<GoRouter>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);

  // Track the latest auth value from the repository stream. Redirects read
  // this snapshot (never mutate providers during build); the refresh
  // listenable re-evaluates redirects on every auth-state change. Reading
  // authStateProvider directly here raced its first emission (still
  // AsyncLoading when splash navigated), stranding users on /login.
  UserEntity? latestUser;
  var authInitialized = false;

  // Notify GoRouter to re-evaluate redirects on every auth-state change.
  final refreshStream = GoRouterRefreshStream(
    authRepository.authStateChanges(),
    onData: (user) {
      latestUser = user;
      authInitialized = true;
    },
  );

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    refreshListenable: refreshStream,
    // Redirect only reads the tracked snapshot; it never mutates providers.
    redirect: (BuildContext context, GoRouterState state) {
      if (!authInitialized) return null;
      return resolveAuthRedirect(
        location: state.matchedLocation,
        authState: AsyncData<UserEntity?>(latestUser),
      );
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        name: 'signUp',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgotPassword',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.flightsList,
        name: 'flightsList',
        builder: (context, state) => const FlightsListScreen(),
      ),
      GoRoute(
        path: AppRoutes.areaPicker,
        name: 'areaPicker',
        builder: (context, state) => const AreaPickerScreen(),
      ),
      GoRoute(
        path: '/flight/:icao24',
        name: 'flightDetails',
        builder: (context, state) =>
            FlightDetailsScreen(icao24: state.pathParameters['icao24'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.followedFlights,
        name: 'followedFlights',
        builder: (context, state) => const FollowedFlightsScreen(),
      ),
      GoRoute(
        path: AppRoutes.statistics,
        name: 'statistics',
        builder: (context, state) => const StatisticsScreen(),
      ),
      GoRoute(
        path: AppRoutes.glossary,
        name: 'glossary',
        builder: (context, state) => const AviationGlossaryScreen(),
      ),
      GoRoute(
        path: AppRoutes.favouriteAreas,
        name: 'favouriteAreas',
        builder: (context, state) => const FavouriteAreasScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );

  ref.onDispose(refreshStream.dispose);
  ref.onDispose(router.dispose);
  return router;
}, name: 'routerProvider');

/// Public routes that don't require authentication.
bool _isPublicRoute(String location) {
  switch (location) {
    case AppRoutes.splash:
    case AppRoutes.onboarding:
    case AppRoutes.login:
    case AppRoutes.signUp:
    case AppRoutes.forgotPassword:
      return true;
    default:
      return false;
  }
}

/// Pure redirect resolver (no provider mutation; easily unit-testable).
///
/// - `/splash` is always allowed (it self-navigates preserving Phase 1).
/// - While auth state is still loading, don't force redirects yet; the
///   refresh listenable re-runs once known.
/// - Authenticated users can't access login/sign-up/onboarding -> `/home`.
/// - Unauthenticated users can't access protected screens -> `/login`.
@visibleForTesting
String? resolveAuthRedirect({
  required String location,
  required AsyncValue<UserEntity?> authState,
}) {
  if (location == AppRoutes.splash) return null;

  if (authState.isLoading && !authState.hasValue) return null;

  final isAuthenticated = authState.value != null;

  if (isAuthenticated) {
    // Authenticated users skip auth screens + onboarding.
    if (location == AppRoutes.onboarding ||
        location == AppRoutes.login ||
        location == AppRoutes.signUp ||
        location == AppRoutes.forgotPassword) {
      return AppRoutes.home;
    }
    return null;
  }

  // Unauthenticated.
  if (!_isPublicRoute(location)) {
    return AppRoutes.login;
  }
  return null;
}

/// [ChangeNotifier] that fires when a [Stream] emits, for GoRouter refresh.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(
    Stream<UserEntity?> stream, {
    required void Function(UserEntity?) onData,
  }) {
    _subscription = stream.listen(
      (user) {
        onData(user);
        notifyListeners();
      },
      onError: (Object error, StackTrace stack) {
        // Treat stream errors as signed-out so navigation stays sane.
        onData(null);
        notifyListeners();
      },
    );
  }

  late final StreamSubscription<UserEntity?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
