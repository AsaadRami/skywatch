import '../providers/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/widgets/app_background.dart';
import 'package:skywatch/core/widgets/gradient_button.dart';
import '../../domain/entities/flight.dart';
import '../../domain/entities/flights_failure.dart';
import '../providers/flights_providers.dart';
import '../providers/followed_flights_providers.dart';
import '../widgets/flight_card.dart';
import '../widgets/flights_states.dart';

/// Screen 7 — Flight Details for one aircraft (looked up by ICAO24 in the
/// shared cached flight data).
class FlightDetailsScreen extends ConsumerWidget {
  const FlightDetailsScreen({super.key, required this.icao24});

  final String icao24;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flightsAsync = ref.watch(flightsProvider);
    final flight = ref.read(flightsProvider.notifier).lookup(icao24);
    final result = flightsAsync.value?.data;

    final followKey = flight?.callsign?.trim().isNotEmpty == true
        ? 'call:${flight!.callsign!.trim().toLowerCase()}'
        : icao24.toLowerCase();
    final isFollowed = ref.watch(followedFlightsProvider).contains(followKey);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flight Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('flight-follow-toggle'),
            tooltip: isFollowed ? 'Unfollow flight' : 'Follow flight',
            icon: Icon(
              isFollowed
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: isFollowed ? AppColors.accent : null,
            ),
            onPressed: () =>
                ref.read(followedFlightsProvider.notifier).toggle(followKey),
          ),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: _buildBody(context, ref, flight, result, flightsAsync),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    Flight? flight,
    FlightsResult? result,
    AsyncValue<FlightsUiState> flightsState,
  ) {
    if (flight == null) {
      if (flightsState.isLoading && result == null) {
        return FlightsStates.loading(message: 'Loading flight…');
      }
      return FlightsStates.empty(
        title: 'Flight not available',
        message:
            'This aircraft is not in the latest data. It may have left the area or the data may be stale.',
        icon: Icons.search_off_rounded,
        onRetry: () =>
            ref.read(flightsProvider.notifier).refresh(forceRefresh: true),
      );
    }

    final lastUpdate = flight.lastUpdate;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  gradient: AppColors.surfaceGradient,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          flight.onGround
                              ? Icons.flight_land_rounded
                              : Icons.flight_rounded,
                          size: 36,
                          color: flight.onGround
                              ? AppColors.secondaryText
                              : AppColors.accent,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                flight.displayName,
                                style: AppTextStyles.headlineMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                flight.onGround ? 'On ground' : 'Airborne',
                                style: AppTextStyles.labelMedium.copyWith(
                                  color: flight.onGround
                                      ? AppColors.warning
                                      : AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _DetailRow(
                      icon: Icons.tag_rounded,
                      label: 'ICAO24',
                      value: flight.icao24.toUpperCase(),
                    ),
                    _DetailRow(
                      icon: Icons.sell_rounded,
                      label: 'Callsign',
                      value: flight.callsign ?? '—',
                    ),
                    _DetailRow(
                      icon: Icons.public_rounded,
                      label: 'Origin country',
                      value: (flight.originCountry?.isNotEmpty ?? false)
                          ? flight.originCountry!
                          : '—',
                    ),
                    _DetailRow(
                      icon: Icons.height_rounded,
                      label: 'Altitude (barometric)',
                      value: formatAltitude(
                        flight.baroAltitude,
                        ref.watch(unitsProvider),
                      ),
                    ),
                    _DetailRow(
                      icon: Icons.speed_rounded,
                      label: 'Speed',
                      value: formatSpeed(
                        flight.velocity,
                        ref.watch(unitsProvider),
                      ),
                    ),
                    _DetailRow(
                      icon: Icons.explore_rounded,
                      label: 'Heading',
                      value: formatHeading(flight.heading),
                    ),
                    _DetailRow(
                      icon: Icons.location_on_rounded,
                      label: 'Position',
                      value: flight.hasPosition
                          ? '${flight.latitude!.toStringAsFixed(4)}, '
                                '${flight.longitude!.toStringAsFixed(4)}'
                          : 'Not available',
                    ),
                    _DetailRow(
                      icon: Icons.schedule_rounded,
                      label: 'Last position update',
                      value: lastUpdate == null
                          ? '—'
                          : '${_formatDateTime(lastUpdate)}  ·  ${_timeAgo(lastUpdate)}',
                      isLast: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              GradientButton(
                label: 'Back to Live Map',
                onPressed: () => context.pop(),
                icon: const Icon(Icons.map_rounded, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime time) {
    final local = time.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 5) return 'just now';
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: AppColors.secondaryText),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: AppTextStyles.labelSmall),
                const SizedBox(height: 2),
                Text(value, style: AppTextStyles.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
