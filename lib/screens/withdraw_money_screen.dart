
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/notification_service.dart';
import '../services/wallet_service.dart';
import '../services/transaction_service.dart';
import '../services/user_service.dart';
import '../services/app_notification.dart';
import '../services/settings_service.dart';
import '../services/app_text.dart';
import '../services/language_service.dart';

class WithdrawMoneyScreen extends StatefulWidget {
  const WithdrawMoneyScreen({super.key});

  @override
  State<WithdrawMoneyScreen> createState() =>
      _WithdrawMoneyScreenState();
}

class _WithdrawMoneyScreenState
    extends State<WithdrawMoneyScreen> {
  final TextEditingController amountController =
      TextEditingController();

  final TextEditingController bankNameController =
      TextEditingController();

  final TextEditingController accountNumberController =
      TextEditingController();

  String selectedMethod = 'Bank Account';

  bool _isProcessing = false;
  double _balance = 0.0;

  final List<String> withdrawalMethods = [
    'Bank Account',
  ];

  // ============================================================
  // FONT
  // ============================================================

  TextStyle get appFont {
    final language =
        LanguageService.languageNotifier.value;

    switch (language) {
      case 'Khmer':
        return GoogleFonts.notoSansKhmer();

      case 'Chinese':
        return GoogleFonts.notoSansSc();

      default:
        return GoogleFonts.notoSans();
    }
  }

  // ============================================================
  // COLORS
  // ============================================================

  Color get backgroundColor {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    return isDark
        ? const Color(0xFF0F172A)
        : const Color(0xFFF5F7FB);
  }

  Color get cardColor {
    return Theme.of(context)
        .colorScheme
        .surfaceContainer;
  }

  Color get textColor {
    return Theme.of(context)
        .colorScheme
        .onSurface;
  }

  Color get secondaryTextColor {
    return Theme.of(context)
        .colorScheme
        .onSurfaceVariant;
  }

  Color get primaryColor {
    return Theme.of(context)
        .colorScheme
        .primary;
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadBalance();
    _loadTransactions();
  }

  Future<void> _loadBalance() async {
    final balance = await WalletService.getBalance(
      UserService.currentUserId,
    );

    if (!mounted) return;

    setState(() {
      _balance = balance;
    });
  }

  Future<void> _loadTransactions() async {
    await TransactionService.loadTransactions(
      UserService.currentUserId,
    );

    if (!mounted) return;

    setState(() {});
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    amountController.dispose();
    bankNameController.dispose();
    accountNumberController.dispose();

    super.dispose();
  }

  // ============================================================
  // ERROR
  // ============================================================

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: appFont.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // WITHDRAW VALIDATION
  // ============================================================

  void _withdrawMoney() {
    final double? amount = double.tryParse(
      amountController.text.trim(),
    );

    if (amount == null || amount <= 0) {
      _showError(
        AppText.get('invalid_amount'),
      );
      return;
    }

    if (amount < 1) {
      _showError(
        AppText.get('minimum_withdraw_money'),
      );
      return;
    }

    if (amount > 5000) {
      _showError(
        AppText.get('maximum_withdraw_money'),
      );
      return;
    }

      if (amount > _balance) {
        _showError(
          AppText.get(
            'insufficient_balance',
          ).replaceAll(
            '{amount}',
            '\$${_balance.toStringAsFixed(2)}',
          ),
        );
        return;
      }

    // ==========================================================
    // DAILY LIMIT
    // ==========================================================

    final double todayWithdrawn =
        _getTodayWithdrawAmount();

    const double dailyLimit = 5000;

    if (todayWithdrawn + amount > dailyLimit) {
      final double remaining =
          dailyLimit - todayWithdrawn;

      _showError(
        AppText.get('daily_withdraw_money_limit')
            .replaceAll(
          '{amount}',
          '\$${remaining.toStringAsFixed(2)}',
        ),
      );

      return;
    }

    // ==========================================================
    // BANK VALIDATION
    // ==========================================================

    if (selectedMethod == 'Bank Account') {
      if (bankNameController.text.trim().isEmpty) {
        _showError(
          AppText.get('enter_bank_name'),
        );
        return;
      }

      if (accountNumberController.text.trim().isEmpty) {
        _showError(
          AppText.get(
            'enter_bank_account_number',
          ),
        );
        return;
      }

      final accountNumber =
          accountNumberController.text.trim();

      if (!RegExp(r'^\d{8,20}$')
          .hasMatch(accountNumber)) {
        _showError(
          AppText.get(
            'invalid_bank_account_number',
          ),
        );
        return;
      }
    }

    _showReviewDialog(amount);
  }

  // ============================================================
  // REVIEW DIALOG
  // ============================================================

  void _showReviewDialog(double amount) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(
                    alpha: 0.12,
                  ),
                  borderRadius:
                      BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppText.get('review_withdrawal'),
                  style: appFont.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  AppText.get(
                    'review_withdrawal_details',
                  ),
                  style: appFont.copyWith(
                    color: secondaryTextColor,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 20),

                _reviewItem(
                  AppText.get('amount'),
                  '\$${amount.toStringAsFixed(2)}',
                  Icons.attach_money_rounded,
                  Colors.orange,
                ),

                const SizedBox(height: 12),

                _reviewItem(
                  AppText.get('payment_method'),
                  AppText.get('bank_account'),
                  Icons.account_balance_rounded,
                  Colors.blue,
                ),

                const SizedBox(height: 12),

                _reviewItem(
                  AppText.get('bank_name'),
                  bankNameController.text.trim(),
                  Icons.account_balance_rounded,
                  Colors.indigo,
                ),

                const SizedBox(height: 12),

                _reviewItem(
                  AppText.get('bank_account_number'),
                  accountNumberController.text.trim(),
                  Icons.numbers_rounded,
                  Colors.blue,
                ),

                const SizedBox(height: 12),

                _reviewItem(
                  AppText.get('remaining_balance'),
                  '\$${(_balance - amount).toStringAsFixed(2)}',
                  Icons.account_balance_wallet_rounded,
                  Colors.green,
                ),
              ],
            ),
          ),
          actionsPadding:
              const EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: Text(
                AppText.get('back'),
                style: appFont.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: _isProcessing
                  ? null
                  : () {
                      Navigator.of(dialogContext).pop();

                      _processWithdrawal(amount);
                    },
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(12),
                ),
              ),
              child: Text(
                AppText.get('confirm_withdrawal'),
                style: appFont.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // REVIEW ITEM
  // ============================================================

  Widget _reviewItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius:
            BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: appFont.copyWith(
                    fontSize: 11,
                    color: secondaryTextColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: appFont.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PROCESS WITHDRAWAL
  // ============================================================

  Future<void> _processWithdrawal(
    double amount,
  ) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(22),
            ),
            content: Row(
              children: [
                SizedBox(
                  width: 25,
                  height: 25,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    AppText.get(
                      'processing_withdrawal',
                    ),
                    style: appFont.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );

      await Future.delayed(
        const Duration(seconds: 2),
      );

      if (!mounted) return;

      Navigator.of(context).pop();

      // ========================================================
      // UPDATE WALLET
      // ========================================================

      final bool walletUpdated =
          await WalletService.withdrawMoney(
        UserService.currentUserId,
        amount,
      );

      if (!walletUpdated) {
        _showError(
          AppText.get('withdrawal_failed'),
        );
        return;
      }

      // ========================================================
      // SAVE TRANSACTION
      // ========================================================

      await TransactionService.addTransaction(
        userId: UserService.currentUserId,
        title:
            'Withdraw Money to ${bankNameController.text.trim()}',
        amount: -amount,
        type: 'Expense',
        method: 'Bank Account',
        bankName: bankNameController.text.trim(),
        bankAccountNumber:
            accountNumberController.text.trim(),
      );

      await NotificationService.addNotification(
        userId: UserService.currentUserId,
        type: 'withdrawn',
        amount: amount,
        personName: bankNameController.text.trim(),
      );

      // ========================================================
      // UPDATE BALANCE
      // ========================================================

      await _loadBalance();

      amountController.clear();
      bankNameController.clear();
      accountNumberController.clear();

      // ========================================================
      // SUCCESS
      // ========================================================

      if (mounted &&
          SettingsService.areNotificationsEnabled(
            UserService.currentUserId,
          )) {
        AppNotification.show(
          context: context,
          title: AppText.get('withdrawal_successful'),
          message: AppText.get(
            'withdrawal_successful_message',
          ).replaceAll(
            '{amount}',
            '\$${amount.toStringAsFixed(2)}',
          ),
          icon: Icons.account_balance_rounded,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // ============================================================
  // TODAY WITHDRAW TOTAL
  // ============================================================

  double _getTodayWithdrawAmount() {
    double total = 0;

    final now = DateTime.now();

    for (final transaction
        in TransactionService.transactions) {
      if (transaction['userId'] !=
          UserService.currentUserId) {
        continue;
      }

      if (transaction['type'] != 'Expense') {
        continue;
      }

      if (!transaction['title']
          .toString()
          .startsWith('Withdraw Money')) {
        continue;
      }

      final date = transaction['date'];

      if (date is DateTime &&
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day) {
        total +=
            (transaction['amount'] as num)
                .abs()
                .toDouble();
      }
    }

    return total;
  }

  // ============================================================
  // INPUT DECORATION
  // ============================================================

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
    Color? iconColor,
  }) {
    final color = iconColor ?? primaryColor;

    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: appFont.copyWith(
        fontSize: 13,
      ),
      hintStyle: appFont.copyWith(
        fontSize: 13,
        color: secondaryTextColor,
      ),
      prefixIcon: Container(
        margin: const EdgeInsets.all(8),
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius:
              BorderRadius.circular(11),
        ),
        child: Icon(
          icon,
          color: color,
          size: 20,
        ),
      ),
      filled: true,
      fillColor: cardColor,
      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context)
              .colorScheme
              .outline
              .withValues(alpha: 0.10),
        ),
      ),
      enabledBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context)
              .colorScheme
              .outline
              .withValues(alpha: 0.10),
        ),
      ),
      focusedBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(16),
        borderSide: BorderSide(
          color: color,
          width: 1.5,
        ),
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(
    String title,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius:
                BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: color,
            size: 19,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: appFont.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // DAILY LIMIT CARD
  // ============================================================

  Widget _dailyLimitCard() {
    const double dailyLimit = 5000;

    final double todayWithdrawn =
        _getTodayWithdrawAmount();

    final double remaining =
        (dailyLimit - todayWithdrawn)
            .clamp(0, dailyLimit);

    final double progress =
        (todayWithdrawn / dailyLimit)
            .clamp(0, 1);

    final Color progressColor =
        progress >= 0.9
            ? Colors.red
            : progress >= 0.7
                ? Colors.orange
                : Colors.green;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius:
            BorderRadius.circular(20),
        border: Border.all(
          color:
              progressColor.withValues(
            alpha: 0.15,
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color:
                      progressColor.withValues(
                    alpha: 0.12,
                  ),
                  borderRadius:
                      BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.speed_rounded,
                  color: progressColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppText.get('daily_limit'),
                      style: appFont.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '\$${remaining.toStringAsFixed(2)} ${AppText.get('remaining')}',
                      style: appFont.copyWith(
                        fontSize: 12,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '\$${todayWithdrawn.toStringAsFixed(0)} / \$5,000',
                style: appFont.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: progressColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius:
                BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor:
                  progressColor.withValues(
                alpha: 0.10,
              ),
              valueColor:
                  AlwaysStoppedAnimation<Color>(
                progressColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable:
          LanguageService.languageNotifier,
      builder: (
        context,
        language,
        child,
      ) {
        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            title: Text(
              AppText.get('withdraw_money_title'),
              style: appFont.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: textColor,
              ),
            ),
          ),
          body: SingleChildScrollView(
            physics:
                const BouncingScrollPhysics(),
            padding:
                const EdgeInsets.fromLTRB(
              18,
              8,
              18,
              30,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                // ==================================================
                // HEADER
                // ==================================================

                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.orange,
                        Theme.of(context)
                            .colorScheme
                            .primary,
                      ],
                      begin:
                          Alignment.topLeft,
                      end:
                          Alignment.bottomRight,
                    ),
                    borderRadius:
                        BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.orange
                            .withValues(
                          alpha: 0.22,
                        ),
                        blurRadius: 18,
                        offset:
                            const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration:
                            BoxDecoration(
                          color: Colors.white
                              .withValues(
                            alpha: 0.18,
                          ),
                          borderRadius:
                              BorderRadius.circular(
                            18,
                          ),
                        ),
                        child: const Icon(
                          Icons
                              .account_balance_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              AppText.get(
                                'withdraw_money_from_wallet',
                              ),
                              style:
                                  appFont.copyWith(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              AppText.get(
                                'withdraw_money_description',
                              ),
                              style:
                                  appFont.copyWith(
                                color: Colors.white
                                    .withValues(
                                  alpha: 0.85,
                                ),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // ==================================================
                // BALANCE CARD
                // ==================================================

                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius:
                        BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.green
                              .withValues(
                            alpha: 0.12,
                          ),
                          borderRadius:
                              BorderRadius.circular(
                            14,
                          ),
                        ),
                        child: const Icon(
                          Icons
                              .account_balance_wallet_rounded,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              AppText.get(
                                'available_balance',
                              ),
                              style:
                                  appFont.copyWith(
                                fontSize: 12,
                                color:
                                    secondaryTextColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '\$${_balance.toStringAsFixed(2)}',
                              style:
                                  appFont.copyWith(
                                fontSize: 21,
                                fontWeight:
                                    FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // ==================================================
                // DAILY LIMIT
                // ==================================================

                _dailyLimitCard(),

                const SizedBox(height: 24),

                // ==================================================
                // BANK INFORMATION
                // ==================================================

                _sectionTitle(
                  AppText.get(
                    'bank_information',
                  ),
                  Icons.account_balance_rounded,
                  Colors.indigo,
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: bankNameController,
                  textInputAction:
                      TextInputAction.next,
                  decoration:
                      _inputDecoration(
                    label:
                        AppText.get(
                      'bank_name',
                    ),
                    icon:
                        Icons.account_balance_rounded,
                    iconColor:
                        Colors.indigo,
                  ),
                ),

                const SizedBox(height: 13),

                TextField(
                  controller:
                      accountNumberController,
                  keyboardType:
                      TextInputType.number,
                  textInputAction:
                      TextInputAction.done,
                  decoration:
                      _inputDecoration(
                    label:
                        AppText.get(
                      'bank_account_number',
                    ),
                    icon:
                        Icons.numbers_rounded,
                    iconColor:
                        Colors.blue,
                  ),
                ),

                const SizedBox(height: 25),

                // ==================================================
                // AMOUNT
                // ==================================================

                _sectionTitle(
                  AppText.get('amount'),
                  Icons.attach_money_rounded,
                  Colors.orange,
                ),

                const SizedBox(height: 12),

                TextField(
                  controller:
                      amountController,
                  keyboardType:
                      const TextInputType
                          .numberWithOptions(
                    decimal: true,
                  ),
                  style: appFont.copyWith(
                    fontSize: 20,
                    fontWeight:
                        FontWeight.bold,
                  ),
                  decoration:
                      _inputDecoration(
                    label:
                        AppText.get('amount'),
                    hint:
                        AppText.get(
                      'enter_amount',
                    ),
                    icon:
                        Icons.attach_money_rounded,
                    iconColor:
                        Colors.orange,
                  ).copyWith(
                    prefixText: '\$ ',
                    prefixStyle:
                        appFont.copyWith(
                      fontSize: 20,
                      fontWeight:
                          FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // ==================================================
                // WITHDRAW BUTTON
                // ==================================================

                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed:
                        _isProcessing
                            ? null
                            : _withdrawMoney,
                    style:
                        ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor:
                          Colors.orange,
                      foregroundColor:
                          Colors.white,
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          17,
                        ),
                      ),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            width: 23,
                            height: 23,
                            child:
                                CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color:
                                  Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment:
                                MainAxisAlignment
                                    .center,
                            children: [
                              const Icon(
                                Icons
                                    .account_balance_rounded,
                                size: 22,
                              ),
                              const SizedBox(
                                width: 9,
                              ),
                              Text(
                                AppText.get(
                                  'withdraw_money_button',
                                ),
                                style:
                                    appFont.copyWith(
                                  fontSize: 16,
                                  fontWeight:
                                      FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
