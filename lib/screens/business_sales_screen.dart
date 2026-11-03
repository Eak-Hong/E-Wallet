import 'package:flutter/material.dart';
import '../services/boss_request_service.dart';

class BusinessSalesScreen extends StatefulWidget {
  final bool isBoss;

  const BusinessSalesScreen({super.key, required this.isBoss});

  @override
  State<BusinessSalesScreen> createState() => _BusinessSalesScreenState();
}

class _BusinessSalesScreenState extends State<BusinessSalesScreen> {
  late Future<List<Map<String, dynamic>>> _salesFuture;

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

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'Date unavailable';

    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}  '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isBoss ? 'Business Sales' : 'My Sales'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _salesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 42),
                    const SizedBox(height: 12),
                    Text(
                      snapshot.error.toString().replaceFirst('Exception: ', ''),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => setState(_loadSales),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final sales = snapshot.data ?? [];

          if (sales.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 180),
                  Icon(Icons.receipt_long, size: 56, color: Colors.grey),
                  SizedBox(height: 12),
                  Center(child: Text('No business sales yet.')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: sales.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final sale = sales[index];
                final amount = (sale['amount'] as num?)?.toDouble() ?? 0;
                final currency = sale['currency']?.toString() ?? 'USD';
                final status = sale['status']?.toString() ?? '';

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Icon(
                        Icons.point_of_sale,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    title: Text(
                      sale['customerName']?.toString().isNotEmpty == true
                          ? sale['customerName'].toString()
                          : 'Customer',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.isBoss)
                          Text('Staff: ${sale['staffName'] ?? 'Unknown'}'),
                        Text(_formatDate(sale['date'])),
                        Text(
                          '${sale['paymentMethod'] ?? 'Business Payment'} • '
                          '${status.toUpperCase()}',
                        ),
                      ],
                    ),
                    trailing: Text(
                      '+${amount.toStringAsFixed(2)} $currency',
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
