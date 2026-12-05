import 'package:flutter/material.dart';

import 'package:skywatch/app/theme/app_colors.dart';

/// Full-screen dark aviation background with a subtle gradient.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
      child: child,
    );
  }
}
