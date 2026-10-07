import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/transfer_pin_service.dart';
import '../services/user_service.dart';
import '../services/language_service.dart';
import '../services/settings_service.dart';
import '../services/app_text.dart';
import 'dashboard_screen.dart';

class SetTransferPinScreen extends StatefulWidget {
  final String userId;

  const SetTransferPinScreen({
    super.key,
    required this.userId,
  });

  @override
  State<SetTransferPinScreen> createState() =>
      _SetTransferPinScreenState();
}

class _SetTransferPinScreenState
    extends State<SetTransferPinScreen> {
  final TextEditingController _pinController =
      TextEditingController();

  final TextEditingController _confirmPinController =
      TextEditingController();

  bool _hidePin = true;
  bool _hideConfirmPin = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _pinController.dispose();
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
            style: GoogleFonts.notoSans(),
          ),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  Future<void> _savePin() async {
    final String pin =
        _pinController.text.trim();

    final String confirmPin =
        _confirmPinController.text.trim();

    if (pin.length != 6) {
      _showMessage(
        AppText.get('transfer_pin_6_digits'),
      );
      return;
    }

    if (confirmPin.length != 6) {
      _showMessage(
        AppText.get('confirm_6_digit_pin'),
      );
      return;
    }

    if (pin != confirmPin) {
      _showMessage(
        AppText.get('pins_do_not_match'),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    FocusScope.of(context).unfocus();

    try {
      // ==========================================================
      // SAVE TRANSFER PIN
      // ==========================================================

      final bool saved =
          await TransferPinService.setTransferPin(
        userId: widget.userId,
        pin: pin,
      );

      if (!mounted) return;

      if (!saved) {
        setState(() {
          _isSaving = false;
        });

        _showMessage(
          AppText.get('unable_save_transfer_pin'),
        );

        return;
      }

      // ==========================================================
      // GET CURRENT USER PROFILE
      // ==========================================================

      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(widget.userId)
              .get();

      if (!mounted) return;

      if (!userDoc.exists ||
          userDoc.data() == null) {
        setState(() {
          _isSaving = false;
        });

        _showMessage(
          AppText.get('user_profile_not_found'),
        );

        return;
      }

      final Map<String, dynamic> userData =
          userDoc.data()!;

      // ==========================================================
      // INITIALIZE CURRENT USER
      // ==========================================================

      UserService.setCurrentUser(
        userId: widget.userId,
        userName:
            userData['fullName'] ?? '',
        email:
            userData['email'] ??
                '',
        phone:
            userData['phone'] ??
                '',
      );

      // ==========================================================
      // LOAD USER LANGUAGE
      // ==========================================================

      await LanguageService.loadUserLanguage(
        widget.userId,
      );

      if (!mounted) return;

      // ==========================================================
      // LOAD USER SETTINGS
      // ==========================================================

      await SettingsService.loadUserSettings(
        widget.userId,
      );

      if (!mounted) return;

      // ==========================================================
      // GO TO DASHBOARD
      // ==========================================================

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) =>
              const DashboardScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      debugPrint(
        'SET TRANSFER PIN / INITIALIZATION ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showMessage(
        AppText.get('unable_complete_registration'),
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
      style: GoogleFonts.notoSans(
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
            color: Theme.of(context).colorScheme.primary,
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

    final appFont =
        GoogleFonts.notoSans();

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(
            AppText.get('set_transfer_pin'),
            style: appFont.copyWith(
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
                            'create_transfer_pin',
                          ),
                          textAlign: TextAlign.center,
                          style: appFont.copyWith(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          AppText.get(
                            'create_transfer_pin_description',
                          ),
                          textAlign: TextAlign.center,
                          style: appFont.copyWith(
                            fontSize: 14,
                            color: secondaryTextColor,
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 30),

                        _buildPinField(
                          controller: _pinController,
                          label: AppText.get(
                            'transfer_pin',
                          ),
                          obscureText: _hidePin,
                          onToggle: () {
                            setState(() {
                              _hidePin = !_hidePin;
                            });
                          },
                        ),

                        const SizedBox(height: 18),

                        _buildPinField(
                          controller:
                              _confirmPinController,
                          label: AppText.get(
                            'confirm_transfer_pin',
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

                        const SizedBox(height: 28),

                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed:
                                _isSaving
                                    ? null
                                    : _savePin,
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
                                      'continue_to_dashboard',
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
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
