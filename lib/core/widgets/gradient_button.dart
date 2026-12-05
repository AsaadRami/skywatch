import 'package:flutter/material.dart';

import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';

/// A rounded primary button with a subtle gradient fill.
///
/// Shows a progress indicator while [isLoading] and disables interaction when
/// [onPressed] is `null` or [isLoading] is `true`.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.height = AppSpacing.buttonHeight,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final bool isLoading;
  final double height;
  final bool expand;

  bool get _enabled => onPressed != null && !isLoading;

  @override
  Widget build(BuildContext context) {
    final content = isLoading
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.onPrimary),
            ),
          )
        : Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                icon!,
                const SizedBox(width: AppSpacing.sm),
              ],
              Text(label, style: AppTextStyles.labelLarge),
            ],
          );

    final button = Semantics(
      button: true,
      enabled: _enabled,
      label: label,
      child: AnimatedOpacity(
        opacity: _enabled ? 1.0 : 0.5,
        duration: AppDurations.fast,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              gradient: _enabled
                  ? AppColors.primaryGradient
                  : const LinearGradient(
                      colors: <Color>[AppColors.disabled, AppColors.disabled],
                    ),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: InkWell(
              onTap: _enabled ? onPressed : null,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                height: height,
                width: expand ? double.infinity : null,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );

    return expand ? button : IntrinsicWidth(child: button);
  }
}
