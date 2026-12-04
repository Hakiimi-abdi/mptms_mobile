import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:mptms_mobile/features/models/case_report.dart';
import 'package:mptms_mobile/features/services/property_repository.dart'
    show SaveOutcome;

class CaseException implements Exception {
  CaseException(this.message);
  final String message;
}

class CaseRepository {
  CaseRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('cases');

  Future<SaveOutcome> create(CaseReport c, String uid) async {
    final write = _col.doc().set(c.toCreateMap(uid));
    unawaited(
      write.catchError((Object e) {
        debugPrint('Case write failed: $e');
      }),
    );
    try {
      await write.timeout(const Duration(seconds: 4));
      return SaveOutcome.sent;
    } on TimeoutException {
      return SaveOutcome.queued;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw CaseException(
          'The server refused this. Check that the house '
          'exists, every field is filled in, and the appointment is in '
          'the next 60 days.',
        );
      }
      rethrow;
    }
  }

  Stream<List<CaseReport>> watchMine(String uid) {
    return _col
        .where('submittedBy', isEqualTo: uid)
        .limit(200)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
          final list = [
            for (final d in snap.docs)
              CaseReport.fromMap(
                d.id,
                d.data(),
                pendingWrite: d.metadata.hasPendingWrites,
              ),
          ];
          list.sort(
            (a, b) => (b.submittedAt ?? DateTime.now()).compareTo(
              a.submittedAt ?? DateTime.now(),
            ),
          );
          return list;
        });
  }
}
