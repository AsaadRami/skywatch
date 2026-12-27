import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/router.dart';
import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/widgets/app_background.dart';
import 'package:skywatch/core/widgets/gradient_button.dart';
import '../../domain/entities/favourite_area.dart';
import '../providers/favourite_areas_providers.dart';
import '../providers/flights_providers.dart';
import '../widgets/flights_states.dart';

/// Screen 12 — Favourite Areas: saved bounding boxes.
class FavouriteAreasScreen extends ConsumerWidget {
  const FavouriteAreasScreen({super.key});

  Future<void> _saveCurrentArea(BuildContext context, WidgetRef ref) async {
    final current = ref.read(selectedAreaProvider);
    if (current == null) {
      _showMessage(context, 'Select an area on the map first (Area Picker).');
      return;
    }
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _NameDialog(),
    );
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    ref.read(favouriteAreasProvider.notifier).add(name, current);
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _apply(BuildContext context, WidgetRef ref, FavouriteArea area) {
    ref.read(selectedAreaProvider.notifier).setArea(area.boundingBox);
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourites = ref.watch(favouriteAreasProvider);
    final current = ref.watch(selectedAreaProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favourite Areas'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.all(AppSpacing.pagePadding),
                child: GradientButton(
                  label: 'Save current area',
                  onPressed: () => _saveCurrentArea(context, ref),
                  icon: const Icon(Icons.bookmark_add_rounded, size: 18),
                ),
              ),
              if (current != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    'Current area: lat ${current.lamin.toStringAsFixed(1)}…'
                    '${current.lamax.toStringAsFixed(1)} · '
                    'lon ${current.lomin.toStringAsFixed(1)}…'
                    '${current.lomax.toStringAsFixed(1)}',
                    style: AppTextStyles.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
              Expanded(
                child: favourites.isEmpty
                    ? FlightsStates.empty(
                        title: 'No favourite areas yet',
                        message:
                            'Pick an area on the map, then save it here for one-tap tracking.',
                        icon: Icons.map_outlined,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.pagePadding),
                        itemCount: favourites.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final area = favourites[index];
                          return _FavouriteTile(
                            area: area,
                            onTap: () => _apply(context, ref, area),
                            onDelete: () => ref
                                .read(favouriteAreasProvider.notifier)
                                .remove(area.id),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavouriteTile extends StatelessWidget {
  const _FavouriteTile({
    required this.area,
    required this.onTap,
    required this.onDelete,
  });

  final FavouriteArea area;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final box = area.boundingBox;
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
              const Icon(Icons.push_pin_rounded, color: AppColors.accent),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(area.name, style: AppTextStyles.titleMedium),
                    Text(
                      'lat ${box.lamin.toStringAsFixed(1)}…${box.lamax.toStringAsFixed(1)}'
                      ' · lon ${box.lomin.toStringAsFixed(1)}…${box.lomax.toStringAsFixed(1)}',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete area',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Name this area'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(
          labelText: 'Area name',
          hintText: 'e.g. Cairo FIR',
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
