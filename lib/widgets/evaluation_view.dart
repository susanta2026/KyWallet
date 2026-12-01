import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/app_controller.dart';
import '../models/models.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common.dart';

/// Membuat PDF laporan lalu membuka lembar simpan/bagikan.
Future<void> shareReportPdf(BuildContext context, Evaluation ev) async {
  try {
    await exportEvaluationPdf(ev);
  } catch (e) {
    if (context.mounted) {
      showMessage(context, 'Gagal membuat PDF: $e', error: true);
    }
  }
}

/// Halaman penuh Laporan Evaluasi (dibuka dari menu Anggaran).
class EvaluationScreen extends StatelessWidget {
  final DateTime month;

  const EvaluationScreen({super.key, required this.month});

  @override
  Widget build(BuildContext context) {
    final ev = context.watch<AppController>().evaluate(month);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Evaluasi'),
        backgroundColor: AppColors.bg,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [EvaluationView(ev: ev)],
      ),
    );
  }
}

/// Isi laporan: status anggaran, selisih, kategori terboros, transaksi
/// terbesar, ringkasan evaluasi, dan tombol ekspor PDF.
class EvaluationView extends StatelessWidget {
  final Evaluation ev;

  const EvaluationView({super.key, required this.ev});

  @override
  Widget build(BuildContext context) {
    final deficit = ev.isDeficit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Panel(
          gradient: deficit ? kDeficitGradient : kSafeGradient,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    deficit ? Icons.warning_amber_rounded : Icons.verified_rounded,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    deficit ? 'Laporan Evaluasi: Anggaran Minus' : 'Anggaran Aman',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  deficit ? '-${rupiah(ev.diff)}' : rupiah(-ev.diff),
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800, fontSize: 32),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                deficit
                    ? 'Membengkak ${percentText(ev.overPercent)}% dari anggaran ${rupiah(ev.budget)}'
                    : 'Sisa anggaran, terpakai ${percentText(ev.usedRatio * 100)}% dari ${rupiah(ev.budget)}',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: ev.usedRatio > 1.0 ? 1.0 : ev.usedRatio,
                  minHeight: 10,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _Stat(label: 'Anggaran', value: rupiah(ev.budget), color: AppColors.blue)),
            const SizedBox(width: 12),
            Expanded(child: _Stat(label: 'Pengeluaran', value: rupiah(ev.spent), color: AppColors.pink)),
          ],
        ),
        SectionTitle(deficit ? 'Kategori paling boros' : 'Kategori terbesar'),
        if (ev.usages.isEmpty)
          const Panel(child: EmptyState(icon: Icons.insights_rounded, text: 'Belum ada pengeluaran.'))
        else
          for (final u in ev.usages.take(8)) _UsageTile(usage: u),
        if (ev.topTransactions.isNotEmpty) ...[
          SectionTitle(deficit ? 'Rincian transaksi pemicu defisit' : 'Transaksi terbesar'),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                for (final t in ev.topTransactions)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.note.isEmpty ? t.category : '${t.category} - ${t.note}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, color: AppColors.ink),
                              ),
                              Text('${dateLabel(t.date)} \u2022 ${t.account}',
                                  style: const TextStyle(
                                      color: AppColors.muted, fontSize: 12)),
                            ],
                          ),
                        ),
                        Text(rupiah(t.amount),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, color: AppColors.pink)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SectionTitle('Ringkasan evaluasi'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final n in ev.notes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 6, right: 10),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: deficit ? AppColors.pink : AppColors.teal,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(n,
                            style: const TextStyle(color: AppColors.ink, height: 1.35)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => shareReportPdf(context, ev),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.purple,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: const Text('Ekspor / simpan laporan PDF'),
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _Stat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 16, color: color)),
          ),
        ],
      ),
    );
  }
}

class _UsageTile extends StatelessWidget {
  final CategoryUsage usage;

  const _UsageTile({required this.usage});

  @override
  Widget build(BuildContext context) {
    return Panel(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              CategoryAvatar(icon: usage.icon, color: usage.color, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(usage.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: AppColors.ink)),
                    Text('${percentText(usage.share)}% dari total pengeluaran',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
              Text(rupiah(usage.spent),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: AppColors.ink)),
            ],
          ),
          if (usage.limit > 0) ...[
            const SizedBox(height: 10),
            BudgetBar(spent: usage.spent, limit: usage.limit, height: 8),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                usage.overLimit
                    ? 'Batas ${rupiah(usage.limit)} - lewat ${rupiah(usage.spent - usage.limit)}'
                    : 'Batas ${rupiah(usage.limit)} - sisa ${rupiah(usage.limit - usage.spent)}',
                style: TextStyle(
                  fontSize: 12,
                  color: usage.overLimit ? AppColors.red : AppColors.muted,
                  fontWeight: usage.overLimit ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
