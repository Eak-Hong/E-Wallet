import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/app_text.dart';
import '../services/language_service.dart';

class ChangeEmailScreen extends StatefulWidget {
  final String currentEmail;

  const ChangeEmailScreen({
    super.key,
    required this.currentEmail,
  });

  @override
  State<ChangeEmailScreen> createState() =>
      _ChangeEmailScreenState();
}

class _ChangeEmailScreenState
    extends State<ChangeEmailScreen> {
  late final TextEditingController _emailController;

  bool _isValidEmail(String email) {
    return RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(email);
  }

  @override
  void initState() {
    super.initState();

    _emailController = TextEditingController(
      text: widget.currentEmail,
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _continue() {
    final email =
        _emailController.text.trim();

    if (email.isEmpty) {
      _showError(
        AppText.get('invalid_email'),
      );
      return;
    }

    if (!_isValidEmail(email)) {
      _showError(
        AppText.get('invalid_email'),
      );
      return;
    }

    if (email.toLowerCase() ==
        widget.currentEmail.toLowerCase()) {
      _showError(
        AppText.get('email_already_in_use'),
      );
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();

    Navigator.of(context).pop(email);
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        behavior:
            SnackBarBehavior.floating,
        margin:
            const EdgeInsets.all(16),
        backgroundColor:
            Colors.red.shade600,
        shape:
            RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(14),
        ),
        content: Text(
          message,
          style: GoogleFonts.notoSans(
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final language =
        LanguageService
            .languageNotifier
            .value;

    final scheme =
        Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor:
          scheme.surface,

      appBar: AppBar(
        title: Text(
          AppText.get('change_email'),
          style: GoogleFonts.notoSans(
            fontWeight:
                FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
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
                    CrossAxisAlignment.stretch,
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
                            .email_outlined,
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
                      'change_email',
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
                      'email',
                    ),
                    textAlign:
                        TextAlign.center,
                    style:
                        GoogleFonts.notoSans(
                      fontSize: 14,
                      color:
                          scheme.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(
                    height: 32,
                  ),

                  // ==================================================
                  // EMAIL FIELD
                  // ==================================================

                  TextField(
                    controller:
                        _emailController,
                    autofocus: true,
                    keyboardType:
                        TextInputType
                            .emailAddress,
                    textInputAction:
                        TextInputAction.done,
                    onSubmitted:
                        (_) => _continue(),
                    style:
                        GoogleFonts.notoSans(
                      color:
                          scheme.onSurface,
                    ),
                    decoration:
                        InputDecoration(
                      labelText:
                          AppText.get(
                        'email',
                      ),
                      prefixIcon:
                          Icon(
                        Icons
                            .email_outlined,
                        color:
                            scheme.primary,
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
                  // CONTINUE
                  // ==================================================

                  SizedBox(
                    height: 54,
                    child:
                        ElevatedButton(
                      onPressed:
                          _continue,
                      style:
                          ElevatedButton
                              .styleFrom(
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(
                            16,
                          ),
                        ),
                      ),
                      child: Text(
                        AppText.get(
                          'continue',
                        ),
                        style:
                            GoogleFonts
                                .notoSans(
                          fontSize: 16,
                          fontWeight:
                              FontWeight.bold,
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
                      onPressed: () {
                        FocusManager
                            .instance
                            .primaryFocus
                            ?.unfocus();

                        Navigator.of(
                          context,
                        ).pop();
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