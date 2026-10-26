import 'package:flutter/material.dart';

import '../screens/set_transfer_pin_screen.dart';
import '../services/app_text.dart';
import '../services/language_service.dart';
import '../services/transfer_pin_service.dart';

class TransferPinPrompt {
  static Future<bool> ensureAndVerify({
    required BuildContext context,
    required String userId,
  }) async {
    final hasPin = await TransferPinService.hasTransferPin(userId);

    if (!context.mounted) return false;

    if (!hasPin) {
      final shouldSetPin = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          final appFont = _getAppFont();

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      dialogContext,
                    ).colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    color: Theme.of(dialogContext).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    AppText.get('transfer_pin_required'),
                    style: appFont.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Text(
              AppText.get('create_transfer_pin_required_message'),
              style: appFont.copyWith(
                color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(AppText.get('cancel'), style: appFont),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(
                  AppText.get('set_transfer_pin'),
                  style: appFont.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          );
        },
      );

      if (!context.mounted || shouldSetPin != true) return false;

      await Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => SetTransferPinScreen(userId: userId)),
      );

      // The user can retry the payment after setting the PIN.
      return false;
    }

    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => _TransferPinDialog(userId: userId),
        ) ??
        false;
  }
}

TextStyle _getAppFont() {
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

class _TransferPinDialog extends StatefulWidget {
  const _TransferPinDialog({required this.userId});

  final String userId;

  @override
  State<_TransferPinDialog> createState() => _TransferPinDialogState();
}

class _TransferPinDialogState extends State<_TransferPinDialog> {
  final List<String> _digits = [];

  bool _isVerifying = false;
  String? _errorMessage;

  String get _pin => _digits.join();

  Color get _primaryColor => Theme.of(context).colorScheme.primary;

  Color get _textColor => Theme.of(context).colorScheme.onSurface;

  Color get _secondaryTextColor =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  Color get _cardColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF172033)
      : Colors.white;

  TextStyle get _appFont => _getAppFont();

  void _addDigit(String digit) {
    if (_isVerifying || _digits.length >= 6) return;

    setState(() {
      _digits.add(digit);
      _errorMessage = null;
    });
  }

  void _deleteDigit() {
    if (_isVerifying || _digits.isEmpty) return;

    setState(() {
      _digits.removeLast();
      _errorMessage = null;
    });
  }

  Future<void> _verifyPin() async {
    if (_isVerifying) return;

    if (_digits.length != 6) {
      setState(() {
        _errorMessage = AppText.get('enter_all_6_digits');
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      final valid = await TransferPinService.verifyTransferPin(
        userId: widget.userId,
        pin: _pin,
      );

      if (!mounted) return;

      if (valid) {
        Navigator.of(context).pop(true);
        return;
      }

      setState(() {
        _digits.clear();
        _isVerifying = false;
        _errorMessage = AppText.get('incorrect_transfer_pin');
      });
    } catch (error, stackTrace) {
      debugPrint('Transfer PIN verification failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _isVerifying = false;
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _buildPinCircles() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (index) {
        final filled = index < _digits.length;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: 18,
          height: 18,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,

            // Match the original Send Money PIN design.
            color: filled ? _primaryColor : Colors.white,

            border: Border.all(
              color: filled
                  ? _primaryColor
                  : Colors.grey.withValues(alpha: 0.45),
              width: 1.5,
            ),
            boxShadow: filled
                ? [
                    BoxShadow(
                      color: _primaryColor.withValues(alpha: 0.25),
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

  Widget _buildNumberButton(String number) {
    return SizedBox(
      width: 72,
      height: 58,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _isVerifying ? null : () => _addDigit(number),
          child: Center(
            child: Text(
              number,
              style: _appFont.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: _textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteButton() {
    return SizedBox(
      width: 72,
      height: 58,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _isVerifying ? null : _deleteDigit,
          child: Center(
            child: Icon(
              Icons.backspace_outlined,
              size: 24,
              color: _digits.isEmpty
                  ? _secondaryTextColor.withValues(alpha: 0.35)
                  : _textColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumberRow(List<String> numbers) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: numbers.map(_buildNumberButton).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isVerifying,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Lock icon.
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 32,
                    color: _primaryColor,
                  ),
                ),

                const SizedBox(height: 18),

                // Title.
                Text(
                  AppText.get('enter_transfer_pin'),
                  textAlign: TextAlign.center,
                  style: _appFont.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
                  ),
                ),

                const SizedBox(height: 7),

                // Description.
                Text(
                  AppText.get('enter_transfer_pin_description'),
                  textAlign: TextAlign.center,
                  style: _appFont.copyWith(
                    fontSize: 13,
                    color: _secondaryTextColor,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 28),

                // Six animated PIN circles.
                _buildPinCircles(),

                // Inline error message.
                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: _appFont.copyWith(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],

                const SizedBox(height: 28),

                // Numeric keypad.
                Column(
                  children: [
                    _buildNumberRow(['1', '2', '3']),
                    const SizedBox(height: 6),
                    _buildNumberRow(['4', '5', '6']),
                    const SizedBox(height: 6),
                    _buildNumberRow(['7', '8', '9']),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        const SizedBox(width: 72, height: 58),
                        _buildNumberButton('0'),
                        _buildDeleteButton(),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Cancel and Verify buttons.
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isVerifying
                            ? null
                            : () => Navigator.of(context).pop(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          AppText.get('cancel'),
                          style: _appFont.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isVerifying || _digits.length != 6
                            ? null
                            : _verifyPin,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          backgroundColor: _primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isVerifying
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
                                style: _appFont.copyWith(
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
        ),
      ),
    );
  }
}
