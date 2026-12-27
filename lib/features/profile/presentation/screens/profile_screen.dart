import 'package:skywatch/features/flight_tracking/presentation/providers/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/router.dart';
import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/widgets/app_background.dart';
import 'package:skywatch/core/widgets/gradient_button.dart';
import 'package:skywatch/core/widgets/skywatch_logo.dart';
import 'package:skywatch/features/authentication/presentation/controllers/auth_controller.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';

/// Screen 13 — Profile & Settings: account info, display-name editing,
/// shortcuts to tracking sections, and sign-out.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _nameInitialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveName(String uid) async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await ref
          .read(userProfileRepositoryProvider)
          .updateProfile(uid, name: name);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Display name saved.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not save your name. Please try again.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _onLogout() async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(currentUserProfileProvider).value;
    final isSigningOut = ref.watch(authControllerProvider).isLoading;

    if (!_nameInitialized && profile != null) {
      _nameController.text = profile.name ?? user?.displayName ?? '';
      _nameInitialized = true;
    }

    final displayName = profile?.name?.trim().isNotEmpty == true
        ? profile!.name!.trim()
        : (user?.nameOrEmail ?? '—');
    final email = profile?.email ?? user?.email ?? '—';
    final provider = profile?.provider ?? user?.provider ?? '—';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Center(child: SkyWatchLogo(size: 72)),
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: Text(
                        displayName,
                        style: AppTextStyles.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _InfoCard(
                      rows: <({String label, String value})>[
                        (label: 'Email', value: email),
                        (label: 'Sign-in provider', value: provider),
                        (
                          label: 'Member since',
                          value: profile?.createdAt == null
                              ? '—'
                              : _formatDate(profile!.createdAt!),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Display name', style: AppTextStyles.labelMedium),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _nameController,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        hintText: 'Your display name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      onSubmitted: (_) =>
                          user == null ? null : _saveName(user.uid),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    GradientButton(
                      label: 'Save name',
                      isLoading: _saving,
                      onPressed: (user == null || _saving)
                          ? null
                          : () => _saveName(user.uid),
                      icon: const Icon(Icons.save_rounded, size: 18),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _SectionCard(
                      title: 'Flight preferences',
                      children: [
                        for (final item in [
                          (
                            unitsProvider,
                            'Units',
                            {0: 'Both', 1: 'Metric', 2: 'Aviation'},
                          ),
                          (
                            intervalProvider,
                            'Refresh',
                            {0: 'Manual', 2: '2 min', 5: '5 min', 10: '10 min'},
                          ),
                        ])
                          Row(
                            children: [
                              Expanded(child: Text(item.$2)),
                              DropdownButton<int>(
                                value: ref.watch(item.$1),
                                items: [
                                  for (final e in item.$3.entries)
                                    DropdownMenuItem(
                                      value: e.key,
                                      child: Text(e.value),
                                    ),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    ref.read(item.$1.notifier).select(v);
                                  }
                                },
                              ),
                            ],
                          ),
                        Text(
                          ['m / ft · km/h', 'm · km/h', 'ft · kt'][ref.watch(
                            unitsProvider,
                          )],
                          style: AppTextStyles.labelMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _SectionCard(
                      title: 'Tracking',
                      children: <Widget>[
                        _NavRow(
                          icon: Icons.map_rounded,
                          label: 'Live Map',
                          onTap: () => context.go(AppRoutes.home),
                        ),
                        _NavRow(
                          icon: Icons.list_alt_rounded,
                          label: 'Flights List',
                          onTap: () => context.push(AppRoutes.flightsList),
                        ),
                        _NavRow(
                          icon: Icons.bookmark_rounded,
                          label: 'Followed Flights',
                          onTap: () => context.push(AppRoutes.followedFlights),
                        ),
                        _NavRow(
                          icon: Icons.push_pin_rounded,
                          label: 'Favourite Areas',
                          onTap: () => context.push(AppRoutes.favouriteAreas),
                        ),
                        _NavRow(
                          icon: Icons.bar_chart_rounded,
                          label: 'Statistics',
                          onTap: () => context.push(AppRoutes.statistics),
                        ),
                        _NavRow(
                          icon: Icons.menu_book_rounded,
                          label: 'Aviation Glossary',
                          onTap: () => context.push(AppRoutes.glossary),
                          isLast: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    OutlinedButton.icon(
                      onPressed: isSigningOut ? null : _onLogout,
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text(isSigningOut ? 'Logging out…' : 'Logout'),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      '${AppConstants.appName} · ${AppConstants.appTagline}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.hint,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)}';
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});

  final List<({String label, String value})> rows;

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
        children: rows
            .asMap()
            .entries
            .map(
              (entry) => Padding(
                padding: EdgeInsets.only(
                  bottom: entry.key == rows.length - 1 ? 0 : AppSpacing.sm,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        entry.value.label,
                        style: AppTextStyles.labelMedium,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        entry.value.value,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.primaryText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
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
          const SizedBox(height: AppSpacing.sm),
          ...children,
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.xs),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: <Widget>[
                Icon(icon, color: AppColors.accent, size: 22),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text(label, style: AppTextStyles.bodyLarge)),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.secondaryText,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
