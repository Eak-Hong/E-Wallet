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

class AddMoneyScreen extends StatefulWidget {
  const AddMoneyScreen({super.key});

  @override
  State<AddMoneyScreen> createState() => _AddMoneyScreenState();
}

class _AddMoneyScreenState extends State<AddMoneyScreen> {
  final TextEditingController amountController =
      TextEditingController();

  final TextEditingController bankNameController =
      TextEditingController();

  final TextEditingController accountNumberController =
      TextEditingController();

  final TextEditingController cardNumberController =
      TextEditingController();

  final TextEditingController cardHolderController =
      TextEditingController();

  final TextEditingController expiryController =
      TextEditingController();

  final TextEditingController cvvController =
      TextEditingController();

  // Keep internal values in English.
  String selectedMethod = 'Bank Account';

  bool _isProcessing = false;

  final List<String> paymentMethods = [
    'Bank Account',
    'Debit Card',
    'Credit Card',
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
        Theme.of(context).brightness ==
            Brightness.dark;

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
  // PAYMENT METHOD DISPLAY TEXT
  // ============================================================

  String _getPaymentMethodText(String method) {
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

  // ============================================================
  // PAYMENT METHOD ICON
  // ============================================================

  IconData _getPaymentMethodIcon(String method) {
    switch (method) {
      case 'Bank Account':
        return Icons.account_balance_rounded;

      case 'Debit Card':
        return Icons.credit_card_rounded;

      case 'Credit Card':
        return Icons.credit_card_rounded;

      default:
        return Icons.payment_rounded;
    }
  }

  // ============================================================
  // PAYMENT METHOD COLOR
  // ============================================================

  Color _getPaymentMethodColor(String method) {
    switch (method) {
      case 'Bank Account':
        return Colors.blue;

      case 'Debit Card':
        return Colors.deepPurple;

      case 'Credit Card':
        return Colors.teal;

      default:
        return primaryColor;
    }
  }

  // ============================================================
  // SHOW ERROR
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
  // MASK CARD NUMBER
  // ============================================================

  String _maskCardNumber(String cardNumber) {
    final String digits =
        cardNumber.replaceAll(RegExp(r'\s+'), '');

    if (digits.length <= 4) {
      return digits;
    }

    final String lastFour =
        digits.substring(digits.length - 4);

    return '**** **** **** $lastFour';
  }

// ============================================================
// LOAD TRANSACTIONS
// ============================================================

  @override
    void initState() {
      super.initState();

      _loadTransactions();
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
    cardNumberController.dispose();
    cardHolderController.dispose();
    expiryController.dispose();
    cvvController.dispose();

    super.dispose();
  }

  // ============================================================
  // ADD MONEY VALIDATION
  // ============================================================

  void _addMoney() {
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
        AppText.get('minimum_add_money'),
      );
      return;
    }

    if (amount > 5000) {
      _showError(
        AppText.get('maximum_add_money'),
      );
      return;
    }

    // ==========================================================
    // DAILY LIMIT
    // ==========================================================

    final double todayAdded =
        _getTodayAddedAmount();

    const double dailyLimit = 5000;

    if (todayAdded + amount > dailyLimit) {
      final double remaining =
          dailyLimit - todayAdded;

      _showError(
        AppText.get('daily_add_money_limit')
            .replaceAll(
              '{amount}',
              '\$${remaining.toStringAsFixed(2)}',
            ),
      );

      return;
    }

    // ==========================================================
    // BANK ACCOUNT VALIDATION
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

      final String accountNumber =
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

    // ==========================================================
    // CARD VALIDATION
    // ==========================================================

    if (selectedMethod == 'Debit Card' ||
        selectedMethod == 'Credit Card') {
      if (cardNumberController.text.trim().isEmpty) {
        _showError(
          AppText.get('enter_card_number'),
        );
        return;
      }

      final String cardNumber =
          cardNumberController.text.replaceAll(
        RegExp(r'\s+'),
        '',
      );

      if (!RegExp(r'^\d{16}$')
          .hasMatch(cardNumber)) {
        _showError(
          AppText.get('invalid_card_number'),
        );
        return;
      }

      if (cardHolderController.text.trim().isEmpty) {
        _showError(
          AppText.get(
            'enter_card_holder_name',
          ),
        );
        return;
      }

      if (expiryController.text.trim().isEmpty) {
        _showError(
          AppText.get('enter_expiry'),
        );
        return;
      }

      final String expiry =
          expiryController.text.trim();

      if (!RegExp(
        r'^(0[1-9]|1[0-2])\/\d{2}$',
      ).hasMatch(expiry)) {
        _showError(
          AppText.get('invalid_expiry'),
        );
        return;
      }

      final parts = expiry.split('/');

      final int month =
          int.parse(parts[0]);

      final int year =
          2000 + int.parse(parts[1]);

      final now = DateTime.now();

      final expiryDate =
          DateTime(year, month + 1, 0);

      if (expiryDate.isBefore(
        DateTime(now.year, now.month, 1),
      )) {
        _showError(
          AppText.get('card_expired'),
        );
        return;
      }

      if (cvvController.text.trim().isEmpty) {
        _showError(
          AppText.get('enter_cvv'),
        );
        return;
      }

      final String cvv =
          cvvController.text.trim();

      if (!RegExp(r'^\d{3}$')
          .hasMatch(cvv)) {
        _showError(
          AppText.get('invalid_cvv'),
        );
        return;
      }
    }

    _showReviewPaymentDialog(amount);
  }

