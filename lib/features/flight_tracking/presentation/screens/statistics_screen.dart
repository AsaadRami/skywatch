import '../providers/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/widgets/app_background.dart';
import '../../domain/entities/flight.dart';
import '../../domain/entities/flights_failure.dart';
import '../../domain/entities/flights_statistics.dart';
import '../providers/flights_providers.dart';
import '../widgets/flight_card.dart';
import '../widgets/flights_states.dart';

/// Screen 10 — Statistics: aggregates computed from the current
/// selected-area flight snapshot (no extra API calls).
class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(flightsProvider);
    final ui = async.value;
    final result = ui?.data;
    final isBusy = async.isLoading || (ui?.isLoading ?? false);
    final locale = Localizations.localeOf(context).languageCode;
    final errorMessage = ui?.error?.localizedMessage(locale);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          child: _buildBody(
            context: context,
            ref: ref,
            isBusy: isBusy,
            flights: result?.flights,
            errorMessage: errorMessage,
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required WidgetRef ref,
    required bool isBusy,
    required List<Flight>? flights,
    required String? errorMessage,
  }) {
    if (isBusy && flights == null) {
      return FlightsStates.loading(message: 'Loading statistics…');
    }
    if (flights == null) {
      return FlightsStates.error(
        message: errorMessage ?? unknownFlightsFailure.message,
        onRetry: () =>
            ref.read(flightsProvider.notifier).refresh(forceRefresh: true),
      );
    }
    if (flights.isEmpty) {
      return FlightsStates.empty(
        title: 'No data yet',
        message: 'No flights are currently reported for this area.',
        icon: Icons.bar_chart_rounded,
      );
    }

    final stats = computeFlightsStatistics(flights);
    final maxCountryCount = stats.topCountries.isEmpty
        ? 1
        : stats.topCountries.first.count;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      children: <Widget>[
        if (errorMessage != null) ...<Widget>[
          _ErrorBanner(message: errorMessage),
          const SizedBox(height: AppSpacing.md),
        ],
        Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Wrap(
            runSpacing: 22,
            children: [
              for (final stat in [
                _StatCard(
                  label: 'Tracked',
                  value: '${stats.total}',
                  icon: Icons.radar_rounded,
                ),
                _StatCard(
                  label: 'Airborne',
                  value: '${stats.airborne}',
                  icon: Icons.flight_takeoff_rounded,
                ),
                _StatCard(
                  label: 'On ground',
                  value: '${stats.onGround}',
                  icon: Icons.flight_land_rounded,
                ),
                _StatCard(
                  label: 'With position',
                  value: '${stats.withPosition}',
                  icon: Icons.location_on_rounded,
                ),
              ])
                SizedBox(
                  width:
                      (MediaQuery.sizeOf(context).width - 36) /
                      (MediaQuery.sizeOf(context).width > 520 ? 4 : 2),
                  child: stat,
                ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),
        _SectionCard(
          title: 'Averages (current area)',
          children: <Widget>[
            _Row(
              label: 'Average altitude',
              value: stats.averageAltitudeMeters == null
                  ? '—'
                  : formatAltitude(
                      stats.averageAltitudeMeters,
                      ref.watch(unitsProvider),
                    ),
            ),
            _Row(
              label: 'Average speed',
              value: stats.averageSpeedKmh == null
                  ? '—'
                  : formatSpeed(
                      stats.averageSpeedKmh! / 3.6,
                      ref.watch(unitsProvider),
                    ),
            ),
            _Row(
              label: 'Fastest speed',
              value: stats.maxSpeedKmh == null
                  ? '—'
                  : formatSpeed(
                      stats.maxSpeedKmh! / 3.6,
                      ref.watch(unitsProvider),
                    ),
              isLast: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: 'Top origin countries',
          children: stats.topCountries.isEmpty
              ? <Widget>[
                  Text(
                    'No origin data in the current snapshot.',
                    style: AppTextStyles.bodyMedium,
                  ),
                ]
              : stats.topCountries.take(8).map((entry) {
                  final fraction = entry.count / maxCountryCount;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: <Widget>[
                        SizedBox(
                          width: 130,
                          child: Text(
                            entry.country,
                            style: AppTextStyles.bodyMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.full),
                            child: LinearProgressIndicator(
                              value: fraction.clamp(0.0, 1.0),
                              minHeight: 8,
                              backgroundColor: AppColors.border,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.accent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        SizedBox(
                          width: 36,
                          child: Text(
                            '${entry.count}',
                            textAlign: TextAlign.end,
                            style: AppTextStyles.labelMedium,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Computed from the latest OpenSky snapshot for the selected area.',
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.hint),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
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
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: AppTextStyles.headlineMedium),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: AppColors.accent),
            const SizedBox(width: 6),
            Text(label, style: AppTextStyles.labelSmall),
          ],
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppColors.surfaceGradient,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(title, style: AppTextStyles.titleLarge),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.isLast = false});

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
          Text(
            value,
            style: AppTextStyles.labelLarge.copyWith(
              color: AppColors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}
