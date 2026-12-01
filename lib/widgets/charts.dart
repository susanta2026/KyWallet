import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common.dart';

/// Diagram donat pengeluaran per kategori beserta legendanya.
class CategoryPie extends StatelessWidget {
  final Map<int, int> data;

  const CategoryPie({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final entries = data.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<int>(0, (s, e) => s + e.value);
    if (total == 0) {
      return const EmptyState(
        icon: Icons.pie_chart_rounded,
        text: 'Belum ada pengeluaran pada bulan ini.',
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 170,
          child: PieChart(
            PieChartData(
              sectionsSpace: 3,
              centerSpaceRadius: 40,
              borderData: FlBorderData(show: false),
              sections: [
                for (final e in entries)
                  PieChartSectionData(
                    value: e.value.toDouble(),
                    color: c.categoryById(e.key)?.colorValue ?? AppColors.muted,
                    radius: 44,
                    showTitle: false,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final e in entries.take(6))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: c.categoryById(e.key)?.colorValue ?? AppColors.muted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(c.categoryById(e.key)?.name ?? 'Tanpa kategori',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.ink)),
                ),
                Text('${percentText(e.value * 100 / total)}%',
                    style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(width: 10),
                Text(rupiah(e.value),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.ink)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Diagram batang pemasukan vs pengeluaran 6 bulan terakhir.
class MonthlyBars extends StatelessWidget {
  const MonthlyBars({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final base = c.selectedMonth;
    final months = <DateTime>[
      for (var i = 5; i >= 0; i--) DateTime(base.year, base.month - i),
    ];
    final incomes = months.map((m) => c.totalOf(m, 'income')).toList();
    final expenses = months.map((m) => c.totalOf(m, 'expense')).toList();
    var maxV = 0;
    for (var i = 0; i < months.length; i++) {
      if (incomes[i] > maxV) maxV = incomes[i];
      if (expenses[i] > maxV) maxV = expenses[i];
    }
    final maxY = maxV == 0 ? 1.0 : maxV * 1.2;

    Widget bottomLabel(double value, TitleMeta meta) {
      final i = value.toInt();
      if (i < 0 || i >= months.length) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(monthShort(months[i]),
            style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              alignment: BarChartAlignment.spaceAround,
              barTouchData: BarTouchData(enabled: false),
              gridData: FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                show: true,
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: bottomLabel,
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < months.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 4,
                    barRods: [
                      BarChartRodData(
                        toY: incomes[i].toDouble(),
                        color: AppColors.teal,
                        width: 9,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      BarChartRodData(
                        toY: expenses[i].toDouble(),
                        color: AppColors.pink,
                        width: 9,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Legend(color: AppColors.teal, label: 'Pemasukan'),
            SizedBox(width: 18),
            _Legend(color: AppColors.pink, label: 'Pengeluaran'),
          ],
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }
}
