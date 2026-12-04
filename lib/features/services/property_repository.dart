import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:mptms_mobile/features/models/property.dart';

class RegisterException implements Exception {
  RegisterException(this.message);
  final String message;
}

enum SaveOutcome { sent, queued }

class PropertyRepository {
  PropertyRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('properties');

  Future<SaveOutcome> create(Property p, String uid) async {
    final ref = _col.doc(p.houseId);

    try {
      final snap = await ref
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 5));
      if (snap.exists) {
        throw RegisterException(
          '${p.houseId} already exists. Use another number.',
        );
      }
    } on TimeoutException {
      // Offline or slow: the rules catch a duplicate when this syncs.
    } on FirebaseException catch (e) {
      if (e.code != 'unavailable') rethrow;
    }
    final write = ref.set(p.toCreateMap(uid));
    unawaited(
      write.catchError((Object e) {
        debugPrint('Property write failed: $e');
      }),
    );
    try {
      await write.timeout(const Duration(seconds: 4));
      return SaveOutcome.sent;
    } on TimeoutException {
      return SaveOutcome.queued;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw RegisterException(
          'The server refused this house. Check that '
          'the ID is new, every field is filled in, and your account is '
          'active.',
        );
      }
      rethrow;
    }
  }

  Stream<List<Property>> watchMine(String uid) {
    return _col
        .where('createdBy', isEqualTo: uid)
        .limit(200)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
          final list = [
            for (final d in snap.docs)
              Property.fromMap(
                d.id,
                d.data(),
                pendingWrite: d.metadata.hasPendingWrites,
              ),
          ];
          list.sort(
            (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
              a.createdAt ?? DateTime.now(),
            ),
          );
          return list;
        });
  }

  Future<HouseLookup> lookup(String houseId) async {
    try {
      final snap = await _col
          .doc(houseId)
          .get()
          .timeout(const Duration(seconds: 6));
      if (snap.exists) {
        return HouseLookup.found(Property.fromMap(snap.id, snap.data()!));
      }
      return snap.metadata.isFromCache
          ? const HouseLookup.unknownOffline()
          : const HouseLookup.notFound();
    } on TimeoutException {
      return const HouseLookup.unknownOffline();
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable') return const HouseLookup.unknownOffline();
      rethrow;
    }
  }
}

class HouseLookup {
  const HouseLookup.found(this.property) : offlineMiss = false;
  const HouseLookup.notFound() : property = null, offlineMiss = false;
  const HouseLookup.unknownOffline() : property = null, offlineMiss = true;

  final Property? property;
  final bool offlineMiss;
}
