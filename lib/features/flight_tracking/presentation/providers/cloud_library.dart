import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final libraryMessenger = GlobalKey<ScaffoldMessengerState>();
final libraryOwnerProvider = Provider<String?>((ref) => null);
typedef Library = CollectionReference<Map<String, dynamic>>;
Library? watchLibrary(
  Ref ref,
  String name,
  void Function(QuerySnapshot<Map<String, dynamic>>) update,
) {
  final uid = ref.watch(libraryOwnerProvider);
  if (uid == null) return null;
  final collection = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection(name);
  final listener = collection.snapshots().listen(update, onError: libraryError);
  ref.onDispose(listener.cancel);
  return collection;
}

void libraryError(Object error) {
  libraryMessenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text(
          'Could not sync saved items. Check your connection and account access.',
        ),
      ),
    );
  debugPrint('Library sync failed: ${error.runtimeType}');
}

void saveItem(Library library, String id, Map<String, dynamic>? data) {
  final doc = library.doc(Uri.encodeComponent(id));
  unawaited(
    (data == null ? doc.delete() : doc.set(data)).catchError(libraryError),
  );
}
