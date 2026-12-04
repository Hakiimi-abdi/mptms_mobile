enum SubmissionKind { property, payment, complaint }

enum SubmissionStatus {
  pending,
  approved,
  verified,
  rejected,
  flagged,
  scheduled,
  resolved,
}

class Submission {
  const Submission({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.createdAt,
    this.reason,
    this.reply,
    this.waitingToSend = false,
  });

  final String id;
  final SubmissionKind kind;
  final String title;
  final String subtitle;
  final SubmissionStatus status;
  final DateTime createdAt;
  final String? reason;
  final String? reply;
  final bool waitingToSend;

  bool get needsAttention =>
      status == SubmissionStatus.rejected || status == SubmissionStatus.flagged;
}
