import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/app_controller.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'transaction_form_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _open(BuildContext context, String type, [TransactionItem? existing]) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TransactionFormScreen(type: type, existing: existing),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final nowDate = DateTime.now();
    final month = DateTime(nowDate.year, nowDate.month);
    final income = c.totalOf(month, 'income');
    final expense = c.totalOf(month, 'expense');
    final budget = c.effectiveBudget(month);
    final recent = c.transactions.take(5).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: kMainGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: kSoftShadow,
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('KyWallet',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink)),
                  Text('Catatan keuangan offline',
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          Panel(
            gradient: kMainGradient,
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total Saldo',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    rupiah(c.totalBalance),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.south_west_rounded,
                        label: 'Pemasukan bulan ini',
                        value: rupiah(income),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.north_east_rounded,
                        label: 'Pengeluaran bulan ini',
                        value: rupiah(expense),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < c.accounts.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _AccountCard(account: c.accounts[i])),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  label: 'Pemasukan',
                  icon: Icons.add_circle_rounded,
                  gradient: kIncomeGradient,
                  onTap: () => _open(context, 'income'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionButton(
                  label: 'Pengeluaran',
                  icon: Icons.remove_circle_rounded,
                  gradient: kExpenseGradient,
                  onTap: () => _open(context, 'expense'),
                ),
              ),
            ],
          ),
          if (budget > 0) ...[
            const SectionTitle('Anggaran bulan ini'),
            Panel(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${rupiah(expense)} dari ${rupiah(budget)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, color: AppColors.ink),
                        ),
                      ),
                      Text(
                        '${percentText(expense * 100 / budget)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: budgetColor(expense / budget),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  BudgetBar(spent: expense, limit: budget),
                ],
              ),
            ),
          ],
          const SectionTitle('Pengeluaran per kategori'),
          Panel(child: CategoryPie(data: c.expenseByCategory(month))),
          const SectionTitle('Transaksi terbaru'),
          if (recent.isEmpty)
            const Panel(
              child: EmptyState(
                icon: Icons.receipt_long_rounded,
                text: 'Belum ada transaksi. Mulai catat pemasukan atau pengeluaran pertamamu.',
              ),
            )
          else
            for (final t in recent)
              TransactionTile(tx: t, onTap: () => _open(context, t.type, t)),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MiniStat({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 10)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final Account account;

  const _AccountCard({required this.account});

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CategoryAvatar(icon: account.icon, color: account.color, size: 36),
          const SizedBox(height: 10),
          Text(account.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(rupiah(account.balance),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.ink)),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Panel(
      gradient: gradient,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
        ],
      ),
    );
  }
}
