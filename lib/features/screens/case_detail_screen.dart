import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/constants/case_options.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/core/utils/format.dart';
import 'package:mptms_mobile/features/models/case_report.dart';
import 'package:mptms_mobile/features/providers/property_provider.dart';

class CaseDetailScreen extends ConsumerWidget {
  const CaseDetailScreen({super.key, required this.caseId});
  final String caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myCasesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Case')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Could not load this case.')),
        data: (list) {
          CaseReport? found;
          for (final c in list) {
            if (c.id == caseId) {
              found = c;
              break;
            }
          }
          if (found == null) {
            return const Center(child: Text('Case not found.'));
          }
          return _Body(report: found);
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.report});
  final CaseReport report;

  @override
  Widget build(BuildContext context) {
    final c = report;
    final visit = c.scheduledAt ?? c.appointmentAt;
    final (label, color) = _style(c.status);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (c.pendingWrite)
                  const Flexible(
                    child: Text(
                      'Waiting to send. Connect to the internet.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
              ],
            ),

            if (c.reply != null && c.reply!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.teal.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 20,
                      color: AppColors.teal,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Office',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.teal,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            c.reply!,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.4,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (visit != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      c.scheduledAt != null
                          ? Icons.event_available_rounded
                          : Icons.event_note_outlined,
                      size: 20,
                      color: AppColors.teal,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.scheduledAt != null
                                ? 'Visit scheduled'
                                : 'You asked for a visit',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            fmtDateTime(visit),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),
            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    _Row('House', c.houseId),
                    _Row('About', caseCategoryLabel(c.category)),
                    _Row('From', c.complainantName),
                    _Row('Phone', c.complainantPhone),
                    _Row('Message', c.message),
                    _Row('Sent on', fmtDateTime(c.submittedAt), last: true),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static (String, Color) _style(CaseStatus s) => switch (s) {
    CaseStatus.received => ('Received', const Color(0xFF0369A1)),
    CaseStatus.scheduled => ('Visit scheduled', const Color(0xFF15803D)),
    CaseStatus.resolved => ('Resolved', const Color(0xFF6B7280)),
  };
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.last = false});
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      border: last
          ? null
          : Border(bottom: BorderSide(color: Colors.grey.shade200)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    ),
  );
}
