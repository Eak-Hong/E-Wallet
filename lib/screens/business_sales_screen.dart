import 'package:flutter/material.dart';

import '../services/boss_request_service.dart';

class BusinessSalesScreen extends StatefulWidget {
  final bool isBoss;

  const BusinessSalesScreen({super.key, required this.isBoss});

  @override
  State<BusinessSalesScreen> createState() => _BusinessSalesScreenState();
}

class _BusinessSalesScreenState extends State<BusinessSalesScreen> {
  late Future<List<Map<String, dynamic>>> _transactionsFuture;

  final TextEditingController _searchController = TextEditingController();

  String _typeFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadTransactions() {
    _transactionsFuture = _fetchTransactions();
  }

  Future<List<Map<String, dynamic>>> _fetchTransactions() async {
    final sales = await BossRequestService.getBusinessSales();

    // Staff continues seeing sales only.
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

  Future<void> _refresh() async {
    setState(_loadTransactions);
    await _transactionsFuture;
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _typeFilter = 'all';
    });
  }

  List<Map<String, dynamic>> _filterTransactions(
    List<Map<String, dynamic>> transactions,
  ) {
    final query = _searchController.text.trim().toLowerCase();

    return transactions.where((transaction) {
      final entryType = transaction['_entryType']?.toString() ?? 'sale';

      // Apply transaction type filter for Boss.
      if (widget.isBoss && _typeFilter != 'all' && entryType != _typeFilter) {
        return false;
      }

      if (query.isEmpty) return true;

      // Search customer, recipient, account number, method, status and amount.
      final searchableValues = [
        transaction['customerName'],
        transaction['recipientName'],
        transaction['recipientAccountNumber'],
        transaction['paymentMethod'],
        transaction['status'],
        transaction['amount'],
      ];

      return searchableValues.any(
        (value) => value?.toString().toLowerCase().contains(query) ?? false,
      );
    }).toList();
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

  Widget _buildSearchAndFilter() {
    final hasActiveFilters =
        _searchController.text.trim().isNotEmpty ||
        (widget.isBoss && _typeFilter != 'all');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search customer, recipient, amount...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(() {
                          _searchController.clear();
                        });
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          if (widget.isBoss) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _typeFilter,
              decoration: InputDecoration(
                labelText: 'Filter transaction type',
                prefixIcon: const Icon(Icons.filter_list),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All Transactions')),
                DropdownMenuItem(value: 'sale', child: Text('Business Sales')),
                DropdownMenuItem(
                  value: 'transfer',
                  child: Text('Wallet Transfers'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _typeFilter = value;
                  });
                }
              },
            ),
          ],
          if (hasActiveFilters)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _clearFilters,
                icon: const Icon(Icons.filter_alt_off),
                label: const Text('Clear filters'),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isBoss ? 'Business Transactions' : 'My Sales'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _transactionsFuture,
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
                      onPressed: () => setState(_loadTransactions),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final transactions = snapshot.data ?? [];
          final filteredTransactions = _filterTransactions(transactions);

          return Column(
            children: [
              _buildSearchAndFilter(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: filteredTransactions.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 80),
                            Icon(
                              transactions.isEmpty
                                  ? Icons.receipt_long
                                  : Icons.search_off,
                              size: 56,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 12),
                            Center(
                              child: Text(
                                transactions.isEmpty
                                    ? 'No business transactions yet.'
                                    : 'No transactions match your search or filter.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            if (transactions.isNotEmpty)
                              Center(
                                child: TextButton(
                                  onPressed: _clearFilters,
                                  child: const Text('Clear filters'),
                                ),
                              ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          itemCount: filteredTransactions.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final transaction = filteredTransactions[index];
                            final isTransfer =
                                transaction['_entryType'] == 'transfer';

                            final amount =
                                (transaction['amount'] as num?)?.toDouble() ??
                                0;
                            final currency =
                                transaction['currency']?.toString() ?? 'USD';
                            final status =
                                transaction['status']?.toString() ?? '';

                            final title = isTransfer
                                ? 'To ${transaction['recipientName']?.toString().isNotEmpty == true ? transaction['recipientName'] : 'Recipient'}'
                                : (transaction['customerName']
                                              ?.toString()
                                              .isNotEmpty ==
                                          true
                                      ? transaction['customerName'].toString()
                                      : 'Customer');

                            final paymentMethod =
                                transaction['paymentMethod']?.toString() ?? '';

                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: isTransfer
                                      ? theme.colorScheme.errorContainer
                                      : theme.colorScheme.primaryContainer,
                                  child: Icon(
                                    isTransfer
                                        ? Icons.swap_horiz
                                        : Icons.point_of_sale,
                                    color: isTransfer
                                        ? theme.colorScheme.onErrorContainer
                                        : theme.colorScheme.onPrimaryContainer,
                                  ),
                                ),
                                title: Text(
                                  title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (isTransfer)
                                      const Text('Business Wallet Transfer'),
                                    if (widget.isBoss && !isTransfer)
                                      Text(
                                        transaction['sellerType'] == 'boss'
                                            ? 'Seller: Boss'
                                            : 'Seller: ${transaction['staffName'] ?? 'Unknown'}',
                                      ),
                                    Text(_formatDate(transaction['date'])),
                                    Text(
                                      '${paymentMethod.isNotEmpty
                                          ? paymentMethod
                                          : isTransfer
                                          ? 'Business Wallet Transfer'
                                          : 'Business Payment'} • ${status.toUpperCase()}',
                                    ),
                                  ],
                                ),
                                trailing: Text(
                                  '${isTransfer ? '-' : '+'}${amount.toStringAsFixed(2)} $currency',
                                  style: TextStyle(
                                    color: isTransfer
                                        ? Colors.red
                                        : Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                isThreeLine: true,
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
