import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mptms_mobile/core/constants/case_options.dart';
import 'package:mptms_mobile/core/utils/phone.dart';
import 'package:mptms_mobile/features/models/case_report.dart';
import 'package:mptms_mobile/features/models/payment.dart';
import 'package:mptms_mobile/features/models/property.dart';
import 'package:mptms_mobile/features/models/submission.dart';
import 'package:mptms_mobile/features/providers/auth_provider.dart';
import 'package:mptms_mobile/features/services/case_repository.dart';
import 'package:mptms_mobile/features/services/payment_repository.dart';
import 'package:mptms_mobile/features/services/property_repository.dart';

final propertyRepositoryProvider = Provider<PropertyRepository>(
  (ref) => PropertyRepository(),
);
final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepository(),
);
final caseRepositoryProvider = Provider<CaseRepository>(
  (ref) => CaseRepository(),
);

final myPropertiesProvider = StreamProvider.autoDispose<List<Property>>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(const <Property>[]);
  return ref.watch(propertyRepositoryProvider).watchMine(uid);
});

final myPaymentsProvider = StreamProvider.autoDispose<List<Payment>>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(const <Payment>[]);
  return ref.watch(paymentRepositoryProvider).watchMine(uid);
});

final myCasesProvider = StreamProvider.autoDispose<List<CaseReport>>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(const <CaseReport>[]);
  return ref.watch(caseRepositoryProvider).watchMine(uid);
});

/// Everything the agent has submitted, newest first.
final mySubmissionsProvider =
    Provider.autoDispose<AsyncValue<List<Submission>>>((ref) {
      final props = ref.watch(myPropertiesProvider);
      final pays = ref.watch(myPaymentsProvider);
      final cases = ref.watch(myCasesProvider);

      final error = props.error ?? pays.error ?? cases.error;
      if (error != null) return AsyncError(error, StackTrace.current);
      if (!props.hasValue || !pays.hasValue || !cases.hasValue) {
        return const AsyncLoading();
      }

      final items = <Submission>[
        for (final p in props.requireValue) _fromProperty(p),
        for (final p in pays.requireValue) _fromPayment(p),
        for (final c in cases.requireValue) _fromCase(c),
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return AsyncData(items);
    });

String _day(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

Submission _fromProperty(Property p) => Submission(
  id: p.houseId,
  kind: SubmissionKind.property,
  title: 'House · ${p.houseId}',
  subtitle: '${p.ownerName} · ${p.propertyClass}',
  status: switch (p.status) {
    PropertyStatus.pending => SubmissionStatus.pending,
    PropertyStatus.approved => SubmissionStatus.approved,
    PropertyStatus.rejected => SubmissionStatus.rejected,
  },
  createdAt: p.createdAt ?? DateTime.now(),
  reason: p.rejectReason,
  waitingToSend: p.pendingWrite,
);

Submission _fromPayment(Payment p) => Submission(
  id: p.docId,
  kind: SubmissionKind.payment,
  title: 'Payment · ${p.houseId}',
  subtitle: '\$${p.amount} · ${p.taxYear} · ${formatPhone(p.payerPhone)}',
  status: switch (p.status) {
    PaymentStatus.pending => SubmissionStatus.pending,
    PaymentStatus.verified => SubmissionStatus.verified,
    PaymentStatus.rejected => SubmissionStatus.rejected,
    PaymentStatus.flagged => SubmissionStatus.flagged,
  },
  createdAt: p.submittedAt ?? DateTime.now(),
  reason: p.reason,
  waitingToSend: p.pendingWrite,
);

Submission _fromCase(CaseReport c) {
  final visit = c.scheduledAt ?? c.appointmentAt;
  return Submission(
    id: c.id ?? '',
    kind: SubmissionKind.complaint,
    title: 'Case · ${c.houseId}',
    subtitle:
        caseCategoryLabel(c.category) +
        (visit == null ? '' : ' · visit ${_day(visit)}'),
    status: switch (c.status) {
      CaseStatus.received => SubmissionStatus.pending,
      CaseStatus.scheduled => SubmissionStatus.scheduled,
      CaseStatus.resolved => SubmissionStatus.resolved,
    },
    createdAt: c.submittedAt ?? DateTime.now(),
    reply: c.reply,
    waitingToSend: c.pendingWrite,
  );
}
