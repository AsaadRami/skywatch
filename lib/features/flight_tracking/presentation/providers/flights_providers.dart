import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'settings.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/opensky_remote_data_source.dart';
import '../../data/repositories/flights_repository_impl.dart';
import '../../domain/entities/bounding_box.dart';
import '../../domain/entities/flight.dart';
import '../../domain/entities/flights_failure.dart';
import '../../domain/repositories/flights_repository.dart';

/// Flights usage configuration (refresh interval, throttling).
/// Overridable in tests.
final flightsConfigProvider = Provider<FlightsConfig>((ref) {
  final minutes = ref.watch(intervalProvider);
  return FlightsConfig(
    autoRefresh: minutes > 0,
    refreshInterval: Duration(minutes: minutes),
  );
}, name: 'flightsConfigProvider');

/// OpenSky remote data source.
final openSkyRemoteDataSourceProvider = Provider<OpenSkyRemoteDataSource>(
  (ref) => OpenSkyRemoteDataSource(
    // Web: CORS proxy (deployed Worker by default). Native: direct.
    proxyUrlTemplate: kIsWeb
        ? ref.watch(flightsConfigProvider).webProxyUrlTemplate
        : '',
  ),
  name: 'openSkyRemoteDataSourceProvider',
);

/// Flights repository with caching + request deduplication.
final flightsRepositoryProvider = Provider<FlightsRepository>(
  (ref) => FlightsRepositoryImpl(
    remoteDataSource: ref.watch(openSkyRemoteDataSourceProvider),
    config: ref.watch(flightsConfigProvider),
  ),
  name: 'flightsRepositoryProvider',
);

/// Currently selected geographic area (`null` = worldwide query).
/// Defaults to the Egypt bounding box so initial requests stay small.
class SelectedAreaController extends Notifier<BoundingBox?> {
  @override
  BoundingBox? build() => BoundingBox.egypt;

  void setArea(BoundingBox? area) {
    state = area;
    if (Firebase.apps.isNotEmpty) {
      unawaited(
        FirebaseAnalytics.instance
            .logEvent(
              name: 'region_view',
              parameters: {'region': regionName(area)},
            )
            .catchError((Object _) {}),
      );
    }
  }

  void clearArea() => setArea(null);
}

final selectedAreaProvider =
    NotifierProvider<SelectedAreaController, BoundingBox?>(
      SelectedAreaController.new,
      name: 'selectedAreaProvider',
    );

/// UI state for flight data, designed around Riverpod 3's public API
/// (no internal `copyWithPrevious`): stale data stays visible during
/// refresh and after failures, with errors surfaced alongside.
class FlightsUiState {
  const FlightsUiState({this.data, this.isLoading = false, this.error});

  final FlightsResult? data;
  final bool isLoading;
  final FlightsFailure? error;

  bool get hasData => data != null;

  FlightsUiState copyWith({
    FlightsResult? data,
    bool? isLoading,
    FlightsFailure? error,
    bool clearError = false,
  }) {
    return FlightsUiState(
      data: data ?? this.data,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  static const FlightsUiState initialLoading = FlightsUiState(isLoading: true);
}

/// Loads and periodically refreshes flights for the selected area.
///
/// Shared by the Live Map and Flights List screens so both reuse one cached
/// repository response. Auto-refresh timer is cancelled on dispose and can be
/// disabled via [FlightsConfig.autoRefresh] (used in tests).
class FlightsController extends AsyncNotifier<FlightsUiState> {
  Timer? _timer;
  bool _disposed = false;

  /// Monotonic load generation. Only the newest load may publish its result,
  /// so a slow earlier request (e.g. for the previously selected area) can
  /// never overwrite a newer one when responses arrive out of order.
  int _loadGeneration = 0;

  @override
  Future<FlightsUiState> build() async {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _timer?.cancel();
    });

    ref.listen<BoundingBox?>(selectedAreaProvider, (prev, next) {
      if (prev == next) return;
      state = const AsyncData(FlightsUiState.initialLoading);
      unawaited(refresh(forceRefresh: true));
    });

    final config = ref.watch(flightsConfigProvider);
    if (config.autoRefresh) {
      ref.onCancel(() => _timer?.cancel());
      ref.onResume(() {
        _timer?.cancel();
        _timer = Timer.periodic(
          config.refreshInterval,
          (_) => unawaited(refresh()),
        );
      });
      _timer = Timer.periodic(config.refreshInterval, (_) {
        unawaited(refresh());
      });
    }

    return (await _load(forceRefresh: false)).state;
  }

  /// Refresh flights for the current area. [forceRefresh] bypasses the
  /// freshness cache (still deduplicated/throttled by the repository).
  Future<void> refresh({bool forceRefresh = false}) async {
    if (_disposed) return;
    final current = state.value;
    // A forced refresh (e.g. area change) supersedes an in-flight load
    // instead of being dropped; the generation guard discards the loser.
    if ((current?.isLoading ?? false) && !forceRefresh) return;
    if (current != null) {
      state = AsyncData<FlightsUiState>(
        current.copyWith(isLoading: true, clearError: true),
      );
    }
    final loaded = await _load(forceRefresh: forceRefresh);
    if (_disposed || loaded.generation != _loadGeneration) return;
    state = AsyncData<FlightsUiState>(loaded.state);
  }

  Future<({FlightsUiState state, int generation})> _load({
    required bool forceRefresh,
  }) async {
    final generation = ++_loadGeneration;
    try {
      final bbox = ref.read(selectedAreaProvider);
      final result = await ref
          .read(flightsRepositoryProvider)
          .getFlights(bbox, forceRefresh: forceRefresh);
      return (state: FlightsUiState(data: result), generation: generation);
    } on FlightsFailure catch (failure) {
      // Keep stale data visible when a refresh fails.
      return (
        state: _errorState(failure, state.value?.data),
        generation: generation,
      );
    } catch (_) {
      return (
        state: _errorState(unknownFlightsFailure, state.value?.data),
        generation: generation,
      );
    }
  }

  /// Find a flight in the current result by ICAO24 (case-insensitive).
  Flight? lookup(String icao24) {
    final flights = state.value?.data?.flights ?? const <Flight>[];
    final needle = icao24.trim().toLowerCase();
    for (final flight in flights) {
      if (flight.icao24.toLowerCase() == needle) return flight;
    }
    return null;
  }
}

/// Helper kept private to this file: UI state carrying an error plus any
/// stale data from before the failed load.
FlightsUiState _errorState(FlightsFailure failure, FlightsResult? staleData) {
  return FlightsUiState(data: staleData, error: failure);
}

/// Provides the [FlightsController].
final flightsProvider =
    AsyncNotifierProvider<FlightsController, FlightsUiState>(
      FlightsController.new,
      name: 'flightsProvider',
    );

const regions = {
  'Cairo': BoundingBox(lamin: 29, lomin: 30.25, lamax: 31, lomax: 32.25),
  'Dubai': BoundingBox(lamin: 24.2, lomin: 54.3, lamax: 26.2, lomax: 56.3),
  'Central Europe': BoundingBox(lamin: 42, lomin: 3, lamax: 57, lomax: 18),
};
String regionName(BoundingBox? area) {
  if (area == null) return 'Worldwide';
  if (area == BoundingBox.egypt) return 'Egypt';
  for (final e in regions.entries) {
    if ((e.value.centerLat - area.centerLat).abs() < .01 &&
        (e.value.centerLon - area.centerLon).abs() < .01) {
      return e.key;
    }
  }
  return 'Custom area';
}
