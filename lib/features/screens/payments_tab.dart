import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/features/models/submission.dart';
import 'package:mptms_mobile/features/screens/submission_list_tab_screen.dart';
import 'package:mptms_mobile/features/screens/tax_status_tab.dart';

class PaymentsTab extends StatefulWidget {
  const PaymentsTab({
    super.key,
    required this.onSubmitPayment,
    required this.onPayHouse,
    required this.onOpenPayment,
  });

  final VoidCallback onSubmitPayment;
  final void Function(String houseId, int year) onPayHouse;
  final void Function(String docId) onOpenPayment;

  @override
  State<PaymentsTab> createState() => _PaymentsTabState();
}

class _PaymentsTabState extends State<PaymentsTab> {
  int _mode = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Houses by status'),
                  selected: _mode == 0,
                  onSelected: (_) => setState(() => _mode = 0),
                ),
                ChoiceChip(
                  label: const Text('My payments'),
                  selected: _mode == 1,
                  onSelected: (_) => setState(() => _mode = 1),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: _mode == 0
              ? TaxStatusTab(
                  onPayHouse: widget.onPayHouse,
                  onOpenPayment: widget.onOpenPayment,
                )
              : SubmissionListTab(
                  kind: SubmissionKind.payment,
                  emptyText: 'No payments yet. Tap Submit payment to add one.',
                  actionLabel: 'Submit payment',
                  actionIcon: Icons.receipt_long_rounded,
                  onAction: widget.onSubmitPayment,
                ),
        ),
      ],
    );
  }
}
