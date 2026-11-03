import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/boss_request_service.dart';
import '../services/user_service.dart';
import '../services/transfer_pin_service.dart';

import 'scan_qr_screen.dart';
import 'set_transfer_pin_screen.dart';
import 'package:lottie/lottie.dart';
import 'dart:async';

import '../services/onesignal_payment_service.dart';

class BusinessWalletTransferScreen extends StatefulWidget {
  const BusinessWalletTransferScreen({super.key});

  @override
  State<BusinessWalletTransferScreen> createState() =>
      _BusinessWalletTransferScreenState();
}

class _BusinessWalletTransferScreenState
    extends State<BusinessWalletTransferScreen> {
  final TextEditingController _amountController = TextEditingController();

  bool _isLoading = true;
  bool _isScanning = false;
  bool _isProcessing = false;

  double _businessBalance = 0;
  String _currency = 'USD';
  String _businessName = '';

  String? _recipientUid;
  String? _recipientName;
  String? _recipientAccountNumber;
  String? _pendingRequestId;
  String? _pendingRequestRecipientUid;
  int? _pendingRequestAmountCents;

  static const double _minimumAmount = 1;
  static const double _maximumAmount = 50000;

  @override
  void initState() {
    super.initState();
    _loadBusinessWallet();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  // ============================================================
  // LOAD BUSINESS WALLET
  // ============================================================

  Future<void> _loadBusinessWallet({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final result = await BossRequestService.getBusinessWallet();

      final wallet = result['wallet'];
      final business = result['business'];

      if (wallet is! Map || business is! Map) {
        throw Exception('Invalid Business Wallet information.');
      }

      if (!mounted) return;

      setState(() {
        _businessBalance = (wallet['balance'] as num?)?.toDouble() ?? 0;

        _currency =
            wallet['currency']?.toString() ??
            business['currency']?.toString() ??
            'USD';

        _businessName = business['businessName']?.toString() ?? '';
      });
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to load Business Wallet: ${e.toString()}');
      }
    } finally {
      if (mounted && showLoading) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  // ============================================================
  // SCAN PERSONAL WALLET QR
  // ============================================================

  Future<void> _scanRecipient() async {
    if (_isScanning || _isProcessing) return;

    setState(() {
      _isScanning = true;
    });

    try {
      final String? qrData = await Navigator.push<String>(
        context,
        MaterialPageRoute(builder: (_) => const ScanQrScreen()),
      );

      if (!mounted || qrData == null) return;

      final decoded = jsonDecode(qrData);

      if (decoded is! Map || decoded['type']?.toString() != 'ewallet') {
        _showMessage('Invalid Personal Wallet QR code.');
        return;
      }

      final String uid = decoded['userId']?.toString().trim() ?? '';

      if (uid.isEmpty) {
        _showMessage('Invalid recipient information.');
        return;
      }

      await _loadRecipientProfile(uid);
    } catch (e) {
      debugPrint('BUSINESS WALLET QR ERROR: $e');

      if (mounted) {
        _showMessage('Unable to read this QR code.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    }
  }

  // ============================================================
  // VERIFY RECIPIENT PROFILE
  // ============================================================

  Future<void> _loadRecipientProfile(String uid) async {
    final profileDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    if (!mounted) return;

    if (!profileDoc.exists) {
      _showMessage('Recipient account was not found.');
      return;
    }

    final profile = profileDoc.data();

    if (profile == null) {
      _showMessage('Recipient information is unavailable.');
      return;
    }

    final String name = profile['fullName']?.toString().trim() ?? '';

    if (name.isEmpty) {
      _showMessage('Recipient profile is incomplete.');
      return;
    }

    setState(() {
      _recipientUid = uid;
      _recipientName = name;
      _recipientAccountNumber = profile['accountNumber']?.toString() ?? '';
    });
  }

  // ============================================================
  // CLEAR RECIPIENT
  // ============================================================

  void _clearRecipient() {
    setState(() {
      _recipientUid = null;
      _recipientName = null;
      _recipientAccountNumber = null;
      _amountController.clear();
    });
  }

  // ============================================================
  // ENSURE BOSS HAS TRANSFER PIN
  // ============================================================

  Future<bool> _ensureTransferPin() async {
    final String bossUid = UserService.currentUserId;

    final bool hasPin = await TransferPinService.hasTransferPin(bossUid);

    if (!mounted) return false;

    if (hasPin) return true;

    final bool? shouldSetPin = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Transfer PIN Required'),
          content: const Text(
            'Please create your Personal Wallet Transfer PIN '
            'before transferring money from your Business Wallet.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Set Transfer PIN'),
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
      MaterialPageRoute(builder: (_) => SetTransferPinScreen(userId: bossUid)),
    );

    if (mounted) {
      _showMessage('Please try your Business Wallet transfer again.');
    }

    return false;
  }

  // ============================================================
  // CONFIRM TRANSFER
  // ============================================================

  Future<bool> _showConfirmation(double amount) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Transfer'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('From: $_businessName'),
              const SizedBox(height: 8),
              Text('To: ${_recipientName ?? ''}'),
              if (_recipientAccountNumber?.isNotEmpty == true)
                Text('Account: $_recipientAccountNumber'),
              const SizedBox(height: 16),
              Text(
                'Transfer amount: '
                '$_currency ${amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    return result == true;
  }

  // ============================================================
  // ENTER TRANSFER PIN
  // Backend verifies the PIN.
  // ============================================================

  Future<String?> _showPinDialog() {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return const _TransferPinDialog();
      },
    );
  }

  Future<void> _showTransferSuccessDialog({
    required double amount,
    required String recipientName,
  }) async {
    final String formattedAmount = _currency == 'USD'
        ? '\$${amount.toStringAsFixed(2)}'
        : '$_currency ${amount.toStringAsFixed(2)}';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog.fullscreen(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Lottie.asset(
                  'assets/animations/transfer_success.json',
                  height: 180,
                  repeat: false,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Transfer Successful',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Text(
                  'Your transfer of $formattedAmount to '
                  '$recipientName was completed successfully.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 36),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                    },
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  // ============================================================
  // TRANSFER BUSINESS WALLET TO PERSONAL WALLET
  // ============================================================

  Future<void> _transferMoney() async {
    if (_isProcessing) return;

    final String recipientUid = _recipientUid ?? '';

    if (recipientUid.isEmpty) {
      _showMessage('Please scan a Personal Wallet QR first.');
      return;
    }

    final double? amount = double.tryParse(_amountController.text.trim());

    if (amount == null ||
        !amount.isFinite ||
        amount < _minimumAmount ||
        amount > _maximumAmount) {
      _showMessage('Enter an amount between \$1 and \$50,000.');
      return;
    }

    if ((amount * 100).roundToDouble() != amount * 100) {
      _showMessage('Amount cannot have more than two decimals.');
      return;
    }

    if (amount > _businessBalance) {
      _showMessage('Insufficient Business Wallet balance.');
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final bool pinAvailable = await _ensureTransferPin();

      if (!mounted || !pinAvailable) return;

      final bool confirmed = await _showConfirmation(amount);

      if (!mounted || !confirmed) return;

      final String? pin = await _showPinDialog();

      if (!mounted || pin == null) return;

      final int amountCents = (amount * 100).round();

      if (_pendingRequestId == null ||
          _pendingRequestRecipientUid != recipientUid ||
          _pendingRequestAmountCents != amountCents) {
        _pendingRequestId =
            '${UserService.currentUserId}-'
            '${DateTime.now().microsecondsSinceEpoch}';

        _pendingRequestRecipientUid = recipientUid;
        _pendingRequestAmountCents = amountCents;
      }

      final String requestId = _pendingRequestId!;

      final transferResult =
          await BossRequestService.transferBusinessWalletToPersonal(
            recipientUid: recipientUid,
            amount: amount,
            pin: pin,
            requestId: requestId,
          );

      // Send notification separately after the transfer succeeds.
      // Notification failure must not affect the completed transfer.
      final String? transferId = transferResult['transferId']?.toString();

      if (transferId != null && transferId.trim().isNotEmpty) {
        unawaited(
          OneSignalPaymentService.sendForBusinessWalletTransfer(
            transferId: transferId,
          ),
        );
      } else {
        debugPrint(
          'Business Wallet transfer succeeded, but transferId was missing.',
        );
      }

      if (!mounted) return;
      _pendingRequestId = null;
      _pendingRequestRecipientUid = null;
      _pendingRequestAmountCents = null;
      await _loadBusinessWallet(showLoading: false);

      if (!mounted) return;

      final String recipientName = _recipientName ?? 'recipient';

      _amountController.clear();

      setState(() {
        _recipientUid = null;
        _recipientName = null;
        _recipientAccountNumber = null;
      });

      await _showTransferSuccessDialog(
        amount: amount,
        recipientName: recipientName,
      );
    } catch (e) {
      if (mounted) {
        _showMessage(e.toString().replaceFirst('Exception: ', ''));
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
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Transfer Money')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadBusinessWallet,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // BUSINESS WALLET BALANCE
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Business Wallet Balance'),
                            const SizedBox(height: 10),
                            Text(
                              '$_currency '
                              '${_businessBalance.toStringAsFixed(2)}',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _businessName,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // RECIPIENT
                    Text(
                      'Recipient Personal Wallet',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_recipientUid == null)
                      OutlinedButton.icon(
                        onPressed: _isScanning || _isProcessing
                            ? null
                            : _scanRecipient,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: Text(
                          _isScanning
                              ? 'Opening Scanner...'
                              : 'Scan Personal Wallet QR',
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                        ),
                      )
                    else
                      Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: const Icon(Icons.person_rounded),
                          ),
                          title: Text(_recipientName ?? ''),
                          subtitle: Text(
                            _recipientUid == UserService.currentUserId
                                ? 'Your Personal Wallet'
                                : 'Account: '
                                      '${_recipientAccountNumber ?? 'N/A'}',
                          ),
                          trailing: IconButton(
                            onPressed: _isProcessing ? null : _clearRecipient,
                            icon: const Icon(Icons.close),
                            tooltip: 'Remove recipient',
                          ),
                        ),
                      ),

                    const SizedBox(height: 28),

                    // AMOUNT
                    Text(
                      'Transfer Amount',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: _amountController,
                      enabled: !_isProcessing,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      decoration: InputDecoration(
                        prefixText: '$_currency ',
                        hintText: 'Enter amount',
                        border: const OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Minimum: \$1.00  •  Maximum: \$50,000.00',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // TRANSFER BUTTON
                    ElevatedButton.icon(
                      onPressed: _isProcessing ? null : _transferMoney,
                      icon: _isProcessing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                      label: Text(
                        _isProcessing ? 'Processing...' : 'Transfer Money',
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 17),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Transfers are sent from your Business Wallet '
                      'to the recipient’s Personal Wallet.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _TransferPinDialog extends StatefulWidget {
  const _TransferPinDialog();

  @override
  State<_TransferPinDialog> createState() => _TransferPinDialogState();
}

class _TransferPinDialogState extends State<_TransferPinDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addDigit(String digit) {
    if (_controller.text.length >= 6) return;

    setState(() {
      _controller.text += digit;
    });
  }

  void _deleteDigit() {
    if (_controller.text.isEmpty) return;

    setState(() {
      _controller.text = _controller.text.substring(
        0,
        _controller.text.length - 1,
      );
    });
  }

  Widget _numberButton(String number, Color textColor) {
    return SizedBox(
      width: 72,
      height: 58,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _addDigit(number),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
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

  Widget _deleteButton(Color textColor, Color secondaryTextColor) {
    return SizedBox(
      width: 72,
      height: 58,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _deleteDigit,
          child: Center(
            child: Icon(
              Icons.backspace_outlined,
              size: 24,
              color: _controller.text.isEmpty
                  ? secondaryTextColor.withValues(alpha: 0.35)
                  : textColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPinCircles(Color primaryColor) {
    final int pinLength = _controller.text.length;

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final primaryColor = colorScheme.primary;
    final cardColor = theme.cardColor;
    final textColor = colorScheme.onSurface;
    final secondaryTextColor = colorScheme.onSurfaceVariant;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: SingleChildScrollView(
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

              Text(
                'Enter Transfer PIN',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 7),

              Text(
                'Enter your six-digit Personal Wallet Transfer PIN.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  color: secondaryTextColor,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 28),

              _buildPinCircles(primaryColor),

              const SizedBox(height: 28),

              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _numberButton('1', textColor),
                      _numberButton('2', textColor),
                      _numberButton('3', textColor),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _numberButton('4', textColor),
                      _numberButton('5', textColor),
                      _numberButton('6', textColor),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _numberButton('7', textColor),
                      _numberButton('8', textColor),
                      _numberButton('9', textColor),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      const SizedBox(width: 72, height: 58),
                      _numberButton('0', textColor),
                      _deleteButton(textColor, secondaryTextColor),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _controller.text.length != 6
                          ? null
                          : () {
                              Navigator.of(context).pop(_controller.text);
                            },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Verify PIN',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
