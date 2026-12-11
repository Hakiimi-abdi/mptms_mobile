import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentStatus { pending, verified, rejected, flagged }

class Payment {
  const Payment({
    required this.houseId,
    required this.ownerName,
    required this.payerPhone,
    required this.amount,
    this.currency = 'USD',
    required this.taxYear,
    required this.transferAt,
    this.status = PaymentStatus.pending,
    this.submittedBy,
    this.submittedAt,
    this.verifiedBy,
    this.verifiedAt,
    this.txKey,
    this.reason,
    this.receiptNo,
    this.pendingWrite = false,
  });

  final String houseId;
  final String ownerName;
  final String payerPhone;
  final int amount;
  final String currency;
  final int taxYear;
  final DateTime transferAt;
  final PaymentStatus status;
  final String? submittedBy;
  final DateTime? submittedAt;
  final String? reason;
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final String? txKey;
  final String? receiptNo;
  final bool pendingWrite;

  String get docId => '${houseId}_$taxYear';

  Map<String, dynamic> toCreateMap(String uid) => {
    'houseId': houseId,
    'ownerName': ownerName,
    'payerPhone': payerPhone,
    'amount': amount,
    'currency': currency,
    'taxYear': taxYear,
    'transferAt': Timestamp.fromDate(transferAt),
    'status': 'pending',
    'submittedBy': uid,
    'submittedAt': FieldValue.serverTimestamp(),
  };

  String get expectedReceiptNo =>
      'R-$houseId-$taxYear'; //one payment per house per year

  factory Payment.fromMap(
    String id,
    Map<String, dynamic> m, {
    bool pendingWrite = false,
  }) {
    return Payment(
      houseId: (m['houseId'] as String?) ?? '',
      ownerName: (m['ownerName'] as String?) ?? '',
      payerPhone: (m['payerPhone'] as String?) ?? '',
      amount: (m['amount'] as num?)?.toInt() ?? 0,
      currency: (m['currency'] as String?) ?? 'USD',
      taxYear: (m['taxYear'] as num?)?.toInt() ?? 0,
      transferAt: (m['transferAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: PaymentStatus.values.firstWhere(
        (s) => s.name == m['status'],
        orElse: () => PaymentStatus.pending,
      ),
      submittedBy: m['submittedBy'] as String?,
      submittedAt: (m['submittedAt'] as Timestamp?)?.toDate(),
      reason: m['reason'] as String?,
      receiptNo: m['receiptNo'] as String?,
      verifiedBy: m['verifiedBy'] as String?,
      verifiedAt: (m['verifiedAt'] as Timestamp?)?.toDate(),
      txKey: m['txKey'] as String?,
      pendingWrite: pendingWrite,
    );
  }
}
