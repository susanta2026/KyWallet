import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/app_controller.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/evaluation_view.dart';

/// Anggaran bulanan, logika surplus/defisit, dan kantong Tabungan.
class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  Future<void> _run(BuildContext context, Future<void> Function() action,
      {String? success}) async {
    try {
      await action();
      if (success != null && context.mounted) showMessage(context, success);
    } on AppException catch (e) {
      if (context.mounted) showMessage(context, e.message, error: true);
    }
  }

  Future<void> _editTotal(BuildContext context, AppController c) async {
    final m = c.selectedMonth;
    final r = await askAmount(
      context,
      title: 'Anggaran total ${monthLabel(m)}',
      initial: c.budgetOf(m, null),
      helper: 'Isi 0 untuk menghapus anggaran total',
    );
    if (r == null || !context.mounted) return;
    await _run(context, () => c.setBudget(m, null, r.$1));
  }

  Future<void> _editCategory(BuildContext context, AppController c, Category cat) async {
    final m = c.selectedMonth;
    final r = await askAmount(
      context,
      title: 'Batas ${cat.name}',
      initial: c.budgetOf(m, cat.id),
      helper: 'Isi 0 untuk menghapus batas',
    );
    if (r == null || !context.mounted) return;
    await _run(context, () => c.setBudget(m, cat.id, r.$1));
  }

  Future<void> _closeMonth(BuildContext context, AppController c, int surplus) async {
    final m = c.selectedMonth;
    final ok = await confirmDialog(
      context,
      title: 'Tutup buku ${monthLabel(m)}?',
      message:
          'Sisa anggaran ${rupiah(surplus)} akan dipindahkan ke Tabungan. Bulan ini tidak bisa ditutup dua kali.',
      okLabel: 'Tutup & pindahkan',
    );
    if (!ok || !context.mounted) return;
    await _run(context, () => c.closeMonth(m),
        success: '${rupiah(surplus)} dipindahkan ke Tabungan');
  }

  Future<void> _saving(BuildContext context, AppController c, String type) async {
    final r = await askAmount(
      context,
      title: type == 'in' ? 'Setor ke tabungan' : 'Tarik dari tabungan',
      withNote: true,
      okLabel: type == 'in' ? 'Setor' : 'Tarik',
    );
    if (r == null || !context.mounted) return;
    await _run(context, () => c.addSaving(type, r.$1, r.$2),
        success: type == 'in' ? 'Setoran dicatat' : 'Penarikan dicatat');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final m = c.selectedMonth;
    final key = monthKey(m);
    final budget = c.effectiveBudget(m);
    final spent = c.totalOf(m, 'expense');
    final byCat = c.expenseByCategory(m);
    final closed = c.isClosed(m);
    final expenseCats = c.activeCategories('expense');
    final canCopy = !c.hasBudgetsIn(m) &&
        c.hasBudgetsIn(DateTime(m.year, m.month - 1));
    final ratio = budget > 0 ? spent / budget : 0.0;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          const PageTitle('Anggaran & Tabungan', subtitle: 'Kendalikan pengeluaran bulananmu'),
          const MonthSwitcher(),
          const SizedBox(height: 12),

          // ---------------- Ringkasan anggaran
          Panel(
            child: budget <= 0
                ? Column(
                    children: [
                      const EmptyState(
                        icon: Icons.flag_rounded,
                        text: 'Belum ada anggaran untuk bulan ini. Atur anggaran total atau batas per kategori.',
                      ),
                      FilledButton.icon(
                        onPressed: () => _editTotal(context, c),
                        style: FilledButton.styleFrom(backgroundColor: AppColors.purple),
                        icon: const Icon(Icons.edit_rounded),
                        label: const Text('Atur anggaran total'),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.hasExplicitTotal(m)
                                  ? 'Anggaran total'
                                  : 'Anggaran (jumlah batas kategori)',
                              style: const TextStyle(color: AppColors.muted, fontSize: 12),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _editTotal(context, c),
                            icon: const Icon(Icons.edit_rounded, size: 16),
                            label: const Text('Ubah total'),
                          ),
                        ],
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(rupiah(budget),
                            style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink)),
                      ),
                      const SizedBox(height: 12),
                      BudgetBar(spent: spent, limit: budget, height: 12),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Terpakai ${rupiah(spent)}',
                              style: const TextStyle(color: AppColors.ink)),
                          Text(
                            spent > budget
                                ? 'Minus ${rupiah(spent - budget)}'
                                : 'Sisa ${rupiah(budget - spent)}',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, color: budgetColor(ratio)),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          if (canCopy)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _run(context, c.copyBudgetsFromPrevious,
                      success: 'Anggaran bulan lalu disalin'),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Salin anggaran bulan sebelumnya'),
                ),
              ),
            ),

          // ---------------- Tutup buku / evaluasi
          if (budget > 0) ...[
            const SizedBox(height: 12),
            if (closed)
              Panel(
                color: AppColors.teal.withValues(alpha: 0.10),
                child: Row(
                  children: [
                    const Icon(Icons.lock_rounded, color: AppColors.teal),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Bulan ini sudah ditutup. Sisa ${rupiah(c.closings[key] ?? 0)} telah dipindahkan ke Tabungan.',
                        style: const TextStyle(color: AppColors.ink),
                      ),
                    ),
                  ],
                ),
              )
            else if (spent > budget)
              Panel(
                gradient: kDeficitGradient,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        Text('Anggaran minus (over-budget)',
                            style: TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pengeluaran melebihi anggaran sebesar ${rupiah(spent - budget)}.',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => EvaluationScreen(month: m))),
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.white, foregroundColor: AppColors.red),
                      child: const Text('Lihat laporan evaluasi'),
                    ),
                  ],
                ),
              )
            else
              Panel(
                gradient: kSafeGradient,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.savings_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        Text('Anggaran surplus',
                            style: TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      budget - spent > 0
                          ? 'Sisa ${rupiah(budget - spent)} bisa dipindahkan ke Tabungan dengan menutup buku bulan ini.'
                          : 'Anggaran terpakai tepat 100%, belum ada sisa untuk ditabung.',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: budget - spent > 0
                          ? () => _closeMonth(context, c, budget - spent)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.teal,
                      ),
                      child: const Text('Tutup buku & pindahkan ke tabungan'),
                    ),
                  ],
                ),
              ),
          ],

          // ---------------- Batas per kategori
          const SectionTitle('Batas per kategori'),
          if (expenseCats.isEmpty)
            const Panel(
              child: EmptyState(
                icon: Icons.category_rounded,
                text: 'Belum ada kategori pengeluaran.',
              ),
            )
          else
            for (final cat in expenseCats)
              Panel(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                onTap: () => _editCategory(context, c, cat),
                child: Builder(builder: (context) {
                  final limit = c.budgetOf(m, cat.id);
                  final used = byCat[cat.id] ?? 0;
                  return Column(
                    children: [
                      Row(
                        children: [
                          CategoryAvatar(
                              icon: cat.iconData, color: cat.colorValue, size: 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(cat.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink)),
                                Text(
                                  limit > 0
                                      ? '${rupiah(used)} / ${rupiah(limit)}'
                                      : 'Terpakai ${rupiah(used)} \u2022 belum ada batas',
                                  style: const TextStyle(
                                      color: AppColors.muted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.edit_rounded,
                              size: 18, color: AppColors.muted),
                        ],
                      ),
                      if (limit > 0) ...[
                        const SizedBox(height: 10),
                        BudgetBar(spent: used, limit: limit, height: 8),
                      ],
                    ],
                  );
                }),
              ),

          // ---------------- Tabungan
          const SectionTitle('Tabungan'),
          Panel(
            gradient: kSavingsGradient,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.savings_rounded, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Kantong tabungan',
                        style: TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(rupiah(c.savingsBalance),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _saving(context, c, 'in'),
                        style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.purple),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Setor'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _saving(context, c, 'out'),
                        style: FilledButton.styleFrom(
                            backgroundColor: Colors.white24,
                            foregroundColor: Colors.white),
                        icon: const Icon(Icons.remove_rounded),
                        label: const Text('Tarik'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'Tabungan adalah kantong pencatatan; saldo akun Cash/Wallet/Rekening tidak berubah saat sisa anggaran dipindahkan.',
              style: TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ),
          const SectionTitle('Riwayat mutasi tabungan'),
          if (c.savings.isEmpty)
            const Panel(
              child: EmptyState(
                icon: Icons.history_rounded,
                text: 'Belum ada mutasi tabungan.',
              ),
            )
          else
            for (final s in c.savings.take(30)) _SavingTile(item: s),
        ],
      ),
    );
  }
}

class _SavingTile extends StatelessWidget {
  final SavingMutation item;

  const _SavingTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final color = item.isIn ? AppColors.teal : AppColors.orange;
    return Panel(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          CategoryAvatar(
            icon: item.isIn ? Icons.south_west_rounded : Icons.north_east_rounded,
            color: color,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.ink)),
                Text(dateLabel(item.date),
                    style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          Text(
            '${item.isIn ? '+' : '-'}${rupiah(item.amount)}',
            style: TextStyle(fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}
