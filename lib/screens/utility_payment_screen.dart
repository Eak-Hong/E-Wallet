import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/app_text.dart';
import '../services/language_service.dart';
import '../services/utility_bill_service.dart';
import '../services/onesignal_payment_service.dart';
import '../widgets/transfer_pin_prompt.dart';
import 'package:lottie/lottie.dart';

class UtilityPaymentScreen extends StatefulWidget {
  const UtilityPaymentScreen({
    super.key,
    required this.utilityType,
    required this.titleKey,
  });

  final String utilityType;
  final String titleKey;

  @override
  State<UtilityPaymentScreen> createState() => _UtilityPaymentScreenState();
}

class _UtilityPaymentScreenState extends State<UtilityPaymentScreen> {
  final TextEditingController _customerIdController = TextEditingController();

  Timer? _lookupTimer;

  bool _isLoading = false;
  Map<String, dynamic>? _matchedBill;
  String _messageKey = '';
  String _errorMessage = '';

  String _t(String key) => AppText.get(key);

  TextStyle _font(String language) {
    switch (language) {
      case 'Khmer':
        return GoogleFonts.notoSansKhmer();
      case 'Chinese':
        return GoogleFonts.notoSansSc();
      default:
        return GoogleFonts.notoSans();
    }
  }

  String get _normalizedUtilityType => widget.utilityType.trim().toLowerCase();

  @override
  void dispose() {
    _lookupTimer?.cancel();
    _customerIdController.dispose();
    super.dispose();
  }

  void _onCustomerIdChanged(String value) {
    _lookupTimer?.cancel();

    setState(() {
      _matchedBill = null;
      _messageKey = '';
      _errorMessage = '';
      _isLoading = false;
    });

    final customerId = value.trim();

    if (customerId.isEmpty) return;

    _lookupTimer = Timer(
      const Duration(milliseconds: 450),
      () => _lookupBill(customerId),
    );
  }

  // Reads the actual bills created by the administrator.
  Future<void> _lookupBill(String customerId) async {
    if (!mounted ||
        _customerIdController.text.trim().toLowerCase() !=
            customerId.toLowerCase()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _matchedBill = null;
      _messageKey = '';
      _errorMessage = '';
    });

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('utilityBills')
          .where('customerId', isEqualTo: customerId.trim())
          .get();

      if (!mounted ||
          _customerIdController.text.trim().toLowerCase() !=
              customerId.toLowerCase()) {
        return;
      }

      final matchingBills = snapshot.docs.where((doc) {
        final data = doc.data();

        return (data['utilityType']?.toString().toLowerCase() ?? '') ==
            _normalizedUtilityType;
      }).toList();

      final unpaidBills = matchingBills.where((doc) {
        return (doc.data()['status']?.toString().toLowerCase() ?? 'unpaid') ==
            'unpaid';
      }).toList();

