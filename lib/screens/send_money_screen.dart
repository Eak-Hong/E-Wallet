import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'scan_qr_screen.dart';

import '../services/account_service.dart';
import '../services/wallet_service.dart';
import '../services/transaction_service.dart';
import '../services/user_service.dart';
import '../services/notification_service.dart';
import '../services/app_notification.dart';
import '../services/settings_service.dart';
import '../services/language_service.dart';
import '../services/app_text.dart';

class SendMoneyScreen extends StatefulWidget {
  final String? initialRecipientId;
  final String? initialRecipientName;
  final String? initialAccountNumber;

  const SendMoneyScreen({
    super.key,
    this.initialRecipientId,
    this.initialRecipientName,
    this.initialAccountNumber,
  });

  @override
  State<SendMoneyScreen> createState() => _SendMoneyScreenState();
}

class _SendMoneyScreenState extends State<SendMoneyScreen> {
  // ============================================================
  // RECIPIENT
  // ============================================================

  String? recipientId;
  String? recipientName;
  String? recipientAccountNumber;

  bool _isProcessing = false;
  double _balance = 0.0;

  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController amountController =
      TextEditingController();

  final TextEditingController accountNumberController =
      TextEditingController();

  // ============================================================
  // FONT
  // ============================================================

  TextStyle get appFont {
    final language =
        LanguageService.languageNotifier.value;

    switch (language) {
      case 'Khmer':
        return const TextStyle(
          fontFamily: 'NotoSansKhmer',
        );

      case 'Chinese':
        return const TextStyle(
          fontFamily: 'NotoSansSC',
        );

      default:
        return const TextStyle(
          fontFamily: 'NotoSans',
        );
    }
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    recipientId = widget.initialRecipientId;
    recipientName = widget.initialRecipientName;
    recipientAccountNumber =
        widget.initialAccountNumber;

    _loadBalance();
  }

