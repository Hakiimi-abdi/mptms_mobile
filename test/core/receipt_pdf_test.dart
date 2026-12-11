import 'package:flutter_test/flutter_test.dart';
import 'package:mptms_mobile/core/utils/receipt_pdf.dart';
import 'package:mptms_mobile/features/models/payment.dart';
import 'package:mptms_mobile/features/models/property.dart';

void main() {
  test('receiptDate matches the office format', () {
    expect(receiptDate(DateTime(2026, 10, 20)), '20-Oct-2026');
    expect(receiptDate(DateTime(2026, 1, 5)), '05-Jan-2026');
  });

  test('builds a PDF', () async {
    final bytes = await buildReceiptPdf(
      payment: Payment(
        houseId: 'CA-KU-0001',
        ownerName: 'Sample Owner',
        payerPhone: '+252615551234',
        amount: 50,
        taxYear: 2026,
        transferAt: DateTime(2026, 12, 1),
        status: PaymentStatus.verified,
        verifiedAt: DateTime(2026, 12, 2),
      ),
      house: const Property(
        houseId: 'CA-KU-0001',
        latitude: 0,
        longitude: 0,
        village: 'Calanley',
        section: 'Kulmis',
        propertyClass: 'Residential',
        houseType: 'sar_degan',
        occupancyType: 'owner',
        ownerPresent: true,
        ownerName: 'Sample Owner',
      ),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}
