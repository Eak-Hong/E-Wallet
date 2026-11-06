import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/wallet_service.dart';
import '../services/transaction_service.dart';
import '../services/user_service.dart';
import '../services/account_service.dart';
import '../services/app_text.dart';
import '../services/language_service.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  String selectedFilter = 'All';
  final TextEditingController searchController = TextEditingController();

  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    await TransactionService.loadTransactions(UserService.currentUserId);

    if (!mounted) return;

    setState(() {});
  }

  TextStyle get appFont {
    final language = LanguageService.languageNotifier.value;

    if (language == 'Khmer') {
      return GoogleFonts.notoSansKhmer();
    }

    if (language == 'Chinese') {
      return GoogleFonts.notoSansSc();
    }

    return GoogleFonts.notoSans();
  }

  Color get primaryColor => const Color(0xFF4F46E5);
  Color get incomeColor => const Color(0xFF16A34A);
  Color get expenseColor => const Color(0xFFEF4444);

  Color backgroundColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF0F172A)
        : const Color(0xFFF6F8FC);
  }

  Color cardColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF172033)
        : Colors.white;
  }

  Color textColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurface;
  }

  Color secondaryTextColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurfaceVariant;
  }

  // ============================================================
  // NORMALIZE TRANSACTION TYPE
  // ============================================================

  String _normalizedType(Map<String, dynamic> transaction) {
    return (transaction['type']?.toString() ?? '')
        .trim()
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');
  }

  String _normalizedTitle(Map<String, dynamic> transaction) {
    return (transaction['title']?.toString() ?? '').trim().toLowerCase();
  }

  double _transactionAmount(Map<String, dynamic> transaction) {
    final dynamic value = transaction['amount'];

    if (value is num) {
      return value.toDouble().abs();
    }

    if (value is String) {
      return (double.tryParse(value.trim()) ?? 0.0).abs();
    }

    return 0.0;
  }

  // ============================================================
  // EXPENSE CLASSIFICATION
  // ============================================================

  bool _isExpenseTransaction(Map<String, dynamic> transaction) {
    final String type = _normalizedType(transaction);
    final String title = _normalizedTitle(transaction);

    const expenseTypes = {
      'expense',
      'sent',
      'send',
      'transfer_out',
      'withdraw',
      'withdrawal',
      'withdrawn',
      'withdraw_money',
      'utility_payment',
      'utility_bill',
      'bill_payment',
      'phone_topup',
      'phone_top_up',
    };

    if (expenseTypes.contains(type)) {
      return true;
    }

    if (title.startsWith('received from ') ||
        title == 'money received' ||
        title == 'money added' ||
        title.startsWith('add money via ')) {
      return false;
    }

    return title.startsWith('sent to ') ||
        title.startsWith('withdraw money') ||
        title.startsWith('withdrawal') ||
        title.contains('utility bill') ||
        title.contains('utility payment') ||
        title.contains('bill payment') ||
        title.contains('phone top-up') ||
        title.contains('phone topup') ||
        title.contains('phone top_up');
  }

  // ============================================================
  // INCOME CLASSIFICATION
  // ============================================================

  bool _isIncomeTransaction(Map<String, dynamic> transaction) {
    final String type = _normalizedType(transaction);
    final String title = _normalizedTitle(transaction);

    if (_isExpenseTransaction(transaction)) {
      return false;
    }

    const incomeTypes = {
      'income',
      'received',
      'received_money',
      'money_received',
      'added',
      'add_money',
      'add_money_success',
      'deposit',
      'money_added',
    };

    if (incomeTypes.contains(type)) {
      return true;
    }

    return title.startsWith('received from ') ||
        title == 'money received' ||
        title == 'money added' ||
        title.startsWith('add money via ');
  }

  // ============================================================
  // TRANSACTION ICONS
  // ============================================================

  IconData _transactionIcon(Map<String, dynamic> transaction) {
    final String type = _normalizedType(transaction);
    final String title = _normalizedTitle(transaction);

    if (type.contains('phone_top') ||
        title.contains('phone top') ||
        title.contains('phone_top')) {
      return Icons.phone_android_rounded;
    }

    if (type.contains('utility') ||
        type.contains('bill_payment') ||
        title.contains('utility bill') ||
        title.contains('utility payment') ||
        title.contains('bill payment')) {
      return Icons.receipt_long_rounded;
    }

    if (type.contains('withdraw') || title.startsWith('withdraw money')) {
      return Icons.account_balance_wallet_rounded;
    }

    if (type == 'received' ||
        type == 'received_money' ||
        type == 'money_received' ||
        title.startsWith('received from ') ||
        title == 'money received') {
      return Icons.call_received_rounded;
    }

    if (type == 'added' ||
        type == 'add_money' ||
        type == 'add_money_success' ||
        type == 'deposit' ||
        type == 'money_added' ||
        title == 'money added' ||
        title.startsWith('add money via ')) {
      return Icons.add_circle_rounded;
    }

    if (type == 'sent' ||
        type == 'send' ||
        type == 'transfer_out' ||
        title.startsWith('sent to ')) {
      return Icons.call_made_rounded;
    }

    return _isIncomeTransaction(transaction)
        ? Icons.call_received_rounded
        : Icons.call_made_rounded;
  }

  // ============================================================
  // TRANSACTION ICON COLORS
  // ============================================================

  Color _transactionIconColor(Map<String, dynamic> transaction) {
    if (_isIncomeTransaction(transaction)) {
      return incomeColor; // Green for income
    }

    if (_isExpenseTransaction(transaction)) {
      return expenseColor; // Red for every expense
    }

    return primaryColor; // Purple for unclassified transactions
  }

  // ============================================================
  // DATE
  // ============================================================

  String _formatDate(dynamic date) {
    if (date is DateTime) {
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    if (date is String) {
      return date;
    }

    return '';
  }

  // ============================================================
  // TRANSACTION TITLE TRANSLATION
  // ============================================================

  String _translateTransactionTitle(String title) {
    if (title.startsWith('Sent to ')) {
      final name = title.substring('Sent to '.length);
      return AppText.get('sent_to_person').replaceAll('{name}', name);
    }

    if (title.startsWith('Received from ')) {
      final name = title.substring('Received from '.length);
      return AppText.get('received_from_person').replaceAll('{name}', name);
    }

    if (title.startsWith('Add Money via ')) {
      final method = title.substring('Add Money via '.length);

      String translatedMethod;
      switch (method) {
        case 'Bank Account':
          translatedMethod = AppText.get('bank_account');
          break;
        case 'Debit Card':
          translatedMethod = AppText.get('debit_card');
          break;
        case 'Credit Card':
          translatedMethod = AppText.get('credit_card');
          break;
        default:
          translatedMethod = method;
      }

      return AppText.get(
        'added_money_via',
      ).replaceAll('{method}', translatedMethod);
    }

    if (title == 'Money Added') {
      return AppText.get('money_added');
    }

    if (title.startsWith('Withdraw Money to ')) {
      final bank = title.substring('Withdraw Money to '.length);
      return AppText.get('withdrawn_money_to').replaceAll('{bank}', bank);
    }

    final normalizedTitle = title.toLowerCase();

    if (normalizedTitle.contains('phone top-up') ||
        normalizedTitle.contains('phone topup') ||
        normalizedTitle.contains('phone_top_up') ||
        normalizedTitle.contains('phone_topup')) {
      final separator = title.indexOf(' - ');
      if (separator >= 0) {
        final details = title.substring(separator + 3);
        return '${AppText.get('phone_top_up_title')} - $details';
      }

      return AppText.get('phone_top_up_title');
    }

    if (normalizedTitle.contains('electricity bill payment')) {
      return title.replaceFirst(
        RegExp('Electricity Bill Payment', caseSensitive: false),
        AppText.get('electricity_bill_payment_title'),
      );
    }

    if (normalizedTitle.contains('water bill payment')) {
      return title.replaceFirst(
        RegExp('Water Bill Payment', caseSensitive: false),
        AppText.get('water_bill_payment_title'),
      );
    }

    if (normalizedTitle.contains('garbage bill payment')) {
      return title.replaceFirst(
        RegExp('Garbage Bill Payment', caseSensitive: false),
        AppText.get('garbage_bill_payment_title'),
      );
    }

    // Keep support for older or generic utility transaction titles.
    if (normalizedTitle.contains('utility bill payment') ||
        normalizedTitle.contains('utility payment') ||
        normalizedTitle.contains('bill payment')) {
      final separator = title.indexOf(' - ');
      if (separator >= 0) {
        final details = title.substring(separator + 3);
        return '${AppText.get('utility_bill_payment_title')} - $details';
      }

      return AppText.get('utility_bill_payment_title');
    }

    return title;
  }

  // ============================================================
  // FILTER LABELS AND ICONS
  // ============================================================

  String _filterText(String filter) {
    switch (filter) {
      case 'Income':
        return AppText.get('income');
      case 'Expense':
        return AppText.get('expense');
      default:
        return AppText.get('all');
    }
  }

  IconData _filterIcon(String filter) {
    switch (filter) {
      case 'Income':
        return Icons.arrow_downward_rounded;
      case 'Expense':
        return Icons.arrow_upward_rounded;
      default:
        return Icons.swap_vert_rounded;
    }
  }

  Color _filterColor(String filter) {
    switch (filter) {
      case 'Income':
        return incomeColor;
      case 'Expense':
        return expenseColor;
      default:
        return primaryColor;
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
        final filteredTransactions = TransactionService.transactions.where((
          transaction,
        ) {
          if (transaction['userId'] != UserService.currentUserId) {
            return false;
          }

          if (selectedFilter == 'Income' &&
              !_isIncomeTransaction(transaction)) {
            return false;
          }

          if (selectedFilter == 'Expense' &&
              !_isExpenseTransaction(transaction)) {
            return false;
          }

          if (searchQuery.isEmpty) {
            return true;
          }

          final String title =
              transaction['title']?.toString().toLowerCase() ?? '';

          final String bankName =
              transaction['bankName']?.toString().toLowerCase() ?? '';

          final String bankAccountNumber =
              transaction['bankAccountNumber']?.toString().toLowerCase() ?? '';

          final String method =
              transaction['method']?.toString().toLowerCase() ?? '';

          final String type = _normalizedType(transaction);

          return title.contains(searchQuery) ||
              bankName.contains(searchQuery) ||
              bankAccountNumber.contains(searchQuery) ||
              method.contains(searchQuery) ||
              type.contains(searchQuery);
        }).toList();

        double totalIncome = 0;
        double totalExpense = 0;

        for (final transaction in filteredTransactions) {
          final double amount = _transactionAmount(transaction);

          if (_isIncomeTransaction(transaction)) {
            totalIncome += amount;
          } else if (_isExpenseTransaction(transaction)) {
            totalExpense += amount;
          }
        }

        return Scaffold(
          backgroundColor: backgroundColor(context),
          appBar: AppBar(
            elevation: 0,
            centerTitle: true,
            backgroundColor: backgroundColor(context),
            surfaceTintColor: Colors.transparent,
            title: Text(
              AppText.get('transactions'),
              style: appFont.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textColor(context),
              ),
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: _summaryCard(
                        context: context,
                        title: AppText.get('income'),
                        amount: totalIncome,
                        icon: Icons.arrow_downward_rounded,
                        color: incomeColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _summaryCard(
                        context: context,
                        title: AppText.get('expense'),
                        amount: totalExpense,
                        icon: Icons.arrow_upward_rounded,
                        color: expenseColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _searchField(context),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _filterSelector(context),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 19,
                      color: secondaryTextColor(context),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '${filteredTransactions.length} '
                      '${AppText.get('transactions')}',
                      style: appFont.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: secondaryTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: filteredTransactions.isEmpty
                    ? _emptyState(context)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
                        itemCount: filteredTransactions.length,
                        itemBuilder: (context, index) {
                          final transaction = filteredTransactions[index];

                          return _transactionCard(
                            context: context,
                            transaction: transaction,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // SUMMARY CARD
  // ============================================================

  Widget _summaryCard({
    required BuildContext context,
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const Spacer(),
              Icon(
                Icons.more_horiz_rounded,
                size: 20,
                color: secondaryTextColor(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: appFont.copyWith(
              fontSize: 13,
              color: secondaryTextColor(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: appFont.copyWith(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: textColor(context),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SEARCH
  // ============================================================

  Widget _searchField(BuildContext context) {
    return TextField(
      controller: searchController,
      onChanged: (value) {
        setState(() {
          searchQuery = value.trim().toLowerCase();
        });
      },
      style: appFont.copyWith(fontSize: 14, color: textColor(context)),
      decoration: InputDecoration(
        hintText: AppText.get('search_transactions'),
        hintStyle: appFont.copyWith(
          fontSize: 13,
          color: secondaryTextColor(context),
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: secondaryTextColor(context),
        ),
        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
                onPressed: () {
                  searchController.clear();
                  setState(() {
                    searchQuery = '';
                  });
                },
                icon: Icon(
                  Icons.close_rounded,
                  color: secondaryTextColor(context),
                ),
              )
            : null,
        filled: true,
        fillColor: cardColor(context),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide(color: primaryColor, width: 1.3),
        ),
      ),
    );
  }

  // ============================================================
  // FILTER SELECTOR
  // ============================================================

  Widget _filterSelector(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _filterButton(context: context, value: 'All'),
          _filterButton(context: context, value: 'Income'),
          _filterButton(context: context, value: 'Expense'),
        ],
      ),
    );
  }

  Widget _filterButton({required BuildContext context, required String value}) {
    final bool selected = selectedFilter == value;
    final Color color = _filterColor(value);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedFilter = value;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 7),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _filterIcon(value),
                size: 17,
                color: selected ? color : secondaryTextColor(context),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  _filterText(value),
                  overflow: TextOverflow.ellipsis,
                  style: appFont.copyWith(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    color: selected ? color : secondaryTextColor(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // TRANSACTION CARD
  // ============================================================

  Widget _transactionCard({
    required BuildContext context,
    required Map<String, dynamic> transaction,
  }) {
    final double amount = _transactionAmount(transaction);
    final bool isIncome = _isIncomeTransaction(transaction);
    final bool isExpense = _isExpenseTransaction(transaction);

    final Color transactionColor = isIncome
        ? const Color(0xFF16A34A) // Green: income
        : isExpense
        ? const Color(0xFFEF4444) // Red: expense
        : primaryColor;

    final Color iconColor = _transactionIconColor(transaction);
    final IconData transactionIcon = _transactionIcon(transaction);

    final String originalTitle = transaction['title']?.toString() ?? '';

    final String displayTitle = _translateTransactionTitle(originalTitle);

    final String amountPrefix = isIncome
        ? '+'
        : isExpense
        ? '-'
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    TransactionDetailsScreen(transaction: transaction),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.13),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(transactionIcon, color: iconColor, size: 27),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: appFont.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: textColor(context),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 13,
                            color: secondaryTextColor(context),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _formatDate(transaction['date']),
                              overflow: TextOverflow.ellipsis,
                              style: appFont.copyWith(
                                fontSize: 11.5,
                                color: secondaryTextColor(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$amountPrefix\$${amount.toStringAsFixed(2)}',
                      style: appFont.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: transactionColor,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
                      color: secondaryTextColor(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _emptyState(BuildContext context) {
    final bool filtered = selectedFilter != 'All';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_rounded,
                size: 45,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              filtered
                  ? AppText.get(
                      'no_filtered_transactions',
                    ).replaceAll('{type}', _filterText(selectedFilter))
                  : AppText.get('no_transactions'),
              textAlign: TextAlign.center,
              style: appFont.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: textColor(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppText.get('transaction_history_empty_message'),
              textAlign: TextAlign.center,
              style: appFont.copyWith(
                fontSize: 13,
                height: 1.5,
                color: secondaryTextColor(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

// ==================================================================
// TRANSACTION DETAILS
// ==================================================================

class TransactionDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> transaction;

  const TransactionDetailsScreen({super.key, required this.transaction});

  @override
  State<TransactionDetailsScreen> createState() =>
      _TransactionDetailsScreenState();
}

class _TransactionDetailsScreenState extends State<TransactionDetailsScreen> {
  String relatedUserName = 'N/A';
  String walletId = 'N/A';
  String relatedWalletId = 'N/A';

  bool isLoadingRelatedUser = true;

  TextStyle get appFont {
    final language = LanguageService.languageNotifier.value;

    if (language == 'Khmer') {
      return GoogleFonts.notoSansKhmer();
    }

    if (language == 'Chinese') {
      return GoogleFonts.notoSansSc();
    }

    return GoogleFonts.notoSans();
  }

  Color get primaryColor => const Color(0xFF4F46E5);
  Color get incomeColor => const Color(0xFF16A34A);
  Color get expenseColor => const Color(0xFFEF4444);

  Color cardColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF172033)
        : Colors.white;
  }

  Color backgroundColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF0F172A)
        : const Color(0xFFF6F8FC);
  }

  Color textColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurface;
  }

  Color secondaryTextColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurfaceVariant;
  }

  String _normalizedType() {
    return (widget.transaction['type']?.toString() ?? '')
        .trim()
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');
  }

  String _normalizedTitle() {
    return (widget.transaction['title']?.toString() ?? '').trim().toLowerCase();
  }

  bool _isExpense() {
    final String type = _normalizedType();
    final String title = _normalizedTitle();

    const expenseTypes = {
      'expense',
      'sent',
      'send',
      'transfer_out',
      'withdraw',
      'withdrawal',
      'withdrawn',
      'withdraw_money',
      'utility_payment',
      'utility_bill',
      'bill_payment',
      'phone_topup',
      'phone_top_up',
    };

    if (expenseTypes.contains(type)) return true;

    if (title.startsWith('received from ') ||
        title == 'money received' ||
        title == 'money added' ||
        title.startsWith('add money via ')) {
      return false;
    }

    return title.startsWith('sent to ') ||
        title.startsWith('withdraw money') ||
        title.startsWith('withdrawal') ||
        title.contains('utility bill') ||
        title.contains('utility payment') ||
        title.contains('bill payment') ||
        title.contains('phone top-up') ||
        title.contains('phone topup') ||
        title.contains('phone_top_up');
  }

  bool _isIncome() {
    final String type = _normalizedType();
    final String title = _normalizedTitle();

    if (_isExpense()) return false;

    const incomeTypes = {
      'income',
      'received',
      'received_money',
      'money_received',
      'added',
      'add_money',
      'add_money_success',
      'deposit',
      'money_added',
    };

    if (incomeTypes.contains(type)) return true;

    return title.startsWith('received from ') ||
        title == 'money received' ||
        title == 'money added' ||
        title.startsWith('add money via ');
  }

  IconData _transactionIcon() {
    final String type = _normalizedType();
    final String title = _normalizedTitle();

    if (type.contains('phone_top') ||
        title.contains('phone top') ||
        title.contains('phone_top')) {
      return Icons.phone_android_rounded;
    }

    if (type.contains('utility') ||
        type.contains('bill_payment') ||
        title.contains('utility bill') ||
        title.contains('utility payment') ||
        title.contains('bill payment')) {
      return Icons.receipt_long_rounded;
    }

    if (type.contains('withdraw') || title.startsWith('withdraw money')) {
      return Icons.account_balance_wallet_rounded;
    }

    if (type == 'added' ||
        type == 'add_money' ||
        type == 'add_money_success' ||
        type == 'deposit' ||
        type == 'money_added' ||
        title == 'money added' ||
        title.startsWith('add money via ')) {
      return Icons.add_circle_rounded;
    }

    if (type == 'received' ||
        type == 'received_money' ||
        type == 'money_received' ||
        title.startsWith('received from ') ||
        title == 'money received') {
      return Icons.call_received_rounded;
    }

    if (type == 'sent' ||
        type == 'send' ||
        type == 'transfer_out' ||
        title.startsWith('sent to ')) {
      return Icons.call_made_rounded;
    }

    return _isIncome() ? Icons.call_received_rounded : Icons.call_made_rounded;
  }

  Color _iconColor() {
    if (_isIncome()) {
      return incomeColor; // Green for income
    }

    if (_isExpense()) {
      return expenseColor; // Red for every expense
    }

    return primaryColor; // Purple for unclassified transactions
  }

  @override
  void initState() {
    super.initState();
    _loadRelatedUser();
  }

  Future<void> _loadRelatedUser() async {
    final String userId = widget.transaction['userId']?.toString() ?? '';

    final String relatedUserId =
        widget.transaction['relatedUserId']?.toString() ?? '';

    try {
      walletId = widget.transaction['walletId']?.toString() ?? '';

      if (walletId.isEmpty || walletId == 'N/A') {
        if (userId.isNotEmpty) {
          walletId = await WalletService.getWalletId(userId);
        }
      }

      if (relatedUserId.isNotEmpty) {
        relatedWalletId =
            widget.transaction['relatedWalletId']?.toString() ?? '';

        if (relatedWalletId.isEmpty || relatedWalletId == 'N/A') {
          relatedWalletId = await WalletService.getWalletId(relatedUserId);
        }

        final account = await AccountService.findAccountByUserId(relatedUserId);

        if (account != null &&
            account['name'] != null &&
            account['name'].toString().trim().isNotEmpty) {
          relatedUserName = account['name'].toString();
        }
      }
    } catch (e) {
      debugPrint('LOAD TRANSACTION DETAILS ERROR: $e');
    }

    if (!mounted) return;

    setState(() {
      isLoadingRelatedUser = false;
    });
  }

  String _formatDate(dynamic date) {
    if (date is DateTime) {
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    if (date is String) return date;

    return '';
  }

  String _translatePaymentMethod(String method) {
    switch (method.trim().toLowerCase()) {
      case 'bank account':
        return AppText.get('bank_account');
      case 'debit card':
        return AppText.get('debit_card');
      case 'credit card':
        return AppText.get('credit_card');
      case 'utility bill':
        return AppText.get('utility_bill');
      case 'phone top-up':
      case 'phone topup':
      case 'phone_top_up':
      case 'phone_topup':
        return AppText.get('phone_top_up_title');
      default:
        return method;
    }
  }

  String _translateTransactionTitle(String title) {
    if (title.startsWith('Sent to ')) {
      final name = title.substring('Sent to '.length);
      return AppText.get('sent_to_person').replaceAll('{name}', name);
    }

    if (title.startsWith('Received from ')) {
      final name = title.substring('Received from '.length);
      return AppText.get('received_from_person').replaceAll('{name}', name);
    }

    if (title.startsWith('Add Money via ')) {
      final method = title.substring('Add Money via '.length);

      String translatedMethod;
      switch (method) {
        case 'Bank Account':
          translatedMethod = AppText.get('bank_account');
          break;
        case 'Debit Card':
          translatedMethod = AppText.get('debit_card');
          break;
        case 'Credit Card':
          translatedMethod = AppText.get('credit_card');
          break;
        default:
          translatedMethod = method;
      }

      return AppText.get(
        'added_money_via',
      ).replaceAll('{method}', translatedMethod);
    }

    if (title == 'Money Added') {
      return AppText.get('money_added');
    }

    final normalizedTitle = title.toLowerCase();

    if (normalizedTitle.contains('phone top-up') ||
        normalizedTitle.contains('phone topup') ||
        normalizedTitle.contains('phone_top_up') ||
        normalizedTitle.contains('phone_topup')) {
      final separator = title.indexOf(' - ');

      if (separator >= 0) {
        final details = title.substring(separator + 3);
        return '${AppText.get('phone_top_up_title')} - $details';
      }

      return AppText.get('phone_top_up_title');
    }

    if (normalizedTitle.contains('electricity bill payment')) {
      return title.replaceFirst(
        RegExp('Electricity Bill Payment', caseSensitive: false),
        AppText.get('electricity_bill_payment_title'),
      );
    }

    if (normalizedTitle.contains('water bill payment')) {
      return title.replaceFirst(
        RegExp('Water Bill Payment', caseSensitive: false),
        AppText.get('water_bill_payment_title'),
      );
    }

    if (normalizedTitle.contains('garbage bill payment')) {
      return title.replaceFirst(
        RegExp('Garbage Bill Payment', caseSensitive: false),
        AppText.get('garbage_bill_payment_title'),
      );
    }

    // Keep support for older or generic utility transaction titles.
    if (normalizedTitle.contains('utility bill payment') ||
        normalizedTitle.contains('utility payment') ||
        normalizedTitle.contains('bill payment')) {
      final separator = title.indexOf(' - ');

      if (separator >= 0) {
        final details = title.substring(separator + 3);
        return '${AppText.get('utility_bill_payment_title')} - $details';
      }

      return AppText.get('utility_bill_payment_title');
    }

    return title;
  }

  String _translateType(String type) {
    final String normalized = type.trim().toLowerCase();

    if (_isIncome()) {
      return AppText.get('income');
    }

    if (_isExpense()) {
      return AppText.get('expense');
    }

    switch (normalized) {
      case 'income':
        return AppText.get('income');
      case 'expense':
        return AppText.get('expense');
      default:
        return type;
    }
  }

  String _translateStatus(String status) {
    switch (status) {
      case 'Pending':
        return AppText.get('pending');
      case 'Failed':
        return AppText.get('failed');
      case 'Cancelled':
        return AppText.get('cancelled');
      case 'Completed':
        return AppText.get('completed');
      default:
        return status;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'Pending':
        return Icons.schedule_rounded;
      case 'Failed':
        return Icons.error_outline_rounded;
      case 'Cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.check_circle_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
        final dynamic amountData = widget.transaction['amount'];

        final double amount = amountData is num
            ? amountData.toDouble().abs()
            : double.tryParse(amountData?.toString() ?? '')?.abs() ?? 0.0;

        final bool isIncome = _isIncome();
        final bool isExpense = _isExpense();

        final Color transactionColor = isIncome
            ? incomeColor
            : isExpense
            ? expenseColor
            : primaryColor;

        final Color iconColor = _iconColor();

        final String type = widget.transaction['type']?.toString() ?? 'Unknown';

        final String originalTitle =
            widget.transaction['title']?.toString() ?? 'Unknown';

        final String title = _translateTransactionTitle(originalTitle);

        final String originalMethod =
            widget.transaction['method']?.toString() ?? 'N/A';

        final String method = _translatePaymentMethod(originalMethod);

        final String bankName =
            widget.transaction['bankName']?.toString() ?? '';

        final String bankAccountNumber =
            widget.transaction['bankAccountNumber']?.toString() ?? '';

        final String status =
            widget.transaction['status']?.toString() ?? 'Completed';

        final String amountPrefix = isIncome
            ? '+'
            : isExpense
            ? '-'
            : '';

        return Scaffold(
          backgroundColor: backgroundColor(context),
          appBar: AppBar(
            backgroundColor: backgroundColor(context),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: Text(
              AppText.get('transaction_details'),
              style: appFont.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: textColor(context),
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 35),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: cardColor(context),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.13),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _transactionIcon(),
                          color: iconColor,
                          size: 38,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '$amountPrefix\$${amount.toStringAsFixed(2)}',
                        style: appFont.copyWith(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: transactionColor,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _translateType(type),
                        style: appFont.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: transactionColor,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: transactionColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _statusIcon(status),
                              size: 16,
                              color: transactionColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _translateStatus(status),
                              style: appFont.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: transactionColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _sectionTitle(
                  context,
                  AppText.get('transaction_information'),
                  Icons.receipt_long_rounded,
                ),
                const SizedBox(height: 10),
                _detailItem(
                  context: context,
                  title: AppText.get('wallet_id'),
                  value: walletId,
                  icon: Icons.account_balance_wallet_outlined,
                ),
                _detailItem(
                  context: context,
                  title: AppText.get('description'),
                  value: title,
                  icon: Icons.description_outlined,
                ),
                if (widget.transaction['relatedUserId'] != null &&
                    widget.transaction['relatedUserId'].toString().isNotEmpty)
                  _detailItem(
                    context: context,
                    title: AppText.get('related_wallet_id'),
                    value: isLoadingRelatedUser
                        ? AppText.get('loading')
                        : relatedWalletId,
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                _detailItem(
                  context: context,
                  title: AppText.get('date'),
                  value: _formatDate(widget.transaction['date']),
                  icon: Icons.calendar_today_outlined,
                ),
                if (bankName.isNotEmpty)
                  _detailItem(
                    context: context,
                    title: AppText.get('bank_name'),
                    value: bankName,
                    icon: Icons.account_balance_rounded,
                  ),
                if (bankAccountNumber.isNotEmpty)
                  _detailItem(
                    context: context,
                    title: AppText.get('bank_account_number'),
                    value: bankAccountNumber,
                    icon: Icons.numbers_rounded,
                  ),
                _detailItem(
                  context: context,
                  title: AppText.get('payment_method'),
                  value: method,
                  icon: Icons.payment_outlined,
                ),
                _detailItem(
                  context: context,
                  title: AppText.get('status'),
                  value: _translateStatus(status),
                  icon: _statusIcon(status),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle(BuildContext context, String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: primaryColor, size: 19),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: appFont.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor(context),
          ),
        ),
      ],
    );
  }

  Widget _detailItem({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: primaryColor, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: appFont.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: secondaryTextColor(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: appFont.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: textColor(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
