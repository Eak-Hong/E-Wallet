import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/boss_request_service.dart';
import '../services/user_service.dart';
import '../services/wallet_service.dart';
import '../services/transfer_pin_service.dart';
import '../widgets/transaction_animation_dialog.dart';

import 'set_transfer_pin_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:async';
import '../services/onesignal_payment_service.dart';

class BusinessPaymentScreen extends StatefulWidget {
  final String businessId;
  final String staffId;
  final String businessName;
  final String staffName;

  const BusinessPaymentScreen({
    super.key,
    required this.businessId,
    required this.staffId,
    required this.businessName,
    required this.staffName,
  });

  @override
  State<BusinessPaymentScreen> createState() => _BusinessPaymentScreenState();
}

class _BusinessPaymentScreenState extends State<BusinessPaymentScreen> {
  final TextEditingController _amountController = TextEditingController();

  double _balance = 0;
  bool _loadingBalance = true;
  bool _processing = false;
  bool _restoringPending = true;

  String? _pendingRequestId;
  double? _pendingAmount;

  TextStyle get appFont => GoogleFonts.notoSans();

  @override
  void initState() {
    super.initState();
    _restorePendingRequest();
    _loadBalance();
    _amountController.addListener(_onAmountChanged);
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    super.dispose();
  }

  void _onAmountChanged() {
    // Keep the original amount and request ID for safe retries.
    if (_pendingRequestId != null && _pendingAmount != null) {
      final expectedAmount = _pendingAmount!.toStringAsFixed(2);

      if (_amountController.text.trim() != expectedAmount) {
        _amountController.value = TextEditingValue(
          text: expectedAmount,
          selection: TextSelection.collapsed(offset: expectedAmount.length),
        );
      }
    }
  }

  String get _pendingStorageKey {
    final userId = UserService.currentUserId;

    return 'business_payment_pending_'
        '${Uri.encodeComponent(userId)}_'
        '${Uri.encodeComponent(widget.businessId)}_'
        '${Uri.encodeComponent(widget.staffId)}';
  }

  Future<void> _restorePendingRequest() async {
    try {
      final userId = UserService.currentUserId;
      if (userId.isEmpty) return;

      final prefs = await SharedPreferences.getInstance();
      final requestId = prefs.getString('${_pendingStorageKey}_id');
      final amount = double.tryParse(
        prefs.getString('${_pendingStorageKey}_amount') ?? '',
      );

      if (requestId != null &&
          requestId.isNotEmpty &&
          amount != null &&
          amount.isFinite &&
          amount >= 1 &&
          amount <= 50000) {
        _pendingRequestId = requestId;
        _pendingAmount = amount;
        _amountController.text = amount.toStringAsFixed(2);
      }
    } catch (e) {
      debugPrint('Could not restore pending business payment: $e');
    } finally {
      if (mounted) {
        setState(() => _restoringPending = false);
      }
    }
  }

  Future<void> _loadBalance() async {
    final userId = UserService.currentUserId;

    if (userId.isEmpty) {
      if (mounted) {
        setState(() => _loadingBalance = false);
      }
      return;
    }

    final balance = await WalletService.getBalance(userId);

    if (!mounted) return;

    setState(() {
      _balance = balance;
      _loadingBalance = false;
    });
  }

