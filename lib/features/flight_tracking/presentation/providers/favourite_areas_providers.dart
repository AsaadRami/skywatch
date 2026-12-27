import 'cloud_library.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/services/shared_preferences_service.dart';
import '../../domain/entities/bounding_box.dart';
import '../../domain/entities/favourite_area.dart';

class FavouriteAreasController extends Notifier<List<FavouriteArea>> {
  Library? library;
  @override
  List<FavouriteArea> build() {
    library = watchLibrary(ref, 'areas', (snapshot) {
      state = snapshot.docs
          .map((doc) => FavouriteArea.fromJson(doc.data()))
          .whereType<FavouriteArea>()
          .toList();
    });
    if (library != null) return [];
    final raw = ref
        .read(sharedPreferencesProvider)
        .getString(AppConstants.favouriteAreasKey);
    if (raw == null || raw.isEmpty) return const <FavouriteArea>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <FavouriteArea>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(FavouriteArea.fromJson)
          .whereType<FavouriteArea>()
          .toList();
    } catch (_) {
      return const <FavouriteArea>[];
    }
  }

  /// Adds (or replaces by name) a favourite area and persists.
  /// Returns `false` when the name is blank or the box is invalid.
  bool add(String name, BoundingBox boundingBox) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    final area = FavouriteArea(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: trimmed,
      boundingBox: boundingBox,
    );
    final next = <FavouriteArea>[
      for (final existing in state)
        if (existing.name.toLowerCase() != trimmed.toLowerCase()) existing,
      area,
    ];
    if (library != null) {
      for (final old in state) {
        if (old.name.toLowerCase() == trimmed.toLowerCase()) {
          saveItem(library!, old.id, null);
        }
      }
      saveItem(library!, area.id, area.toJson());
    }
    state = next;
    if (library == null) unawaited(_persist());
    return true;
  }

  void remove(String id) {
    if (library != null) saveItem(library!, id, null);
    state = state.where((a) => a.id != id).toList();
    if (library == null) unawaited(_persist());
  }

  Future<void> _persist() async {
    final encoded = jsonEncode(state.map((a) => a.toJson()).toList());
    await ref
        .read(sharedPreferencesProvider)
        .setString(AppConstants.favouriteAreasKey, encoded);
  }
}

final favouriteAreasProvider =
    NotifierProvider<FavouriteAreasController, List<FavouriteArea>>(
      FavouriteAreasController.new,
      name: 'favouriteAreasProvider',
    );
