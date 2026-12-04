import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/features/models/submission.dart';

class StatusStyle {
  const StatusStyle(this.label, this.icon, this.color, this.background);
  final String label;
  final IconData icon;
  final Color color;
  final Color background;

  static StatusStyle of(SubmissionStatus s) {
    switch (s) {
      case SubmissionStatus.pending:
        return const StatusStyle(
          'Pending',
          Icons.schedule_rounded,
          Color(0xFFB45309),
          Color(0xFFFEF3C7),
        );
      case SubmissionStatus.verified:
        return const StatusStyle(
          'Verified',
          Icons.check_circle_rounded,
          Color(0xFF15803D),
          Color(0xFFDCFCE7),
        );
      case SubmissionStatus.approved:
        return const StatusStyle(
          'Approved',
          Icons.check_circle_rounded,
          Color(0xFF15803D),
          Color(0xFFDCFCE7),
        );
      case SubmissionStatus.rejected:
        return const StatusStyle(
          'Rejected',
          Icons.cancel_rounded,
          Color(0xFFB91C1C),
          Color(0xFFFEE2E2),
        );
      case SubmissionStatus.flagged:
        return const StatusStyle(
          'Flagged',
          Icons.flag_rounded,
          Color(0xFFC2410C),
          Color(0xFFFFEDD5),
        );
      case SubmissionStatus.scheduled:
        return const StatusStyle(
          'Scheduled',
          Icons.event_available_rounded,
          Color(0xFF0369A1),
          Color(0xFFE0F2FE),
        );
      case SubmissionStatus.resolved:
        return const StatusStyle(
          'Resolved',
          Icons.task_alt_rounded,
          Color(0xFF15803D),
          Color(0xFFDCFCE7),
        );
    }
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final SubmissionStatus status;

  @override
  Widget build(BuildContext context) {
    final s = StatusStyle.of(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: s.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(s.icon, size: 16, color: s.color),
          const SizedBox(width: 6),
          Text(
            s.label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: s.color,
            ),
          ),
        ],
      ),
    );
  }
}
