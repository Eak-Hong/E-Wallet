import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/language_service.dart';
import '../services/settings_service.dart';
import '../services/app_text.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  final TextEditingController emailController =
      TextEditingController();

  bool _isSending = false;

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
    emailController.dispose();
    super.dispose();
  }

  // ============================================================
  // SEND PASSWORD RESET EMAIL
  // ============================================================

  Future<void> _sendResetEmail() async {
    final String email =
        emailController.text.trim();

    if (email.isEmpty) {
      _showMessage(
        AppText.get('please_enter_email'),
        isError: true,
      );
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      setState(() {
        _isSending = false;
      });

      _showMessage(
        AppText.get(
          'password_reset_email_sent',
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _isSending = false;
      });

      String message;

      switch (e.code) {
        case 'invalid-email':
          message = AppText.get(
            'invalid_email_address',
          );
          break;

        case 'user-not-found':
          message = AppText.get(
            'email_not_registered',
          );
          break;

        case 'too-many-requests':
          message = AppText.get(
            'too_many_requests',
          );
          break;

        default:
          message = AppText.get(
            'password_reset_failed',
          );
      }

      _showMessage(
        message,
        isError: true,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSending = false;
      });

      _showMessage(
        AppText.get(
          'password_reset_failed',
        ),
        isError: true,
      );
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        backgroundColor:
            isError ? Colors.red.shade600 : null,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(14),
        ),
        content: Text(
          message,
          style: appFont.copyWith(
            color: Colors.white,
          ),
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
        return ValueListenableBuilder<bool>(
          valueListenable:
              SettingsService.darkModeNotifier,
          builder: (
            context,
            isDarkMode,
            child,
          ) {
            final theme =
                Theme.of(context);

            final colors =
                theme.colorScheme;

            return Scaffold(
              backgroundColor:
                  colors.surface,

              appBar: AppBar(
                leading: IconButton(
                  icon: const Icon(
                    Icons.arrow_back,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
                title: Text(
                  AppText.get(
                    'forgot_password',
                  ),
                  style: appFont.copyWith(
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ),

              body: SafeArea(
                child: Center(
                  child:
                      SingleChildScrollView(
                    padding:
                        const EdgeInsets.all(
                      24,
                    ),
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(
                        maxWidth: 470,
                      ),
                      child: Container(
                        padding:
                            const EdgeInsets.all(
                          24,
                        ),
                        decoration:
                            BoxDecoration(
                          color:
                              colors.surface,
                          borderRadius:
                              BorderRadius.circular(
                            28,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(
                                alpha:
                                    isDarkMode
                                        ? 0.25
                                        : 0.08,
                              ),
                              blurRadius: 30,
                              offset:
                                  const Offset(
                                0,
                                12,
                              ),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .center,
                          children: [
                            // ==========================================
                            // ICON
                            // ==========================================

                            Container(
                              width: 80,
                              height: 80,
                              decoration:
                                  BoxDecoration(
                                color: colors
                                    .primary
                                    .withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  24,
                                ),
                              ),
                              child: Icon(
                                Icons
                                    .lock_reset_rounded,
                                size: 42,
                                color:
                                    colors.primary,
                              ),
                            ),

                            const SizedBox(
                              height: 24,
                            ),

                            // ==========================================
                            // TITLE
                            // ==========================================

                            Text(
                              AppText.get(
                                'reset_your_password',
                              ),
                              textAlign:
                                  TextAlign.center,
                              style:
                                  appFont.copyWith(
                                color: colors
                                    .onSurface,
                                fontSize: 24,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),

                            const SizedBox(
                              height: 12,
                            ),

                            // ==========================================
                            // DESCRIPTION
                            // ==========================================

                            Text(
                              AppText.get(
                                'forgot_password_description',
                              ),
                              textAlign:
                                  TextAlign.center,
                              style:
                                  appFont.copyWith(
                                color: colors
                                    .onSurfaceVariant,
                                fontSize: 14,
                                height: 1.5,
                              ),
                            ),

                            const SizedBox(
                              height: 28,
                            ),

                            // ==========================================
                            // EMAIL FIELD
                            // ==========================================

                            TextField(
                              controller:
                                  emailController,
                              keyboardType:
                                  TextInputType
                                      .emailAddress,
                              textInputAction:
                                  TextInputAction
                                      .done,
                              onSubmitted:
                                  (_) {
                                if (!_isSending) {
                                  _sendResetEmail();
                                }
                              },
                              style:
                                  appFont.copyWith(
                                color: colors
                                    .onSurface,
                                fontSize: 15,
                              ),
                              decoration:
                                  InputDecoration(
                                labelText:
                                    AppText.get(
                                  'email',
                                ),
                                hintText:
                                    AppText.get(
                                  'enter_email',
                                ),
                                labelStyle:
                                    appFont.copyWith(
                                  color: colors
                                      .onSurfaceVariant,
                                ),
                                hintStyle:
                                    appFont.copyWith(
                                  color: colors
                                      .onSurfaceVariant
                                      .withValues(
                                    alpha: 0.65,
                                  ),
                                ),
                                prefixIcon:
                                    Icon(
                                  Icons
                                      .email_outlined,
                                  color:
                                      colors.primary,
                                ),
                                filled: true,
                                fillColor: colors
                                    .surfaceContainerHighest
                                    .withValues(
                                  alpha: 0.45,
                                ),
                                border:
                                    OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    16,
                                  ),
                                  borderSide:
                                      BorderSide.none,
                                ),
                                enabledBorder:
                                    OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    16,
                                  ),
                                  borderSide:
                                      BorderSide(
                                    color: colors
                                        .outlineVariant,
                                  ),
                                ),
                                focusedBorder:
                                    OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    16,
                                  ),
                                  borderSide:
                                      BorderSide(
                                    color: colors
                                        .primary,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(
                              height: 22,
                            ),

                            // ==========================================
                            // SEND BUTTON
                            // ==========================================

                            SizedBox(
                              width:
                                  double.infinity,
                              height: 54,
                              child:
                                  ElevatedButton(
                                onPressed:
                                    _isSending
                                        ? null
                                        : _sendResetEmail,
                                style:
                                    ElevatedButton
                                        .styleFrom(
                                  backgroundColor:
                                      colors.primary,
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
                                child: _isSending
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child:
                                            CircularProgressIndicator(
                                          strokeWidth:
                                              2,
                                          color:
                                              Colors.white,
                                        ),
                                      )
                                    : Text(
                                        AppText.get(
                                          'send_reset_link',
                                        ),
                                        style:
                                            appFont
                                                .copyWith(
                                          color:
                                              Colors.white,
                                          fontSize:
                                              16,
                                          fontWeight:
                                              FontWeight
                                                  .bold,
                                        ),
                                      ),
                              ),
                            ),

                            const SizedBox(
                              height: 18,
                            ),

                            // ==========================================
                            // BACK TO LOGIN
                            // ==========================================

                            TextButton(
                              onPressed: () {
                                Navigator.pop(
                                  context,
                                );
                              },
                              child: Text(
                                AppText.get(
                                  'back_to_login',
                                ),
                                style:
                                    appFont.copyWith(
                                  color:
                                      colors.primary,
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
          },
        );
      },
    );
  }
}