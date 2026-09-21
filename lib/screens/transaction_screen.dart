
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
  final TextEditingController searchController =
    TextEditingController();

    String searchQuery = '';

@override
void initState() {
  super.initState();
  _loadTransactions();
}

Future<void> _loadTransactions() async {
  await TransactionService.loadTransactions(
    UserService.currentUserId,
  );

  if (!mounted) {
    return;
  }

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

  String _translateTransactionTitle(String title) {
    if (title.startsWith('Sent to ')) {
      final name = title.substring('Sent to '.length);

      return AppText.get('sent_to_person').replaceAll(
        '{name}',
        name,
      );
    }

    if (title.startsWith('Received from ')) {
      final name = title.substring('Received from '.length);

      return AppText.get('received_from_person').replaceAll(
        '{name}',
        name,
      );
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

      return AppText.get('added_money_via').replaceAll(
        '{method}',
        translatedMethod,
      );
    }

    if (title == 'Money Added') {
      return AppText.get('money_added');
    }

    if (title.startsWith('Withdraw Money to ')) {
      final bank =
          title.substring('Withdraw Money to '.length);

      return AppText.get(
        'withdrawn_money_to',
      ).replaceAll(
        '{bank}',
        bank,
      );
    }

    return title;
  }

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

        @override
        Widget build(BuildContext context) {
          return ValueListenableBuilder<String>(
            valueListenable: LanguageService.languageNotifier,
            builder: (context, language, child) {
              final filteredTransactions =
          TransactionService.transactions.where((transaction) {
        if (transaction['userId'] !=
            UserService.currentUserId) {
          return false;
        }

        if (selectedFilter != 'All' &&
            transaction['type'] != selectedFilter) {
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
            transaction['bankAccountNumber']
                    ?.toString()
                    .toLowerCase() ??
                '';

        final String method =
            transaction['method']?.toString().toLowerCase() ?? '';

        return title.contains(searchQuery) ||
            bankName.contains(searchQuery) ||
            bankAccountNumber.contains(searchQuery) ||
            method.contains(searchQuery);
      }).toList();

        double totalIncome = 0;
        double totalExpense = 0;

        for (final transaction in filteredTransactions) {
          final amount =
              (transaction['amount'] as num).toDouble();

          if (transaction['type'] == 'Income') {
            totalIncome += amount.abs();
          } else if (transaction['type'] == 'Expense') {
            totalExpense += amount.abs();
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
                padding: const EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  0,
                ),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                  ),
                  child: _searchField(context),
                ),

                const SizedBox(height: 12),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                  ),
                  child: _filterSelector(context),
                ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                ),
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
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          4,
                          20,
                          30,
                        ),
                        itemCount: filteredTransactions.length,
                        itemBuilder: (context, index) {
                          final transaction =
                              filteredTransactions[index];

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
                child: Icon(
                  icon,
                  color: color,
                  size: 21,
                ),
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

    Widget _searchField(BuildContext context) {
    return TextField(
      controller: searchController,
      onChanged: (value) {
        setState(() {
          searchQuery = value.trim().toLowerCase();
        });
      },
      style: appFont.copyWith(
        fontSize: 14,
        color: textColor(context),
      ),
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
          borderSide: BorderSide(
            color: primaryColor,
            width: 1.3,
          ),
        ),
      ),
    );
  }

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
          _filterButton(
            context: context,
            value: 'All',
          ),
          _filterButton(
            context: context,
            value: 'Income',
          ),
          _filterButton(
            context: context,
            value: 'Expense',
          ),
        ],
      ),
    );
  }

  Widget _filterButton({
    required BuildContext context,
    required String value,
  }) {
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
          padding: const EdgeInsets.symmetric(
            vertical: 11,
            horizontal: 7,
          ),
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
                color: selected
                    ? color
                    : secondaryTextColor(context),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  _filterText(value),
                  overflow: TextOverflow.ellipsis,
                  style: appFont.copyWith(
                    fontSize: 13,
                    fontWeight: selected
                        ? FontWeight.bold
                        : FontWeight.w500,
                    color: selected
                        ? color
                        : secondaryTextColor(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _transactionCard({
    required BuildContext context,
    required Map<String, dynamic> transaction,
  }) {
    final double amount =
        (transaction['amount'] as num).toDouble();

    final bool isIncome =
        transaction['type'] == 'Income';

    final String originalTitle =
        transaction['title']?.toString() ?? '';

    final String displayTitle =
        _translateTransactionTitle(originalTitle);

    final Color transactionColor =
        isIncome ? incomeColor : expenseColor;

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
                    TransactionDetailsScreen(
                  transaction: transaction,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 14,
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: transactionColor.withValues(
                      alpha: 0.12,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    isIncome
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                    color: transactionColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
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
                            color:
                                secondaryTextColor(context),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _formatDate(
                                transaction['date'],
                              ),
                              overflow:
                                  TextOverflow.ellipsis,
                              style: appFont.copyWith(
                                fontSize: 11.5,
                                color:
                                    secondaryTextColor(
                                  context,
                                ),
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
                  crossAxisAlignment:
                      CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isIncome ? '+' : '-'}'
                      '\$${amount.abs().toStringAsFixed(2)}',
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
                color: primaryColor.withValues(
                  alpha: 0.10,
                ),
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
                    ).replaceAll(
                      '{type}',
                      _filterText(selectedFilter),
                    )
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
              AppText.get(
                'transaction_history_empty_message',
              ),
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

  const TransactionDetailsScreen({
    super.key,
    required this.transaction,
  });

  @override
  State<TransactionDetailsScreen> createState() =>
      _TransactionDetailsScreenState();
}

class _TransactionDetailsScreenState
    extends State<TransactionDetailsScreen> {
      String relatedUserName = 'N/A';
      String walletId = 'N/A';
      String relatedWalletId = 'N/A';

      bool isLoadingRelatedUser = true;

  TextStyle get appFont {
    final language =
        LanguageService.languageNotifier.value;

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

  @override
  void initState() {
    super.initState();
    _loadRelatedUser();
  }

        Future<void> _loadRelatedUser() async {
          final String userId =
              widget.transaction['userId']?.toString() ?? '';

          final String relatedUserId =
              widget.transaction['relatedUserId']?.toString() ?? '';

          try {
            // Current user's Wallet ID
            walletId =
                widget.transaction['walletId']?.toString() ?? '';

            if (walletId.isEmpty || walletId == 'N/A') {
              if (userId.isNotEmpty) {
                walletId =
                    await WalletService.getWalletId(userId);
              }
            }

            // Related user's Wallet ID
            if (relatedUserId.isNotEmpty) {
              relatedWalletId =
                  widget.transaction['relatedWalletId']?.toString() ?? '';

              if (relatedWalletId.isEmpty ||
                  relatedWalletId == 'N/A') {
                relatedWalletId =
                    await WalletService.getWalletId(relatedUserId);
              }

              final account =
                  await AccountService.findAccountByUserId(
                relatedUserId,
              );

              if (account != null &&
                  account['name'] != null &&
                  account['name'].toString().trim().isNotEmpty) {
                relatedUserName =
                    account['name'].toString();
              }
            }
          } catch (e) {
            print('LOAD TRANSACTION DETAILS ERROR: $e');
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

    if (date is String) {
      return date;
    }

    return '';
  }

  String _translatePaymentMethod(String method) {
    switch (method) {
      case 'Bank Account':
        return AppText.get('bank_account');

      case 'Debit Card':
        return AppText.get('debit_card');

      case 'Credit Card':
        return AppText.get('credit_card');

      default:
        return method;
    }
  }

  String _translateTransactionTitle(String title) {
    if (title.startsWith('Sent to ')) {
      final name = title.substring('Sent to '.length);

      return AppText.get('sent_to_person').replaceAll(
        '{name}',
        name,
      );
    }

    if (title.startsWith('Received from ')) {
      final name =
          title.substring('Received from '.length);

      return AppText.get('received_from_person')
          .replaceAll(
        '{name}',
        name,
      );
    }

    if (title.startsWith('Add Money via ')) {
      final method =
          title.substring('Add Money via '.length);

      String translatedMethod;

      switch (method) {
        case 'Bank Account':
          translatedMethod =
              AppText.get('bank_account');
          break;

        case 'Debit Card':
          translatedMethod =
              AppText.get('debit_card');
          break;

        case 'Credit Card':
          translatedMethod =
              AppText.get('credit_card');
          break;

        default:
          translatedMethod = method;
      }

      return AppText.get('added_money_via')
          .replaceAll(
        '{method}',
        translatedMethod,
      );
    }

    if (title == 'Money Added') {
      return AppText.get('money_added');
    }

    return title;
  }

  String _translateType(String type) {
    switch (type) {
      case 'Income':
        return AppText.get('income');

      case 'Expense':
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
      valueListenable:
          LanguageService.languageNotifier,
      builder: (context, language, child) {
        final double amount =
            (widget.transaction['amount'] as num)
                .toDouble();

        final bool isIncome =
            widget.transaction['type'] == 'Income';

        final Color transactionColor =
            isIncome ? incomeColor : expenseColor;

        final String type =
            widget.transaction['type']?.toString() ??
                'Unknown';

        final String originalTitle =
            widget.transaction['title']?.toString() ??
                'Unknown';

        final String title =
            _translateTransactionTitle(
          originalTitle,
        );

        final String originalMethod =
            widget.transaction['method']?.toString() ??
                'N/A';

        final String method =
            _translatePaymentMethod(
          originalMethod,
        );

        final String bankName =
            widget.transaction['bankName']?.toString() ?? '';

        final String bankAccountNumber =
            widget.transaction['bankAccountNumber']?.toString() ?? '';

        final String status =
            widget.transaction['status']?.toString() ??
                'Completed';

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
            padding: const EdgeInsets.fromLTRB(
              20,
              10,
              20,
              35,
            ),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: cardColor(context),
                    borderRadius:
                        BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.05,
                        ),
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
                          color: transactionColor
                              .withValues(
                            alpha: 0.12,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isIncome
                              ? Icons
                                  .arrow_downward_rounded
                              : Icons
                                  .arrow_upward_rounded,
                          color: transactionColor,
                          size: 38,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '${isIncome ? '+' : '-'}'
                        '\$${amount.abs().toStringAsFixed(2)}',
                        style: appFont.copyWith(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: textColor(context),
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
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: transactionColor
                              .withValues(
                            alpha: 0.10,
                          ),
                          borderRadius:
                              BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize:
                              MainAxisSize.min,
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
                                fontWeight:
                                    FontWeight.bold,
                                color:
                                    transactionColor,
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
                  AppText.get(
                    'transaction_information',
                  ),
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
                        widget.transaction['relatedUserId']
                            .toString()
                            .isNotEmpty) ...[
                      _detailItem(
                        context: context,
                        title: AppText.get('related_wallet_id'),
                        value: isLoadingRelatedUser
                            ? AppText.get('loading')
                            : relatedWalletId,
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                    ],
                _detailItem(
                  context: context,
                  title: AppText.get('date'),
                  value: _formatDate(
                    widget.transaction['date'],
                  ),
                  icon: Icons.calendar_today_outlined,
                ),

                if (bankName.isNotEmpty) ...[
                  _detailItem(
                    context: context,
                    title: AppText.get('bank_name'),
                    value: bankName,
                    icon: Icons.account_balance_rounded,
                  ),
                ],

              if (bankAccountNumber.isNotEmpty) ...[
                _detailItem(
                  context: context,
                  title: AppText.get(
                    'bank_account_number',
                  ),
                  value: bankAccountNumber,
                  icon: Icons.numbers_rounded,
                ),
              ],

                _detailItem(
                  context: context,
                  title: AppText.get(
                    'payment_method',
                  ),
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

  Widget _sectionTitle(
    BuildContext context,
    String title,
    IconData icon,
  ) {
    return Row(
      children: [
        Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: primaryColor.withValues(
              alpha: 0.10,
            ),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: primaryColor,
            size: 19,
          ),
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
            color: Colors.black.withValues(
              alpha: 0.025,
            ),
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
              color: primaryColor.withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: primaryColor,
              size: 21,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: appFont.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color:
                        secondaryTextColor(context),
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
