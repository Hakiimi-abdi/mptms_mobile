import 'package:cloud_firestore/cloud_firestore.dart';

enum CaseStatus { received, scheduled, resolved }

class CaseReport {
  const CaseReport({
    this.id,
    required this.houseId,
    required this.category,
    required this.complainantName,
    required this.complainantPhone,
    required this.message,
    this.appointmentAt,
    this.status = CaseStatus.received,
    this.reply,
    this.scheduledAt,
    this.submittedAt,
    this.pendingWrite = false,
  });

  final String? id;
  final String houseId;
  final String category;
  final String complainantName;
  final String complainantPhone;
  final String message;
  final DateTime? appointmentAt;
  final CaseStatus status;
  final String? reply;
  final DateTime? scheduledAt;
  final DateTime? submittedAt;
  final bool pendingWrite;

  Map<String, dynamic> toCreateMap(String uid) => {
    'houseId': houseId,
    'category': category,
    'complainantName': complainantName,
    'complainantPhone': complainantPhone,
    'message': message,
    if (appointmentAt != null)
      'appointmentAt': Timestamp.fromDate(appointmentAt!),
    'status': 'received',
    'submittedBy': uid,
    'submittedAt': FieldValue.serverTimestamp(),
  };

  factory CaseReport.fromMap(
    String id,
    Map<String, dynamic> m, {
    bool pendingWrite = false,
  }) {
    return CaseReport(
      id: id,
      houseId: (m['houseId'] as String?) ?? '',
      category: (m['category'] as String?) ?? 'other',
      complainantName: (m['complainantName'] as String?) ?? '',
      complainantPhone: (m['complainantPhone'] as String?) ?? '',
      message: (m['message'] as String?) ?? '',
      appointmentAt: (m['appointmentAt'] as Timestamp?)?.toDate(),
      status: CaseStatus.values.firstWhere(
        (s) => s.name == m['status'],
        orElse: () => CaseStatus.received,
      ),
      reply: m['reply'] as String?,
      scheduledAt: (m['scheduledAt'] as Timestamp?)?.toDate(),
      submittedAt: (m['submittedAt'] as Timestamp?)?.toDate(),
      pendingWrite: pendingWrite,
    );
  }
}
