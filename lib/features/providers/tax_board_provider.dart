import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mptms_mobile/core/constants/property_options.dart';
import 'package:mptms_mobile/features/models/payment.dart';
import 'package:mptms_mobile/features/models/property.dart';
import 'package:mptms_mobile/features/providers/auth_provider.dart';
import 'package:mptms_mobile/features/providers/property_provider.dart';
import 'package:mptms_mobile/features/services/tax_status_repository.dart';

enum TaxState { paid, awaiting, problem, unpaid, waived }

class TaxRow {
  const TaxRow({
    required this.house,
    required this.state,
    required this.tax,
    this.payment,
  });

  final Property house;
  final TaxState state;
  final int tax;
  final Payment? payment;
}

final taxStatusRepositoryProvider = Provider<TaxStatusRepository>(
  (ref) => TaxStatusRepository(),
);

final areaProvider = Provider.autoDispose<({String? village, String? section})>(
  (ref) {
    final p = ref.watch(userProfileProvider).value?.data();
    return (
      village: p?['village'] as String?,
      section: p?['section'] as String?,
    );
  },
);

final areaHousesProvider = StreamProvider.autoDispose<List<Property>>((ref) {
  final a = ref.watch(areaProvider);
  if (a.village == null || a.section == null) {
    return Stream.value(const <Property>[]);
  }
  return ref
      .watch(propertyRepositoryProvider)
      .watchArea(a.village!, a.section!);
});

final taxMarksProvider = StreamProvider.autoDispose
    .family<Map<String, String>, int>((ref, year) {
      return ref.watch(taxStatusRepositoryProvider).watchMarks(year);
    });

final taxBoardProvider = Provider.autoDispose
    .family<AsyncValue<List<TaxRow>>, int>((ref, year) {
      final houses = ref.watch(areaHousesProvider);
      final marks = ref.watch(taxMarksProvider(year));
      final mine = ref.watch(myPaymentsProvider);

      final error = houses.error ?? marks.error ?? mine.error;
      if (error != null) return AsyncError(error, StackTrace.current);
      if (!houses.hasValue || !marks.hasValue || !mine.hasValue) {
        return const AsyncLoading();
      }

      final markMap = marks.requireValue;
      final myByHouse = {
        for (final p in mine.requireValue)
          if (p.taxYear == year) p.houseId: p,
      };

      final rows = <TaxRow>[];
      for (final h in houses.requireValue) {
        final tax = annualTax(
          houseType: h.houseType,
          propertyType: h.propertyType,
        );
        if (tax == null) continue; // vacant land pays nothing
        final mineP = myByHouse[h.houseId];
        final mark = markMap[h.houseId];

        final TaxState state;
        if (mark == 'waived') {
          state = TaxState.waived;
        } else if (mark == 'paid' || mineP?.status == PaymentStatus.verified) {
          state = TaxState.paid;
        } else if (mineP?.status == PaymentStatus.pending) {
          state = TaxState.awaiting;
        } else if (mineP != null) {
          state = TaxState.problem;
        } else {
          state = TaxState.unpaid;
        }
        rows.add(TaxRow(house: h, state: state, tax: tax, payment: mineP));
      }
      rows.sort((a, b) => a.house.houseId.compareTo(b.house.houseId));
      return AsyncData(rows);
    });
