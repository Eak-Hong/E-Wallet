
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/app_text.dart';

class VerifyPasswordScreen extends StatefulWidget {
  const VerifyPasswordScreen({
    super.key,
  });

  @override
  State<VerifyPasswordScreen> createState() =>
      _VerifyPasswordScreenState();
}

class _VerifyPasswordScreenState
    extends State<VerifyPasswordScreen> {
  final TextEditingController _passwordController =
      TextEditingController();

  bool _hidePassword = true;
  bool _verifying = false;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // VERIFY PASSWORD
  // ============================================================

  Future<void> _submit() async {
    final password =
        _passwordController.text.trim();

    if (password.isEmpty) {
      return;
    }

    if (_verifying) return;

    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _verifying = true;
    });

    try {
      User? user =
          FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          _verifying = false;
        });

        _showError(
          AppText.get('account_not_found'),
        );

        return;
      }

      await user.reload();

      user =
          FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          _verifying = false;
        });

        _showError(
          AppText.get('account_not_found'),
        );

        return;
      }

      final email =
          user.email?.trim() ?? '';

      if (email.isEmpty) {
        if (!mounted) return;

        setState(() {
          _verifying = false;
        });

        _showError(
          AppText.get(
            'account_email_not_found',
          ),
        );

        return;
      }

      final credential =
          EmailAuthProvider.credential(
        email: email,
        password: password,
      );

      await user.reauthenticateWithCredential(
        credential,
      );

      if (!mounted) return;

      // Password is correct.
      Navigator.of(context).pop(true);
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'PASSWORD VERIFICATION ERROR: ${e.code}',
      );

      if (!mounted) return;

      setState(() {
        _verifying = false;
      });

      String message;

      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          message = AppText.get(
            'incorrect_password',
          );
          break;

        case 'too-many-requests':
          message = AppText.get(
            'too_many_requests',
          );
          break;

        case 'user-mismatch':
          message = AppText.get(
            'password_verification_failed',
          );
          break;

        default:
          message = AppText.get(
            'password_verification_failed',
          );
      }

      _showError(message);
    } catch (e) {
      debugPrint(
        'PASSWORD VERIFICATION UNKNOWN ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _verifying = false;
      });

      _showError(
        AppText.get(
          'password_verification_failed',
        ),
      );
    }
  }

  // ============================================================
  // ERROR MESSAGE
  // ============================================================

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        backgroundColor: Colors.red.shade600,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(14),
        ),
        content: Text(
          message,
          style: GoogleFonts.notoSans(
            color: Colors.white,
            fontWeight: FontWeight.w500,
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
    final theme =
        Theme.of(context);

    final scheme =
        theme.colorScheme;

    return Scaffold(
      backgroundColor:
          scheme.surface,

      appBar: AppBar(
        title: Text(
          AppText.get(
            'verify_current_password',
          ),
          style: GoogleFonts.notoSans(
            fontWeight:
                FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior
                  .onDrag,
          padding:
              const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(
                maxWidth: 450,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .stretch,
                children: [
                  const SizedBox(
                    height: 40,
                  ),

                  // ==================================================
                  // ICON
                  // ==================================================

                  Center(
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration:
                          BoxDecoration(
                        color:
                            scheme.primaryContainer,
                        borderRadius:
                            BorderRadius.circular(
                          28,
                        ),
                      ),
                      child: Icon(
                        Icons
                            .lock_outline_rounded,
                        size: 48,
                        color:
                            scheme.primary,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 28,
                  ),

                  // ==================================================
                  // TITLE
                  // ==================================================

                  Text(
                    AppText.get(
                      'verify_current_password',
                    ),
                    textAlign:
                        TextAlign.center,
                    style:
                        GoogleFonts.notoSans(
                      fontSize: 24,
                      fontWeight:
                          FontWeight.bold,
                      color:
                          scheme.onSurface,
                    ),
                  ),

                  const SizedBox(
                    height: 12,
                  ),

                  Text(
                    AppText.get(
                      'current_password',
                    ),
                    textAlign:
                        TextAlign.center,
                    style:
                        GoogleFonts.notoSans(
                      fontSize: 14,
                      height: 1.5,
                      color:
                          scheme.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(
                    height: 32,
                  ),

                  // ==================================================
                  // PASSWORD
                  // ==================================================

                  TextField(
                    controller:
                        _passwordController,
                    obscureText:
                        _hidePassword,
                    autofocus: true,
                    enabled:
                        !_verifying,
                    textInputAction:
                        TextInputAction.done,
                    onSubmitted:
                        (_) => _submit(),
                    style:
                        GoogleFonts.notoSans(
                      color:
                          scheme.onSurface,
                    ),
                    decoration:
                        InputDecoration(
                      labelText:
                          AppText.get(
                        'current_password',
                      ),
                      prefixIcon:
                          Icon(
                        Icons
                            .lock_outline,
                        color:
                            scheme.primary,
                      ),
                      suffixIcon:
                          IconButton(
                        onPressed:
                            _verifying
                                ? null
                                : () {
                                    setState(() {
                                      _hidePassword =
                                          !_hidePassword;
                                    });
                                  },
                        icon: Icon(
                          _hidePassword
                              ? Icons
                                  .visibility_off_outlined
                              : Icons
                                  .visibility_outlined,
                        ),
                      ),
                      filled: true,
                      fillColor: scheme
                          .surfaceContainerHighest
                          .withValues(
                        alpha: 0.45,
                      ),
                      border:
                          OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(
                          16,
                        ),
                        borderSide:
                            BorderSide(
                          color:
                              scheme.outlineVariant,
                        ),
                      ),
                      enabledBorder:
                          OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(
                          16,
                        ),
                        borderSide:
                            BorderSide(
                          color:
                              scheme.outlineVariant,
                        ),
                      ),
                      focusedBorder:
                          OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(
                          16,
                        ),
                        borderSide:
                            BorderSide(
                          color:
                              scheme.primary,
                          width: 2,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 24,
                  ),

                  // ==================================================
                  // VERIFY BUTTON
                  // ==================================================

                  SizedBox(
                    height: 54,
                    child:
                        ElevatedButton(
                      onPressed:
                          _verifying
                              ? null
                              : _submit,
                      style:
                          ElevatedButton
                              .styleFrom(
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            16,
                          ),
                        ),
                      ),
                      child: _verifying
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child:
                                  CircularProgressIndicator(
                                strokeWidth:
                                    2.5,
                              ),
                            )
                          : Text(
                              AppText.get(
                                'verify',
                              ),
                              style:
                                  GoogleFonts
                                      .notoSans(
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
                    height: 12,
                  ),

                  // ==================================================
                  // CANCEL
                  // ==================================================

                  SizedBox(
                    height: 54,
                    child:
                        TextButton(
                      onPressed:
                          _verifying
                              ? null
                              : () {
                                  FocusManager
                                      .instance
                                      .primaryFocus
                                      ?.unfocus();

                                  Navigator.of(
                                    context,
                                  ).pop(false);
                                },
                      child: Text(
                        AppText.get(
                          'cancel',
                        ),
                        style:
                            GoogleFonts
                                .notoSans(
                          fontWeight:
                              FontWeight.w600,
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
    );
  }
}