  // ============================================================
  // REVIEW PAYMENT DIALOG
  // ============================================================

  void _showReviewPaymentDialog(double amount) {
    final methodColor =
        _getPaymentMethodColor(
      selectedMethod,
    );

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
                  color: methodColor.withValues(
                    alpha: 0.12,
                  ),
                  borderRadius:
                      BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  color: methodColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppText.get(
                    'review_payment',
                  ),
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
                    'review_payment_details',
                  ),
                  style: appFont.copyWith(
                    color: secondaryTextColor,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 20),

                // Amount
                _reviewItem(
                  AppText.get('amount'),
                  '\$${amount.toStringAsFixed(2)}',
                  icon:
                      Icons.attach_money_rounded,
                  color: Colors.green,
                ),

                const SizedBox(height: 12),

                // Payment method
                _reviewItem(
                  AppText.get(
                    'payment_method',
                  ),
                  _getPaymentMethodText(
                    selectedMethod,
                  ),
                  icon:
                      _getPaymentMethodIcon(
                    selectedMethod,
                  ),
                  color: methodColor,
                ),

                // Bank
                if (selectedMethod ==
                    'Bank Account') ...[
                  const SizedBox(height: 12),

                  _reviewItem(
                    AppText.get(
                      'bank_name',
                    ),
                    bankNameController
                        .text
                        .trim(),
                    icon:
                        Icons.account_balance_rounded,
                    color: Colors.blue,
                  ),

                  const SizedBox(height: 12),

                  _reviewItem(
                    AppText.get(
                      'bank_account_number',
                    ),
                    accountNumberController
                        .text
                        .trim(),
                    icon:
                        Icons.numbers_rounded,
                    color: Colors.indigo,
                  ),
                ],

