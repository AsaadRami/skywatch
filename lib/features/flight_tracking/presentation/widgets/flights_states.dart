import 'package:flutter/material.dart';

import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/widgets/gradient_button.dart';

/// Shared loading / empty / error states for flight screens.
abstract final class FlightsStates {
  static Widget loading({String message = 'Loading flights…'}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const CircularProgressIndicator(color: AppColors.accent),
          const SizedBox(height: AppSpacing.lg),
          Text(message, style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }

  static Widget empty({
    required String title,
    required String message,
    IconData icon = Icons.flight_land_rounded,
    VoidCallback? onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 56, color: AppColors.secondaryText),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: 180,
                child: GradientButton(
                  label: 'Retry',
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Widget error({
    required String message,
    required VoidCallback onRetry,
  }) {
    return empty(
      title: 'Could not load flights',
      message: message,
      icon: Icons.cloud_off_rounded,
      onRetry: onRetry,
    );
  }
}
