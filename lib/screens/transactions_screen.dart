import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/app_controller.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import 'transaction_form_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _filter = 'all'; // all | income | expense

  void _open(String type, [TransactionItem? existing]) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TransactionFormScreen(type: type, existing: existing),
    ));
  }

  Future<void> _chooseType() async {
    final type = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Tambah transaksi',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Panel(
                      gradient: kIncomeGradient,
                      onTap: () => Navigator.pop(ctx, 'income'),
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: const Column(
                        children: [
                          Icon(Icons.south_west_rounded, color: Colors.white, size: 28),
                          SizedBox(height: 6),
                          Text('Pemasukan',
                              style: TextStyle(
                                  color: Colors.white, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Panel(
                      gradient: kExpenseGradient,
                      onTap: () => Navigator.pop(ctx, 'expense'),
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: const Column(
                        children: [
                          Icon(Icons.north_east_rounded, color: Colors.white, size: 28),
                          SizedBox(height: 6),
                          Text('Pengeluaran',
                              style: TextStyle(
                                  color: Colors.white, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (type != null && mounted) _open(type);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final month = c.selectedMonth;
    final items = c
        .txOfMonth(month)
        .where((t) => _filter == 'all' || t.type == _filter)
        .toList();

    final children = <Widget>[];
    DateTime? last;
    for (final t in items) {
      if (last == null || !sameDay(last, t.date)) {
        children.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
          child: Text(dateHeader(t.date),
              style: const TextStyle(
                  color: AppColors.muted, fontWeight: FontWeight.w700, fontSize: 12)),
        ));
        last = t.date;
      }
      children.add(TransactionTile(tx: t, onTap: () => _open(t.type, t)));
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _chooseType,
        backgroundColor: AppColors.purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 90),
          children: [
            const PageTitle('Transaksi', subtitle: 'Riwayat pemasukan & pengeluaran'),
            const MonthSwitcher(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Total(
                    label: 'Pemasukan',
                    value: c.totalOf(month, 'income'),
                    gradient: kIncomeGradient,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Total(
                    label: 'Pengeluaran',
                    value: c.totalOf(month, 'expense'),
                    gradient: kExpenseGradient,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<String>(value: 'all', label: Text('Semua')),
                  ButtonSegment<String>(value: 'income', label: Text('Masuk')),
                  ButtonSegment<String>(value: 'expense', label: Text('Keluar')),
                ],
                selected: {_filter},
                onSelectionChanged: (s) => setState(() => _filter = s.first),
              ),
            ),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Panel(
                  child: EmptyState(
                    icon: Icons.receipt_long_rounded,
                    text: 'Tidak ada transaksi pada bulan ini.',
                  ),
                ),
              )
            else
              ...children,
          ],
        ),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  final String label;
  final int value;
  final Gradient gradient;

  const _Total({required this.label, required this.value, required this.gradient});

  @override
  Widget build(BuildContext context) {
    return Panel(
      gradient: gradient,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(rupiah(value),
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
