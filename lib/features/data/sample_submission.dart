import 'package:mptms_mobile/features/models/submission.dart';

List<Submission> sampleSubmissions() {
  final now = DateTime.now();
  return [
    Submission(
      id: '1',
      kind: SubmissionKind.payment,
      title: 'Payment · H-0142',
      subtitle: 'USD 25.00 · +252 61 555 0142',
      status: SubmissionStatus.rejected,
      createdAt: now.subtract(const Duration(minutes: 35)),
      reason: 'No matching bank transfer found. Check the amount and time.',
    ),
    Submission(
      id: '2',
      kind: SubmissionKind.payment,
      title: 'Payment · H-0187',
      subtitle: 'USD 40.00 · +252 61 555 0187',
      status: SubmissionStatus.pending,
      createdAt: now.subtract(const Duration(hours: 2)),
    ),
    Submission(
      id: '3',
      kind: SubmissionKind.property,
      title: 'Property · H-0231',
      subtitle: 'Owner: Sample Owner · Residential',
      status: SubmissionStatus.rejected,
      createdAt: now.subtract(const Duration(hours: 5)),
      reason: 'GPS point looks outside the pilot ward. Please re-capture it.',
    ),
    Submission(
      id: '4',
      kind: SubmissionKind.payment,
      title: 'Payment · H-0099',
      subtitle: 'USD 30.00 · +252 61 555 0099',
      status: SubmissionStatus.verified,
      createdAt: now.subtract(const Duration(days: 1)),
    ),
    Submission(
      id: '5',
      kind: SubmissionKind.property,
      title: 'Property · H-0230',
      subtitle: 'Owner: Sample Owner · Commercial',
      status: SubmissionStatus.verified,
      createdAt: now.subtract(const Duration(days: 2)),
    ),
  ];
}
