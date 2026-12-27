import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/router.dart';
import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/widgets/app_background.dart';
import '../../domain/entities/flight.dart';
import '../providers/flights_providers.dart';
import '../providers/followed_flights_providers.dart';
import '../widgets/flight_card.dart';
import '../widgets/flights_states.dart';

/// Screen 9 — Followed Flights: bookmarked aircraft.
class FollowedFlightsScreen extends ConsumerWidget {
  const FollowedFlightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followed = ref.watch(followedFlightsProvider);
    final liveFlights =
        ref.watch(flightsProvider).value?.data?.flights ?? const <Flight>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Followed Flights'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          child: followed.isEmpty
              ? FlightsStates.empty(
                  title: 'No followed flights yet',
                  message:
                      'Open a flight from the map or the flights list and tap the bookmark to follow it here.',
                  icon: Icons.bookmark_border_rounded,
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.pagePadding),
                  itemCount: followed.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final icao24 = followed.elementAt(index);
                    Flight? live;
                    for (final flight in liveFlights) {
                      if (flight.icao24 == icao24 ||
                          'call:${flight.callsign?.trim().toLowerCase()}' ==
                              icao24) {
                        live = flight;
                        break;
                      }
                    }
                    return _FollowedItem(
                      icao24: icao24,
                      liveFlight: live,
                      onUnfollow: () => ref
                          .read(followedFlightsProvider.notifier)
                          .toggle(icao24),
                      onOpen: live == null
                          ? null
                          : () => context.push(
                              AppRoutes.flightDetailsPath(live!.icao24),
                            ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _FollowedItem extends StatelessWidget {
  const _FollowedItem({
    required this.icao24,
    required this.liveFlight,
    required this.onUnfollow,
    required this.onOpen,
  });

  final String icao24;
  final Flight? liveFlight;
  final VoidCallback onUnfollow;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final live = liveFlight;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: live != null
              ? FlightCard(flight: live, onTap: onOpen!)
              : Container(
                  padding: const EdgeInsets.all(AppSpacing.md + 2),
                  decoration: BoxDecoration(
                    gradient: AppColors.surfaceGradient,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.search_off_rounded,
                        color: AppColors.secondaryText,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              icao24.replaceFirst('call:', '').toUpperCase(),
                              style: AppTextStyles.titleMedium,
                            ),
                            Text(
                              'Not in current area data',
                              style: AppTextStyles.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        IconButton(
          tooltip: 'Unfollow flight',
          icon: const Icon(Icons.bookmark_rounded, color: AppColors.accent),
          onPressed: onUnfollow,
        ),
      ],
    );
  }
}
