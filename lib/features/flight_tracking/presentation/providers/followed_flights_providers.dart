import 'cloud_library.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/services/shared_preferences_service.dart';

class FollowedFlightsController extends Notifier<Set<String>> {
  Library? library;
  @override
  Set<String> build() {
    library = watchLibrary(ref, 'following', (snapshot) {
      state = snapshot.docs
          .map((doc) => doc.data()['key'])
          .whereType<String>()
          .toSet();
    });
    if (library != null) return {};
    final raw = ref
        .read(sharedPreferencesProvider)
        .getStringList(AppConstants.followedFlightsKey);
    if (raw == null) return <String>{};
    return raw
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();
  }

  bool isFollowed(String icao24) => state.contains(icao24.trim().toLowerCase());

  /// Toggles follow state and persists. Returns the new followed state.
  bool toggle(String icao24) {
    final key = icao24.trim().toLowerCase();
    if (key.isEmpty) return false;
    final next = <String>{...state};
    final bool followed;
    if (next.contains(key)) {
      next.remove(key);
      followed = false;
    } else {
      next.add(key);
      followed = true;
    }
    if (library != null) {
      saveItem(library!, key, followed ? {'key': key} : null);
    }
    state = next;
    if (library == null) unawaited(_persist());
    return followed;
  }

  Future<void> _persist() async {
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(AppConstants.followedFlightsKey, state.toList());
  }
}

final followedFlightsProvider =
    NotifierProvider<FollowedFlightsController, Set<String>>(
      FollowedFlightsController.new,
      name: 'followedFlightsProvider',
    );