                // Card
                if (selectedMethod ==
                        'Debit Card' ||
                    selectedMethod ==
                        'Credit Card') ...[
                  const SizedBox(height: 12),

                  _reviewItem(
                    AppText.get(
                      'card_holder_name',
                    ),
                    cardHolderController
                        .text
                        .trim(),
                    icon:
                        Icons.person_rounded,
                    color: Colors.deepPurple,
                  ),

                  const SizedBox(height: 12),

                  _reviewItem(
                    AppText.get(
                      'card_number',
                    ),
                    _maskCardNumber(
                      cardNumberController
                          .text
                          .trim(),
                    ),
                    icon:
                        Icons.credit_card_rounded,
                    color: Colors.teal,
                  ),

                  const SizedBox(height: 12),

                  _reviewItem(
                    AppText.get('expiry'),
                    expiryController
                        .text
                        .trim(),
                    icon:
                        Icons.calendar_month_rounded,
                    color: Colors.orange,
                  ),
                ],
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
                Navigator.of(
                  dialogContext,
                ).pop();
              },
              child: Text(
                AppText.get('back'),
                style: appFont.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            ElevatedButton(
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
              onPressed: _isProcessing
                  ? null
                  : () {
                      Navigator.of(
                        dialogContext,
                      ).pop();

                      _processAddMoney(
                        amount,
                      );
                    },
              child: Text(
                AppText.get(
                  'confirm_payment',
                ),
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
    String value, {
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(
          alpha: 0.07,
        ),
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
                    color:
                        secondaryTextColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: appFont.copyWith(
                    fontSize: 14,
                    fontWeight:
                        FontWeight.w700,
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
  // SIMULATE PAYMENT
  // ============================================================

  Future<bool> _simulatePayment() async {
    await Future.delayed(
      const Duration(seconds: 2),
    );

    return true;
  }

  // ============================================================
  // PROCESS ADD MONEY
  // ============================================================

  Future<void> _processAddMoney(
    double amount,
  ) async {
    if (_isProcessing) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      // ========================================================
      // PROCESSING DIALOG
      // ========================================================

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
                  child:
                      CircularProgressIndicator(
                    strokeWidth: 3,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    AppText.get(
                      'processing_payment',
                    ),
                    style: appFont.copyWith(
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );

      final bool paymentSuccessful =
          await _simulatePayment();

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop();

      // ========================================================
      // PAYMENT FAILED
      // ========================================================

      if (!paymentSuccessful) {
        _showError(
          AppText.get('payment_failed'),
        );

        return;
      }

      // ========================================================
      // PAYMENT SUCCESS
      // ========================================================

        final bool walletUpdated = await WalletService.addMoney(
          UserService.currentUserId,
          amount,
        );

        if (!walletUpdated) {
          _showError(
            AppText.get('payment_failed'),
          );
          return;
        }

        final String method = selectedMethod;

        await TransactionService.addTransaction(
          userId: UserService.currentUserId,
          title: 'Add Money via $method',
          amount: amount,
          type: 'Income',
          method: method,
        );

      amountController.clear();

      await NotificationService.addNotification(
        userId: UserService.currentUserId,
        type: 'added',
        amount: amount,
        personName: method,
      );

      // ========================================================
      // SUCCESS NOTIFICATION
      // ========================================================

      final String translatedMethod =
          _getPaymentMethodText(method);

      final String message =
          AppText.get(
            'money_added_message',
          )
              .replaceAll(
                '{amount}',
                '\$${amount.toStringAsFixed(2)}',
              )
              .replaceAll(
                '{method}',
                translatedMethod,
              );



      WidgetsBinding.instance
          .addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }

        if (SettingsService
            .areNotificationsEnabled(
          UserService.currentUserId,
        )) {
          AppNotification.show(
            context: context,
            title: AppText.get(
              'money_added',
            ),
            message: message,
            icon:
                Icons.account_balance_wallet_rounded,
          );
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // ============================================================
  // GET TODAY'S ADD MONEY TOTAL
  // ============================================================

  double _getTodayAddedAmount() {
    double total = 0;

    final now = DateTime.now();

    for (final transaction
        in TransactionService.transactions) {
      if (transaction['userId'] !=
          UserService.currentUserId) {
        continue;
      }

      if (transaction['type'] != 'Income') {
        continue;
      }

      if (!transaction['title']
          .toString()
          .startsWith('Add Money')) {
        continue;
      }

      final date = transaction['date'];

      if (date is DateTime &&
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day) {
        total +=
            (transaction['amount'] as num)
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
    final color =
        iconColor ?? primaryColor;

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
          color: color.withValues(
            alpha: 0.10,
          ),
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
            color: color.withValues(
              alpha: 0.12,
            ),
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
  // PAYMENT METHOD CARD
  // ============================================================

  Widget _paymentMethodCard(
    String method,
  ) {
    final bool selected =
        selectedMethod == method;

    final color =
        _getPaymentMethodColor(method);

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedMethod = method;
        });
      },
      child: AnimatedContainer(
        duration:
            const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.10)
              : cardColor,
          borderRadius:
              BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? color
                : Theme.of(context)
                    .colorScheme
                    .outline
                    .withValues(alpha: 0.08),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha:
                    Theme.of(context)
                            .brightness ==
                        Brightness.dark
                    ? 0.08
                    : 0.03,
              ),
              blurRadius: 8,
              offset:
                  const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withValues(
                  alpha: 0.12,
                ),
                borderRadius:
                    BorderRadius.circular(14),
              ),
              child: Icon(
                _getPaymentMethodIcon(
                  method,
                ),
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _getPaymentMethodText(
                  method,
                ),
                style: appFont.copyWith(
                  fontSize: 14,
                  fontWeight:
                      FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
            AnimatedContainer(
              duration:
                  const Duration(
                milliseconds: 200,
              ),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? color
                    : Colors.transparent,
                border: Border.all(
                  color: selected
                      ? color
                      : secondaryTextColor
                          .withValues(
                          alpha: 0.4,
                        ),
                  width: 2,
                ),
              ),
              child: selected
                  ? const Icon(
                      Icons.check,
                      size: 15,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DAILY LIMIT CARD
  // ============================================================

  Widget _dailyLimitCard() {
    const double dailyLimit = 5000;

    final double todayAdded =
        _getTodayAddedAmount();

    final double remaining =
        (dailyLimit - todayAdded)
            .clamp(0, dailyLimit);

    final double progress =
        (todayAdded / dailyLimit)
            .clamp(0, 1);

    final Color progressColor =
        progress >= 0.9
            ? Colors.red
            : progress >= 0.7
                ? Colors.orange
                : Colors.green;

    return Container(
      padding:
          const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius:
            BorderRadius.circular(20),
        border: Border.all(
          color: progressColor.withValues(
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
                  color: progressColor
                      .withValues(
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
                      AppText.get(
                        'daily_limit',
                      ),
                      style:
                          appFont.copyWith(
                        fontSize: 14,
                        fontWeight:
                            FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '\$${remaining.toStringAsFixed(2)} ${AppText.get('remaining')}',
                      style:
                          appFont.copyWith(
                        fontSize: 12,
                        color:
                            secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '\$${todayAdded.toStringAsFixed(0)} / \$5,000',
                style: appFont.copyWith(
                  fontSize: 12,
                  fontWeight:
                      FontWeight.bold,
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
                  AlwaysStoppedAnimation<
                      Color>(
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
          backgroundColor:
              backgroundColor,

          appBar: AppBar(
            backgroundColor:
                backgroundColor,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            title: Text(
              AppText.get(
                'add_money_title',
              ),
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
                        primaryColor,
                        Theme.of(context)
                            .colorScheme
                            .secondary,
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
                        color: primaryColor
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
                              .account_balance_wallet_rounded,
                          color:
                              Colors.white,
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
                                'add_money_to_wallet',
                              ),
                              style:
                                  appFont.copyWith(
                                color:
                                    Colors.white,
                                fontSize: 20,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                            const SizedBox(
                              height: 5,
                            ),
                            Text(
                              AppText.get(
                                'choose_payment_method',
                              ),
                              style:
                                  appFont.copyWith(
                                color: Colors
                                    .white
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
                // DAILY LIMIT
                // ==================================================

                _dailyLimitCard(),

                const SizedBox(height: 24),

                // ==================================================
                // PAYMENT METHOD TITLE
                // ==================================================

                _sectionTitle(
                  AppText.get(
                    'payment_method',
                  ),
                  Icons.payment_rounded,
                  Colors.blue,
                ),

                const SizedBox(height: 12),

                // ==================================================
                // PAYMENT METHODS
                // ==================================================

                ...paymentMethods.map(
                  (method) => Padding(
                    padding:
                        const EdgeInsets.only(
                      bottom: 10,
                    ),
                    child:
                        _paymentMethodCard(
                      method,
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // ==================================================
                // BANK INFORMATION
                // ==================================================

                if (selectedMethod ==
                    'Bank Account') ...[
                  _sectionTitle(
                    AppText.get(
                      'bank_information',
                    ),
                    Icons.account_balance_rounded,
                    Colors.indigo,
                  ),

                  const SizedBox(height: 12),

                  TextField(
                    controller:
                        bankNameController,
                    textInputAction:
                        TextInputAction.next,
                    decoration:
                        _inputDecoration(
                      label: AppText.get(
                        'bank_name',
                      ),
                      icon: Icons
                          .account_balance_rounded,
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
                      label: AppText.get(
                        'bank_account_number',
                      ),
                      icon:
                          Icons.numbers_rounded,
                      iconColor:
                          Colors.blue,
                    ),
                  ),
                ],

                // ==================================================
                // CARD INFORMATION
                // ==================================================

                if (selectedMethod ==
                        'Debit Card' ||
                    selectedMethod ==
                        'Credit Card') ...[
                  _sectionTitle(
                    AppText.get(
                      'card_information',
                    ),
                    Icons.credit_card_rounded,
                    selectedMethod ==
                            'Debit Card'
                        ? Colors.deepPurple
                        : Colors.teal,
                  ),

                  const SizedBox(height: 12),

                  TextField(
                    controller:
                        cardNumberController,
                    keyboardType:
                        TextInputType.number,
                    textInputAction:
                        TextInputAction.next,
                    decoration:
                        _inputDecoration(
                      label: AppText.get(
                        'card_number',
                      ),
                      hint:
                          '1234 5678 9012 3456',
                      icon:
                          Icons.credit_card_rounded,
                      iconColor:
                          Colors.deepPurple,
                    ),
                  ),

                  const SizedBox(height: 13),

                  TextField(
                    controller:
                        cardHolderController,
                    textInputAction:
                        TextInputAction.next,
                    decoration:
                        _inputDecoration(
                      label: AppText.get(
                        'card_holder_name',
                      ),
                      icon:
                          Icons.person_rounded,
                      iconColor:
                          Colors.purple,
                    ),
                  ),

                  const SizedBox(height: 13),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller:
                              expiryController,
                          keyboardType:
                              TextInputType.number,
                          textInputAction:
                              TextInputAction.next,
                          decoration:
                              _inputDecoration(
                            label:
                                AppText.get(
                              'expiry',
                            ),
                            hint: '12/29',
                            icon: Icons
                                .calendar_month_rounded,
                            iconColor:
                                Colors.orange,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller:
                              cvvController,
                          keyboardType:
                              TextInputType.number,
                          obscureText: true,
                          decoration:
                              _inputDecoration(
                            label:
                                AppText.get(
                              'cvv',
                            ),
                            icon:
                                Icons.lock_rounded,
                            iconColor:
                                Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 25),

                // ==================================================
                // AMOUNT
                // ==================================================

                _sectionTitle(
                  AppText.get('amount'),
                  Icons.attach_money_rounded,
                  Colors.green,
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
                        AppText.get(
                      'amount',
                    ),
                    hint:
                        AppText.get(
                      'enter_amount',
                    ),
                    icon:
                        Icons.attach_money_rounded,
                    iconColor:
                        Colors.green,
                  ).copyWith(
                    prefixText: '\$ ',
                    prefixStyle:
                        appFont.copyWith(
                      fontSize: 20,
                      fontWeight:
                          FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // ==================================================
                // ADD MONEY BUTTON
                // ==================================================

                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed:
                        _isProcessing
                            ? null
                            : _addMoney,
                    style:
                        ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor:
                          primaryColor,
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
                                    .add_circle_outline_rounded,
                                size: 22,
                              ),
                              const SizedBox(
                                width: 9,
                              ),
                              Text(
                                AppText.get(
                                  'add_money_button',
                                ),
                                style: appFont
                                    .copyWith(
                                  fontSize: 16,
                                  fontWeight:
                                      FontWeight
                                          .bold,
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