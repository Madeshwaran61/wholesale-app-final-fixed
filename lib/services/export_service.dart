import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:excel/excel.dart';
import '../models/customer.dart';
import '../models/sale.dart';
import '../models/payment.dart';

class ExportService {
  static final _currency = NumberFormat.currency(locale: 'en_IN', symbol: 'Rs.');
  static final _dateFormat = DateFormat('dd/MM/yyyy');

  // ─── PDF EXPORT ───────────────────────────────────────────────────────────

  static Future<void> exportCustomerOutstandingPDF(List<Customer> customers) async {
    final pdf = pw.Document();
    final now = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => [
          // Header
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#2E7D32'),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('WHOLESALE MANAGER', style: pw.TextStyle(color: PdfColors.white, fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.Text('Outstanding Balance Report', style: const pw.TextStyle(color: PdfColors.white, fontSize: 13)),
              pw.Text('Generated: $now', style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
            ]),
          ),
          pw.SizedBox(height: 20),
          // Summary
          pw.Row(children: [
            _pdfSummaryBox('Total Customers', customers.length.toString(), PdfColor.fromHex('#1565C0')),
            pw.SizedBox(width: 12),
            _pdfSummaryBox('Total Outstanding',
                _currency.format(customers.fold(0.0, (s, c) => s + c.outstandingBalance)),
                PdfColor.fromHex('#C62828')),
            pw.SizedBox(width: 12),
            _pdfSummaryBox('Total Sales',
                _currency.format(customers.fold(0.0, (s, c) => s + c.totalSales)),
                PdfColor.fromHex('#2E7D32')),
          ]),
          pw.SizedBox(height: 20),
          // Table
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            columnWidths: {
              0: const pw.FlexColumnWidth(3),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FlexColumnWidth(2),
              3: const pw.FlexColumnWidth(2),
              4: const pw.FlexColumnWidth(2),
            },
            children: [
              // Header row
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColor.fromHex('#2E7D32')),
                children: ['Shop Name', 'Mobile', 'Total Sales', 'Paid', 'Outstanding'].map((h) =>
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Text(h, style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  ),
                ).toList(),
              ),
              // Data rows
              ...customers.map((c) => pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: c.outstandingBalance <= 0 ? PdfColor.fromHex('#E8F5E9') : PdfColors.white,
                ),
                children: [
                  pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                      pw.Text(c.shopName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                      pw.Text(c.area, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                    ],
                  )),
                  pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text(c.mobile, style: const pw.TextStyle(fontSize: 9))),
                  pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text(_currency.format(c.totalSales), style: const pw.TextStyle(fontSize: 9))),
                  pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text(_currency.format(c.totalPaid), style: const pw.TextStyle(fontSize: 9))),
                  pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text(
                    _currency.format(c.outstandingBalance),
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: c.outstandingBalance <= 0 ? PdfColor.fromHex('#2E7D32') : PdfColor.fromHex('#C62828'),
                    ),
                  )),
                ],
              )),
            ],
          ),
        ],
      ),
    );

    await _savePDF(pdf, 'outstanding_report_${_dateFormat.format(DateTime.now())}.pdf');
  }

  static Future<void> exportSalesPDF(List<Sale> sales, String title) async {
    final pdf = pw.Document();
    double totalAmount = sales.fold(0, (s, sale) => s + sale.netAmount);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(color: PdfColor.fromHex('#2E7D32'), borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('WHOLESALE MANAGER', style: pw.TextStyle(color: PdfColors.white, fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.Text(title, style: const pw.TextStyle(color: PdfColors.white, fontSize: 13)),
              pw.Text('Total: ${sales.length} transactions | ${_currency.format(totalAmount)}',
                  style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
            ]),
          ),
          pw.SizedBox(height: 20),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            columnWidths: {
              0: const pw.FlexColumnWidth(1.5),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FlexColumnWidth(2),
              3: const pw.FlexColumnWidth(2),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColor.fromHex('#2E7D32')),
                children: ['Date', 'Customer', 'Items', 'Amount'].map((h) =>
                  pw.Padding(padding: const pw.EdgeInsets.all(8),
                    child: pw.Text(h, style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 10))),
                ).toList(),
              ),
              ...sales.map((s) => pw.TableRow(children: [
                pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text(_dateFormat.format(s.saleDate), style: const pw.TextStyle(fontSize: 9))),
                pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text(s.customerName, style: const pw.TextStyle(fontSize: 9))),
                pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text('${s.items.length} items', style: const pw.TextStyle(fontSize: 9))),
                pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text(_currency.format(s.netAmount),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColor.fromHex('#2E7D32')))),
              ])),
            ],
          ),
        ],
      ),
    );

    await _savePDF(pdf, 'sales_report_${_dateFormat.format(DateTime.now())}.pdf');
  }

  // ─── EXCEL EXPORT ─────────────────────────────────────────────────────────

  static Future<void> exportToExcel({
    required List<Customer> customers,
    required List<Sale> sales,
    required List<Payment> payments,
  }) async {
    final excel = Excel.createExcel();

    // Customers sheet
    final customerSheet = excel['Customers'];
    customerSheet.appendRow([
      TextCellValue('Shop Name'), TextCellValue('Owner'), TextCellValue('Mobile'),
      TextCellValue('Area'), TextCellValue('Total Sales'), TextCellValue('Total Paid'),
      TextCellValue('Outstanding'),
    ]);
    for (final c in customers) {
      customerSheet.appendRow([
        TextCellValue(c.shopName), TextCellValue(c.ownerName), TextCellValue(c.mobile),
        TextCellValue(c.area), DoubleCellValue(c.totalSales), DoubleCellValue(c.totalPaid),
        DoubleCellValue(c.outstandingBalance),
      ]);
    }

    // Sales sheet
    final salesSheet = excel['Sales'];
    salesSheet.appendRow([
      TextCellValue('Date'), TextCellValue('Customer'), TextCellValue('Items Count'),
      TextCellValue('Total'), TextCellValue('Discount'), TextCellValue('Net Amount'),
    ]);
    for (final s in sales) {
      salesSheet.appendRow([
        TextCellValue(_dateFormat.format(s.saleDate)), TextCellValue(s.customerName),
        IntCellValue(s.items.length), DoubleCellValue(s.totalAmount),
        DoubleCellValue(s.discountAmount), DoubleCellValue(s.netAmount),
      ]);
    }

    // Payments sheet
    final paymentSheet = excel['Payments'];
    paymentSheet.appendRow([
      TextCellValue('Date'), TextCellValue('Customer'), TextCellValue('Amount'),
      TextCellValue('Method'), TextCellValue('Reference'),
    ]);
    for (final p in payments) {
      paymentSheet.appendRow([
        TextCellValue(_dateFormat.format(p.paymentDate)), TextCellValue(p.customerName),
        DoubleCellValue(p.amount), TextCellValue(p.method.displayName),
        TextCellValue(p.referenceNumber ?? ''),
      ]);
    }

    excel.delete('Sheet1');

    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/wholesale_data_${_dateFormat.format(DateTime.now())}.xlsx';
    final file = File(path)..createSync(recursive: true);
    file.writeAsBytesSync(excel.save()!);

    await Share.shareXFiles([XFile(path)], text: 'Wholesale Manager - Data Export');
  }

  static pw.Widget _pdfSummaryBox(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(color: color, borderRadius: pw.BorderRadius.circular(8)),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(label, style: const pw.TextStyle(color: PdfColors.white, fontSize: 9)),
          pw.SizedBox(height: 4),
          pw.Text(value, style: pw.TextStyle(color: PdfColors.white, fontSize: 13, fontWeight: pw.FontWeight.bold)),
        ]),
      ),
    );
  }

  static Future<void> _savePDF(pw.Document pdf, String filename) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/$filename';
    final file = File(path)..createSync(recursive: true);
    file.writeAsBytesSync(await pdf.save());
    await Share.shareXFiles([XFile(path)], text: 'Wholesale Manager Report');
  }
}