  String _createRequestId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));

    // UUID v4 version and variant bits.
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();

    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: appFont),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<bool> _ensureTransferPin() async {
    final userId = UserService.currentUserId;

    final hasPin = await TransferPinService.hasTransferPin(userId);

    if (!mounted) return false;

    if (hasPin) return true;

    final shouldSetPin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Transfer PIN required', style: appFont),
        content: Text(
          'Please create your six-digit Transfer PIN before making a payment.',
          style: appFont,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Cancel', style: appFont),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('Set PIN', style: appFont),
          ),
        ],
      ),
    );

    if (!mounted || shouldSetPin != true) return false;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SetTransferPinScreen(userId: userId)),
    );

    // The customer can retry payment after setting the PIN.
    return false;
  }

  Future<bool?> _showConfirmationDialog(double amount) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Confirm Business Payment', style: appFont),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Business: ${widget.businessName}', style: appFont),
            const SizedBox(height: 8),
            Text('Staff: ${widget.staffName}', style: appFont),
            const Divider(height: 24),
            Text('Payment amount', style: appFont.copyWith(color: Colors.grey)),
            const SizedBox(height: 4),
            Text(
              '\$${amount.toStringAsFixed(2)}',
              style: appFont.copyWith(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Cancel', style: appFont),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('Confirm Payment', style: appFont),
          ),
        ],
      ),
    );
  }

  Future<String?> _showPinDialog() async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void addDigit(String digit) {
              if (controller.text.length >= 6) return;

              setDialogState(() {
                controller.text += digit;
              });
            }

            void deleteDigit() {
              if (controller.text.isEmpty) return;

              setDialogState(() {
                controller.text = controller.text.substring(
                  0,
                  controller.text.length - 1,
                );
              });
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_outline_rounded, size: 42),
                    const SizedBox(height: 16),
                    Text(
                      'Enter Transfer PIN',
                      style: appFont.copyWith(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enter your six-digit PIN to authorize this payment.',
                      textAlign: TextAlign.center,
                      style: appFont.copyWith(color: Colors.grey),
                    ),
                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(6, (index) {
                        final filled = index < controller.text.length;

                        return Container(
                          width: 17,
                          height: 17,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: filled
                                ? Theme.of(context).colorScheme.primary
                                : Colors.transparent,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 24),

                    for (final row in [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                    ])
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: row.map((digit) {
                          return SizedBox(
                            width: 70,
                            height: 55,
                            child: TextButton(
                              onPressed: () => addDigit(digit),
                              child: Text(
                                digit,
                                style: appFont.copyWith(fontSize: 23),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        const SizedBox(width: 70, height: 55),
                        SizedBox(
                          width: 70,
                          height: 55,
                          child: TextButton(
                            onPressed: () => addDigit('0'),
                            child: Text(
                              '0',
                              style: appFont.copyWith(fontSize: 23),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 70,
                          height: 55,
                          child: IconButton(
                            onPressed: deleteDigit,
                            icon: const Icon(Icons.backspace_outlined),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: Text('Cancel', style: appFont),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: controller.text.length == 6
                                ? () => Navigator.pop(
                                    dialogContext,
                                    controller.text,
                                  )
                                : null,
                            child: Text('Continue', style: appFont),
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

    controller.dispose();
    return result;
  }

  Future<void> _payBusiness() async {
    if (_processing) return;

    final rawAmount = _amountController.text.trim();
    final amount = double.tryParse(rawAmount);

    if (amount == null ||
        !amount.isFinite ||
        amount < 1 ||
        amount > 50000 ||
        (amount * 100 - (amount * 100).round()).abs() > 0.000001) {
      _showMessage('Enter a valid amount between \$1 and \$50,000.');
      return;
    }

    final pinAvailable = await _ensureTransferPin();

    if (!mounted || !pinAvailable) return;

    final confirmed = await _showConfirmationDialog(amount);

    if (!mounted || confirmed != true) return;

    final pin = await _showPinDialog();

    if (!mounted || pin == null) return;

    setState(() => _processing = true);

    try {
      // Reuse the same request ID when retrying the same payment.
      if (_pendingRequestId == null || _pendingAmount != amount) {
        _pendingRequestId = _createRequestId();
        _pendingAmount = amount;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('${_pendingStorageKey}_id', _pendingRequestId!);
      await prefs.setString(
        '${_pendingStorageKey}_amount',
        amount.toStringAsFixed(2),
      );

      final paymentResult = await BossRequestService.payBusiness(
        businessId: widget.businessId,
        staffId: widget.staffId,
        amount: amount,
        pin: pin,
        requestId: _pendingRequestId!,
      );

      // Send the business payment notification separately.
      // Notification failure must not affect the completed payment.
      final paymentId = paymentResult['paymentId']?.toString();

      if (paymentId != null && paymentId.trim().isNotEmpty) {
        unawaited(
          OneSignalPaymentService.sendForBusinessPayment(paymentId: paymentId),
        );
      } else {
        debugPrint('Business payment succeeded, but paymentId was missing.');
      }

      if (!mounted) return;

      final successPrefs = await SharedPreferences.getInstance();
      await successPrefs.remove('${_pendingStorageKey}_id');
      await successPrefs.remove('${_pendingStorageKey}_amount');

      _pendingRequestId = null;
      _pendingAmount = null;

      await _loadBalance();

      if (!mounted) return;

      await showTransactionAnimationDialog(
        context: context,
        type: TransactionAnimationType.transferSuccess,
        title: 'Payment Successful',
        message: 'Your business payment was completed successfully.',
        buttonText: 'Done',
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      _showMessage(e.toString().replaceFirst('Exception: ', ''));

      // Keep the request ID. If the server completed the payment
      // but the response was lost, retrying will be idempotent.
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Business Payment', style: appFont),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.secondary,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.store, size: 42, color: Colors.white),
                    const SizedBox(height: 12),
                    Text(
                      widget.businessName,
                      textAlign: TextAlign.center,
                      style: appFont.copyWith(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Served by ${widget.staffName}',
                      style: appFont.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('Personal Wallet Balance', style: appFont),
                      ),
                      Text(
                        _loadingBalance
                            ? 'Loading...'
                            : '\$${_balance.toStringAsFixed(2)}',
                        style: appFont.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Text(
                'Payment Amount',
                style: appFont.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),

              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                enabled: !_processing && !_restoringPending,
                decoration: InputDecoration(
                  prefixText: '\$ ',
                  hintText: 'Enter amount',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),

              const SizedBox(height: 8),
              Text(
                'Minimum \$1.00 • Maximum \$50,000.00',
                style: appFont.copyWith(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: (_processing || _restoringPending)
                      ? null
                      : _payBusiness,
                  child: _processing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Pay Business',
                          style: appFont.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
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
