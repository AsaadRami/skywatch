import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:skywatch/app/theme/app_colors.dart';
import '../../domain/entities/flight.dart';

/// Rotated aircraft marker for flutter_map.
///
/// The Material flight icon points north at zero degrees. Airborne aircraft are accent-colored; on-ground
/// aircraft are muted.
class AircraftMarker extends StatelessWidget {
  const AircraftMarker({super.key, required this.flight, required this.onTap});

  final Flight flight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final heading = flight.heading;
    final angle = heading == null ? 0.0 : heading * math.pi / 180;
    final color = flight.onGround ? AppColors.secondaryText : AppColors.accent;

    return Semantics(
      button: true,
      label: flight.onGround
          ? '${flight.displayName}, on ground'
          : '${flight.displayName}, airborne',
      child: GestureDetector(
        onTap: onTap,
        child: Transform.rotate(
          angle: angle,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.background.withValues(alpha: 0.55),
              boxShadow: flight.onGround
                  ? null
                  : <BoxShadow>[
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.35),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
            ),
            padding: const EdgeInsets.all(3),
            child: Icon(Icons.flight, size: 22, color: color),
          ),
        ),
      ),
    );
  }
}
