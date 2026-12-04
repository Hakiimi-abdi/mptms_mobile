import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:mptms_mobile/features/models/payment.dart';
import 'package:mptms_mobile/features/services/property_repository.dart'
    show SaveOutcome;

class PaymentException implements Exception {
  PaymentException(this.message);
  final String message;
}

class PaymentRepository {
  PaymentRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('payments');

  Future<SaveOutcome> create(Payment p, String uid) async {
    final write = _col.doc(p.docId).set(p.toCreateMap(uid));
    unawaited(
      write.catchError((Object e) {
        debugPrint('Payment write failed: $e');
      }),
    );
    try {
      await write.timeout(const Duration(seconds: 4));
      return SaveOutcome.sent;
    } on TimeoutException {
      return SaveOutcome.queued; // the SDK sends it when the phone is online
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw PaymentException(
          'The server refused this payment. A payment '
          'for this house and year may already exist, the house may not be '
          'approved yet, or a detail does not match the house record.',
        );
      }
      rethrow;
    }
  }

  Stream<List<Payment>> watchMine(String uid) {
    return _col
        .where('submittedBy', isEqualTo: uid)
        .limit(200)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
          final list = [
            for (final d in snap.docs)
              Payment.fromMap(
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
