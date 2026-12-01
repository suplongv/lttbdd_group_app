import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/models.dart';
import '../services/telemetry_service.dart';
import '../utils/file_saver.dart';
import '../utils/formatters.dart';

class ExportService {
  static final ExportService _instance = ExportService._internal();
  factory ExportService() => _instance;
  ExportService._internal();

  String _csvEscape(String value) {
    final sanitized = value.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    if (sanitized.contains(',') || sanitized.contains('"')) {
      return '"${sanitized.replaceAll('"', '""')}"';
    }
    return sanitized;
  }

  /// Tạo nội dung CSV có UTF-8 BOM để mở trên Excel không bị lỗi font tiếng Việt.
  List<int> generateCsvBytes(List<TransactionItem> transactions) {
    final buffer = StringBuffer();
    buffer.writeln('Mã GD,Ngày giờ,Loại,Danh mục,Chi tiết,Số tiền (VND),Ghi chú');

    for (final tx in transactions) {
      final typeLabel = tx.type == TransactionType.income ? 'Thu nhập' : 'Chi tiêu';
      final dateStr =
          '${tx.date.day.toString().padLeft(2, '0')}/${tx.date.month.toString().padLeft(2, '0')}/${tx.date.year} '
          '${tx.date.hour.toString().padLeft(2, '0')}:${tx.date.minute.toString().padLeft(2, '0')}';

      buffer.writeln([
        _csvEscape(tx.id),
        _csvEscape(dateStr),
        _csvEscape(typeLabel),
        _csvEscape(tx.categoryName),
        _csvEscape(tx.subcategory ?? ''),
        tx.amount.toStringAsFixed(0),
        _csvEscape(tx.note),
      ].join(','));
    }

    final utf8Bytes = utf8.encode(buffer.toString());
    return <int>[0xEF, 0xBB, 0xBF, ...utf8Bytes];
  }

  /// Chuẩn hóa tiếng Việt sang ASCII để hiển thị ổn định trên font Helvetica mặc định của PDF.
  String toAsciiVietnamese(String input) {
    var result = input
        .replaceAll('đ', 'd')
        .replaceAll('Đ', 'D')
        .replaceAll('₫', 'VND');

    const replacements = {
      'áàảãạăắằẳẵặâấầẩẫậ': 'a',
      'ÁÀẢÃẠĂẮẰẲẴẶÂẤẦẨẪẬ': 'A',
      'éèẻẽẹêếềểễệ': 'e',
      'ÉÈẺẼẸÊẾỀỂỄỆ': 'E',
      'íìỉĩị': 'i',
      'ÍÌỈĨỊ': 'I',
      'óòỏõọôốồổỗộơớờởỡợ': 'o',
      'ÓÒỎÕỌÔỐỒỔỖỘƠỚỜỞỠỢ': 'O',
      'úùủũụưứừửữự': 'u',
      'ÚÙỦŨỤƯỨỪỬỮỰ': 'U',
      'ýỳỷỹỵ': 'y',
      'ÝỲỶỸỴ': 'Y',
    };

    replacements.forEach((chars, target) {
      for (var i = 0; i < chars.length; i++) {
        result = result.replaceAll(chars[i], target);
      }
    });

    return result;
  }

