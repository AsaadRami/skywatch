import 'package:flutter/material.dart';

import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';

/// Animated page indicator: the active dot stretches into a pill and tints
/// with the accent color; inactive dots stay small.
class OnboardingIndicator extends StatelessWidget {
  const OnboardingIndicator({
    super.key,
    required this.pageCount,
    required this.currentPage,
    this.onDotTapped,
  });

  final int pageCount;
  final int currentPage;

  /// Optional callback when a dot is tapped (receives the page index).
  final ValueChanged<int>? onDotTapped;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(pageCount, (index) {
        final isActive = index == currentPage;
        final dot = AnimatedContainer(
          duration: AppDurations.medium,
          curve: Curves.easeOutCubic,
          height: 8,
          width: isActive ? 26 : 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.full),
            gradient: isActive ? AppColors.accentGradient : null,
            color: isActive ? null : AppColors.border,
          ),
        );

        if (onDotTapped == null) return dot;
        return GestureDetector(
          onTap: () => onDotTapped!(index),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: dot,
          ),
        );
      }),
    );
  }
}
