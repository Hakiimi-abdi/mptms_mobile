import 'package:cloud_firestore/cloud_firestore.dart';

class TaxStatusRepository {
  TaxStatusRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _firestore;

  Stream<Map<String, String>> watchMarks(int year) => _firestore
      .collection('taxStatus')
      .where('taxYear', isEqualTo: year)
      .snapshots()
      .map(
        (s) => {
          for (final d in s.docs)
            if ((d.data()['houseId'] as String?)?.isNotEmpty ?? false)
              d.data()['houseId'] as String:
                  (d.data()['kind'] as String?) ?? 'paid',
        },
      );
}
