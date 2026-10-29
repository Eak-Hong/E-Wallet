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
import '../services/onesignal_payment_service.dart';
import '../widgets/transaction_animation_dialog.dart';
import '../services/transfer_pin_service.dart';
import 'set_transfer_pin_screen.dart';

class WithdrawMoneyScreen extends StatefulWidget {
  const WithdrawMoneyScreen({super.key});

  @override
  State<WithdrawMoneyScreen> createState() => _WithdrawMoneyScreenState();
}

class _WithdrawMoneyScreenState extends State<WithdrawMoneyScreen> {
  static const double _minimumWithdrawMoney = 1.0;
  static const double _maximumWithdrawMoney = 50000.0;
  static const double _dailyWithdrawLimit = 50000.0;

  final TextEditingController amountController = TextEditingController();

  final TextEditingController bankNameController = TextEditingController();

  final TextEditingController accountNumberController = TextEditingController();

  String selectedMethod = 'Bank Account';

  bool _isProcessing = false;
  double _balance = 0.0;

  final List<String> withdrawalMethods = ['Bank Account'];

  // ============================================================
  // FONT
  // ============================================================

  TextStyle get appFont {
    final language = LanguageService.languageNotifier.value;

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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB);
  }

  Color get cardColor => Theme.of(context).colorScheme.surfaceContainer;

  Color get textColor => Theme.of(context).colorScheme.onSurface;

  Color get secondaryTextColor =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  Color get primaryColor => Theme.of(context).colorScheme.primary;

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
    try {
      final balance = await WalletService.getBalance(UserService.currentUserId);

      if (!mounted) return;

      setState(() {
        _balance = balance;
      });
    } catch (error, stackTrace) {
      debugPrint('Load wallet balance error: $error');
      debugPrint('$stackTrace');
    }
  }

  Future<void> _loadTransactions() async {
    try {
      await TransactionService.loadTransactions(UserService.currentUserId);

      if (!mounted) return;
      setState(() {});
    } catch (error, stackTrace) {
      debugPrint('Load transactions error: $error');
      debugPrint('$stackTrace');
    }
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
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: appFont.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CAMBODIA DATE HELPERS
  // ============================================================

  DateTime _cambodiaDate(DateTime date) {
    return date.toUtc().add(const Duration(hours: 7));
  }

  // ============================================================
  // TODAY'S COMPLETED WITHDRAWALS
  // ============================================================

  double _getTodayWithdrawAmount() {
    double total = 0;

    final nowCambodia = _cambodiaDate(DateTime.now());

    for (final transaction in TransactionService.transactions) {
      if (transaction['userId'] != UserService.currentUserId) {
        continue;
      }

      if (transaction['type'] != 'Expense') {
        continue;
      }

      if (!transaction['title'].toString().startsWith('Withdraw Money')) {
        continue;
      }

      final status = transaction['status']?.toString().toLowerCase();

      // Only count transactions explicitly marked completed.
      if (status != 'completed') {
        continue;
      }

      final date = transaction['date'];

      if (date is! DateTime) {
        continue;
      }

      final transactionCambodia = _cambodiaDate(date);

      final sameDay =
          transactionCambodia.year == nowCambodia.year &&
          transactionCambodia.month == nowCambodia.month &&
          transactionCambodia.day == nowCambodia.day;

      if (!sameDay) continue;

      final value = transaction['amount'];

      if (value is num && value.isFinite && value != 0) {
        total += value.abs().toDouble();
      }
    }

    return total;
  }

  // ============================================================
  // WITHDRAW VALIDATION
  // ============================================================

  void _withdrawMoney() {
    final amount = double.tryParse(amountController.text.trim());

    if (amount == null || !amount.isFinite || amount <= 0) {
      _showError(AppText.get('invalid_amount'));
      return;
    }

    if (amount < _minimumWithdrawMoney) {
      _showError(AppText.get('minimum_withdraw_money'));
      return;
    }

    if (amount > _maximumWithdrawMoney) {
      _showError(AppText.get('maximum_withdraw_money'));
      return;
    }

    if (amount > _balance) {
      _showError(
        AppText.get(
          'insufficient_balance',
        ).replaceAll('{amount}', '\$${_balance.toStringAsFixed(2)}'),
      );
      return;
    }

    final todayWithdrawn = _getTodayWithdrawAmount();

    final remaining = (_dailyWithdrawLimit - todayWithdrawn).clamp(
      0.0,
      _dailyWithdrawLimit,
    );

    if (amount > remaining) {
      _showError(
        AppText.get(
          'daily_withdraw_money_limit',
        ).replaceAll('{amount}', '\$${remaining.toStringAsFixed(2)}'),
      );
      return;
    }

    if (bankNameController.text.trim().isEmpty) {
      _showError(AppText.get('enter_bank_name'));
      return;
    }

    if (accountNumberController.text.trim().isEmpty) {
      _showError(AppText.get('enter_bank_account_number'));
      return;
    }

    final accountNumber = accountNumberController.text.trim();

    if (!RegExp(r'^\d{8,20}$').hasMatch(accountNumber)) {
      _showError(AppText.get('invalid_bank_account_number'));
      return;
    }

    _showReviewDialog(amount);
  }

  // ============================================================
  // REVIEW DIALOG
  // ============================================================

  void _showReviewDialog(double amount) {
    showDialog<void>(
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
                  color: Colors.red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Colors.red,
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppText.get('review_withdrawal_details'),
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
                  Colors.red,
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
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: Text(
                AppText.get('back'),
                style: appFont.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            ElevatedButton(
              onPressed: _isProcessing
                  ? null
                  : () async {
                      Navigator.of(dialogContext).pop();

                      final bool pinAvailable = await _ensureTransferPin();

                      if (!mounted || !pinAvailable) {
                        return;
                      }

                      final bool pinVerified = await _showTransferPinDialog();

                      if (!mounted || !pinVerified) {
                        return;
                      }

                      await _processWithdrawal(amount);
                    },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                AppText.get('confirm_withdrawal'),
                style: appFont.copyWith(fontWeight: FontWeight.bold),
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

  Widget _reviewItem(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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

  Future<bool> _ensureTransferPin() async {
    final String userId = UserService.currentUserId;

    final bool hasPin = await TransferPinService.hasTransferPin(userId);

    if (!mounted) {
      return false;
    }

    if (hasPin) {
      return true;
    }

    final bool? shouldSetPin = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(AppText.get('transfer_pin_required'), style: appFont),
          content: Text(
            AppText.get('create_transfer_pin_required_message'),
            style: appFont,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(AppText.get('cancel'), style: appFont),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(AppText.get('set_transfer_pin'), style: appFont),
            ),
          ],
        );
      },
    );

    if (!mounted || shouldSetPin != true) {
      return false;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SetTransferPinScreen(userId: userId),
      ),
    );

    if (!mounted) {
      return false;
    }

    // The user must retry the withdrawal after setting a PIN.
    return false;
  }

  // ============================================================
  // TRANSFER PIN DIALOG
  // ============================================================

  Future<bool> _showTransferPinDialog() async {
    final TextEditingController pinController = TextEditingController();

    bool isVerifying = false;

    final bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            // ====================================================
            // ADD DIGIT
            // ====================================================

            void addDigit(String digit) {
              if (isVerifying) {
                return;
              }

              if (pinController.text.length >= 6) {
                return;
              }

              setDialogState(() {
                pinController.text += digit;
              });
            }

            // ====================================================
            // DELETE DIGIT
            // ====================================================

            void deleteDigit() {
              if (isVerifying) {
                return;
              }

              if (pinController.text.isEmpty) {
                return;
              }

              setDialogState(() {
                pinController.text = pinController.text.substring(
                  0,
                  pinController.text.length - 1,
                );
              });
            }

            // ====================================================
            // VERIFY PIN
            // ====================================================

            Future<void> verifyPin() async {
              if (isVerifying) {
                return;
              }

              final String pin = pinController.text.trim();

              if (pin.length != 6) {
                ScaffoldMessenger.of(dialogContext).hideCurrentSnackBar();

                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppText.get('enter_all_6_digits'),
                      style: appFont,
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                return;
              }

              setDialogState(() {
                isVerifying = true;
              });

              final bool valid = await TransferPinService.verifyTransferPin(
                userId: UserService.currentUserId,
                pin: pin,
              );

              if (!dialogContext.mounted) {
                return;
              }

              if (!valid) {
                setDialogState(() {
                  isVerifying = false;
                  pinController.clear();
                });

                ScaffoldMessenger.of(dialogContext).hideCurrentSnackBar();

                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppText.get('incorrect_transfer_pin'),
                      style: appFont,
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                return;
              }

              Navigator.of(dialogContext).pop(true);
            }

            // ====================================================
            // PIN CIRCLES
            // ====================================================

            Widget buildPinCircles() {
              final int pinLength = pinController.text.length;

              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(6, (index) {
                  final bool filled = index < pinLength;

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOut,
                    width: 18,
                    height: 18,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? primaryColor : Colors.white,
                      border: Border.all(
                        color: filled
                            ? primaryColor
                            : Colors.grey.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                      boxShadow: filled
                          ? [
                              BoxShadow(
                                color: primaryColor.withValues(alpha: 0.25),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                  );
                }),
              );
            }

            // ====================================================
            // NUMBER BUTTON
            // ====================================================

            Widget numberButton(String number) {
              return SizedBox(
                width: 72,
                height: 58,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: isVerifying
                        ? null
                        : () {
                            addDigit(number);
                          },
                    child: Center(
                      child: Text(
                        number,
                        style: appFont.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            // ====================================================
            // DELETE BUTTON
            // ====================================================

            Widget deleteButton() {
              return SizedBox(
                width: 72,
                height: 58,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: isVerifying ? null : deleteDigit,
                    child: Center(
                      child: Icon(
                        Icons.backspace_outlined,
                        size: 24,
                        color: pinController.text.isEmpty
                            ? secondaryTextColor.withValues(alpha: 0.35)
                            : textColor,
                      ),
                    ),
                  ),
                ),
              );
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ==================================================
                    // ICON
                    // ==================================================
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.10),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.lock_outline_rounded,
                        size: 32,
                        color: primaryColor,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // ==================================================
                    // TITLE
                    // ==================================================
                    Text(
                      AppText.get('enter_transfer_pin'),
                      textAlign: TextAlign.center,
                      style: appFont.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 7),

                    Text(
                      AppText.get('enter_transfer_pin_description'),
                      textAlign: TextAlign.center,
                      style: appFont.copyWith(
                        fontSize: 13,
                        color: secondaryTextColor,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ==================================================
                    // PIN CIRCLES
                    // ==================================================
                    buildPinCircles(),

                    const SizedBox(height: 28),

                    // ==================================================
                    // NUMBER PAD
                    // ==================================================
                    Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            numberButton('1'),
                            numberButton('2'),
                            numberButton('3'),
                          ],
                        ),

                        const SizedBox(height: 6),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            numberButton('4'),
                            numberButton('5'),
                            numberButton('6'),
                          ],
                        ),

                        const SizedBox(height: 6),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            numberButton('7'),
                            numberButton('8'),
                            numberButton('9'),
                          ],
                        ),

                        const SizedBox(height: 6),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            const SizedBox(width: 72, height: 58),
                            numberButton('0'),
                            deleteButton(),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ==================================================
                    // BUTTONS
                    // ==================================================
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isVerifying
                                ? null
                                : () {
                                    Navigator.of(dialogContext).pop(false);
                                  },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              AppText.get('cancel'),
                              style: appFont.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed:
                                isVerifying || pinController.text.length != 6
                                ? null
                                : verifyPin,
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 52),
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: isVerifying
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    AppText.get('verify_pin'),
                                    style: appFont.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    pinController.dispose();

    return result == true;
  }

  // ============================================================
  // PROCESS WITHDRAWAL REQUEST
  // ============================================================

  Future<void> _processWithdrawal(double amount) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    bool processingDialogShown = false;

    try {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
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
                    AppText.get('processing_withdrawal'),
                    style: appFont.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          );
        },
      );

      processingDialogShown = true;

      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;

      if (processingDialogShown) {
        Navigator.of(context, rootNavigator: true).pop();
        processingDialogShown = false;
      }

      // ========================================================
      // VALIDATE SIGNED-IN USER
      // ========================================================

      final userId = UserService.currentUserId;

      if (userId.isEmpty) {
        _showError(AppText.get('withdrawal_failed'));
        return;
      }

      // ========================================================
      // CREATE PENDING REQUEST
      // No wallet deduction and no OneSignal push here.
      // ========================================================

      final transactionId =
          await TransactionService.createPendingWithdrawRequest(
            userId: userId,
            amount: amount,
            bankName: bankNameController.text.trim(),
            bankAccountNumber: accountNumberController.text.trim(),
          );

      if (transactionId != null) {
        await NotificationService.addNotification(
          userId: userId,
          type: 'withdraw_money_pending',
          amount: amount.abs(),
          personName: bankNameController.text.trim(),
          notificationId: '${transactionId}_withdraw_money_pending',
        );

        final notificationSent =
            await OneSignalPaymentService.sendForPendingRequest(
              requestId: transactionId,
              requestType: 'withdraw_money',
            );

        debugPrint('Withdraw Money submission push sent: $notificationSent');
      }

      if (!mounted) return;

      if (transactionId == null) {
        _showError(AppText.get('withdrawal_failed'));
        return;
      }

      debugPrint('Withdrawal request submitted: $transactionId');

      // ========================================================
      // REFRESH BALANCE AND TRANSACTIONS
      // ========================================================

      await _loadBalance();
      await _loadTransactions();

      if (!mounted) return;

      amountController.clear();
      bankNameController.clear();
      accountNumberController.clear();

      // ========================================================
      // SHOW PENDING ANIMATION
      // ========================================================

      await showTransactionAnimationDialog(
        context: context,
        type: TransactionAnimationType.pending,
        title: AppText.get('pending'),
        message: AppText.get('withdraw_request_submitted'),
        buttonText: AppText.get('done'),
      );
    } catch (error, stackTrace) {
      debugPrint('Withdrawal request error: $error');
      debugPrint('Withdrawal request stack trace: $stackTrace');

      if (mounted) {
        _showError(AppText.get('withdrawal_failed'));
      }
    } finally {
      if (processingDialogShown && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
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
      labelStyle: appFont.copyWith(fontSize: 13),
      hintStyle: appFont.copyWith(fontSize: 13, color: secondaryTextColor),
      prefixIcon: Container(
        margin: const EdgeInsets.all(8),
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      filled: true,
      fillColor: cardColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.10),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.10),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: 1.5),
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: color, size: 19),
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
    final todayWithdrawn = _getTodayWithdrawAmount();

    final remaining = (_dailyWithdrawLimit - todayWithdrawn).clamp(
      0.0,
      _dailyWithdrawLimit,
    );

    final progress = (todayWithdrawn / _dailyWithdrawLimit).clamp(0.0, 1.0);

    final progressColor = progress >= 0.9
        ? Colors.red
        : progress >= 0.7
        ? Colors.red
        : Colors.green;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: progressColor.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: progressColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                      '\$${remaining.toStringAsFixed(2)} '
                      '${AppText.get('remaining')}',
                      style: appFont.copyWith(
                        fontSize: 12,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '\$${todayWithdrawn.toStringAsFixed(0)} / \$50,000',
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
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: progressColor.withValues(alpha: 0.10),
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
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
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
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
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.red,
                        Theme.of(context).colorScheme.primary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.account_balance_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppText.get('withdraw_money_from_wallet'),
                              style: appFont.copyWith(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              AppText.get('withdraw_money_description'),
                              style: appFont.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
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

                // BALANCE CARD
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppText.get('available_balance'),
                              style: appFont.copyWith(
                                fontSize: 12,
                                color: secondaryTextColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '\$${_balance.toStringAsFixed(2)}',
                              style: appFont.copyWith(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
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

                // DAILY LIMIT
                _dailyLimitCard(),

                const SizedBox(height: 24),

                // BANK INFORMATION
                _sectionTitle(
                  AppText.get('bank_information'),
                  Icons.account_balance_rounded,
                  Colors.indigo,
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: bankNameController,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    label: AppText.get('bank_name'),
                    icon: Icons.account_balance_rounded,
                    iconColor: Colors.indigo,
                  ),
                ),

                const SizedBox(height: 13),

                TextField(
                  controller: accountNumberController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  decoration: _inputDecoration(
                    label: AppText.get('bank_account_number'),
                    icon: Icons.numbers_rounded,
                    iconColor: Colors.blue,
                  ),
                ),

                const SizedBox(height: 25),

                // AMOUNT
                _sectionTitle(
                  AppText.get('amount'),
                  Icons.attach_money_rounded,
                  Colors.red,
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: appFont.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration:
                      _inputDecoration(
                        label: AppText.get('amount'),
                        hint: AppText.get('enter_amount'),
                        icon: Icons.attach_money_rounded,
                        iconColor: Colors.red,
                      ).copyWith(
                        prefixText: '\$ ',
                        prefixStyle: appFont.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                ),

                const SizedBox(height: 28),

                // WITHDRAW BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : _withdrawMoney,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            width: 23,
                            height: 23,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.account_balance_rounded,
                                size: 22,
                              ),
                              const SizedBox(width: 9),
                              Text(
                                AppText.get('withdraw_money_button'),
                                style: appFont.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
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
