import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/router.dart';
import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/widgets/skywatch_logo.dart';
import 'package:skywatch/features/onboarding/presentation/providers/onboarding_providers.dart';

/// Animated dark-aviation splash screen.
///
/// Plays a staggered fade + scale intro, then routes to onboarding on first
/// launch or to login for returning users based on a SharedPreferences flag.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _radarController;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _nameFade;
  late final Animation<double> _nameOffset;
  late final Animation<double> _taglineFade;

  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: AppDurations.splash,
    );
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _logoScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
      ),
    );
    _nameFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.35, 0.65, curve: Curves.easeIn),
      ),
    );
    _nameOffset = Tween<double>(begin: 18, end: 0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.35, 0.7, curve: Curves.easeOutCubic),
      ),
    );
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.55, 0.9, curve: Curves.easeIn),
      ),
    );

    unawaited(_radarController.repeat());
    unawaited(_introController.forward().whenComplete(_navigateNext));
  }

  @override
  void dispose() {
    _introController.dispose();
    _radarController.dispose();
    super.dispose();
  }

  Future<void> _navigateNext() async {
    if (_navigated || !mounted) return;
    _navigated = true;

    String route = AppRoutes.onboarding;
    try {
      final repository = ref.read(onboardingRepositoryProvider);
      final completed = await repository.isOnboardingCompleted();
      route = completed ? AppRoutes.login : AppRoutes.onboarding;
    } catch (_) {
      // If preferences can't be read, treat as first launch.
      route = AppRoutes.onboarding;
    }

    if (!mounted) return;
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final shortestSide = mediaQuery.size.shortestSide;
    final logoSize = (shortestSide * 0.28).clamp(96.0, 180.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Stack(
            children: <Widget>[
              // Subtle animated radar sweep behind the content.
              Positioned.fill(
                child: IgnorePointer(
                  child: _RadarSweep(controller: _radarController),
                ),
              ),
              // Static concentric radar rings for depth.
              const Positioned.fill(child: IgnorePointer(child: _RadarRings())),
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      FadeTransition(
                        opacity: _logoFade,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: SkyWatchLogo(size: logoSize),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      FadeTransition(
                        opacity: _nameFade,
                        child: AnimatedBuilder(
                          animation: _nameOffset,
                          builder: (context, child) => Transform.translate(
                            offset: Offset(0, _nameOffset.value),
                            child: child,
                          ),
                          child: Text(
                            AppConstants.appName,
                            style: AppTextStyles.wordmark.copyWith(
                              fontSize: (shortestSide * 0.09).clamp(28.0, 44.0),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      FadeTransition(
                        opacity: _taglineFade,
                        child: Text(
                          AppConstants.appTagline,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.secondaryText,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Faint concentric rings centered on screen.
class _RadarRings extends StatelessWidget {
  const _RadarRings();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _RadarRingsPainter());
  }
}

class _RadarRingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxRadius = size.shortestSide * 0.9;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = AppColors.accent.withValues(alpha: 0.05);

    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(center, maxRadius * i / 4, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Rotating radar sweep line.
class _RadarSweep extends StatelessWidget {
  const _RadarSweep({required this.controller});

  final Animation<double> controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _RadarSweepPainter(progress: controller.value),
          size: Size.infinite,
        );
      },
    );
  }
}

class _RadarSweepPainter extends CustomPainter {
  _RadarSweepPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.9;
    final angle = progress * 2 * math.pi;

    final sweepPaint = Paint()
      ..shader = SweepGradient(
        colors: <Color>[
          AppColors.accent.withValues(alpha: 0.0),
          AppColors.accent.withValues(alpha: 0.10),
        ],
        stops: const <double>[0.85, 1.0],
        startAngle: 0,
        endAngle: math.pi / 2,
        transform: GradientRotation(angle),
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      angle - math.pi / 2,
      math.pi / 2,
      true,
      sweepPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarSweepPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
