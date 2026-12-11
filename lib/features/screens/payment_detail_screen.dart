import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/core/utils/format.dart';
import 'package:mptms_mobile/core/utils/phone.dart';
import 'package:mptms_mobile/features/models/payment.dart';
import 'package:mptms_mobile/features/models/submission.dart';
import 'package:mptms_mobile/features/providers/auth_provider.dart';
import 'package:mptms_mobile/features/providers/property_provider.dart';
import 'package:mptms_mobile/features/screens/resubmit_payment_screen.dart';
import 'package:mptms_mobile/features/services/property_repository.dart'
    show SaveOutcome;
import 'package:mptms_mobile/core/utils/receipt_pdf.dart';
import 'package:mptms_mobile/features/widgets/status_chip.dart';
import 'package:printing/printing.dart';

class PaymentDetailScreen extends ConsumerWidget {
  const PaymentDetailScreen({super.key, required this.docId});
  final String docId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myPaymentsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const Center(child: Text('Could not load this payment.')),
        data: (list) {
          final found = list.where((p) => p.docId == docId);
          if (found.isEmpty) {
            return const Center(child: Text('Payment not found.'));
          }
          return _Body(payment: found.first);
        },
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.payment});
  final Payment payment;

  SubmissionStatus get _status => switch (payment.status) {
    PaymentStatus.pending => SubmissionStatus.pending,
    PaymentStatus.verified => SubmissionStatus.verified,
    PaymentStatus.rejected => SubmissionStatus.rejected,
    PaymentStatus.flagged => SubmissionStatus.flagged,
  };

  Future<void> _resubmit(BuildContext context, WidgetRef ref) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final repo = ref.read(paymentRepositoryProvider);

    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ResubmitPaymentScreen(
          payment: payment,
          onSubmit: (phone, at) async {
            final outcome = await repo.resubmit(
              uid: uid,
              payment: payment,
              phone: phone,
              transferAt: at,
            );
            return outcome == SaveOutcome.queued
                ? 'Saved. It will be sent when you are online.'
                : null;
          },
        ),
      ),
    );
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
        );
    }
  }

  Future<void> _shareReceipt(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String m) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(m)),
      );

    try {
      final r = await ref
          .read(propertyRepositoryProvider)
          .lookup(payment.houseId);
      final house = r.property;
      if (house == null) {
        say(
          'Could not find the house record. Connect to the internet and '
          'try again.',
        );
        return;
      }
      final bytes = await buildReceiptPdf(payment: payment, house: house);
      await Printing.sharePdf(
        bytes: bytes,
        filename: '${payment.receiptNo ?? payment.expectedReceiptNo}.pdf',
      );
    } catch (e) {
      debugPrint('Share receipt failed: $e');
      say('Could not create the receipt. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = payment;
    final canFix =
        p.status == PaymentStatus.rejected || p.status == PaymentStatus.flagged;
    final style = StatusStyle.of(_status);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(
              children: [
                StatusChip(_status),
                const SizedBox(width: 10),
                if (p.pendingWrite)
                  const Flexible(
                    child: Text(
                      'Waiting to send',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
              ],
            ),
            if (canFix) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: style.color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: style.color.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '${style.label}: ${p.reason ?? '—'}\n\n'
                  '${p.status == PaymentStatus.flagged ? 'If the reason is that the bank was down, wait: the office will check again. If the phone or the time was wrong, correct it and send it again.' : 'If the phone or the time was wrong, correct it and send it again. Otherwise send a complaint to the office.'}',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: style.color,
                  ),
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
                    _Row('House', p.houseId),
                    _Row('Owner', p.ownerName),
                    _Row('Tax year', '${p.taxYear}'),
                    _Row('Amount', '\$${p.amount}'),
                    _Row('Paid from', formatPhone(p.payerPhone)),
                    _Row('Sent on', fmtDateTime(p.transferAt)),
                    _Row(
                      'Submitted on',
                      fmtDateTime(p.submittedAt),
                      last: p.status != PaymentStatus.verified,
                    ),
                    if (p.status == PaymentStatus.verified)
                      _Row(
                        'Receipt',
                        p.receiptNo ?? p.expectedReceiptNo,
                        last: true,
                      ),
                  ],
                ),
              ),
            ),
            if (p.status == PaymentStatus.verified) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _shareReceipt(context, ref),
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Share receipt'),
              ),
            ],
            if (canFix) ...[
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => _resubmit(context, ref),
                child: const Text('Correct and send again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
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
          width: 120,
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
