import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/models.dart';
import '../utils/formatters.dart';

final PdfColor _accent = PdfColor.fromInt(0xFF6C4DF6);
final PdfColor _red = PdfColor.fromInt(0xFFEF4444);
final PdfColor _green = PdfColor.fromInt(0xFF22C55E);

pw.Widget _kv(String label, String value, {PdfColor? color}) {
  return pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.all(10),
      margin: const pw.EdgeInsets.only(right: 8),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          pw.SizedBox(height: 4),
          pw.Text(value,
              style: pw.TextStyle(
                  fontSize: 12, fontWeight: pw.FontWeight.bold, color: color)),
        ],
      ),
    ),
  );
}

pw.Widget _title(String text) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
      child: pw.Text(text,
          style: pw.TextStyle(
              fontSize: 14, fontWeight: pw.FontWeight.bold, color: _accent)),
    );

/// Membuat laporan bulanan (dengan evaluasi) sebagai PDF lalu membuka
/// lembar bagikan/simpan Android.
Future<void> exportEvaluationPdf(Evaluation ev) async {
  final doc = pw.Document(title: 'KyWallet ${monthLabel(ev.month)}', author: 'KyWallet');
  final deficit = ev.isDeficit;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('KyWallet - halaman ${ctx.pageNumber}/${ctx.pagesCount}',
            style: pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
      ),
      build: (ctx) => <pw.Widget>[
        pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            color: _accent,
            borderRadius: pw.BorderRadius.circular(10),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('KyWallet',
                  style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 4),
              pw.Text(
                'Laporan keuangan dan evaluasi - ${monthLabel(ev.month)}',
                style: pw.TextStyle(color: PdfColors.white, fontSize: 12),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Row(children: [
          _kv('Pemasukan', rupiah(ev.income), color: _green),
          _kv('Pengeluaran', rupiah(ev.spent), color: _red),
          _kv('Selisih pemasukan - pengeluaran', rupiah(ev.income - ev.spent)),
        ]),
        if (ev.hasBudget) ...[
          pw.SizedBox(height: 8),
          pw.Row(children: [
            _kv('Anggaran bulanan', rupiah(ev.budget)),
            _kv(
              deficit ? 'Defisit (minus)' : 'Sisa anggaran',
              rupiah(deficit ? ev.diff : -ev.diff),
              color: deficit ? _red : _green,
            ),
            _kv(
              deficit ? 'Pembengkakan' : 'Terpakai',
              deficit
                  ? '${percentText(ev.overPercent)}%'
                  : '${percentText(ev.usedRatio * 100)}%',
              color: deficit ? _red : _green,
            ),
          ]),
        ],
        _title(deficit ? 'Status: ANGGARAN MINUS (OVER-BUDGET)' : 'Ringkasan Evaluasi'),
        for (final n in ev.notes)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: pw.Bullet(text: n, style: pw.TextStyle(fontSize: 10)),
          ),
        if (ev.usages.isNotEmpty) ...[
          _title('Pengeluaran per Kategori'),
          pw.TableHelper.fromTextArray(
            headers: ['Kategori', 'Terpakai', 'Batas', 'Porsi'],
            data: [
              for (final u in ev.usages)
                [
                  u.name,
                  rupiah(u.spent),
                  u.limit > 0 ? rupiah(u.limit) : '-',
                  '${percentText(u.share)}%',
                ],
            ],
            headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 10),
            headerDecoration: pw.BoxDecoration(color: _accent),
            cellStyle: pw.TextStyle(fontSize: 10),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerRight,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
            },
          ),
        ],
        if (ev.topTransactions.isNotEmpty) ...[
          _title(deficit
              ? 'Rincian Transaksi Pemicu Defisit (terbesar)'
              : 'Transaksi Pengeluaran Terbesar'),
          pw.TableHelper.fromTextArray(
            headers: ['Tanggal', 'Kategori', 'Akun', 'Catatan', 'Nominal'],
            data: [
              for (final t in ev.topTransactions)
                [
                  dateLabel(t.date),
                  t.category,
                  t.account,
                  t.note.isEmpty ? '-' : t.note,
                  rupiah(t.amount),
                ],
            ],
            headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 10),
            headerDecoration: pw.BoxDecoration(color: _accent),
            cellStyle: pw.TextStyle(fontSize: 9),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerLeft,
              3: pw.Alignment.centerLeft,
              4: pw.Alignment.centerRight,
            },
          ),
        ],
      ],
    ),
  );

  final bytes = await doc.save();
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'KyWallet_Laporan_${monthKey(ev.month)}.pdf',
  );
}
