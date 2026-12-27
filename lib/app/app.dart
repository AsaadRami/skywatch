import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:skywatch/core/constants/app_constants.dart';
import '../features/flight_tracking/presentation/providers/cloud_library.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Root widget of the SkyWatch application.
class SkyWatchApp extends ConsumerWidget {
  const SkyWatchApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      scaffoldMessengerKey: libraryMessenger,
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: router,
    );
  }
}
