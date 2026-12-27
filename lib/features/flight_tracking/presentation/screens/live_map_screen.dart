import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import 'package:skywatch/app/router.dart';
import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/widgets/skywatch_logo.dart';
import 'package:skywatch/features/authentication/presentation/controllers/auth_controller.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';
import '../../domain/entities/bounding_box.dart';
import '../../domain/entities/flights_failure.dart';
import '../providers/flights_providers.dart';
import '../widgets/aircraft_marker.dart';
import '../widgets/flights_states.dart';

/// Screen 5 — Live Map: real-time aircraft on a dark map (OpenSky data).
class LiveMapScreen extends ConsumerStatefulWidget {
  const LiveMapScreen({super.key});

  @override
  ConsumerState<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends ConsumerState<LiveMapScreen> {
  final MapController _mapController = MapController();

  static LatLng _centerFor(BoundingBox? bbox) => bbox == null
      ? const LatLng(27.0, 30.0)
      : LatLng(bbox.centerLat, bbox.centerLon);

  static double _zoomFor(BoundingBox? bbox) {
    if (bbox == null) return 2.5;
    final span = bbox.latSpan > bbox.lonSpan ? bbox.latSpan : bbox.lonSpan;
    if (span <= 2) return 8;
    if (span <= 6) return 6.5;
    if (span <= 15) return 5;
    return 3.5;
  }

  LatLng get _initialCenter => _centerFor(ref.read(selectedAreaProvider));

  double get _initialZoom => _zoomFor(ref.read(selectedAreaProvider));

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _onLogout() async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    // Recenter when the selected area changes (initialCenter only applies
    // once, when the map first mounts).
    ref.listen<BoundingBox?>(selectedAreaProvider, (prev, next) {
      if (prev == next) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _mapController.move(_centerFor(next), _zoomFor(next));
      });
    });

    final flightsAsync = ref.watch(flightsProvider);
    final ui = flightsAsync.value;
    final bbox = ref.watch(selectedAreaProvider);
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(currentUserProfileProvider).value;
    final isSigningOut = ref.watch(authControllerProvider).isLoading;

    final result = ui?.data;
    final isBusy = flightsAsync.isLoading || (ui?.isLoading ?? false);
    final flights = result?.flightsWithPosition ?? const [];
    final locale = Localizations.localeOf(context).languageCode;
    final errorMessage = ui?.error?.localizedMessage(locale);

    final displayName = profile?.name?.trim().isNotEmpty == true
        ? profile!.name!.trim()
        : (user?.nameOrEmail ?? AppConstants.appName);

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: NavigationBar(
        height: 68,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.border,
        onDestinationSelected: (i) {
          if (i == 0) {
            _mapController.move(_initialCenter, _initialZoom);
            return;
          }
          context.push(
            [
              AppRoutes.home,
              AppRoutes.flightsList,
              AppRoutes.followedFlights,
              AppRoutes.statistics,
              AppRoutes.profile,
            ][i],
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.radar, color: AppColors.accent),
            label: 'Radar',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_list_outlined),
            label: 'Flights',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline),
            label: 'Saved',
          ),
          NavigationDestination(icon: Icon(Icons.equalizer), label: 'Stats'),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: _initialZoom,
              minZoom: 2,
              maxZoom: 16,
              backgroundColor: AppColors.background,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: <Widget>[
              ColorFiltered(
                colorFilter: const ColorFilter.matrix([
                  -.35,
                  -.35,
                  -.18,
                  0,
                  244,
                  -.24,
                  -.48,
                  -.18,
                  0,
                  250,
                  -.21,
                  -.35,
                  -.31,
                  0,
                  246,
                  0,
                  0,
                  0,
                  1,
                  0,
                ]),
                child: TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: AppConstants.packageName,
                  retinaMode: RetinaMode.isHighDensity(context),
                ),
              ),
              MarkerLayer(
                markers: flights
                    .map(
                      (flight) => Marker(
                        point: LatLng(flight.latitude!, flight.longitude!),
                        width: 36,
                        height: 36,
                        child: AircraftMarker(
                          key: ValueKey<String>('flight-${flight.icao24}'),
                          flight: flight,
                          onTap: () => context.push(
                            AppRoutes.flightDetailsPath(flight.icao24),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          // Top bar: branding, user, refresh, logout.
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.all(AppSpacing.md),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: <Widget>[
                    const SkyWatchLogo(size: 34, showGlow: false),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            AppConstants.appName,
                            style: AppTextStyles.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            displayName,
                            style: AppTextStyles.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>('live-map-refresh'),
                      tooltip: 'Refresh',
                      icon: isBusy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.accent,
                              ),
                            )
                          : const Icon(Icons.refresh_rounded),
                      onPressed: isBusy
                          ? null
                          : () => ref
                                .read(flightsProvider.notifier)
                                .refresh(forceRefresh: true),
                    ),
                    PopupMenuButton<String>(
                      key: const ValueKey<String>('live-map-menu'),
                      tooltip: 'More',
                      icon: const Icon(Icons.more_vert_rounded),
                      onSelected: (route) => context.push(route),
                      itemBuilder: (context) => <PopupMenuEntry<String>>[
                        const PopupMenuItem<String>(
                          value: AppRoutes.followedFlights,
                          child: Text('Followed Flights'),
                        ),
                        const PopupMenuItem<String>(
                          value: AppRoutes.statistics,
                          child: Text('Statistics'),
                        ),
                        const PopupMenuItem<String>(
                          value: AppRoutes.glossary,
                          child: Text('Aviation Glossary'),
                        ),
                        const PopupMenuItem<String>(
                          value: AppRoutes.favouriteAreas,
                          child: Text('Favourite Areas'),
                        ),
                        const PopupMenuItem<String>(
                          value: AppRoutes.profile,
                          child: Text('Profile & Settings'),
                        ),
                      ],
                    ),
                    IconButton(
                      tooltip: 'Logout',
                      onPressed: isSigningOut ? null : _onLogout,
                      icon: const Icon(Icons.logout_rounded, size: 19),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Error banner (stale data still shown).
          if (ui?.error != null && result != null)
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: 92,
                    left: AppSpacing.md,
                    right: AppSpacing.md,
                  ),
                  child: _Banner(
                    message: errorMessage ?? unknownFlightsFailure.message,
                    onRetry: () => ref
                        .read(flightsProvider.notifier)
                        .refresh(forceRefresh: true),
                  ),
                ),
              ),
            ),
          // Loading / error / empty overlays.
          if (isBusy && result == null)
            Positioned.fill(
              child: Container(
                color: AppColors.background.withValues(alpha: 0.55),
                child: FlightsStates.loading(message: 'Loading flights…'),
              ),
            )
          else if (ui?.error != null && result == null)
            Positioned.fill(
              child: Container(
                color: AppColors.background.withValues(alpha: 0.75),
                child: FlightsStates.error(
                  message: errorMessage ?? unknownFlightsFailure.message,
                  onRetry: () => ref
                      .read(flightsProvider.notifier)
                      .refresh(forceRefresh: true),
                ),
              ),
            )
          else if (result != null && result.flights.isEmpty)
            Align(
              alignment: Alignment.center,
              child: Container(
                margin: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: FlightsStates.empty(
                  title: 'No flights right now',
                  message:
                      'No aircraft were reported in this area. '
                      'Try refreshing or choosing a different area.',
                  onRetry: () => ref
                      .read(flightsProvider.notifier)
                      .refresh(forceRefresh: true),
                ),
              ),
            ),
          // Bottom bar: last update + navigation actions.
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                margin: const EdgeInsets.all(AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.radar_rounded,
                          size: 16,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            result == null
                                ? 'Waiting for first update…'
                                : 'Updated ${_formatTime(result.fetchedAt)}'
                                      '  ·  ${flights.length} aircraft',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: AppColors.secondaryText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          regionName(bbox),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => context.push(AppRoutes.areaPicker),
                            icon: const Icon(Icons.travel_explore, size: 19),
                            label: const Text('Choose area'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.outlined(
                          tooltip: 'Favourite Areas',
                          onPressed: () =>
                              context.push(AppRoutes.favouriteAreas),
                          icon: const Icon(Icons.bookmarks_outlined),
                        ),
                        IconButton.outlined(
                          tooltip: 'Recenter',
                          onPressed: () =>
                              _mapController.move(_initialCenter, _initialZoom),
                          icon: const Icon(Icons.my_location),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '© OpenStreetMap contributors · Data: OpenSky Network',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.hint,
                        fontSize: 11,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final local = time.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: Colors.white,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