  Future<void> _loadBalance() async {
    final double balance =
        await WalletService.getBalance(
      UserService.currentUserId,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _balance = balance;
    });
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    amountController.dispose();
    accountNumberController.dispose();
    super.dispose();
  }

  // ============================================================
  // COLORS
  // ============================================================

  Color get backgroundColor {
    return Theme.of(context).brightness ==
            Brightness.dark
        ? const Color(0xFF0F172A)
        : const Color(0xFFF5F7FB);
  }

  Color get cardColor {
    final theme = Theme.of(context);

    return theme.brightness == Brightness.dark
        ? const Color(0xFF172033)
        : Colors.white;
  }

  Color get primaryColor {
    return Theme.of(context).colorScheme.primary;
  }

  Color get secondaryColor {
    return Theme.of(context).colorScheme.secondary;
  }

  Color get textColor {
    return Theme.of(context).colorScheme.onSurface;
  }

  Color get secondaryTextColor {
    return Theme.of(context)
        .colorScheme
        .onSurfaceVariant;
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            message,
            style: appFont,
          ),
        ),
      );
  }

  // ============================================================
  // SELECT RECIPIENT
  // ============================================================

  void _selectRecipient(
    Map<String, String> account,
  ) {
    final String? userId = account['userId'];

    if (userId == null || userId.trim().isEmpty) {
      _showMessage(
        AppText.get('invalid_recipient'),
      );
      return;
    }

    if (userId == UserService.currentUserId) {
      _showMessage(
        AppText.get('cannot_send_self'),
      );
      return;
    }

    setState(() {
      recipientId = userId;
      recipientName = account['name'];
      recipientAccountNumber =
          account['accountNumber'];
    });

    final String name =
        account['name'] ??
            AppText.get('unknown');

    _showMessage(
      AppText.get('recipient_selected')
          .replaceAll('{name}', name),
    );
  }

  // ============================================================
  // SCAN QR
  // ============================================================

  Future<void> _scanQrCode() async {
    final String? qrData =
        await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const ScanQrScreen(),
      ),
    );

    if (!mounted) {
      return;
    }

    if (qrData == null ||
        qrData.trim().isEmpty) {
      return;
    }

    await _processQrResult(qrData);
  }

  // ============================================================
  // PROCESS QR
  // ============================================================

  Future<void> _processQrResult(
    String qrData,
  ) async {
    try {
      final dynamic decoded =
          jsonDecode(qrData);

      if (decoded is! Map<String, dynamic>) {
        _showMessage(
          AppText.get('invalid_qr'),
        );
        return;
      }

      final String? type =
          decoded['type']?.toString();

      if (type != 'ewallet') {
        _showMessage(
          AppText.get('invalid_ewallet_qr'),
        );
        return;
      }

      final String? userId =
          decoded['userId']?.toString();

      if (userId == null ||
          userId.trim().isEmpty) {
        _showMessage(
          AppText.get('invalid_ewallet_qr'),
        );
        return;
      }

      // ----------------------------------------------------------
      // FIND RECIPIENT FROM FIREBASE
      // ----------------------------------------------------------

      final Map<String, String>? registeredAccount =
          await AccountService.findAccountByUserId(
        userId,
      );

      if (!mounted) {
        return;
      }

      if (registeredAccount == null) {
        _showMessage(
          AppText.get(
            'client_not_registered',
          ),
        );
        return;
      }

      // ----------------------------------------------------------
      // PREVENT SENDING TO SELF
      // ----------------------------------------------------------

      if (userId == UserService.currentUserId) {
        _showMessage(
          AppText.get('cannot_send_self'),
        );
        return;
      }

      // ----------------------------------------------------------
      // SELECT RECIPIENT
      // ----------------------------------------------------------

      _selectRecipient(
        registeredAccount,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      _showMessage(
        AppText.get('invalid_qr'),
      );
    }
  }

  // ============================================================
  // FIND ACCOUNT
  // ============================================================

Future<void> _findAccount() async {
  final String accountNumber =
      accountNumberController.text.trim();

  if (accountNumber.isEmpty) {
    _showMessage(
      AppText.get(
        'enter_account_number',
      ),
    );
    return;
  }

  if (_isProcessing) {
    return;
  }

  // Convert the entered account number from String
  // to integer because Firestore stores accountNumber as Int64.
  final int? accountNumberInt =
      int.tryParse(accountNumber);

  if (accountNumberInt == null) {
    _showMessage(
      AppText.get('account_not_found'),
    );
    return;
  }

  try {
    final QuerySnapshot<Map<String, dynamic>> result =
        await FirebaseFirestore.instance
            .collection('users')
            .where(
              'accountNumber',
              isEqualTo: accountNumberInt,
            )
            .limit(1)
            .get();

    if (!mounted) {
      return;
    }

    if (result.docs.isEmpty) {
      _showMessage(
        AppText.get('account_not_found'),
      );
      return;
    }

    final DocumentSnapshot<Map<String, dynamic>> userDoc =
        result.docs.first;

    final Map<String, dynamic> data =
        userDoc.data() ?? {};

    final String userId = userDoc.id;

    if (userId == UserService.currentUserId) {
      _showMessage(
        AppText.get('cannot_send_self'),
      );
      return;
    }

    final Map<String, String> account = {
      'userId': userId,
      'name': data['fullName']?.toString() ?? '',
      'email': data['email']?.toString() ?? '',
      'phone': data['phone']?.toString() ?? '',
      'accountNumber':
          data['accountNumber']?.toString() ?? '',
    };

    _selectRecipient(account);
  } catch (e) {
    if (!mounted) {
      return;
    }

    _showMessage(
      AppText.get('account_not_found'),
    );
  }
}




  // ============================================================
  // CLEAR RECIPIENT
  // ============================================================

  void _clearRecipient() {
    if (!mounted) {
      return;
    }

    setState(() {
      recipientId = null;
      recipientName = null;
      recipientAccountNumber = null;
    });
  }

  // ============================================================
  // SEND MONEY
  // ============================================================

  Future<void> sendMoney() async {
    if (_isProcessing) {
      return;
    }

    // ----------------------------------------------------------
    // RECIPIENT
    // ----------------------------------------------------------

    if (recipientId == null ||
        recipientId!.trim().isEmpty) {
      _showMessage(
        AppText.get(
          'select_recipient_first',
        ),
      );
      return;
    }

    // ----------------------------------------------------------
    // AMOUNT
    // ----------------------------------------------------------

    final double? amount =
        double.tryParse(
      amountController.text.trim(),
    );

    if (amount == null || amount <= 0) {
      _showMessage(
        AppText.get('invalid_amount'),
      );
      return;
    }

    if (amount < 1) {
      _showMessage(
        AppText.get('minimum_transfer'),
      );
      return;
    }

    if (amount > 5000) {
      _showMessage(
        AppText.get('maximum_transfer'),
      );
      return;
    }

    // ----------------------------------------------------------
    // BALANCE
    // ----------------------------------------------------------

    final double currentBalance =
        await WalletService.getBalance(
      UserService.currentUserId,
    );

    if (!mounted) {
      return;
    }

    if (amount > currentBalance) {
      _showMessage(
        AppText.get('insufficient_balance')
            .replaceAll(
              '{amount}',
              '\$${currentBalance.toStringAsFixed(2)}',
            ),
      );
      return;
    }

    // ----------------------------------------------------------
    // DAILY LIMIT
    // ----------------------------------------------------------

    final double todaySent =
        _getTodaySentAmount();

    const double dailyLimit = 5000;

    final double remainingDailyLimit =
        dailyLimit - todaySent;

    if (amount > remainingDailyLimit) {
      _showMessage(
        AppText.get('daily_send_limit')
            .replaceAll(
              '{amount}',
              '\$${remainingDailyLimit.toStringAsFixed(2)}',
            ),
      );
      return;
    }

    // ----------------------------------------------------------
    // REMAINING BALANCE
    // ----------------------------------------------------------

    final double remainingBalance =
        currentBalance - amount;

    setState(() {
      _isProcessing = true;
    });

    // ----------------------------------------------------------
    // CONFIRM TRANSFER
    // ----------------------------------------------------------

    final bool? confirmed =
        await _showConfirmDialog(
      amount,
      currentBalance,
      remainingBalance,
    );

    if (!mounted) {
      return;
    }

    if (confirmed != true) {
      setState(() {
        _isProcessing = false;
      });
      return;
    }

    // ----------------------------------------------------------
    // TRANSFER VERIFICATION
    // ----------------------------------------------------------

    final bool verificationEnabled =
        SettingsService
            .isTransferVerificationEnabled(
      UserService.currentUserId,
    );

    if (verificationEnabled) {
      final bool passwordVerified =
          await _showPasswordDialog();

      if (!mounted) {
        return;
      }

      if (!passwordVerified) {
        setState(() {
          _isProcessing = false;
        });
        return;
      }
    }

    // ----------------------------------------------------------
    // COMPLETE TRANSFER
    // ----------------------------------------------------------

    final bool success =
        await _completeTransfer(amount);

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _isProcessing = false;
      });

      _showMessage(
        AppText.get('transfer_failed'),
      );

      return;
    }

    setState(() {
      _isProcessing = false;
    });

    _showMessage(
      AppText.get('transfer_success'),
    );
  }

  // ============================================================
  // CONFIRM TRANSFER DIALOG
  // ============================================================

  Future<bool?> _showConfirmDialog(
    double amount,
    double currentBalance,
    double remainingBalance,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme =
            Theme.of(dialogContext);

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.12),
                  borderRadius:
                      BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.send_rounded,
                  color:
                      theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppText.get(
                    'confirm_transfer',
                  ),
                  style: appFont.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content:
              SingleChildScrollView(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                _dialogInfoCard(
                  context: dialogContext,
                  icon: Icons.person,
                  title:
                      AppText.get(
                    'recipient',
                  ),
                  value:
                      recipientName ??
                          AppText.get(
                            'unknown',
                          ),
                  subtitle:
                      '${AppText.get('account')}: '
                      '${recipientAccountNumber ?? ''}',
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.08),
                    borderRadius:
                        BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppText.get(
                          'amount',
                        ),
                        style:
                            appFont.copyWith(
                          color: theme
                              .colorScheme
                              .onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(
                        height: 6,
                      ),
                      Text(
                        '\$${amount.toStringAsFixed(2)}',
                        style:
                            appFont.copyWith(
                          color: theme
                              .colorScheme
                              .primary,
                          fontSize: 28,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _balanceRow(
                  dialogContext,
                  AppText.get(
                    'current_balance',
                  ),
                  currentBalance,
                ),
                const SizedBox(height: 10),
                _balanceRow(
                  dialogContext,
                  AppText.get(
                    'remaining_balance',
                  ),
                  remainingBalance,
                  bold: true,
                ),
              ],
            ),
          ),
          actionsPadding:
              const EdgeInsets.fromLTRB(
            20,
            0,
            20,
            18,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop(false);
              },
              child: Text(
                AppText.get('cancel'),
                style: appFont,
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop(true);
              },
              icon: const Icon(
                Icons.check_rounded,
              ),
              label: Text(
                AppText.get('confirm'),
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
  // DIALOG INFO CARD
  // ============================================================

  Widget _dialogInfoCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String value,
    String? subtitle,
  }) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.35),
        borderRadius:
            BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            padding:
                const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: theme
                  .colorScheme
                  .secondary
                  .withValues(alpha: 0.12),
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 20,
              color:
                  theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: appFont.copyWith(
                    fontSize: 12,
                    color: theme
                        .colorScheme
                        .onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: appFont.copyWith(
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style:
                        appFont.copyWith(
                      fontSize: 12,
                      color: theme
                          .colorScheme
                          .onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BALANCE ROW
  // ============================================================

  Widget _balanceRow(
    BuildContext context,
    String title,
    double amount, {
    bool bold = false,
  }) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment:
          MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: appFont.copyWith(
            color: theme
                .colorScheme
                .onSurfaceVariant,
            fontWeight: bold
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),
        Text(
          '\$${amount.toStringAsFixed(2)}',
          style: appFont.copyWith(
            fontWeight: FontWeight.bold,
            color: bold
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // PASSWORD VERIFICATION
  // ============================================================

  Future<bool> _showPasswordDialog() async {
    final bool? result =
        await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const PasswordVerificationScreen(),
      ),
    );

    return result == true;
  }

  // ============================================================
  // COMPLETE TRANSFER
  // ============================================================

  Future<bool> _completeTransfer(
    double amount,
  ) async {
    final String senderId =
        UserService.currentUserId;

    final String receiverId =
        recipientId!;

    final String senderName =
        UserService.currentUserName;

    final String receiverName =
        recipientName ??
            AppText.get('unknown');

    // ----------------------------------------------------------
    // WALLET TRANSFER
    // ----------------------------------------------------------

    final bool success =
        await WalletService.sendMoney(
      senderId,
      receiverId,
      amount,
    );

    if (!success) {
      return false;
    }

    // ----------------------------------------------------------
    // SENDER TRANSACTION
    // ----------------------------------------------------------

    await TransactionService.addTransaction(
      userId: senderId,
      title: 'Sent to $receiverName',
      amount: -amount,
      type: 'Expense',
      method: 'E-Wallet Transfer',
      relatedUserId: receiverId,
    );

    // ----------------------------------------------------------
    // RECEIVER TRANSACTION
    // ----------------------------------------------------------

    await TransactionService.addTransaction(
      userId: receiverId,
      title: 'Received from $senderName',
      amount: amount,
      type: 'Income',
      method: 'E-Wallet Transfer',
      relatedUserId: senderId,
    );

    // ----------------------------------------------------------
    // SENDER NOTIFICATION
    // ----------------------------------------------------------

    debugPrint('ADDING SENDER NOTIFICATION');

    await NotificationService.addNotification(
      userId: senderId,
      type: 'sent',
      amount: amount,
      personName: receiverName,
    );

    debugPrint('ADDING RECEIVER NOTIFICATION');

    // ----------------------------------------------------------
    // RECEIVER NOTIFICATION
    // ----------------------------------------------------------

    await NotificationService.addNotification(
      userId: receiverId,
      type: 'received',
      amount: amount,
      personName: senderName,
    );

    // ----------------------------------------------------------
    // POP-UP
    // ----------------------------------------------------------

    if (mounted) {
      AppNotification.show(
        context: context,
        title: AppText.get(
          'money_sent',
        ),
        message: AppText.get(
          'money_sent_message',
        )
            .replaceAll(
              '{amount}',
              '\$${amount.toStringAsFixed(2)}',
            )
            .replaceAll(
              '{name}',
              receiverName,
            ),
        icon: Icons.send_rounded,
      );
    }

    // ----------------------------------------------------------
    // RESET
    // ----------------------------------------------------------

    amountController.clear();
    accountNumberController.clear();

    if (mounted) {
      setState(() {
        recipientId = null;
        recipientName = null;
        recipientAccountNumber = null;
      });
    }

    return true;
  }

  // ============================================================
  // TODAY SENT AMOUNT
  // ============================================================

  double _getTodaySentAmount() {
    double total = 0;

    final DateTime now =
        DateTime.now();

    for (final transaction
        in TransactionService.transactions) {
      if (transaction['userId'] !=
          UserService.currentUserId) {
        continue;
      }

      if (transaction['type'] !=
          'Expense') {
        continue;
      }

      final String title =
          transaction['title'].toString();

      if (!title.startsWith('Sent to')) {
        continue;
      }

      final dynamic date =
          transaction['date'];

      if (date is DateTime &&
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day) {
        final dynamic transactionAmount =
            transaction['amount'];

        if (transactionAmount is num) {
          total += transactionAmount
              .abs()
              .toDouble();
        }
      }
    }

    return total;
  }

  // ============================================================
  // INPUT DECORATION
  // ============================================================

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: cardColor,
      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(18),
        borderSide: BorderSide(
          color: Theme.of(context)
              .colorScheme
              .outline
              .withValues(alpha: 0.3),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(18),
        borderSide: BorderSide(
          color: Theme.of(context)
              .colorScheme
              .outline
              .withValues(alpha: 0.25),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(18),
        borderSide: BorderSide(
          color: primaryColor,
          width: 2,
        ),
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
      builder:
          (context, language, child) {
        final double balance = _balance;

        final double todaySent =
            _getTodaySentAmount();

        const double dailyLimit = 5000;

        final double remainingLimit =
            (dailyLimit - todaySent)
                .clamp(0, dailyLimit)
                .toDouble();

        final double progress =
            (todaySent / dailyLimit)
                .clamp(0.0, 1.0)
                .toDouble();

        return Scaffold(
          backgroundColor:
              backgroundColor,
          appBar: AppBar(
            title: Text(
              AppText.get('send_money'),
              style: appFont.copyWith(
                fontWeight:
                    FontWeight.bold,
              ),
            ),
            centerTitle: true,
            backgroundColor:
                Colors.transparent,
            elevation: 0,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.fromLTRB(
                20,
                8,
                20,
                30,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  // ==================================================
                  // HEADER CARD
                  // ==================================================

                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.all(22),
                    decoration:
                        BoxDecoration(
                      gradient:
                          LinearGradient(
                        colors: [
                          primaryColor,
                          secondaryColor,
                        ],
                        begin:
                            Alignment.topLeft,
                        end:
                            Alignment.bottomRight,
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        26,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor
                              .withValues(
                            alpha: 0.22,
                          ),
                          blurRadius: 20,
                          offset:
                              const Offset(
                            0,
                            10,
                          ),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding:
                              const EdgeInsets.all(
                            15,
                          ),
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
                            Icons.send_rounded,
                            color:
                                Colors.white,
                            size: 32,
                          ),
                        ),
                        const SizedBox(
                          width: 16,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Text(
                                AppText.get(
                                  'send_money',
                                ),
                                style:
                                    appFont.copyWith(
                                  color:
                                      Colors.white,
                                  fontSize: 22,
                                  fontWeight:
                                      FontWeight.bold,
                                ),
                              ),
                              const SizedBox(
                                height: 5,
                              ),
                              Text(
                                AppText.get(
                                  'select_recipient_first',
                                ),
                                maxLines: 2,
                                overflow:
                                    TextOverflow
                                        .ellipsis,
                                style:
                                    appFont.copyWith(
                                  color: Colors.white
                                      .withValues(
                                    alpha: 0.85,
                                  ),
                                  fontSize: 13,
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
                    padding:
                        const EdgeInsets.all(18),
                    decoration:
                        BoxDecoration(
                      color: cardColor,
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(
                            alpha:
                                Theme.of(context)
                                            .brightness ==
                                        Brightness.dark
                                    ? 0.08
                                    : 0.05,
                          ),
                          blurRadius: 14,
                          offset:
                              const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding:
                              const EdgeInsets.all(
                            12,
                          ),
                          decoration:
                              BoxDecoration(
                            color: Colors.green
                                .withValues(
                              alpha: 0.12,
                            ),
                            borderRadius:
                                BorderRadius.circular(
                              15,
                            ),
                          ),
                          child: const Icon(
                            Icons
                                .account_balance_wallet_rounded,
                            color:
                                Colors.green,
                            size: 26,
                          ),
                        ),
                        const SizedBox(
                          width: 14,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Text(
                                AppText.get(
                                  'current_balance',
                                ),
                                style:
                                    appFont.copyWith(
                                  color:
                                      secondaryTextColor,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(
                                height: 3,
                              ),
                              Text(
                                '\$${balance.toStringAsFixed(2)}',
                                style:
                                    appFont.copyWith(
                                  color: textColor,
                                  fontSize: 22,
                                  fontWeight:
                                      FontWeight.bold,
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
                  // RECIPIENT SECTION
                  // ==================================================

                  Text(
                    AppText.get(
                      'recipient',
                    ),
                    style:
                        appFont.copyWith(
                      color: textColor,
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.all(18),
                    decoration:
                        BoxDecoration(
                      color: cardColor,
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                      border: Border.all(
                        color: recipientId ==
                                null
                            ? Theme.of(context)
                                .colorScheme
                                .outline
                                .withValues(
                                  alpha: 0.2,
                                )
                            : primaryColor
                                .withValues(
                                  alpha: 0.4,
                                ),
                      ),
                    ),
                    child: recipientId ==
                            null
                        ? Column(
                            children: [
                              Container(
                                padding:
                                    const EdgeInsets
                                        .all(
                                  15,
                                ),
                                decoration:
                                    BoxDecoration(
                                  color:
                                      primaryColor
                                          .withValues(
                                    alpha:
                                        0.10,
                                  ),
                                  shape:
                                      BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons
                                      .person_outline_rounded,
                                  color:
                                      primaryColor,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(
                                height: 12,
                              ),
                              Text(
                                AppText.get(
                                  'no_recipient_selected',
                                ),
                                textAlign:
                                    TextAlign
                                        .center,
                                style:
                                    appFont.copyWith(
                                  color:
                                      secondaryTextColor,
                                  fontWeight:
                                      FontWeight.w500,
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration:
                                    BoxDecoration(
                                  gradient:
                                      LinearGradient(
                                    colors: [
                                      primaryColor,
                                      secondaryColor,
                                    ],
                                  ),
                                  shape:
                                      BoxShape
                                          .circle,
                                ),
                                child: const Icon(
                                  Icons.person_rounded,
                                  color:
                                      Colors.white,
                                ),
                              ),
                              const SizedBox(
                                width: 14,
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                  children: [
                                    Text(
                                      recipientName ??
                                          AppText.get(
                                            'unknown',
                                          ),
                                      maxLines: 1,
                                      overflow:
                                          TextOverflow
                                              .ellipsis,
                                      style:
                                          appFont.copyWith(
                                        color:
                                            textColor,
                                        fontSize:
                                            17,
                                        fontWeight:
                                            FontWeight
                                                .bold,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 5,
                                    ),
                                    Text(
                                      '${AppText.get('account')}: '
                                      '${recipientAccountNumber ?? ''}',
                                      style:
                                          appFont.copyWith(
                                        color:
                                            secondaryTextColor,
                                        fontSize:
                                            12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed:
                                    _isProcessing
                                        ? null
                                        : _clearRecipient,
                                icon: const Icon(
                                  Icons
                                      .close_rounded,
                                ),
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 12),

                  // ==================================================
                  // QR + FIND ACCOUNT
                  // ==================================================

                  Row(
                    children: [
                      Expanded(
                        child:
                            OutlinedButton.icon(
                          onPressed:
                              _isProcessing
                                  ? null
                                  : _scanQrCode,
                          icon: const Icon(
                            Icons
                                .qr_code_scanner_rounded,
                          ),
                          label: Text(
                            AppText.get(
                              'scan_qr_code',
                            ),
                            style:
                                appFont.copyWith(
                              fontWeight:
                                  FontWeight.w600,
                            ),
                          ),
                          style:
                              OutlinedButton.styleFrom(
                            minimumSize:
                                const Size(
                              0,
                              52,
                            ),
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                16,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      Expanded(
                        child:
                            OutlinedButton.icon(
                          onPressed:
                              _isProcessing
                                  ? null
                                  : _findAccount,
                          icon: const Icon(
                            Icons.search_rounded,
                          ),
                          label: Text(
                            AppText.get(
                              'find_account',
                            ),
                            style:
                                appFont.copyWith(
                              fontWeight:
                                  FontWeight.w600,
                            ),
                          ),
                          style:
                              OutlinedButton.styleFrom(
                            minimumSize:
                                const Size(
                              0,
                              52,
                            ),
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                16,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // ==================================================
                  // ACCOUNT NUMBER
                  // ==================================================

                  TextField(
                    controller:
                        accountNumberController,
                    enabled:
                        !_isProcessing,
                    keyboardType:
                        TextInputType.number,
                    style:
                        appFont.copyWith(
                      color: textColor,
                    ),
                    decoration:
                        _inputDecoration(
                      label:
                          AppText.get(
                        'account_number',
                      ),
                      hint:
                          AppText.get(
                        'enter_account_number',
                      ),
                      icon: Icons
                          .account_circle_rounded,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ==================================================
                  // AMOUNT SECTION
                  // ==================================================

                  Text(
                    AppText.get('amount'),
                    style:
                        appFont.copyWith(
                      color: textColor,
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Container(
                    padding:
                        const EdgeInsets.all(18),
                    decoration:
                        BoxDecoration(
                      color: cardColor,
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                    ),
                    child: TextField(
                      controller:
                          amountController,
                      enabled:
                          !_isProcessing,
                      keyboardType:
                          const TextInputType
                              .numberWithOptions(
                        decimal: true,
                      ),
                      style:
                          appFont.copyWith(
                        color: textColor,
                        fontSize: 26,
                        fontWeight:
                            FontWeight.bold,
                      ),
                      decoration:
                          InputDecoration(
                        prefixText: '\$ ',
                        prefixStyle:
                            appFont.copyWith(
                          color:
                              primaryColor,
                          fontSize: 26,
                          fontWeight:
                              FontWeight.bold,
                        ),
                        hintText:
                            AppText.get(
                          'enter_amount',
                        ),
                        hintStyle:
                            appFont.copyWith(
                          color:
                              secondaryTextColor,
                          fontSize: 17,
                          fontWeight:
                              FontWeight.normal,
                        ),
                        border:
                            InputBorder.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color:
                            secondaryTextColor,
                      ),
                      const SizedBox(
                        width: 6,
                      ),
                      Expanded(
                        child: Text(
                          '${AppText.get('minimum')} \$1.00 • '
                          '${AppText.get('maximum')} \$5,000.00',
                          style:
                              appFont.copyWith(
                            color:
                                secondaryTextColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // ==================================================
                  // DAILY LIMIT CARD
                  // ==================================================

                  Container(
                    padding:
                        const EdgeInsets.all(18),
                    decoration:
                        BoxDecoration(
                      color: cardColor,
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                      border: Border.all(
                        color: primaryColor
                            .withValues(
                          alpha: 0.15,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              padding:
                                  const EdgeInsets
                                      .all(
                                10,
                              ),
                              decoration:
                                  BoxDecoration(
                                color: Colors.orange
                                    .withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  13,
                                ),
                              ),
                              child: const Icon(
                                Icons
                                    .speed_rounded,
                                color:
                                    Colors.orange,
                              ),
                            ),
                            const SizedBox(
                              width: 12,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment
                                        .start,
                                children: [
                                  Text(
                                    AppText.get(
                                      'daily_limit',
                                    ),
                                    style:
                                        appFont.copyWith(
                                      color:
                                          textColor,
                                      fontWeight:
                                          FontWeight
                                              .bold,
                                    ),
                                  ),
                                  const SizedBox(
                                    height: 3,
                                  ),
                                  Text(
                                    '\$${remainingLimit.toStringAsFixed(2)} '
                                    '${AppText.get('remaining')}',
                                    style:
                                        appFont.copyWith(
                                      color:
                                          secondaryTextColor,
                                      fontSize:
                                          12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '\$${todaySent.toStringAsFixed(0)} / \$5,000',
                              style:
                                  appFont.copyWith(
                                color:
                                    primaryColor,
                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(
                          height: 14,
                        ),
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(
                            10,
                          ),
                          child:
                              LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor:
                                Theme.of(
                              context,
                            )
                                    .colorScheme
                                    .outline
                                    .withValues(
                                  alpha: 0.12,
                                ),
                            valueColor:
                                AlwaysStoppedAnimation<
                                    Color>(
                              primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ==================================================
                  // SEND BUTTON
                  // ==================================================

                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed:
                          _isProcessing
                              ? null
                              : sendMoney,
                      style:
                          ElevatedButton.styleFrom(
                        elevation: 0,
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(
                            18,
                          ),
                        ),
                        backgroundColor:
                            primaryColor,
                      ),
                      child:
                          _isProcessing
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth:
                                        2.5,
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
                                          .send_rounded,
                                      color:
                                          Colors.white,
                                    ),
                                    const SizedBox(
                                      width: 10,
                                    ),
                                    Text(
                                      AppText.get(
                                        'send_money',
                                      ),
                                      style:
                                          appFont.copyWith(
                                        color:
                                            Colors.white,
                                        fontSize:
                                            17,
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
          ),
        );
      },
    );
  }
}

// ==================================================================
// PASSWORD VERIFICATION SCREEN
// ==================================================================

class PasswordVerificationScreen
    extends StatefulWidget {
  const PasswordVerificationScreen({
    super.key,
  });

  @override
  State<PasswordVerificationScreen>
      createState() =>
          _PasswordVerificationScreenState();
}

class _PasswordVerificationScreenState
    extends State<PasswordVerificationScreen> {
  final TextEditingController
      passwordController =
      TextEditingController();

  bool hidePassword = true;
  bool _isVerifying = false;

  // ============================================================
  // FONT
  // ============================================================

  TextStyle get appFont {
    final language =
        LanguageService.languageNotifier.value;

    switch (language) {
      case 'Khmer':
        return const TextStyle(
          fontFamily: 'NotoSansKhmer',
        );

      case 'Chinese':
        return const TextStyle(
          fontFamily: 'NotoSansSC',
        );

      default:
        return const TextStyle(
          fontFamily: 'NotoSans',
        );
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // VERIFY
  // ============================================================

  void _verify() {
    if (_isVerifying) {
      return;
    }

    final String password =
        passwordController.text.trim();

    if (password.isEmpty) {
      _showMessage(
        AppText.get('enter_password'),
      );
      return;
    }

    setState(() {
      _isVerifying = true;
    });

    final bool valid =
        UserService.verifyPassword(
      password,
    );

    if (!mounted) {
      return;
    }

    if (!valid) {
      setState(() {
        _isVerifying = false;
      });

      _showMessage(
        AppText.get(
          'incorrect_password',
        ),
      );

      return;
    }

    Navigator.of(context).pop(true);
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior:
              SnackBarBehavior.floating,
          margin:
              const EdgeInsets.all(16),
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
          ),
          content: Text(
            message,
            style: appFont,
          ),
        ),
      );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme =
        Theme.of(context);

    final Color primary =
        theme.colorScheme.primary;

    final Color background =
        theme.brightness ==
                Brightness.dark
            ? const Color(0xFF0F172A)
            : const Color(0xFFF5F7FB);

    return Scaffold(
      backgroundColor:
          background,

      appBar: AppBar(
        title: Text(
          AppText.get(
            'verify_transfer',
          ),
          style: appFont.copyWith(
            fontWeight:
                FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor:
            Colors.transparent,
        elevation: 0,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 25),

              // ==================================================
              // SECURITY ICON
              // ==================================================

              Container(
                width: 100,
                height: 100,
                decoration:
                    BoxDecoration(
                  gradient:
                      LinearGradient(
                    colors: [
                      primary,
                      theme
                          .colorScheme
                          .secondary,
                    ],
                    begin:
                        Alignment.topLeft,
                    end:
                        Alignment.bottomRight,
                  ),
                  shape:
                      BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: primary
                          .withValues(
                        alpha: 0.22,
                      ),
                      blurRadius: 25,
                      offset:
                          const Offset(
                        0,
                        10,
                      ),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color:
                      Colors.white,
                  size: 46,
                ),
              ),

              const SizedBox(height: 25),

              // ==================================================
              // TITLE
              // ==================================================

              Text(
                AppText.get(
                  'enter_password',
                ),
                textAlign:
                    TextAlign.center,
                style:
                    appFont.copyWith(
                  color:
                      theme.colorScheme
                          .onSurface,
                  fontSize: 24,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                AppText.get(
                  'password_required_transfer',
                ),
                textAlign:
                    TextAlign.center,
                style:
                    appFont.copyWith(
                  color: theme
                      .colorScheme
                      .onSurfaceVariant,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 30),

              // ==================================================
              // PASSWORD CARD
              // ==================================================

              Container(
                padding:
                    const EdgeInsets.all(20),
                decoration:
                    BoxDecoration(
                  color:
                      theme.colorScheme
                          .surface,
                  borderRadius:
                      BorderRadius.circular(
                    22,
                  ),
                ),
                child: TextField(
                  controller:
                      passwordController,
                  enabled:
                      !_isVerifying,
                  obscureText:
                      hidePassword,
                  keyboardType:
                      TextInputType.number,
                  style:
                      appFont.copyWith(
                    color: theme
                        .colorScheme
                        .onSurface,
                  ),
                  onSubmitted: (_) {
                    _verify();
                  },
                  decoration:
                      InputDecoration(
                    labelText:
                        AppText.get(
                      'password',
                    ),
                    hintText:
                        AppText.get(
                      'enter_password',
                    ),
                    prefixIcon:
                        const Icon(
                      Icons
                          .lock_outline_rounded,
                    ),
                    filled: true,
                    fillColor:
                        background,
                    border:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                        17,
                      ),
                    ),
                    focusedBorder:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                        17,
                      ),
                      borderSide:
                          BorderSide(
                        color: primary,
                        width: 2,
                      ),
                    ),
                    suffixIcon:
                        IconButton(
                      icon: Icon(
                        hidePassword
                            ? Icons
                                .visibility_rounded
                            : Icons
                                .visibility_off_rounded,
                      ),
                      onPressed:
                          _isVerifying
                              ? null
                              : () {
                                  setState(() {
                                    hidePassword =
                                        !hidePassword;
                                  });
                                },
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ==================================================
              // VERIFY BUTTON
              // ==================================================

              SizedBox(
                width: double.infinity,
                height: 56,
                child:
                    ElevatedButton.icon(
                  onPressed:
                      _isVerifying
                          ? null
                          : _verify,
                  icon:
                      _isVerifying
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child:
                                  CircularProgressIndicator(
                                strokeWidth:
                                    2.5,
                                color:
                                    Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons
                                  .verified_user_rounded,
                              color:
                                  Colors.white,
                            ),
                  label: Text(
                    AppText.get(
                      'verify_and_send',
                    ),
                    style:
                        appFont.copyWith(
                      color:
                          Colors.white,
                      fontSize: 16,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        primary,
                    elevation: 0,
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        18,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              TextButton(
                onPressed:
                    _isVerifying
                        ? null
                        : () {
                            Navigator.of(
                              context,
                            ).pop(false);
                          },
                child: Text(
                  AppText.get('cancel'),
                  style:
                      appFont.copyWith(
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}