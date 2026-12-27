import 'package:flutter/material.dart';

import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import '../../domain/entities/onboarding_icon.dart';
import '../../domain/entities/onboarding_page_entity.dart';

/// A single animated onboarding page.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, required this.page});

  final OnboardingPageEntity page;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.3);
    final iconSize = (96 * (1.0 / textScale)).clamp(72.0, 120.0);

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pagePadding,
              vertical: AppSpacing.lg,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpacing.maxContentWidth,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const SizedBox(height: AppSpacing.xxl),
                      _AnimatedIcon(icon: page.icon, size: iconSize),
                      const SizedBox(height: AppSpacing.xxxl),
                      Text(
                        page.title,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.displayMedium,
                      ),
                      const SizedBox(height: AppSpacing.md + 2),
                      Text(
                        page.description,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedIcon extends StatelessWidget {
  const _AnimatedIcon({required this.icon, required this.size});

  final OnboardingIcon icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.8, end: 1.0),
      duration: AppDurations.slow,
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: CustomPaint(
        painter: const _Scope(),
        child: SizedBox.square(
          dimension: size * 1.95,
          child: Icon(
            _iconDataFor(icon),
            size: size * .65,
            color: AppColors.accent,
          ),
        ),
      ),
    );
  }

  IconData _iconDataFor(OnboardingIcon icon) {
    switch (icon) {
      case OnboardingIcon.flight:
        return Icons.flight;
      case OnboardingIcon.radar:
        return Icons.radar;
      case OnboardingIcon.trackChanges:
        return Icons.track_changes;
      case OnboardingIcon.flightTakeoff:
        return Icons.flight_takeoff;
      case OnboardingIcon.public:
        return Icons.public;
      case OnboardingIcon.insights:
        return Icons.insights;
    }
  }
}

class _Scope extends CustomPainter {
  const _Scope();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final pen = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke;
    for (final scale in [.51, .74, .98]) {
      canvas.drawCircle(Offset.zero, radius * scale, pen);
    }
    for (var i = 0; i < 60; i++) {
      canvas.drawLine(
        Offset(0, radius),
        Offset(0, radius - (i % 5 == 0 ? 9 : 3)),
        pen..color = i % 5 == 0 ? AppColors.secondaryText : AppColors.border,
      );
      canvas.rotate(.104719755);
    }
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius * .74),
      -2.5,
      1.8,
      false,
      pen
        ..color = AppColors.accent
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      Offset(radius * .566, -radius * .477),
      4,
      pen..style = PaintingStyle.fill,
    );
    canvas.drawCircle(Offset(-radius * .41, radius * .30), 3, pen);
  }

  @override
  bool shouldRepaint(_Scope oldDelegate) => false;
}
