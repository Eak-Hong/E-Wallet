import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../services/wallet_service.dart';
import '../services/transaction_service.dart';
import '../services/user_service.dart';
import '../services/notification_service.dart';
import '../services/app_notification.dart';
import '../services/language_service.dart';
import '../services/app_text.dart';
import '../services/transfer_pin_service.dart';

import 'set_transfer_pin_screen.dart';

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
  bool _isFindingAccount = false;

  Timer? _accountSearchTimer;

  double _balance = 0.0;

    static const double _minimumTransfer = 1.0;
    static const double _maximumTransfer = 50000.0;
    static const double _dailyTransferLimit = 50000.0;

    double _todaySentAmount = 0.0;

  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController amountController = TextEditingController();

  final TextEditingController accountNumberController =
      TextEditingController();

  // ============================================================
  // FONT
  // ============================================================

  TextStyle get appFont {
    final language = LanguageService.languageNotifier.value;

    switch (language) {
      case 'Khmer':
        return const TextStyle(fontFamily: 'NotoSansKhmer');

      case 'Chinese':
        return const TextStyle(fontFamily: 'NotoSansSC');

      default:
        return const TextStyle(fontFamily: 'NotoSans');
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
    recipientAccountNumber = widget.initialAccountNumber;

    // If a recipient/account number was passed from another screen,
    // show it in the account number field.
    if (widget.initialAccountNumber != null &&
        widget.initialAccountNumber!.trim().isNotEmpty) {
      accountNumberController.text = widget.initialAccountNumber!.trim();
    }

    _loadBalance();
    _loadTodaySentAmount();
  }

  Future<void> _loadBalance() async {
    final double balance = await WalletService.getBalance(
      UserService.currentUserId,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _balance = balance;
    });
  }

    Future<void> _loadTodaySentAmount() async {
      final String userId = UserService.currentUserId;

      if (userId.isEmpty) return;

      try {
        final DateTime cambodiaNow =
            DateTime.now().toUtc().add(const Duration(hours: 7));

        final DateTime startUtc = DateTime.utc(
          cambodiaNow.year,
          cambodiaNow.month,
          cambodiaNow.day,
        ).subtract(const Duration(hours: 7));

        final DateTime endUtc =
            startUtc.add(const Duration(days: 1));

        final snapshot = await FirebaseFirestore.instance
            .collection('transactions')
            .where('userId', isEqualTo: userId)
            .where(
              'date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startUtc),
            )
            .where(
              'date',
              isLessThan: Timestamp.fromDate(endUtc),
            )
            .get();

        double total = 0.0;

        for (final doc in snapshot.docs) {
          final data = doc.data();

          if ((data['status'] ?? '').toString().toLowerCase() !=
              'completed') {
            continue;
          }

          if (data['type'] != 'Expense') continue;

          final String title = (data['title'] ?? '').toString();

          // Only outgoing transfers count toward the transfer limit.
          if (!title.startsWith('Sent to')) continue;

          final amount = data['amount'];

          if (amount is num) {
            total += amount.abs().toDouble();
          }
        }

        if (!mounted) return;

        setState(() {
          _todaySentAmount = total;
        });
      } catch (e) {
        debugPrint('LOAD TODAY SENT AMOUNT ERROR: $e');
      }
    }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _accountSearchTimer?.cancel();

    amountController.dispose();
    accountNumberController.dispose();

    super.dispose();
  }

  // ============================================================
  // COLORS
  // ============================================================

  Color get backgroundColor {
    return Theme.of(context).brightness == Brightness.dark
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
    return Theme.of(context).colorScheme.onSurfaceVariant;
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

  void _selectRecipient(Map<String, String> account) {
    final String? userId = account['userId'];

    if (userId == null || userId.trim().isEmpty) {
      _showMessage(AppText.get('invalid_recipient'));
      return;
    }

    if (userId == UserService.currentUserId) {
      _showMessage(AppText.get('cannot_send_self'));
      return;
    }

    setState(() {
      recipientId = userId;
      recipientName = account['name'];
      recipientAccountNumber = account['accountNumber'];
    });

    final String name =
        account['name'] ?? AppText.get('unknown');

    _showMessage(
      AppText.get('recipient_selected').replaceAll(
        '{name}',
        name,
      ),
    );
  }

  // ============================================================
  // ACCOUNT NUMBER CHANGED
  // ============================================================

  void _onAccountNumberChanged(String value) {
    _accountSearchTimer?.cancel();

    final String accountNumber = value.trim();

    // Clear the currently selected recipient when the
    // account number is changed.
    if (recipientId != null ||
        recipientName != null ||
        recipientAccountNumber != null) {
      setState(() {
        recipientId = null;
        recipientName = null;
        recipientAccountNumber = null;
      });
    }

    if (accountNumber.isEmpty) {
      return;
    }

    // Wait until the user stops typing before searching Firestore.
    _accountSearchTimer = Timer(
      const Duration(milliseconds: 500),
      () {
        _findAccountAutomatically(accountNumber);
      },
    );
  }

  // ============================================================
  // AUTO FIND ACCOUNT
  // ============================================================

  Future<void> _findAccountAutomatically(
    String accountNumber,
  ) async {
    if (_isProcessing || _isFindingAccount) {
      return;
    }

    final int? accountNumberInt =
        int.tryParse(accountNumber);

    if (accountNumberInt == null) {
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isFindingAccount = true;
    });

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

      // Make sure the user has not changed the account
      // number while Firestore was searching.
      if (accountNumberController.text.trim() !=
          accountNumber) {
        return;
      }

      if (result.docs.isEmpty) {
        return;
      }

      final DocumentSnapshot<Map<String, dynamic>> userDoc =
          result.docs.first;

      final Map<String, dynamic> data =
          userDoc.data() ?? {};

      final String userId = userDoc.id;

      // Prevent sending money to yourself.
      if (userId == UserService.currentUserId) {
        setState(() {
          recipientId = null;
          recipientName = null;
          recipientAccountNumber = null;
        });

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
      debugPrint(
        'AUTO FIND ACCOUNT ERROR: $e',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isFindingAccount = false;
        });
      }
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
  // CHECK TRANSFER PIN
  // ============================================================

  Future<bool> _ensureTransferPin() async {
    final String userId =
        UserService.currentUserId;

    final bool hasPin =
        await TransferPinService.hasTransferPin(
      userId,
    );

    if (!mounted) {
      return false;
    }

    if (hasPin) {
      return true;
    }

    // ----------------------------------------------------------
    // OLD USER WITHOUT TRANSFER PIN
    // ----------------------------------------------------------

    final bool? shouldSetPin =
        await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(
                    alpha: 0.12,
                  ),
                  borderRadius:
                      BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppText.get(
                    'transfer_pin_required',
                  ),
                  style: appFont.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            AppText.get(
              'create_transfer_pin_required_message',
            ),
            style: appFont.copyWith(
              color: secondaryTextColor,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext)
                    .pop(false);
              },
              child: Text(
                AppText.get('cancel'),
                style: appFont,
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext)
                    .pop(true);
              },
              child: Text(
                AppText.get(
                  'set_transfer_pin',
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

    if (!mounted || shouldSetPin != true) {
      return false;
    }

    // ----------------------------------------------------------
    // OPEN SET PIN SCREEN
    // ----------------------------------------------------------

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            SetTransferPinScreen(
          userId: userId,
        ),
      ),
    );

    if (!mounted) {
      return false;
    }

    // User needs to try the transfer again after
    // creating the PIN.
    return false;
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

      if (amount < _minimumTransfer) {
        _showMessage(AppText.get('minimum_transfer'));
        return;
      }

      if (amount > _maximumTransfer) {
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
        AppText.get(
          'insufficient_balance',
        ).replaceAll(
          '{amount}',
          '\$${currentBalance.toStringAsFixed(2)}',
        ),
      );
      return;
    }

    // ----------------------------------------------------------
    // DAILY TRANSFER LIMIT
    // ----------------------------------------------------------

    await _loadTodaySentAmount();

    if (!mounted) return;

    final double remainingDailyLimit =
        (_dailyTransferLimit - _todaySentAmount)
            .clamp(0.0, _dailyTransferLimit)
            .toDouble();

      if (amount > remainingDailyLimit) {
        _showMessage(
          AppText.get('daily_send_limit').replaceAll(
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
    // TRANSFER PIN CHECK
    // ----------------------------------------------------------

    final bool pinAvailable =
        await _ensureTransferPin();

    if (!mounted) {
      return;
    }

    if (!pinAvailable) {
      setState(() {
        _isProcessing = false;
      });
      return;
    }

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
    // TRANSFER PIN VERIFICATION
    // ----------------------------------------------------------

    final bool pinVerified =
        await _showTransferPinDialog();

    if (!mounted) {
      return;
    }

    if (!pinVerified) {
      setState(() {
        _isProcessing = false;
      });
      return;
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

    await _loadBalance();
    await _loadTodaySentAmount();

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

    await _loadBalance();
    await _loadTodaySentAmount();
  }

  // ============================================================
  // TRANSFER PIN DIALOG
  // ============================================================

  Future<bool> _showTransferPinDialog() async {
    final TextEditingController pinController =
        TextEditingController();

    bool isVerifying = false;

    final bool? result =
        await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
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
                pinController.text =
                    pinController.text.substring(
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

              final String pin =
                  pinController.text.trim();

              if (pin.length != 6) {
                ScaffoldMessenger.of(
                  dialogContext,
                ).hideCurrentSnackBar();

                ScaffoldMessenger.of(
                  dialogContext,
                ).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppText.get(
                        'enter_all_6_digits',
                      ),
                      style: appFont,
                    ),
                    behavior:
                        SnackBarBehavior.floating,
                  ),
                );

                return;
              }

              setDialogState(() {
                isVerifying = true;
              });

              final bool valid =
                  await TransferPinService
                      .verifyTransferPin(
                userId:
                    UserService.currentUserId,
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

                ScaffoldMessenger.of(
                  dialogContext,
                ).hideCurrentSnackBar();

                ScaffoldMessenger.of(
                  dialogContext,
                ).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppText.get(
                        'incorrect_transfer_pin',
                      ),
                      style: appFont,
                    ),
                    behavior:
                        SnackBarBehavior.floating,
                  ),
                );

                return;
              }

              Navigator.of(
                dialogContext,
              ).pop(true);
            }

            // ====================================================
            // PIN CIRCLES
            // ====================================================

            Widget buildPinCircles() {
              final int pinLength =
                  pinController.text.length;

              return Row(
                mainAxisAlignment:
                    MainAxisAlignment.center,
                children: List.generate(
                  6,
                  (index) {
                    final bool filled =
                        index < pinLength;

                    return AnimatedContainer(
                      duration:
                          const Duration(
                        milliseconds: 160,
                      ),
                      curve: Curves.easeOut,
                      width: 18,
                      height: 18,
                      margin:
                          const EdgeInsets.symmetric(
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? primaryColor
                            : Colors.white,
                        border: Border.all(
                          color: filled
                              ? primaryColor
                              : Colors.grey
                                  .withValues(
                                  alpha: 0.45,
                                ),
                          width: 1.5,
                        ),
                        boxShadow: filled
                            ? [
                                BoxShadow(
                                  color:
                                      primaryColor
                                          .withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                    );
                  },
                ),
              );
            }

            // ====================================================
            // NUMBER BUTTON
            // ====================================================

            Widget numberButton(
              String number,
            ) {
              return SizedBox(
                width: 72,
                height: 58,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius:
                        BorderRadius.circular(
                      18,
                    ),
                    onTap: isVerifying
                        ? null
                        : () {
                            addDigit(number);
                          },
                    child: Center(
                      child: Text(
                        number,
                        style:
                            appFont.copyWith(
                          fontSize: 24,
                          fontWeight:
                              FontWeight.w600,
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
                    borderRadius:
                        BorderRadius.circular(
                      18,
                    ),
                    onTap: isVerifying
                        ? null
                        : deleteDigit,
                    child: Center(
                      child: Icon(
                        Icons
                            .backspace_outlined,
                        size: 24,
                        color: pinController
                                .text.isEmpty
                            ? secondaryTextColor
                                .withValues(
                                alpha: 0.35,
                              )
                            : textColor,
                      ),
                    ),
                  ),
                ),
              );
            }

            return Dialog(
              backgroundColor:
                  Colors.transparent,
              insetPadding:
                  const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.fromLTRB(
                  24,
                  28,
                  24,
                  24,
                ),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius:
                      BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(
                        alpha: 0.18,
                      ),
                      blurRadius: 30,
                      offset:
                          const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    // ==================================================
                    // ICON
                    // ==================================================

                    Container(
                      width: 64,
                      height: 64,
                      decoration:
                          BoxDecoration(
                        color: primaryColor
                            .withValues(
                          alpha: 0.10,
                        ),
                        shape:
                            BoxShape.circle,
                      ),
                      child: Icon(
                        Icons
                            .lock_outline_rounded,
                        size: 32,
                        color:
                            primaryColor,
                      ),
                    ),

                    const SizedBox(
                      height: 18,
                    ),

                    // ==================================================
                    // TITLE
                    // ==================================================

                    Text(
                      AppText.get(
                        'enter_transfer_pin',
                      ),
                      textAlign:
                          TextAlign.center,
                      style:
                          appFont.copyWith(
                        fontSize: 22,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            textColor,
                      ),
                    ),

                    const SizedBox(
                      height: 7,
                    ),

                    Text(
                      AppText.get(
                        'enter_transfer_pin_description',
                      ),
                      textAlign:
                          TextAlign.center,
                      style:
                          appFont.copyWith(
                        fontSize: 13,
                        color:
                            secondaryTextColor,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(
                      height: 28,
                    ),

                    // ==================================================
                    // PIN CIRCLES
                    // ==================================================

                    buildPinCircles(),

                    const SizedBox(
                      height: 28,
                    ),

                    // ==================================================
                    // NUMBER PAD
                    // ==================================================

                    Column(
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment
                                  .spaceEvenly,
                          children: [
                            numberButton('1'),
                            numberButton('2'),
                            numberButton('3'),
                          ],
                        ),

                        const SizedBox(
                          height: 6,
                        ),

                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment
                                  .spaceEvenly,
                          children: [
                            numberButton('4'),
                            numberButton('5'),
                            numberButton('6'),
                          ],
                        ),

                        const SizedBox(
                          height: 6,
                        ),

                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment
                                  .spaceEvenly,
                          children: [
                            numberButton('7'),
                            numberButton('8'),
                            numberButton('9'),
                          ],
                        ),

                        const SizedBox(
                          height: 6,
                        ),

                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment
                                  .spaceEvenly,
                          children: [
                            const SizedBox(
                              width: 72,
                              height: 58,
                            ),
                            numberButton('0'),
                            deleteButton(),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 24,
                    ),

                    // ==================================================
                    // BUTTONS
                    // ==================================================

                    Row(
                      children: [
                        Expanded(
                          child:
                              OutlinedButton(
                            onPressed:
                                isVerifying
                                    ? null
                                    : () {
                                        Navigator.of(
                                          dialogContext,
                                        ).pop(
                                          false,
                                        );
                                      },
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
                            child: Text(
                              AppText.get(
                                'cancel',
                              ),
                              style:
                                  appFont.copyWith(
                                fontWeight:
                                    FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 12,
                        ),
                        Expanded(
                          child:
                              ElevatedButton(
                            onPressed:
                                isVerifying ||
                                        pinController
                                                .text
                                                .length !=
                                            6
                                    ? null
                                    : verifyPin,
                            style:
                                ElevatedButton.styleFrom(
                              minimumSize:
                                  const Size(
                                0,
                                52,
                              ),
                              backgroundColor:
                                  primaryColor,
                              foregroundColor:
                                  Colors.white,
                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  16,
                                ),
                              ),
                            ),
                            child:
                                isVerifying
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child:
                                            CircularProgressIndicator(
                                          strokeWidth:
                                              2.5,
                                          color:
                                              Colors.white,
                                        ),
                                      )
                                    : Text(
                                        AppText.get(
                                          'verify_pin',
                                        ),
                                        style:
                                            appFont.copyWith(
                                          fontWeight:
                                              FontWeight.bold,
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
                      .colorScheme.primary
                      .withValues(
                    alpha: 0.12,
                  ),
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
                    fontWeight:
                        FontWeight.bold,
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
                const SizedBox(
                  height: 12,
                ),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme
                        .colorScheme.primary
                        .withValues(
                      alpha: 0.08,
                    ),
                    borderRadius:
                        BorderRadius.circular(
                      18,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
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
                const SizedBox(
                  height: 16,
                ),
                _balanceRow(
                  dialogContext,
                  AppText.get(
                    'current_balance',
                  ),
                  currentBalance,
                ),
                const SizedBox(
                  height: 10,
                ),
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
                  fontWeight:
                      FontWeight.bold,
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
    final theme =
        Theme.of(context);

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme
            .colorScheme
            .surfaceContainerHighest
            .withValues(
          alpha: 0.35,
        ),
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
                  .colorScheme.secondary
                  .withValues(
                alpha: 0.12,
              ),
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 20,
              color: theme
                  .colorScheme.secondary,
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:
                      appFont.copyWith(
                    fontSize: 12,
                    color: theme
                        .colorScheme
                        .onSurfaceVariant,
                  ),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  value,
                  style:
                      appFont.copyWith(
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(
                    height: 3,
                  ),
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
    final theme =
        Theme.of(context);

    return Row(
      mainAxisAlignment:
          MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style:
              appFont.copyWith(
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
          style:
              appFont.copyWith(
            fontWeight:
                FontWeight.bold,
            color: bold
                ? theme
                    .colorScheme
                    .primary
                : theme
                    .colorScheme
                    .onSurface,
          ),
        ),
      ],
    );
  }

    // ============================================================
    // SEND ONESIGNAL TRANSFER NOTIFICATION
    // ============================================================

    Future<void> _sendOneSignalTransferNotification({
      required String receiverId,
      required String senderName,
      required double amount,
    }) async {
      try {
        final User? user =
            FirebaseAuth.instance.currentUser;

        if (user == null) {
          debugPrint(
            'OneSignal notification skipped: user not logged in.',
          );
          return;
        }

          final String? idToken =
              await user.getIdToken();
            

        if (idToken == null || idToken.isEmpty) {
          debugPrint(
            'OneSignal notification skipped: Firebase ID token missing.',
          );
          return;
        }

        final response = await http.post(
          Uri.parse(
            'https://ewallet-onesignal-backend.onrender.com/send-transfer-notification',
          ),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode({
            'receiverId': receiverId,
            'amount': amount,
            'senderName': senderName,
          }),
        );

        debugPrint(
          'OneSignal backend response: '
          '${response.statusCode} ${response.body}',
        );
      } catch (e) {
        debugPrint(
          'OneSignal transfer notification error: $e',
        );
      }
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

    await TransactionService
        .addTransaction(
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

    await TransactionService
        .addTransaction(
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

    debugPrint(
      'ADDING SENDER NOTIFICATION',
    );

    await NotificationService
        .addNotification(
      userId: senderId,
      type: 'sent',
      amount: amount,
      personName: receiverName,
    );

    // ----------------------------------------------------------
    // RECEIVER NOTIFICATION
    // ----------------------------------------------------------

    debugPrint(
      'ADDING RECEIVER NOTIFICATION',
    );

    await NotificationService
        .addNotification(
      userId: receiverId,
      type: 'received',
      amount: amount,
      personName: senderName,
    );

    await _sendOneSignalTransferNotification(
      receiverId: receiverId,
      senderName: senderName,
      amount: amount,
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
              .withValues(
            alpha: 0.3,
          ),
        ),
      ),
      enabledBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(18),
        borderSide: BorderSide(
          color: Theme.of(context)
              .colorScheme
              .outline
              .withValues(
            alpha: 0.25,
          ),
        ),
      ),
      focusedBorder:
          OutlineInputBorder(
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
      builder: (
        context,
        language,
        child,
      ) {
        final double balance =
            _balance;

        final double todaySent = _todaySentAmount;

        const double dailyLimit = _dailyTransferLimit;

        final double remainingLimit =
            (dailyLimit - todaySent)
                .clamp(0.0, dailyLimit)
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
              AppText.get(
                'send_money',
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
            child:
                SingleChildScrollView(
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
                    width:
                        double.infinity,
                    padding:
                        const EdgeInsets.all(
                      22,
                    ),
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
                        end: Alignment
                            .bottomRight,
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        26,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              primaryColor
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
                              const EdgeInsets
                                  .all(
                            15,
                          ),
                          decoration:
                              BoxDecoration(
                            color: Colors
                                .white
                                .withValues(
                              alpha: 0.18,
                            ),
                            borderRadius:
                                BorderRadius
                                    .circular(
                              18,
                            ),
                          ),
                          child: const Icon(
                            Icons
                                .send_rounded,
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
                                style: appFont
                                    .copyWith(
                                  color: Colors
                                      .white,
                                  fontSize: 22,
                                  fontWeight:
                                      FontWeight
                                          .bold,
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
                                style: appFont
                                    .copyWith(
                                  color: Colors
                                      .white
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

                  const SizedBox(
                    height: 22,
                  ),

                  // ==================================================
                  // BALANCE CARD
                  // ==================================================

                  Container(
                    padding:
                        const EdgeInsets.all(
                      18,
                    ),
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
                            alpha: Theme.of(
                                      context,
                                    ).brightness ==
                                    Brightness
                                        .dark
                                ? 0.08
                                : 0.05,
                          ),
                          blurRadius: 14,
                          offset:
                              const Offset(
                            0,
                            5,
                          ),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding:
                              const EdgeInsets
                                  .all(
                            12,
                          ),
                          decoration:
                              BoxDecoration(
                            color: Colors
                                .green
                                .withValues(
                              alpha: 0.12,
                            ),
                            borderRadius:
                                BorderRadius
                                    .circular(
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
                                style: appFont
                                    .copyWith(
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
                                style: appFont
                                    .copyWith(
                                  color:
                                      textColor,
                                  fontSize: 22,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(
                    height: 18,
                  ),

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

                  const SizedBox(
                    height: 10,
                  ),

                  Container(
                    width:
                        double.infinity,
                    padding:
                        const EdgeInsets.all(
                      18,
                    ),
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
                            ? Theme.of(
                                context,
                              )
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
                                      BoxShape
                                          .circle,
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
                                style: appFont
                                    .copyWith(
                                  color:
                                      secondaryTextColor,
                                  fontWeight:
                                      FontWeight
                                          .w500,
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
                                child:
                                    const Icon(
                                  Icons
                                      .person_rounded,
                                  color:
                                      Colors.white,
                                ),
                              ),
                              const SizedBox(
                                width: 14,
                              ),
                              Expanded(
                                child:
                                    Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                  children: [
                                    Text(
                                      recipientName ??
                                          AppText.get(
                                            'unknown',
                                          ),
                                      maxLines:
                                          1,
                                      overflow:
                                          TextOverflow
                                              .ellipsis,
                                      style: appFont
                                          .copyWith(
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
                                      style: appFont
                                          .copyWith(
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
                                icon:
                                    const Icon(
                                  Icons
                                      .close_rounded,
                                ),
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(
                    height: 12,
                  ),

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
                    onChanged:
                        _onAccountNumberChanged,
                    decoration:
                        _inputDecoration(
                      label: AppText.get(
                        'account_number',
                      ),
                      hint: AppText.get(
                        'enter_account_number',
                      ),
                      icon: Icons
                          .account_circle_rounded,
                    ).copyWith(
                      suffixIcon:
                          _isFindingAccount
                              ? const Padding(
                                  padding:
                                      EdgeInsets
                                          .all(
                                    14,
                                  ),
                                  child:
                                      SizedBox(
                                    width: 20,
                                    height: 20,
                                    child:
                                        CircularProgressIndicator(
                                      strokeWidth:
                                          2,
                                    ),
                                  ),
                                )
                              : null,
                    ),
                  ),

                  const SizedBox(
                    height: 24,
                  ),

                  // ==================================================
                  // AMOUNT SECTION
                  // ==================================================

                  Text(
                    AppText.get(
                      'amount',
                    ),
                    style:
                        appFont.copyWith(
                      color: textColor,
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(
                    height: 10,
                  ),

                  Container(
                    padding:
                        const EdgeInsets.all(
                      18,
                    ),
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
                              FontWeight
                                  .normal,
                        ),
                        border:
                            InputBorder.none,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 10,
                  ),

                  Row(
                    children: [
                      Icon(
                        Icons
                            .info_outline_rounded,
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
                          '${AppText.get('maximum')} \$50,000.00',
                          style: appFont
                              .copyWith(
                            color:
                                secondaryTextColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: 22,
                  ),

                  // ==================================================
                  // DAILY LIMIT CARD
                  // ==================================================

                  Container(
                    padding:
                        const EdgeInsets.all(
                      18,
                    ),
                    decoration:
                        BoxDecoration(
                      color: cardColor,
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                      border: Border.all(
                        color:
                            primaryColor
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
                                color: Colors
                                    .orange
                                    .withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  13,
                                ),
                              ),
                              child:
                                  const Icon(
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
                                    style: appFont
                                        .copyWith(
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
                                    style: appFont
                                        .copyWith(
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
                              '\$${todaySent.toStringAsFixed(2)} / \$50,000',
                              style: appFont
                                  .copyWith(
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
                              BorderRadius
                                  .circular(
                            10,
                          ),
                          child:
                              LinearProgressIndicator(
                            value:
                                progress,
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

                  const SizedBox(
                    height: 24,
                  ),

                  // ==================================================
                  // SEND BUTTON
                  // ==================================================

                  SizedBox(
                    width:
                        double.infinity,
                    height: 58,
                    child:
                        ElevatedButton(
                      onPressed:
                          _isProcessing
                              ? null
                              : sendMoney,
                      style:
                          ElevatedButton
                              .styleFrom(
                        elevation: 0,
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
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
                                        Colors
                                            .white,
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
                                      color: Colors
                                          .white,
                                    ),
                                    const SizedBox(
                                      width: 10,
                                    ),
                                    Text(
                                      AppText.get(
                                        'send_money',
                                      ),
                                      style: appFont
                                          .copyWith(
                                        color: Colors
                                            .white,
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
