import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings.dart';
import 'package:flutter/material.dart';

import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import '../../domain/entities/flight.dart';

/// Formats an altitude in metres, e.g. `10,668 m (≈35,000 ft)`.
String formatAltitude(double? meters, [int units = 0]) {
  if (meters == null) return '—';
  final m = meters.round();
  final ft = (meters * 3.28084).round();
  if (units == 1) return '${_group(m)} m';
  if (units == 2) return '${_group(ft)} ft';
  return '${_group(m)} m  ·  ${_group(ft)} ft';
}

/// Formats a velocity given in m/s as km/h, e.g. `850 km/h`.
String formatSpeed(double? metersPerSecond, [int units = 0]) {
  if (metersPerSecond == null) return '—';
  if (units == 2) return '${(metersPerSecond * 1.943844).round()} kt';
  return '${(metersPerSecond * 3.6).round()} km/h';
}

/// Formats a heading in degrees, e.g. `128° SE`.
String formatHeading(double? degrees) {
  if (degrees == null) return '—';
  final normalized = ((degrees % 360) + 360) % 360;
  const directions = <String>['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  final index = ((normalized + 22.5) / 45).floor() % 8;
  return '${normalized.round()}° ${directions[index]}';
}

String _group(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Compact flight row used in the Flights List.
class FlightCard extends ConsumerWidget {
  const FlightCard({super.key, required this.flight, required this.onTap});

  final Flight flight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final country = flight.originCountry;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md + 2),
          decoration: BoxDecoration(
            gradient: AppColors.surfaceGradient,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                flight.onGround
                    ? Icons.flight_land_rounded
                    : Icons.flight_rounded,
                color: flight.onGround
                    ? AppColors.secondaryText
                    : AppColors.accent,
                size: 28,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      flight.displayName,
                      style: AppTextStyles.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      <String>[
                        if (country != null && country.isNotEmpty) country,
                        'ICAO24 ${flight.icao24.toUpperCase()}',
                      ].join('  ·  '),
                      style: AppTextStyles.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatAltitude(flight.baroAltitude, ref.watch(unitsProvider))}  ·  ${formatSpeed(flight.velocity, ref.watch(unitsProvider))}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.hint,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _StatusBadge(onGround: flight.onGround),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.secondaryText,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.onGround});

  final bool onGround;

  @override
  Widget build(BuildContext context) {
    final color = onGround ? AppColors.warning : AppColors.accent;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        onGround ? 'On ground' : 'Airborne',
        style: AppTextStyles.labelSmall.copyWith(color: color, fontSize: 10),
      ),
    );
  }
}
