import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/router.dart';
import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/widgets/app_background.dart';
import '../../domain/entities/flight.dart';
import '../../domain/entities/flights_failure.dart';
import '../providers/flights_providers.dart';
import '../widgets/flight_card.dart';
import '../widgets/flights_states.dart';

/// Screen 8 — Flights List: search aircraft from the shared cached data.
class FlightsListScreen extends ConsumerStatefulWidget {
  const FlightsListScreen({super.key});

  @override
  ConsumerState<FlightsListScreen> createState() => _FlightsListScreenState();
}

class _FlightsListScreenState extends ConsumerState<FlightsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _sort = 'Default';
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flightsAsync = ref.watch(flightsProvider);
    final ui = flightsAsync.value;
    final result = ui?.data;
    final isBusy = flightsAsync.isLoading || (ui?.isLoading ?? false);
    final locale = Localizations.localeOf(context).languageCode;
    final errorMessage = ui?.error?.localizedMessage(locale);

    final allFlights = result?.flights ?? const <Flight>[];
    final visible = filterFlights(allFlights, _query).toList();
    if (_sort != 'Default') {
      double? measure(Flight f) =>
          _sort == 'Altitude' ? f.baroAltitude : f.velocity;
      visible.sort(
        (a, b) => (measure(b) ?? double.negativeInfinity).compareTo(
          measure(a) ?? double.negativeInfinity,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flights'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: <Widget>[
          PopupMenuButton<String>(
            tooltip: 'Sort flights',
            initialValue: _sort,
            icon: const Icon(Icons.sort),
            onSelected: (value) => setState(() => _sort = value),
            itemBuilder: (_) => [
              for (final label in ['Default', 'Altitude', 'Speed'])
                CheckedPopupMenuItem(
                  value: label,
                  checked: _sort == label,
                  child: Text(label),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                ref.read(flightsProvider.notifier).refresh(forceRefresh: true),
          ),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding,
                  AppSpacing.md,
                  AppSpacing.pagePadding,
                  AppSpacing.sm,
                ),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search callsign or ICAO24…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              if (result != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePadding,
                    vertical: AppSpacing.xs,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      '${visible.length} of ${allFlights.length} flights',
                      style: AppTextStyles.labelMedium,
                    ),
                  ),
                ),
              if (ui?.error != null && result != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePadding,
                    vertical: AppSpacing.sm,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.error,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            errorMessage ?? unknownFlightsFailure.message,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: _buildBody(
                  context: context,
                  isInitialLoading: isBusy && result == null,
                  hasErrorOnly: ui?.error != null && result == null,
                  errorMessage: errorMessage,
                  allFlights: allFlights,
                  visible: visible,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required bool isInitialLoading,
    required bool hasErrorOnly,
    required String? errorMessage,
    required List<Flight> allFlights,
    required List<Flight> visible,
  }) {
    if (isInitialLoading) {
      return FlightsStates.loading(message: 'Loading flights…');
    }
    if (hasErrorOnly) {
      return FlightsStates.error(
        message: errorMessage ?? unknownFlightsFailure.message,
        onRetry: () =>
            ref.read(flightsProvider.notifier).refresh(forceRefresh: true),
      );
    }
    if (allFlights.isEmpty) {
      return FlightsStates.empty(
        title: 'No flights right now',
        message:
            'No aircraft were reported for this area. '
            'Try another area or refresh.',
        icon: Icons.flight_rounded,
        onRetry: () =>
            ref.read(flightsProvider.notifier).refresh(forceRefresh: true),
      );
    }
    if (visible.isEmpty) {
      return FlightsStates.empty(
        title: 'No matches',
        message: 'No flight matches “$_query”. Try a different search.',
        icon: Icons.search_off_rounded,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      itemCount: visible.length,
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final flight = visible[index];
        return FlightCard(
          flight: flight,
          onTap: () => context.push(AppRoutes.flightDetailsPath(flight.icao24)),
        );
      },
    );
  }
}
