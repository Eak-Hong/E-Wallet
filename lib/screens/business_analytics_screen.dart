import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../services/boss_request_service.dart';

class BusinessAnalyticsScreen extends StatefulWidget {
  final bool isBoss;

  const BusinessAnalyticsScreen({super.key, required this.isBoss});

  @override
  State<BusinessAnalyticsScreen> createState() =>
      _BusinessAnalyticsScreenState();
}

class _BusinessAnalyticsScreenState extends State<BusinessAnalyticsScreen> {
  late Future<List<Map<String, dynamic>>> _salesFuture;
  String _period = '7 Days';

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  void _loadSales() {
    _salesFuture = BossRequestService.getBusinessSales();
  }

  Future<void> _refresh() async {
    setState(_loadSales);
    await _salesFuture;
  }

  DateTime? _saleDate(Map<String, dynamic> sale) {
    return DateTime.tryParse(sale['date']?.toString() ?? '')?.toLocal();
  }

  List<Map<String, dynamic>> _filterSales(List<Map<String, dynamic>> sales) {
    final now = DateTime.now();

    return sales.where((sale) {
      if (sale['status']?.toString().toLowerCase() != 'completed') {
        return false;
      }

      final date = _saleDate(sale);
      if (date == null) return false;

      if (_period == 'Today') {
        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      }

      if (_period == '7 Days') {
        return !date.isBefore(
          DateTime(
            now.year,
            now.month,
            now.day,
          ).subtract(const Duration(days: 6)),
        );
      }

      if (_period == '30 Days') {
        return !date.isBefore(
          DateTime(
            now.year,
            now.month,
            now.day,
          ).subtract(const Duration(days: 29)),
        );
      }

      return true;
    }).toList();
  }

  double _amount(Map<String, dynamic> sale) {
    return (sale['amount'] as num?)?.toDouble() ?? 0;
  }

  String _money(double amount) => '\$${amount.toStringAsFixed(2)}';

  List<double> _dailyRevenue(List<Map<String, dynamic>> sales) {
    final now = DateTime.now();
    final values = List<double>.filled(7, 0);

    for (final sale in sales) {
      final date = _saleDate(sale);
      if (date == null) continue;

      final day = DateTime(date.year, date.month, date.day);
      final difference = DateTime(
        now.year,
        now.month,
        now.day,
      ).difference(day).inDays;

      if (difference >= 0 && difference < 7) {
        values[6 - difference] += _amount(sale);
      }
    }

    return values;
  }

  Map<String, double> _monthlyRevenue(List<Map<String, dynamic>> sales) {
    final result = <String, double>{};
    final now = DateTime.now();

    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i);
      final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
      result[key] = 0;
    }

    for (final sale in sales) {
      final date = _saleDate(sale);
      if (date == null) continue;

      final key = '${date.year}-${date.month.toString().padLeft(2, '0')}';

      if (result.containsKey(key)) {
        result[key] = result[key]! + _amount(sale);
      }
    }

    return result;
  }

  Map<String, double> _staffRevenue(List<Map<String, dynamic>> sales) {
    final result = <String, double>{};

    for (final sale in sales) {
      final name = sale['staffName']?.toString().trim();
      final staffName = name == null || name.isEmpty ? 'Unknown seller' : name;

      result[staffName] = (result[staffName] ?? 0) + _amount(sale);
    }

    return result;
  }

  Widget _summaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dailyChart(List<Map<String, dynamic>> sales) {
    final values = _dailyRevenue(sales);
    final maxValue = values.fold<double>(
      0,
      (previous, value) => value > previous ? value : previous,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Daily Revenue',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 190,
              child: BarChart(
                BarChartData(
                  maxY: maxValue <= 0 ? 1 : maxValue * 1.2,
                  barGroups: List.generate(7, (index) {
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: values[index],
                          width: 16,
                          borderRadius: BorderRadius.circular(4),
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    );
                  }),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          const days = [
                            '6d',
                            '5d',
                            '4d',
                            '3d',
                            '2d',
                            '1d',
                            'Today',
                          ];
                          final index = value.toInt();
                          if (index < 0 || index >= days.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              days[index],
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _monthlySection(List<Map<String, dynamic>> sales) {
    final monthly = _monthlyRevenue(sales);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Monthly Revenue',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...monthly.entries.map((entry) {
              final parts = entry.key.split('-');
              final month = DateTime(int.parse(parts[0]), int.parse(parts[1]));
              const names = [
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

              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${names[month.month - 1]} ${month.year}'),
                trailing: Text(
                  _money(entry.value),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _staffSection(List<Map<String, dynamic>> sales) {
    final staff = _staffRevenue(sales).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (staff.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Staff Performance',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...staff.map((entry) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(entry.key),
                trailing: Text(
                  _money(entry.value),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Business Analytics')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _salesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 42),
                  const SizedBox(height: 12),
                  const Text('Unable to load analytics.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => setState(_loadSales),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final allSales = snapshot.data ?? [];
          final sales = _filterSales(allSales);
          final revenue = sales.fold<double>(
            0,
            (total, sale) => total + _amount(sale),
          );
          final count = sales.length;
          final double average = count == 0 ? 0.0 : revenue / count;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 8,
                  children: ['Today', '7 Days', '30 Days', 'All']
                      .map(
                        (period) => ChoiceChip(
                          label: Text(period),
                          selected: _period == period,
                          onSelected: (_) {
                            setState(() => _period = period);
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.5,
                  children: [
                    _summaryCard(
                      'Total Revenue',
                      _money(revenue),
                      Icons.account_balance_wallet,
                      Colors.green,
                    ),
                    _summaryCard(
                      'Transactions',
                      count.toString(),
                      Icons.receipt_long,
                      Colors.blue,
                    ),
                    _summaryCard(
                      'Average Sale',
                      _money(average),
                      Icons.trending_up,
                      Colors.orange,
                    ),
                    _summaryCard(
                      'Records Loaded',
                      allSales.length.toString(),
                      Icons.storage,
                      Colors.purple,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _dailyChart(allSales),
                const SizedBox(height: 12),
                _monthlySection(allSales),
                if (widget.isBoss) ...[
                  const SizedBox(height: 12),
                  _staffSection(sales),
                ],
                const SizedBox(height: 12),
                Text(
                  'Analytics are calculated from the latest '
                  '${allSales.length} sales records returned by the server.',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
