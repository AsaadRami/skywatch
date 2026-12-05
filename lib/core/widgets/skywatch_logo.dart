import 'package:flutter/material.dart';

import 'package:skywatch/app/theme/app_colors.dart';

/// SkyWatch brand mark built entirely from Flutter widgets.
///
/// A gradient roundel with a central aircraft and concentric radar rings.
class SkyWatchLogo extends StatelessWidget {
  const SkyWatchLogo({super.key, this.size = 96, this.showGlow = true});

  /// Overall diameter of the logo in logical pixels.
  final double size;

  /// Whether to paint a soft accent glow behind the mark.
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    final ring = size * 0.16;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (showGlow)
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    AppColors.accent.withValues(alpha: 0.22),
                    AppColors.primary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          // Outer radar ring.
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.25),
                width: 1.5,
              ),
            ),
          ),
          // Inner radar ring.
          Container(
            width: size - ring,
            height: size - ring,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
          ),
          // Gradient roundel.
          Container(
            width: size - ring * 1.6,
            height: size - ring * 1.6,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.accentGradient,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Color(0x5500D4FF),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Icon(
              Icons.flight,
              color: AppColors.onPrimary,
              size: size * 0.42,
            ),
          ),
        ],
      ),
    );
  }
}
