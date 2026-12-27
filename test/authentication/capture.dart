import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:skywatch/app/theme/app_theme.dart';
import 'package:skywatch/features/profile/presentation/screens/profile_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/flights_list_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/flight_details_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/statistics_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:skywatch/core/services/shared_preferences_service.dart';
import 'package:skywatch/features/authentication/domain/entities/user_profile.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';
import 'package:skywatch/features/authentication/presentation/screens/login_screen.dart';
import 'package:skywatch/features/flight_tracking/domain/repositories/flights_repository.dart';
import 'package:skywatch/features/flight_tracking/presentation/providers/flights_providers.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_flights_repository.dart';
import '../fakes/fake_user_profile_repository.dart';

void main() {
  testWidgets('Capture demo screens', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
    });
    final sharedPreferences = await SharedPreferences.getInstance();

    final fakeAuth = FakeAuthRepository(user: FakeAuthRepository.testUser);
    final fakeProfile = FakeUserProfileRepository(
      profile: const UserProfile(
        uid: 'test-uid',
        name: 'Test Pilot',
        email: 'test@skywatch.app',
        provider: 'password',
      ),
    );

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    final sdk =
        Platform.environment['FLUTTER_ROOT'] ??
        File(
          Platform.resolvedExecutable,
        ).parent.parent.parent.parent.parent.parent.path;
    for (final pair in [
      ('Roboto', '$sdk/bin/cache/artifacts/material_fonts/roboto-regular.ttf'),
      (
        'MaterialIcons',
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      final loader = FontLoader(pair.$1)
        ..addFont(
          Future.value(ByteData.sublistView(File(pair.$2).readAsBytesSync())),
        );
      await loader.load();
    }
    for (final entry in const <String, Widget>{
      '01-login': LoginScreen(),
      '02-flights': FlightsListScreen(),
      '03-details': FlightDetailsScreen(icao24: 'abc123'),
      '04-statistics': StatisticsScreen(),
      '05-profile': ProfileScreen(),
    }.entries) {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(entry.key),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            userProfileRepositoryProvider.overrideWithValue(fakeProfile),
            // Phase 3: Home now hosts the Live Map; fake flight data so no
            // real OpenSky request is attempted in tests.
            flightsRepositoryProvider.overrideWithValue(
              FakeFlightsRepository(),
            ),
            flightsConfigProvider.overrideWithValue(
              const FlightsConfig(autoRefresh: false),
            ),
          ],

          child: MaterialApp(
            theme: AppTheme.dark,
            debugShowCheckedModeBanner: false,
            home: RepaintBoundary(
              key: const ValueKey('capture'),
              child: entry.value,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final layer = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('capture')),
      );
      await tester.runAsync(() async {
        final image = await layer.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          'docs/screens/${entry.key}.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }
  });
}
