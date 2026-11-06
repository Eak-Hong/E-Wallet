
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/transfer_pin_service.dart';
import '../services/user_service.dart';
import '../services/language_service.dart';
import '../services/app_text.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/email_otp_service.dart';
import 'email_otp_screen.dart';

class ChangeTransferPinScreen extends StatefulWidget {
  const ChangeTransferPinScreen({
    super.key,
  });

  @override
  State<ChangeTransferPinScreen> createState() =>
      _ChangeTransferPinScreenState();
}

class _ChangeTransferPinScreenState
    extends State<ChangeTransferPinScreen> {
  final TextEditingController _currentPinController =
      TextEditingController();

  final TextEditingController _newPinController =
      TextEditingController();

  final TextEditingController _confirmPinController =
      TextEditingController();

  bool _hideCurrentPin = true;
  bool _hideNewPin = true;
  bool _hideConfirmPin = true;
  bool _isSaving = false;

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

  @override
  void dispose() {
    _currentPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: appFont,
          ),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  Future<void> _changePin() async {
    final String currentPin =
        _currentPinController.text.trim();

    final String newPin =
        _newPinController.text.trim();

    final String confirmPin =
        _confirmPinController.text.trim();

    final String userId =
        UserService.currentUserId;

    if (currentPin.length != 6) {
      _showMessage(
        AppText.get('current_transfer_pin_6_digits'),
      );
      return;
    }

    if (newPin.length != 6) {
      _showMessage(
        AppText.get('new_transfer_pin_6_digits'),
      );
      return;
    }

    if (confirmPin.length != 6) {
      _showMessage(
        AppText.get('confirm_new_transfer_pin_6_digits'),
      );
      return;
    }

    if (newPin != confirmPin) {
      _showMessage(
        AppText.get('new_transfer_pins_do_not_match'),
      );
      return;
    }

    if (currentPin == newPin) {
      _showMessage(
        AppText.get('new_pin_same_as_old'),
      );
      return;
    }

    if (userId.isEmpty) {
      _showMessage(
        AppText.get('user_not_found'),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    FocusScope.of(context).unfocus();

    try {
      // ==========================================================
      // VERIFY CURRENT PIN
      // ==========================================================

      final bool currentPinCorrect =
          await TransferPinService.verifyTransferPin(
        userId: userId,
        pin: currentPin,
      );

      if (!mounted) return;

      if (!currentPinCorrect) {
        setState(() {
          _isSaving = false;
        });

        _showMessage(
          AppText.get('incorrect_current_transfer_pin'),
        );

        return;
      }

      // ==========================================================
      // SAVE NEW PIN
      // ==========================================================

      final bool saved =
          await TransferPinService.setTransferPin(
        userId: userId,
        pin: newPin,
      );

      if (!mounted) return;

      if (!saved) {
        setState(() {
          _isSaving = false;
        });

        _showMessage(
          AppText.get('unable_to_change_transfer_pin'),
        );

        return;
      }

      setState(() {
        _isSaving = false;
      });

      _showMessage(
        AppText.get('transfer_pin_changed_successfully'),
      );

      await Future.delayed(
        const Duration(milliseconds: 700),
      );

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      debugPrint(
        'CHANGE TRANSFER PIN ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showMessage(
        AppText.get('unable_to_change_transfer_pin'),
      );
    }
  }

  Widget _buildPinField({
    required TextEditingController controller,
    required String label,
    required bool obscureText,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: TextInputType.number,
      maxLength: 6,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
      ],
      style: appFont.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        letterSpacing: 8,
      ),
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        counterText: '',
        labelText: label,
        prefixIcon: const Icon(
          Icons.lock_outline_rounded,
        ),
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            obscureText
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Theme.of(context)
                .colorScheme
                .primary,
            width: 2,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    final Color textColor =
        isDark ? Colors.white : Colors.black87;

    final Color secondaryTextColor =
        isDark ? Colors.white70 : Colors.black54;

    final appFontStyle = appFont;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppText.get('change_transfer_pin'),
          style: appFontStyle.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 500,
              ),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(
                            alpha: 0.12,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.pin_outlined,
                          size: 40,
                          color: Colors.blue,
                        ),
                      ),

                      const SizedBox(height: 24),

                      Text(
                        AppText.get(
                          'change_transfer_pin',
                        ),
                        textAlign: TextAlign.center,
                        style: appFontStyle.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        AppText.get(
                          'change_transfer_pin_description',
                        ),
                        textAlign: TextAlign.center,
                        style: appFontStyle.copyWith(
                          fontSize: 14,
                          color: secondaryTextColor,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 30),

                      _buildPinField(
                        controller:
                            _currentPinController,
                        label: AppText.get(
                          'current_transfer_pin',
                        ),
                        obscureText:
                            _hideCurrentPin,
                        onToggle: () {
                          setState(() {
                            _hideCurrentPin =
                                !_hideCurrentPin;
                          });
                        },
                      ),

                      const SizedBox(height: 18),

                      _buildPinField(
                        controller:
                            _newPinController,
                        label: AppText.get(
                          'new_transfer_pin',
                        ),
                        obscureText:
                            _hideNewPin,
                        onToggle: () {
                          setState(() {
                            _hideNewPin =
                                !_hideNewPin;
                          });
                        },
                      ),

                      const SizedBox(height: 18),

                      _buildPinField(
                        controller:
                            _confirmPinController,
                        label: AppText.get(
                          'confirm_new_transfer_pin',
                        ),
                        obscureText:
                            _hideConfirmPin,
                        onToggle: () {
                          setState(() {
                            _hideConfirmPin =
                                !_hideConfirmPin;
                          });
                        },
                      ),

                      const SizedBox(height: 8),

                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _isSaving
                              ? null
                              : _forgotTransferPin,
                          child: Text(
                            AppText.get(
                              'forgot_transfer_pin',
                            ),
                            style: appFontStyle.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed:
                              _isSaving
                                  ? null
                                  : _changePin,
                          style:
                              ElevatedButton.styleFrom(
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                16,
                              ),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  AppText.get(
                                    'save_new_pin',
                                  ),
                                  style:
                                      appFontStyle
                                          .copyWith(
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

        Future<void> _forgotTransferPin() async {
        final firebaseUser =
            FirebaseAuth.instance.currentUser;

        if (firebaseUser == null) {
          _showMessage(
            AppText.get('account_not_found'),
          );
          return;
        }

        final String email =
            firebaseUser.email?.trim() ?? '';

        if (email.isEmpty) {
          _showMessage(
            AppText.get('account_email_not_found'),
          );
          return;
        }

        final String userId =
            UserService.currentUserId;

        if (userId.isEmpty) {
          _showMessage(
            AppText.get('user_not_found'),
          );
          return;
        }

        try {
          final String? otp =
              await EmailOtpService.generateOtp(
            userId: userId,
            email: email,
          );

          if (!mounted) return;

          if (otp == null) {
            _showMessage(
              AppText.get(
                'unable_to_send_pin_reset_code',
              ),
            );
            return;
          }

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EmailOtpScreen(
                email: email,
                userId: userId,
                isRegistration: false,
                isPinReset: true,
              ),
            ),
          );
        } catch (e) {
          debugPrint(
            'FORGOT TRANSFER PIN ERROR: $e',
          );

          if (!mounted) return;

          _showMessage(
            AppText.get(
              'unable_to_send_pin_reset_code',
            ),
          );
        }
      }
}
