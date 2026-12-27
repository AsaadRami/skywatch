import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'features/authentication/presentation/providers/auth_providers.dart';
import 'features/flight_tracking/presentation/providers/cloud_library.dart';
import 'core/services/shared_preferences_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Firebase before runApp using generated platform options.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 2. Initialize Google Sign-In once (native platforms only; web uses
  //    Firebase Authentication's popup flow, not google_sign_in).
  if (!kIsWeb) {
    try {
      await GoogleSignIn.instance.initialize();
    } catch (e) {
      // Misconfiguration (e.g. missing SHA / server client id) must not crash
      // app startup; Google Sign-In surfaces a clear error at use time.
      if (kDebugMode) {
        debugPrint('GoogleSignIn.initialize failed: ${e.runtimeType}');
      }
    }
  }

  // 3. Preserve SharedPreferences initialization + ProviderScope setup.
  final sharedPreferences = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        libraryOwnerProvider.overrideWith(
          (ref) => ref.watch(currentUserProvider)?.uid,
        ),
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      ],
      child: const SkyWatchApp(),
    ),
  );
}
