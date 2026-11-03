import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../utils/constants.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/summary_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime month = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final txs = app.monthTransactions(month);
    final expenses = txs.where((tx) => tx.isExpense).toList();
    final income = txs
        .where((tx) => tx.isIncome)
        .fold(0.0, (sum, tx) => sum + tx.amount);
    final spent = expenses.fold(0.0, (sum, tx) => sum + tx.amount);
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: txs.isEmpty
          ? const EmptyState(
              icon: Icons.bar_chart_rounded,
              title: 'No reports data',
              message: 'Add transactions to see your charts.',
            )
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        monthTitle(month),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(
                        () => month = DateTime(month.year, month.month - 1),
                      ),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    IconButton(
                      onPressed: () => setState(
                        () => month = DateTime(month.year, month.month + 1),
                      ),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.25,
                  children: [
                    SummaryCard(
                      title: 'Income',
                      value: money(income),
                      icon: Icons.arrow_downward_rounded,
                      color: Colors.green,
                    ),
                    SummaryCard(
                      title: 'Expenses',
                      value: money(spent),
                      icon: Icons.arrow_upward_rounded,
                      color: Colors.red,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _ChartCard(
                  title: 'Income vs expenses',
                  child: _IncomeExpenseChart(income: income, expenses: spent),
                ),
                const SizedBox(height: 14),
                _ChartCard(
                  title: 'Expenses by category',
                  child: _CategoryChart(expenses: expenses),
                ),
                const SizedBox(height: 14),
                _ChartCard(
                  title: 'Daily spending trend',
                  child: _TrendChart(expenses: expenses),
                ),
              ],
            ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 18),
          SizedBox(height: 220, child: child),
        ],
      ),
    ),
  );
}

class _IncomeExpenseChart extends StatelessWidget {
  const _IncomeExpenseChart({required this.income, required this.expenses});
  final double income;
  final double expenses;
  @override
  Widget build(BuildContext context) => BarChart(
    BarChartData(
      borderData: FlBorderData(show: false),
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(
        topTitles: AxisTitles(),
        rightTitles: AxisTitles(),
      ),
      barGroups: [
        BarChartGroupData(
          x: 0,
          barRods: [
            BarChartRodData(
              toY: income,
              color: Colors.green,
              width: 38,
              borderRadius: BorderRadius.circular(8),
            ),
          ],
        ),
        BarChartGroupData(
          x: 1,
          barRods: [
            BarChartRodData(
              toY: expenses,
              color: Colors.red,
              width: 38,
              borderRadius: BorderRadius.circular(8),
            ),
          ],
        ),
      ],
    ),
  );
}

class _CategoryChart extends StatelessWidget {
  const _CategoryChart({required this.expenses});
  final List expenses;
  @override
  Widget build(BuildContext context) {
    final totals = <String, double>{};
    for (final tx in expenses) {
      totals[tx.category] = (totals[tx.category] ?? 0) + tx.amount;
    }
    if (totals.isEmpty) return const Center(child: Text('No expense data yet'));
    final colors = [
      Colors.teal,
      Colors.orange,
      Colors.red,
      Colors.blue,
      Colors.purple,
      Colors.green,
      Colors.pink,
      Colors.indigo,
    ];
    return PieChart(
      PieChartData(
        sectionsSpace: 3,
        centerSpaceRadius: 46,
        sections: totals.entries.map((entry) {
          final index = categories
              .indexOf(entry.key)
              .clamp(0, colors.length - 1);
          return PieChartSectionData(
            value: entry.value,
            title: entry.key,
            radius: 74,
            color: colors[index],
            titleStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.expenses});
  final List expenses;
  @override
  Widget build(BuildContext context) {
    final byDay = <int, double>{};
    for (final tx in expenses) {
      byDay[tx.date.day] = (byDay[tx.date.day] ?? 0) + tx.amount;
    }
    final spots =
        byDay.entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList()
          ..sort((a, b) => a.x.compareTo(b.x));
    if (spots.isEmpty) {
      return const Center(child: Text('No spending trend yet'));
    }
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(
          topTitles: AxisTitles(),
          rightTitles: AxisTitles(),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            color: Colors.orange,
            barWidth: 4,
            belowBarData: BarAreaData(
              show: true,
              color: Colors.orangeAccent.withValues(alpha: .16),
            ),
          ),
        ],
      ),
    );
  }
}