      if (unpaidBills.length > 1) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Multiple unpaid bills were found for this customer. '
              'Please contact the administrator.';
        });
        return;
      }

      // Prefer the unpaid bill. If none exists, show a paid bill
      // if one exists, so the user sees its current status.
      final selectedBill = unpaidBills.isNotEmpty
          ? unpaidBills.first
          : matchingBills.isNotEmpty
          ? matchingBills.first
          : null;

      setState(() {
        _isLoading = false;

        if (selectedBill == null) {
          _matchedBill = null;
          _messageKey = 'customer_id_not_found';
        } else {
          _matchedBill = {...selectedBill.data(), 'id': selectedBill.id};
          _messageKey = '';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _matchedBill = null;
        _messageKey = '';
        _errorMessage =
            'Could not look up this bill. Please check your connection '
            'and try again.';
      });

      debugPrint('Utility bill lookup error: $e');
    }
  }

  Future<void> _showBillPreview(Map<String, dynamic> bill) async {
    if ((bill['status']?.toString().toLowerCase() ?? '') != 'unpaid') {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please sign in before paying a bill.');
      return;
    }

    final amountValue = bill['amount'];
    final amount = amountValue is num
        ? amountValue.toDouble()
        : double.tryParse(amountValue?.toString() ?? '');

    final billId = bill['id']?.toString() ?? '';

    if (amount == null || amount <= 0 || billId.isEmpty) {
      _showMessage(
        'This bill has invalid payment details. '
        'Please contact the administrator.',
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        bool isPaying = false;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            final font = _font(LanguageService.languageNotifier.value);
            final theme = Theme.of(context);

            Widget detail(String label, String value) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: font.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: font.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              );
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _t('confirm_bill_details'),
                      style: font.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 18),
                    detail(
                      _t('customer_id'),
                      bill['customerId']?.toString() ?? '',
                    ),
                    detail(_t('utility'), _t(widget.titleKey)),
                    detail(_t('status'), _t('unpaid')),
                    const Divider(height: 28),
                    detail(_t('amount_due'), '\$${amount.toStringAsFixed(2)}'),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: isPaying
                            ? null
                            : () async {
                                setSheetState(() {
                                  isPaying = true;
                                });

                                try {
                                  final pinVerified =
                                      await TransferPinPrompt.ensureAndVerify(
                                        context: context,
                                        userId: user.uid,
                                      );

                                  if (!mounted || !sheetContext.mounted) return;

                                  if (!pinVerified) {
                                    setSheetState(() {
                                      isPaying = false;
                                    });
                                    return;
                                  }
                                  final transactionId =
                                      await UtilityBillService.payUtilityBill(
                                        userId: user.uid,
                                        billId: billId,
                                      );

                                  if (!mounted || !sheetContext.mounted) return;

                                  final pushSent =
                                      await OneSignalPaymentService.sendForTransaction(
                                        transactionId: transactionId,
                                      );

                                  debugPrint(
                                    'Utility Bill OneSignal push accepted: $pushSent',
                                  );

                                  if (!mounted || !sheetContext.mounted) return;

                                  Navigator.of(sheetContext).pop();

                                  await _showPaymentSuccessDialog(
                                    transactionId: transactionId,
                                    amount: amount,
                                    utilityType: _normalizedUtilityType,
                                  );

                                  if (mounted) {
                                    await _lookupBill(
                                      bill['customerId'].toString(),
                                    );
                                  }
                                } catch (e) {
                                  if (!sheetContext.mounted) return;

                                  setSheetState(() {
                                    isPaying = false;
                                  });

                                  final message = e.toString().replaceFirst(
                                    'Exception: ',
                                    '',
                                  );

                                  ScaffoldMessenger.of(sheetContext)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(content: Text(message)),
                                    );
                                }
                              },
                        icon: isPaying
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.lock_outline),
                        label: Text(
                          isPaying
                              ? AppText.get('processing_payment')
                              : AppText.get('confirm_and_pay'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppText.get('e_wallet_amount_deducted_message'),
                      style: font.copyWith(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showPaymentSuccessDialog({
    required String transactionId,
    required double amount,
    required String utilityType,
  }) async {
    if (!mounted) return;

    final font = _font(LanguageService.languageNotifier.value);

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
                Text(
                  AppText.get('payment_successful'),
                  textAlign: TextAlign.center,
                  style: font.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppText.getWithValues('utility_bill_paid_successfully', {
                    'utility': _displayUtilityForPopup(utilityType),
                  }),
                  textAlign: TextAlign.center,
                  style: font,
                ),
                const SizedBox(height: 28),
                Text(
                  AppText.getWithValues('amount_label', {
                    'amount': '\$${amount.toStringAsFixed(2)}',
                  }),
                  style: font.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppText.getWithValues('reference_label', {
                    'reference': transactionId,
                  }),
                  textAlign: TextAlign.center,
                  style: font.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 36),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(AppText.get('done')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _displayUtilityForPopup(String type) {
    switch (type.toLowerCase()) {
      case 'electricity':
        return 'Electricity';
      case 'water':
        return 'Water';
      case 'garbage':
        return 'Garbage';
      default:
        return 'Utility';
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  InputDecoration _decoration({
    required String label,
    required String hint,
    required Color cardColor,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: const Icon(Icons.person_search_outlined),
      filled: true,
      fillColor: cardColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
        final theme = Theme.of(context);
        final font = _font(language);
        final cardColor = theme.colorScheme.surfaceContainer;
        final bill = _matchedBill;

        final status = bill?['status']?.toString().toLowerCase() ?? '';
        final isUnpaid = bill != null && status == 'unpaid';
        final isPaid = bill != null && status == 'paid';

        final amountValue = bill?['amount'];
        final amount = amountValue is num
            ? amountValue.toDouble()
            : double.tryParse(amountValue?.toString() ?? '') ?? 0.0;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _t(widget.titleKey),
              style: font.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _normalizedUtilityType == 'electricity'
                              ? Icons.bolt_rounded
                              : _normalizedUtilityType == 'water'
                              ? Icons.water_drop_rounded
                              : Icons.delete_outline_rounded,
                          size: 36,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _t(widget.titleKey),
                          style: font.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _t('enter_utility_customer_id'),
                          style: font.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _customerIdController,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: _onCustomerIdChanged,
                    decoration: _decoration(
                      label: _t('customer_id'),
                      hint: _t('enter_utility_customer_id'),
                      cardColor: cardColor,
                    ),
                  ),
                  if (_isLoading) ...[
                    const SizedBox(height: 24),
                    const Center(child: CircularProgressIndicator()),
                  ],
                  if (_messageKey.isNotEmpty && !_isLoading) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _t(_messageKey),
                        style: font.copyWith(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                  if (_errorMessage.isNotEmpty && !_isLoading) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _errorMessage,
                        style: font.copyWith(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                  if (isPaid) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _t('bill_already_paid'),
                              style: font.copyWith(
                                color: theme.colorScheme.onSecondaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (isUnpaid) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t('status'),
                            style: font.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.pending_actions,
                                color: Colors.orange,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _t('unpaid'),
                                style: font.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            _t('amount_due'),
                            style: font.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: ValueKey(bill['id']),
                            initialValue: '\$${amount.toStringAsFixed(2)}',
                            readOnly: true,
                            enableInteractiveSelection: false,
                            style: font.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: theme.colorScheme.surface,
                              prefixIcon: const Icon(Icons.lock_outline),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () => _showBillPreview(bill),
                              icon: const Icon(Icons.receipt_long),
                              label: Text(AppText.get('review_and_pay')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
