import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/app_text.dart';
import '../services/language_service.dart';
import '../services/utility_bill_service.dart';
import '../services/onesignal_payment_service.dart';
import '../widgets/transfer_pin_prompt.dart';
import 'package:lottie/lottie.dart';

class PhoneTopUpScreen extends StatefulWidget {
  const PhoneTopUpScreen({super.key});

  @override
  State<PhoneTopUpScreen> createState() => _PhoneTopUpScreenState();
}

class _PhoneTopUpScreenState extends State<PhoneTopUpScreen> {
  final TextEditingController _phoneController = TextEditingController();

  final TextEditingController _amountController = TextEditingController();

  String _operator = '';
  bool _isProcessing = false;

  String _t(String key) => AppText.get(key);

  String _tv(String key, Map<String, String> values) {
    return AppText.getWithValues(key, values);
  }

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

  @override
  void dispose() {
    _phoneController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _detectOperator(String value) {
    final normalized = UtilityBillService.normalizePhoneNumber(value);

    String detected = '';

    // Only map prefixes configured for this project.
    if ([
      '011',
      '012',
      '014',
      '017',
      '061',
      '076',
      '077',
      '078',
      '079',
      '085',
      '089',
      '092',
      '095',
      '099',
    ].any((prefix) => normalized.startsWith(prefix))) {
      detected = 'Cellcard';
    } else if ([
      '010',
      '015',
      '016',
      '069',
      '070',
      '081',
      '086',
      '087',
      '093',
      '096',
      '098',
    ].any((prefix) => normalized.startsWith(prefix))) {
      detected = 'Smart';
    } else if ([
      '031',
      '060',
      '066',
      '067',
      '068',
      '071',
      '088',
      '090',
      '097',
    ].any((prefix) => normalized.startsWith(prefix))) {
      detected = 'Metfone';
    }

    setState(() {
      _operator = detected;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmTopUp() async {
    if (_isProcessing) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(AppText.get('phone_top_up_sign_in_required'));
      return;
    }

    final phone = _phoneController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());

    String provider;

    try {
      provider = UtilityBillService.detectPhoneProvider(phone);
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
      return;
    }

    if (amount == null ||
        !amount.isFinite ||
        amount < 1 ||
        amount > UtilityBillService.maximumTransactionAmount) {
      _showMessage(
        AppText.getWithValues('phone_top_up_amount_invalid', {
          'minimum': '\$1.00',
          'maximum':
              '\$${UtilityBillService.maximumTransactionAmount.toStringAsFixed(2)}',
        }),
      );
      return;
    }

    final normalizedPhone = UtilityBillService.normalizePhoneNumber(phone);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return ValueListenableBuilder<String>(
          valueListenable: LanguageService.languageNotifier,
          builder: (context, language, child) {
            final font = _font(language);

            return AlertDialog(
              title: Text(
                AppText.get('confirm_phone_top_up'),
                style: font.copyWith(fontWeight: FontWeight.bold),
              ),
              content: Text(
                '${AppText.getWithValues('provider_label', {'provider': provider})}\n'
                '${AppText.getWithValues('phone_number_label', {'phone': normalizedPhone})}\n'
                '${AppText.getWithValues('amount_label', {'amount': '\$${amount.toStringAsFixed(2)}'})}\n\n'
                '${AppText.get('phone_top_up_balance_notice')}',
                style: font,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(_t('close'), style: font),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(AppText.get('confirm_and_pay'), style: font),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final pinVerified = await TransferPinPrompt.ensureAndVerify(
        context: context,
        userId: user.uid,
      );

      if (!mounted) return;
      if (!pinVerified) return;

      final transactionId = await UtilityBillService.topUpPhone(
        userId: user.uid,
        phoneNumber: normalizedPhone,
        amount: amount,
      );

      if (!mounted) return;

      final pushSent = await OneSignalPaymentService.sendForTransaction(
        transactionId: transactionId,
      );

      debugPrint('Phone Top-Up OneSignal push accepted: $pushSent');

      if (!mounted) return;

      _amountController.clear();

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
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppText.getWithValues('phone_top_up_success', {
                      'reference': transactionId,
                    }),
                    textAlign: TextAlign.center,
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
    } catch (e) {
      if (!mounted) return;

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  InputDecoration _decoration({
    required String label,
    required String hint,
    required IconData icon,
    required Color cardColor,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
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

        return Scaffold(
          appBar: AppBar(
            title: Text(
              AppText.get('phone_top_up'),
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
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.colorScheme.primary,
                          Colors.teal.shade600,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.phone_android_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _t('phone_top_up'),
                          style: font.copyWith(
                            fontSize: 24,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _t('phone_payment_instructions'),
                          style: font.copyWith(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _t('phone_number'),
                    style: font.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    onChanged: _detectOperator,
                    decoration: _decoration(
                      label: _t('phone_number'),
                      hint: _t('phone_number_example'),
                      icon: Icons.phone_android,
                      cardColor: cardColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.sim_card_rounded,
                          size: 30,
                          color: _operator.isEmpty
                              ? theme.colorScheme.onSurfaceVariant
                              : theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _operator.isEmpty
                                ? _t('operator_not_recognized')
                                : _tv('detected_operator', {
                                    'operator': _operator,
                                  }),
                            style: font.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (_operator.isNotEmpty)
                          Icon(
                            Icons.check_circle,
                            color: theme.colorScheme.primary,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _t('amount_usd'),
                    style: font.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _decoration(
                      label: _t('amount_usd'),
                      hint: _t('enter_amount'),
                      icon: Icons.attach_money,
                      cardColor: cardColor,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _isProcessing ? null : _confirmTopUp,
                      icon: _isProcessing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.account_balance_wallet),
                      label: Text(
                        _isProcessing
                            ? AppText.get('processing_payment')
                            : AppText.get('confirm_phone_top_up'),
                        style: font.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
