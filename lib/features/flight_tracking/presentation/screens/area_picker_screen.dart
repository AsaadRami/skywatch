import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/widgets/gradient_button.dart';
import '../../domain/entities/bounding_box.dart';
import '../providers/flights_providers.dart';

/// Preset area sizes (span in degrees) offered in the Area Picker.
enum _AreaSize {
  small(label: 'Small', span: 2),
  medium(label: 'Medium', span: 6),
  large(label: 'Large', span: 15);

  const _AreaSize({required this.label, required this.span});

  final String label;
  final double span;
}

/// Screen 6 — Area Picker: move the map, choose an area size, and confirm.
/// No API requests are made while moving the map; the bounding box is only
/// applied when the user confirms.
class AreaPickerScreen extends ConsumerStatefulWidget {
  const AreaPickerScreen({super.key});

  @override
  ConsumerState<AreaPickerScreen> createState() => _AreaPickerScreenState();
}

class _AreaPickerScreenState extends ConsumerState<AreaPickerScreen> {
  final MapController _mapController = MapController();
  late LatLng _center;
  _AreaSize _size = _AreaSize.medium;

  @override
  void initState() {
    super.initState();
    final bbox = ref.read(selectedAreaProvider);
    _center = bbox != null
        ? LatLng(bbox.centerLat, bbox.centerLon)
        : const LatLng(27.0, 30.0);
    if (bbox != null) {
      final span = bbox.latSpan > bbox.lonSpan ? bbox.latSpan : bbox.lonSpan;
      _size = span <= 3
          ? _AreaSize.small
          : span <= 10
          ? _AreaSize.medium
          : _AreaSize.large;
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  BoundingBox? get _previewBox => BoundingBox.around(
    centerLat: _center.latitude,
    centerLon: _center.longitude,
    latSpan: _size.span,
    lonSpan: _size.span,
  );

  void _applyArea() {
    final box = _previewBox;
    ref.read(selectedAreaProvider.notifier).setArea(box);
    context.pop();
  }

  void _applyWorldwide() {
    ref.read(selectedAreaProvider.notifier).clearArea();
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final preview = _previewBox;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose area'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      backgroundColor: AppColors.background,
      body: Column(
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final entry in regions.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 6,
                    ),
                    child: ActionChip(
                      label: Text(entry.key),
                      onPressed: () {
                        final box = entry.value;
                        setState(() {
                          _center = LatLng(box.centerLat, box.centerLon);
                          _size = box.latSpan > 6
                              ? _AreaSize.large
                              : _AreaSize.small;
                        });
                        _mapController.move(
                          _center,
                          _size == _AreaSize.large ? 4 : 7,
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: <Widget>[
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _center,
                    initialZoom: 6,
                    minZoom: 2,
                    maxZoom: 16,
                    backgroundColor: AppColors.background,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onPositionChanged: (camera, hasGesture) {
                      if (!hasGesture) return;
                      setState(() => _center = camera.center);
                    },
                  ),
                  children: <Widget>[
                    ColorFiltered(
                      colorFilter: const ColorFilter.matrix([
                        -.35,
                        -.35,
                        -.18,
                        0,
                        244,
                        -.24,
                        -.48,
                        -.18,
                        0,
                        250,
                        -.21,
                        -.35,
                        -.31,
                        0,
                        246,
                        0,
                        0,
                        0,
                        1,
                        0,
                      ]),
                      child: TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: AppConstants.packageName,
                        retinaMode: RetinaMode.isHighDensity(context),
                      ),
                    ),
                    if (preview != null)
                      PolygonLayer(
                        polygons: <Polygon>[
                          Polygon(
                            points: <LatLng>[
                              LatLng(preview.lamin, preview.lomin),
                              LatLng(preview.lamin, preview.lomax),
                              LatLng(preview.lamax, preview.lomax),
                              LatLng(preview.lamax, preview.lomin),
                            ],
                            color: AppColors.accent.withValues(alpha: 0.12),
                            borderColor: AppColors.accent,
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),
                    PositionedDirectional(
                      end: 8,
                      bottom: 8,
                      child: Text(
                        '© OpenStreetMap contributors',
                        style: TextStyle(
                          color: AppColors.secondaryText.withValues(alpha: 0.8),
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
                ),
                // Fixed center pin (map moves beneath it).
                const IgnorePointer(
                  child: Center(
                    child: Icon(
                      Icons.location_on_rounded,
                      size: 44,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'Center: ${_center.latitude.toStringAsFixed(3)}, '
                      '${_center.longitude.toStringAsFixed(3)}',
                      style: AppTextStyles.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SegmentedButton<_AreaSize>(
                      segments: _AreaSize.values
                          .map(
                            (size) => ButtonSegment<_AreaSize>(
                              value: size,
                              label: Text(size.label),
                            ),
                          )
                          .toList(),
                      selected: <_AreaSize>{_size},
                      onSelectionChanged: (selection) {
                        setState(() => _size = selection.first);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (preview == null)
                      Text(
                        'This area is outside the valid range. '
                        'Move the map before continuing.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.error,
                        ),
                      )
                    else
                      Text(
                        'Area: lat ${preview.lamin.toStringAsFixed(2)} … '
                        '${preview.lamax.toStringAsFixed(2)} · '
                        'lon ${preview.lomin.toStringAsFixed(2)} … '
                        '${preview.lomax.toStringAsFixed(2)}',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall,
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    GradientButton(
                      label: 'Use this area',
                      onPressed: preview == null ? null : _applyArea,
                      icon: const Icon(Icons.check_rounded, size: 18),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: _applyWorldwide,
                      child: const Text('Whole world instead'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
