import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';
import '../services/email_otp_service.dart';
import '../services/app_text.dart';
import 'set_transfer_pin_screen.dart';
import 'reset_transfer_pin_screen.dart';
import '../services/session_service.dart';

import '../services/admin_service.dart';
import 'admin_dashboard_screen.dart';

import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../services/onesignal_web_service.dart';
import '../services/fcm_service.dart';

class EmailOtpScreen extends StatefulWidget {
  final String email;
  final String userId;
  final bool isRegistration;
  final bool isPinReset;

  const EmailOtpScreen({
    super.key,
    required this.email,
    required this.userId,
    required this.isRegistration,
    this.isPinReset = false,
  });

  @override
  State<EmailOtpScreen> createState() => _EmailOtpScreenState();
}

class _EmailOtpScreenState extends State<EmailOtpScreen> {
  // ============================================================
  // OTP CONTROLLERS
  // ============================================================

  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());

  final List<FocusNode> _otpFocusNodes =
      List.generate(6, (_) => FocusNode());

  // ============================================================
  // STATE
  // ============================================================

  bool _isVerifying = false;
  bool _isResending = false;

  Timer? _resendTimer;

  int _resendSeconds = 0;

  // ============================================================
  // GET ENTERED OTP
  // ============================================================

  String get _enteredOtp {
    return _otpControllers
        .map((controller) => controller.text)
        .join();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _resendTimer?.cancel();

    for (final controller in _otpControllers) {
      controller.dispose();
    }

    for (final node in _otpFocusNodes) {
      node.dispose();
    }

    super.dispose();
  }

  // ============================================================
  // OTP CHANGED
  // ============================================================

  void _onOtpChanged(String value, int index) {
    if (value.isEmpty) {
      if (index > 0) {
        _otpFocusNodes[index - 1].requestFocus();
      }

      setState(() {});
      return;
    }

    // ------------------------------------------------------------
    // HANDLE PASTE / MULTIPLE DIGITS
    // ------------------------------------------------------------

    if (value.length > 1) {
      final String digits = value.replaceAll(
        RegExp(r'[^0-9]'),
        '',
      );

      if (digits.isEmpty) {
        _otpControllers[index].clear();
        setState(() {});
        return;
      }

      int currentIndex = index;

      for (
        int i = 0;
        i < digits.length && currentIndex < 6;
        i++
      ) {
        _otpControllers[currentIndex].text = digits[i];
        currentIndex++;
      }

      if (currentIndex >= 6) {
        _otpFocusNodes[5].unfocus();
      } else {
        _otpFocusNodes[currentIndex].requestFocus();
      }

      setState(() {});
      return;
    }

    // ------------------------------------------------------------
    // MOVE TO NEXT BOX
    // ------------------------------------------------------------

    if (index < 5) {
      _otpFocusNodes[index + 1].requestFocus();
    } else {
      _otpFocusNodes[index].unfocus();
    }

    setState(() {});
  }

  // ============================================================
  // OTP BOX
  // ============================================================

  Widget _buildOtpBox(
    BuildContext context,
    int index,
    bool isDark,
  ) {
    final Color primaryTextColor =
        isDark ? Colors.white : Colors.black87;

    final Color borderColor =
        Theme.of(context)
            .colorScheme
            .outline
            .withValues(alpha: 0.35);

    return SizedBox(
      width: 44,
      height: 56,
      child: TextField(
        controller: _otpControllers[index],
        focusNode: _otpFocusNodes[index],
        enabled: !_isVerifying && !_isResending,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
        ],
        maxLength: 1,
        style: GoogleFonts.notoSans(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: primaryTextColor,
        ),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: isDark
              ? const Color(0xFF2A2A2A)
              : const Color(0xFFF7F8FC),
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: borderColor,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: borderColor,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.primary,
              width: 2,
            ),
          ),
        ),
        onChanged: (value) {
          _onOtpChanged(value, index);
        },
      ),
    );
  }

  // ============================================================
  // VERIFY OTP
  // ============================================================

  Future<void> _verifyOtp() async {
    final String otp = _enteredOtp.trim();

    if (otp.isEmpty) {
      _showMessage(
        AppText.get('please_enter_verification_code'),
      );
      return;
    }

    if (otp.length != 6) {
      _showMessage(
        AppText.get('verification_code_six_digits'),
      );
      return;
    }

    setState(() {
      _isVerifying = true;
    });

    FocusScope.of(context).unfocus();

    try {
      debugPrint('================================');
      debugPrint('OTP VERIFY START');
      debugPrint('USER ID: ${widget.userId}');
      debugPrint('OTP ENTERED');
      debugPrint('================================');

      final bool verified =
          await EmailOtpService.verifyOtp(
        userId: widget.userId,
        otp: otp,
      );

      debugPrint(
        'OTP VERIFY RESULT: $verified',
      );

      if (!mounted) return;

      if (!verified) {
        setState(() {
          _isVerifying = false;
        });

        _showMessage(
          AppText.get('invalid_or_expired_verification_code'),
        );

        return;
      }

      setState(() {
        _isVerifying = false;
      });

      debugPrint(
        'OTP VERIFIED SUCCESSFULLY',
      );

      _showMessage(
        AppText.get('email_verification_successful'),
      );

      await Future.delayed(
        const Duration(milliseconds: 500),
      );

      if (!mounted) return;

          if (widget.isRegistration) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => SetTransferPinScreen(
              userId: widget.userId,
            ),
          ),
        );
      } else if (widget.isPinReset) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ResetTransferPinScreen(
              userId: widget.userId,
            ),
          ),
        );

        } else {
          // Create the active session only after OTP succeeds.
          await SessionService.createSession(widget.userId);

          // Attach this device to the user's OneSignal identity.
          try {
            if (kIsWeb) {
              await OneSignalWebService.login(widget.userId);
            } else {
              OneSignal.login(widget.userId);
            }
          } catch (e) {
            debugPrint('OneSignal login skipped: $e');
          }

          // Save the FCM token only after OTP succeeds.
          try {
            await FcmService.saveToken(
              userId: widget.userId,
            );
          } catch (e) {
            debugPrint('FCM token save skipped: $e');
          }

          if (!mounted) return;


            final bool isAdmin =
                await AdminService.isCurrentUserAdmin();

            if (!mounted) return;

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => isAdmin
                    ? const AdminDashboardScreen()
                    : const DashboardScreen(),
              ),
            );

        }

    } catch (e) {
      debugPrint('================================');
      debugPrint('OTP VERIFICATION ERROR');
      debugPrint('$e');
      debugPrint('================================');

      if (!mounted) return;

      setState(() {
        _isVerifying = false;
      });

      _showMessage(
        AppText.get('verification_failed_try_again'),
      );
    }
  }

  // ============================================================
  // RESEND OTP
  // ============================================================

  Future<void> _resendOtp() async {
    if (_isResending ||
        _isVerifying ||
        _resendSeconds > 0) {
      return;
    }

    setState(() {
      _isResending = true;
    });

    try {
      debugPrint('================================');
      debugPrint('RESEND OTP START');
      debugPrint('USER ID: ${widget.userId}');
      debugPrint('EMAIL: ${widget.email}');
      debugPrint('================================');

      final String? newOtp =
          await EmailOtpService.generateOtp(
        userId: widget.userId,
        email: widget.email,
      );

      if (!mounted) return;

      if (newOtp == null) {
        setState(() {
          _isResending = false;
        });

        _showMessage(
          AppText.get('unable_to_resend_verification_code'),
        );

        return;
      }

      setState(() {
        _isResending = false;
      });

      // ----------------------------------------------------------
      // CLEAR OLD OTP
      // ----------------------------------------------------------

      for (final controller in _otpControllers) {
        controller.clear();
      }

      _otpFocusNodes[0].requestFocus();

      // ----------------------------------------------------------
      // START 60 SECOND COUNTDOWN
      // ----------------------------------------------------------

      _startResendTimer();

      debugPrint('NEW OTP GENERATED AND SENT');
      debugPrint('OTP RESENT SUCCESSFULLY');

      _showMessage(
        AppText.get('new_verification_code_generated'),
      );
    } catch (e) {
      debugPrint('================================');
      debugPrint('RESEND OTP ERROR');
      debugPrint('$e');
      debugPrint('================================');

      if (!mounted) return;

      setState(() {
        _isResending = false;
      });

      _showMessage(
        AppText.get('failed_to_resend_code'),
      );
    }
  }

  // ============================================================
  // RESEND TIMER
  // ============================================================

  void _startResendTimer() {
    _resendTimer?.cancel();

    setState(() {
      _resendSeconds = 60;
    });

    _resendTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_resendSeconds <= 1) {
          timer.cancel();

          setState(() {
            _resendSeconds = 0;
          });
        } else {
          setState(() {
            _resendSeconds--;
          });
        }
      },
    );
  }

  // ============================================================
  // SHOW MESSAGE
  // ============================================================

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        content: Text(
          message,
          style: GoogleFonts.notoSans(),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    final Color primaryTextColor =
        isDark ? Colors.white : Colors.black87;

    final Color secondaryTextColor =
        isDark ? Colors.white70 : Colors.black54;

    final Color cardColor =
        isDark
            ? const Color(0xFF1E1E1E)
            : Colors.white;

    final appFont =
        GoogleFonts.notoSans();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const LoginScreen(),
              ),
            );
          },
        ),
        title: Text(
          AppText.get('email_verification'),
          style: appFont.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: Card(
              color: cardColor,
              elevation: 0,

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(24),

                side: BorderSide(
                  color: Theme.of(context)
                      .colorScheme
                      .outline
                      .withValues(alpha: 0.08),
                ),
              ),

              child: Padding(
                padding: const EdgeInsets.all(24),

                child: Column(
                  children: [

                    // ==================================================
                    // ICON
                    // ==================================================

                    Container(
                      width: 72,
                      height: 72,

                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(
                          alpha: 0.12,
                        ),

                        borderRadius:
                            BorderRadius.circular(22),
                      ),

                      child: const Icon(
                        Icons.mark_email_read_outlined,
                        size: 36,
                        color: Colors.blue,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ==================================================
                    // TITLE
                    // ==================================================

                    Text(
                      AppText.get('verify_your_email'),

                      style: appFont.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: primaryTextColor,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // ==================================================
                    // DESCRIPTION
                    // ==================================================

                    Text(
                      AppText.get(
                        'enter_six_digit_code_to_continue',
                      ),

                      textAlign: TextAlign.center,

                      style: appFont.copyWith(
                        fontSize: 14,
                        color: secondaryTextColor,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // ==================================================
                    // EMAIL
                    // ==================================================

                    Text(
                      widget.email,

                      textAlign: TextAlign.center,

                      style: appFont.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: primaryTextColor,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ==================================================
                    // 6 OTP BOXES
                    // ==================================================

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,

                      children: List.generate(
                        6,
                        (index) => _buildOtpBox(
                          context,
                          index,
                          isDark,
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ==================================================
                    // VERIFY BUTTON
                    // ==================================================

                    SizedBox(
                      width: double.infinity,
                      height: 52,

                      child: ElevatedButton(
                        onPressed:
                            _isVerifying ||
                                    _isResending
                                ? null
                                : _verifyOtp,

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

                        child:
                            _isVerifying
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
                                      'verify_code',
                                    ),

                                    style:
                                        appFont.copyWith(
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ==================================================
                    // RESEND
                    // ==================================================

                    TextButton(
                      onPressed:
                          _isVerifying ||
                                  _isResending ||
                                  _resendSeconds > 0
                              ? null
                              : _resendOtp,

                      child: _isResending
                          ? Row(
                              mainAxisSize:
                                  MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(
                                  width: 8,
                                ),
                                Text(
                                  AppText.get(
                                    'sending',
                                  ),
                                  style:
                                      appFont.copyWith(
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              _resendSeconds > 0
                                  ? '${AppText.get('resend_code')} ($_resendSeconds)'
                                  : AppText.get(
                                      'resend_code',
                                    ),

                              style:
                                  appFont.copyWith(
                                fontWeight:
                                    FontWeight.bold,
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
    );
  }
}