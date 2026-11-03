import 'package:flutter/material.dart';

import '../services/boss_request_service.dart';
import '../screens/business_sales_screen.dart';

class BusinessRecentTransactions extends StatefulWidget {
  final bool isBoss;

  const BusinessRecentTransactions({super.key, required this.isBoss});

  @override
  State<BusinessRecentTransactions> createState() =>
      _BusinessRecentTransactionsState();
}

class _BusinessRecentTransactionsState
    extends State<BusinessRecentTransactions> {
  late Future<List<Map<String, dynamic>>> _transactionsFuture;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  void _loadTransactions() {
    _transactionsFuture = _fetchTransactions();
  }

  Future<List<Map<String, dynamic>>> _fetchTransactions() async {
    final sales = await BossRequestService.getBusinessSales();

    // Staff must continue seeing sales only.
    if (!widget.isBoss) {
      return sales.map((sale) => {...sale, '_entryType': 'sale'}).toList();
    }

    // Boss sees sales and outgoing Business Wallet transfers.
    final transfers = await BossRequestService.getBusinessWalletTransfers();

    final transactions = [
      ...sales.map((sale) => {...sale, '_entryType': 'sale'}),
      ...transfers.map((transfer) => {...transfer, '_entryType': 'transfer'}),
    ];

    // Sort newest first.
    transactions.sort((a, b) {
      final dateA = DateTime.tryParse(a['date']?.toString() ?? '');
      final dateB = DateTime.tryParse(b['date']?.toString() ?? '');

      if (dateA == null && dateB == null) return 0;
      if (dateA == null) return 1;
      if (dateB == null) return -1;

      return dateB.compareTo(dateA);
    });

    return transactions;
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'Date unavailable';

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Recent Transactions',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BusinessSalesScreen(isBoss: widget.isBoss),
                  ),
                );
              },
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _transactionsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.error_outline),
                  title: const Text('Unable to load transactions'),
                  subtitle: const Text('Please try again.'),
                  trailing: IconButton(
                    onPressed: () => setState(_loadTransactions),
                    icon: const Icon(Icons.refresh),
                  ),
                ),
              );
            }

            final transactions = (snapshot.data ?? []).take(3).toList();

            if (transactions.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(Icons.receipt_long, color: Colors.grey),
                      SizedBox(width: 12),
                      Expanded(child: Text('No business transactions yet.')),
                    ],
                  ),
                ),
              );
            }

            return Column(
              children: transactions.map((transaction) {
                final isTransfer = transaction['_entryType'] == 'transfer';

                final amount = (transaction['amount'] as num?)?.toDouble() ?? 0;
                final currency = transaction['currency']?.toString() ?? 'USD';

                final title = isTransfer
                    ? 'To ${transaction['recipientName']?.toString().isNotEmpty == true ? transaction['recipientName'] : 'Recipient'}'
                    : (transaction['customerName']?.toString().isNotEmpty ==
                              true
                          ? transaction['customerName'].toString()
                          : 'Customer');

                final paymentMethod =
                    transaction['paymentMethod']?.toString() ?? '';
                final status = transaction['status']?.toString() ?? '';

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isTransfer
                          ? theme.colorScheme.errorContainer
                          : theme.colorScheme.primaryContainer,
                      child: Icon(
                        isTransfer ? Icons.swap_horiz : Icons.receipt_long,
                        color: isTransfer
                            ? theme.colorScheme.onErrorContainer
                            : theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    title: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.isBoss && !isTransfer)
                          Text(
                            transaction['sellerType'] == 'boss'
                                ? 'Seller: Boss'
                                : 'Seller: ${transaction['staffName'] ?? 'Unknown'}',
                          ),
                        if (isTransfer) const Text('Business Wallet Transfer'),
                        Text(_formatDate(transaction['date'])),
                        if (paymentMethod.isNotEmpty || status.isNotEmpty)
                          Text(
                            [
                              paymentMethod,
                              if (status.isNotEmpty) status.toUpperCase(),
                            ].join(' • '),
                          ),
                      ],
                    ),
                    trailing: Text(
                      '${isTransfer ? '-' : '+'}${amount.toStringAsFixed(2)} $currency',
                      style: TextStyle(
                        color: isTransfer ? Colors.red : Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    isThreeLine: widget.isBoss,
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