  Future<Uint8List> generatePdfBytes({
    required List<TransactionItem> transactions,
    required List<SavingsGoal> savingsGoals,
    required double totalIncome,
    required double totalExpense,
    List<MonthlyAccumulationSummary> monthlySummaries = const [],
    String periodLabel = 'Tat ca',
  }) async {
    final doc = pw.Document();
    final balance = totalIncome - totalExpense;
    final now = DateTime.now();
    final generatedAt =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFF223B20),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'SO CHI TIEU & TICH LUY CONG DON',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Ky bao cao: ${toAsciiVietnamese(periodLabel)} | Ngay xuat: $generatedAt',
                  style: const pw.TextStyle(
                    color: PdfColor.fromInt(0xFFD6E6B8),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              _pdfStatBox('Tong thu nhap', toAsciiVietnamese(formatVND(totalIncome))),
              pw.SizedBox(width: 10),
              _pdfStatBox('Tong chi tieu', toAsciiVietnamese(formatVND(totalExpense))),
              pw.SizedBox(width: 10),
              _pdfStatBox('Tich luy cong don', toAsciiVietnamese(formatVND(balance))),
            ],
          ),
          if (monthlySummaries.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Bang tong ket tich luy cong don theo thang (${monthlySummaries.length} thang)',
              style: const pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headers: const [
                'Thang',
                'Thu dau thang',
                'Da chi',
                'Con du thang',
                'Tich luy cong don',
              ],
              data: monthlySummaries.map((m) {
                return [
                  m.monthLabel,
                  toAsciiVietnamese(formatVND(m.totalIncome)),
                  toAsciiVietnamese(formatVND(m.totalExpense)),
                  toAsciiVietnamese(formatVND(m.monthlyNet)),
                  toAsciiVietnamese(formatVND(m.cumulativeTotal)),
                ];
              }).toList(),
            ),
          ],
          if (savingsGoals.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Muc tieu tich luy tham chieu (${savingsGoals.length})',
              style: const pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headers: const ['Ten muc tieu', 'Tich luy hien co', 'Muc tieu', 'Tien do'],
              data: savingsGoals.map((g) {
                final accumulated = balance > 0 ? balance : 0.0;
                return [
                  toAsciiVietnamese(g.name),
                  toAsciiVietnamese(formatVND(accumulated)),
                  toAsciiVietnamese(formatVND(g.targetAmount)),
                  '${g.progressForAmount(accumulated).toStringAsFixed(1)}%',
                ];
              }).toList(),
            ),
          ],
          pw.SizedBox(height: 18),
          pw.Text(
            'Chi tiet giao dich (${transactions.length})',
            style: const pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (transactions.isEmpty)
            pw.Text(
              'Khong co giao dich nao trong ky bao cao.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headers: const ['Ngay', 'Loai', 'Danh muc', 'So tien', 'Ghi chu'],
              data: transactions.map((tx) {
                final typeStr = tx.type == TransactionType.income ? 'Thu' : 'Chi';
                final sign = tx.type == TransactionType.income ? '+' : '-';
                return [
                  formatTransactionDate(tx.date),
                  typeStr,
                  toAsciiVietnamese(tx.subcategory ?? tx.categoryName),
                  '$sign${toAsciiVietnamese(formatVND(tx.amount))}',
                  toAsciiVietnamese(tx.note),
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _pdfStatBox(String title, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            pw.SizedBox(height: 4),
            pw.Text(value, style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Future<String?> exportCsv(List<TransactionItem> transactions) async {
    final now = DateTime.now();
    final fileName =
        'so_chi_tieu_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.csv';
    final bytes = generateCsvBytes(transactions);
    final saved = await saveExportedFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'text/csv;charset=utf-8',
    );
    unawaited(TelemetryService().logReportExported(format: 'csv'));
    return saved;
  }

  Future<String?> exportPdf({
    required List<TransactionItem> transactions,
    required List<SavingsGoal> savingsGoals,
    required double totalIncome,
    required double totalExpense,
    List<MonthlyAccumulationSummary> monthlySummaries = const [],
    String periodLabel = 'Tat ca',
  }) async {
    final now = DateTime.now();
    final fileName =
        'bao_cao_chi_tieu_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.pdf';
    final bytes = await generatePdfBytes(
      transactions: transactions,
      savingsGoals: savingsGoals,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      monthlySummaries: monthlySummaries,
      periodLabel: periodLabel,
    );
    final saved = await saveExportedFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/pdf',
    );
    unawaited(TelemetryService().logReportExported(format: 'pdf'));
    return saved;
  }
}
