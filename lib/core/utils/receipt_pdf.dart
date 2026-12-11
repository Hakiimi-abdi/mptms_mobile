import 'dart:typed_data';

import 'package:mptms_mobile/core/constants/property_options.dart';
import 'package:mptms_mobile/core/constants/receipt_options.dart';
import 'package:mptms_mobile/core/utils/phone.dart';
import 'package:mptms_mobile/features/models/payment.dart';
import 'package:mptms_mobile/features/models/property.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// 20-Oct-2026, the way the office writes dates.
String receiptDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}-${_months[d.month - 1]}-${d.year}';

/// Builds the receipt of a verified payment. The built-in PDF font covers
/// Latin letters only.
Future<Uint8List> buildReceiptPdf({
  required Payment payment,
  required Property house,
}) async {
  final doc = pw.Document(title: 'Receipt', author: 'MPTMS');
  final receiptNo = payment.receiptNo ?? payment.expectedReceiptNo;
  final date = receiptDate(
    payment.verifiedAt ?? payment.submittedAt ?? DateTime.now(),
  );
  final typeLabel =
      houseTypes[house.houseType]?.label ??
      propertyTypes[house.propertyType]?.label ??
      '-';

  pw.Widget text(
    String t, {
    double size = 10,
    bool bold = false,
    pw.TextAlign align = pw.TextAlign.left,
    PdfColor? color,
  }) => pw.Text(
    t,
    textAlign: align,
    style: pw.TextStyle(
      fontSize: size,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color,
    ),
  );

  pw.Widget cell(
    String t, {
    bool bold = false,
    double size = 10,
    pw.TextAlign align = pw.TextAlign.left,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 8),
    child: text(t, bold: bold, size: size, align: align),
  );

  pw.TableRow row(String l1, String v1, String l2, String v2) => pw.TableRow(
    children: [cell(l1), cell(v1, bold: true), cell(l2), cell(v2, bold: true)],
  );

  final border = pw.TableBorder.all(color: PdfColors.grey700, width: 0.6);

  final headerLines = kOfficialHeader
      ? const [
          'DOWLADDA JUBALAND',
          'WASAARADDA MAALIYADDA IYO HORMARINTA DHAQAALAHA',
          'DOWLADDA HOOSE EE DEGMADA KISMAAYO',
          'JUBALAND STATE - MINISTRY OF FINANCE & ECONOMIC DEVELOPMENTS',
        ]
      : const [
          'MUNICIPAL PROPERTY TAX MANAGEMENT SYSTEM (MPTMS)',
          'Kismaayo University final year project',
        ];

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < headerLines.length; i++)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: text(
                headerLines[i],
                size: i == 0 ? 12 : 9,
                bold: i == 0,
                align: pw.TextAlign.center,
              ),
            ),
          pw.SizedBox(height: 6),
          pw.Divider(thickness: 1.2),
          pw.SizedBox(height: 8),
          text(
            'BIXINTA CANSHUURTA GURYAHA',
            size: 14,
            bold: true,
            align: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              text('Receipt No: $receiptNo', size: 11, bold: true),
              text('Date: $date', size: 11),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: border,
            columnWidths: const {
              0: pw.FlexColumnWidth(2.3),
              1: pw.FlexColumnWidth(3),
              2: pw.FlexColumnWidth(2.3),
              3: pw.FlexColumnWidth(3),
            },
            children: [
              row(
                'Guri Lr / PIN',
                house.houseId,
                'Sanadka / Year',
                '${payment.taxYear}',
              ),
              row(
                'Magaca / Name',
                house.ownerName,
                'Taleefan / PHONE',
                formatPhone(payment.payerPhone),
              ),
              row('Magaalo / City', kCity, 'Xaafadda / Village', house.village),
              row(
                'Waaxda / Section',
                house.section,
                'Nooca Guriga / HouseType',
                typeLabel,
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Table(
            border: border,
            columnWidths: const {
              0: pw.FlexColumnWidth(3),
              1: pw.FlexColumnWidth(2),
            },
            children: [
              pw.TableRow(
                children: [
                  cell('CANSHUURTA', bold: true, size: 12),
                  cell(
                    '${payment.amount}.00 ${payment.currency}',
                    bold: true,
                    size: 12,
                    align: pw.TextAlign.right,
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          text('Status: Paid', size: 11, bold: true),
          pw.SizedBox(height: 34),
          pw.Divider(thickness: 0.8),
          pw.SizedBox(height: 8),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Expanded(
                child: text(
                  'Fadlan ogow in bixinta canshuurta aysan siinayn xaq '
                  'sharci ah oo lagu sheegto lahaanshaha guriga.',
                  size: 9,
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Column(
                children: [
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: verifyUrl(receiptNo),
                    width: 86,
                    height: 86,
                  ),
                  pw.SizedBox(height: 3),
                  text('Scan to verify', size: 8),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
  );

  return doc.save();
}
