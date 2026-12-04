import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/features/models/submission.dart';
import 'package:mptms_mobile/features/widgets/status_chip.dart';

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  if (d.inDays == 1) return 'Yesterday';
  return '${d.inDays} days ago';
}

class SubmissionTile extends StatelessWidget {
  const SubmissionTile(this.item, {super.key, this.onTap});
  final Submission item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (item.kind) {
      SubmissionKind.payment => Icons.receipt_long_rounded,
      SubmissionKind.property => Icons.home_work_rounded,
      SubmissionKind.complaint => Icons.support_agent_rounded,
    };
    return ListTile(
      onTap: onTap,
      isThreeLine: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.blue.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.blue, size: 22),
      ),
      title: Text(
        item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (item.needsAttention && item.reason != null)
            Text(
              item.reason!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.error),
            )
          else if (item.reply != null && item.reply!.isNotEmpty)
            Text(
              'Office: ${item.reply}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.teal,
                fontWeight: FontWeight.w600,
              ),
            )
          else
            Text(timeAgo(item.createdAt)),
          if (item.waitingToSend)
            const Text(
              'Waiting to send. Connect to the internet.',
              style: TextStyle(
                color: Color(0xFFB45309),
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
      trailing: StatusChip(item.status),
    );
  }
}
