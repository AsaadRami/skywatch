import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skywatch/core/services/shared_preferences_service.dart';

class Choice extends Notifier<int> {
  Choice(this.key, this.fallback);
  final String key;
  final int fallback;
  @override
  int build() => ref.watch(sharedPreferencesProvider).getInt(key) ?? fallback;
  void select(int value) {
    state = value;
    unawaited(ref.read(sharedPreferencesProvider).setInt(key, value));
  }
}

final intervalProvider = NotifierProvider<Choice, int>(
  () => Choice('tracking.minutes', 5),
);
final unitsProvider = NotifierProvider<Choice, int>(
  () => Choice('tracking.units', 0),
);
