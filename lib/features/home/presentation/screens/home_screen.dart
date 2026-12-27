import 'package:flutter/material.dart';

import 'package:skywatch/features/flight_tracking/presentation/screens/live_map_screen.dart';

/// Authenticated landing route (`/home`).
///
/// Phase 2 shipped this as a temporary user/logout placeholder; Phase 3
/// replaces its content with the Live Map (screen 5), which also surfaces
/// the signed-in user and Logout action.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const LiveMapScreen();
}
