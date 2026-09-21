import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/user_service.dart';
import '../services/language_service.dart';
import '../services/app_text.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState
    extends State<ChangePasswordScreen> {
  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController currentPasswordController =
      TextEditingController();

  final TextEditingController newPasswordController =
      TextEditingController();

  final TextEditingController confirmPasswordController =
      TextEditingController();

  // ============================================================
  // PASSWORD VISIBILITY
  // ============================================================

  bool hideCurrentPassword = true;
  bool hideNewPassword = true;
  bool hideConfirmPassword = true;

  // ============================================================
  // FONT
  // ============================================================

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

  // ============================================================
  // PASSWORD STRENGTH
  // ============================================================

  int get passwordStrength {
    final password =
        newPasswordController.text;

    if (password.isEmpty) {
      return 0;
    }

    int strength = 0;

    if (password.length >= 6) {
      strength++;
    }

    if (password.length >= 10) {
      strength++;
    }

    if (RegExp(r'[A-Z]').hasMatch(password)) {
      strength++;
    }

    if (RegExp(r'[0-9]').hasMatch(password)) {
      strength++;
    }

    if (RegExp(r'[!@#$%^&*(),.?":{}|<>_\-]')
        .hasMatch(password)) {
      strength++;
    }

    return strength;
  }

  String get passwordStrengthText {
    switch (passwordStrength) {
      case 1:
        return AppText.get(
          'password_strength_weak',
        );

      case 2:
        return AppText.get(
          'password_strength_fair',
        );

      case 3:
        return AppText.get(
          'password_strength_good',
        );

      case 4:
      case 5:
        return AppText.get(
          'password_strength_strong',
        );

      default:
        return AppText.get(
          'password_strength_empty',
        );
    }
  }

  // ============================================================
  // COLORS
  // ============================================================

  Color _primaryColor(BuildContext context) {
    return Theme.of(context).colorScheme.primary;
  }

  Color _secondaryColor(BuildContext context) {
    return Theme.of(context).colorScheme.secondary;
  }

  Color _textColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurface;
  }

  Color _secondaryTextColor(BuildContext context) {
    return Theme.of(context)
        .colorScheme
        .onSurfaceVariant;
  }

  Color _cardColor(BuildContext context) {
    return Theme.of(context)
        .colorScheme
        .surfaceContainerHighest;
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();

    super.dispose();
  }

  // ============================================================
  // SNACKBAR
  // ============================================================

  void _showMessage(
    String message, {
    bool isSuccess = false,
  }) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        backgroundColor: isSuccess
            ? Colors.green.shade600
            : Colors.red.shade600,
        content: Row(
          children: [
            Icon(
              isSuccess
                  ? Icons.check_circle_outline
                  : Icons.error_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: appFont.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CHANGE PASSWORD
  // ============================================================

  Future<void> _changePassword() async {
    final String currentPassword =
        currentPasswordController.text.trim();

    final String newPassword =
        newPasswordController.text.trim();

    final String confirmPassword =
        confirmPasswordController.text.trim();

    // ==========================================================
    // EMPTY FIELDS
    // ==========================================================

    if (currentPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      _showMessage(
        AppText.get('please_fill_all_fields'),
      );

      return;
    }

    // ==========================================================
    // PASSWORD LENGTH
    // ==========================================================

    if (newPassword.length < 6) {
      _showMessage(
        AppText.get('new_password_too_short'),
      );

      return;
    }

    // ==========================================================
    // CONFIRM PASSWORD
    // ==========================================================

    if (newPassword != confirmPassword) {
      _showMessage(
        AppText.get('new_passwords_do_not_match'),
      );

      return;
    }

    // ==========================================================
    // SAME PASSWORD
    // ==========================================================

    if (newPassword == currentPassword) {
      _showMessage(
        AppText.get('new_password_same'),
      );

      return;
    }

    // ==========================================================
    // CURRENT FIREBASE USER
    // ==========================================================

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        AppText.get('current_password_incorrect'),
      );

      return;
    }

    // ==========================================================
    // RE-AUTHENTICATE
    // ==========================================================

    try {
      final AuthCredential credential =
          EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(
        credential,
      );

      // ========================================================
      // UPDATE FIREBASE PASSWORD
      // ========================================================

      await user.updatePassword(newPassword);

      // ========================================================
      // UPDATE LOCAL USER SERVICE
      // ========================================================

      UserService.currentUserPassword =
          newPassword;

      // ========================================================
      // SUCCESS
      // ========================================================

      _showMessage(
        AppText.get(
          'password_changed_successfully',
        ),
        isSuccess: true,
      );

      Future.delayed(
        const Duration(milliseconds: 900),
        () {
          if (!mounted) {
            return;
          }

          Navigator.of(context).pop();
        },
      );
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          message = AppText.get(
            'current_password_incorrect',
          );
          break;

        case 'weak-password':
          message = AppText.get(
            'new_password_too_short',
          );
          break;

        case 'requires-recent-login':
          message = AppText.get(
            'current_password_incorrect',
          );
          break;

        default:
          message = e.message ??
              AppText.get(
                'current_password_incorrect',
              );
      }

      _showMessage(message);
    } catch (e) {
      _showMessage(
        AppText.get(
          'current_password_incorrect',
        ),
      );
    }
  }

  // ============================================================
  // PASSWORD FIELD
  // ============================================================

  Widget _passwordField({
    required BuildContext context,
    required TextEditingController controller,
    required String labelKey,
    required IconData icon,
    required bool obscureText,
    required VoidCallback onVisibilityPressed,
    TextInputAction textInputAction =
        TextInputAction.next,
    VoidCallback? onSubmitted,
  }) {
    final primaryColor =
        _primaryColor(context);

    final textColor =
        _textColor(context);

    final cardColor =
        _cardColor(context);

    return TextField(
      controller: controller,
      obscureText: obscureText,
      textInputAction: textInputAction,
      style: appFont.copyWith(
        color: textColor,
        fontWeight: FontWeight.w500,
      ),
      onSubmitted: (_) {
        onSubmitted?.call();
      },
      decoration: InputDecoration(
        labelText: AppText.get(labelKey),
        labelStyle: appFont.copyWith(
          color: Theme.of(context)
              .colorScheme
              .onSurfaceVariant,
        ),
        prefixIcon: Icon(
          icon,
          color: primaryColor,
        ),
        suffixIcon: IconButton(
          tooltip: AppText.get(
            obscureText
                ? 'show_password'
                : 'hide_password',
          ),
          icon: Icon(
            obscureText
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: onVisibilityPressed,
        ),
        filled: true,
        fillColor: cardColor,
        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(18),
          borderSide: BorderSide(
            color: Theme.of(context)
                .colorScheme
                .outline
                .withValues(alpha: 0.15),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(18),
          borderSide: BorderSide(
            color: primaryColor,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // PASSWORD STRENGTH CARD
  // ============================================================

  Widget _passwordStrengthCard(
    BuildContext context,
  ) {
    final primaryColor =
        _primaryColor(context);

    final secondaryColor =
        _secondaryColor(context);

    final textColor =
        _textColor(context);

    final secondaryTextColor =
        _secondaryTextColor(context);

    final strength =
        passwordStrength;

    final progress =
        strength / 5;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius:
            BorderRadius.circular(20),
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.65),
        border: Border.all(
          color: Theme.of(context)
              .colorScheme
              .outline
              .withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: primaryColor
                      .withValues(alpha: 0.12),
                  borderRadius:
                      BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.shield_outlined,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppText.get(
                    'password_strength',
                  ),
                  style: appFont.copyWith(
                    color: textColor,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ),
              Text(
                passwordStrengthText,
                style: appFont.copyWith(
                  color: strength >= 3
                      ? secondaryColor
                      : secondaryTextColor,
                  fontWeight:
                      FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius:
                BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor:
                  Theme.of(context)
                      .colorScheme
                      .outline
                      .withValues(alpha: 0.12),
              valueColor:
                  AlwaysStoppedAnimation<Color>(
                strength >= 4
                    ? Colors.green
                    : strength >= 3
                        ? secondaryColor
                        : primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            AppText.get(
              'password_requirement',
            ),
            style: appFont.copyWith(
              color: secondaryTextColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECURITY INFO CARD
  // ============================================================

  Widget _securityInfoCard(
    BuildContext context,
  ) {
    final primaryColor =
        _primaryColor(context);

    final textColor =
        _textColor(context);

    final secondaryTextColor =
        _secondaryTextColor(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius:
            BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primaryColor.withValues(alpha: 0.12),
            Colors.purple.withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: primaryColor
                  .withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.verified_user_outlined,
              color: primaryColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  AppText.get(
                    'password_security',
                  ),
                  style: appFont.copyWith(
                    color: textColor,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  AppText.get(
                    'password_security_description',
                  ),
                  style: appFont.copyWith(
                    color: secondaryTextColor,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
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
        final primaryColor =
            _primaryColor(context);

        final secondaryColor =
            _secondaryColor(context);

        final textColor =
            _textColor(context);

        final secondaryTextColor =
            _secondaryTextColor(context);

        return Scaffold(
          backgroundColor:
              Theme.of(context)
                  .colorScheme
                  .surface,

          appBar: AppBar(
            elevation: 0,
            backgroundColor:
                Colors.transparent,
            surfaceTintColor:
                Colors.transparent,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
              ),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            title: Text(
              AppText.get(
                'change_password',
              ),
              style: appFont.copyWith(
                color: textColor,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),

          body: SingleChildScrollView(
            physics:
                const BouncingScrollPhysics(),
            padding:
                const EdgeInsets.fromLTRB(
              20,
              8,
              20,
              30,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                // ==================================================
                // HEADER
                // ==================================================

                Container(
                  padding:
                      const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(28),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        primaryColor,
                        Color.lerp(
                              primaryColor,
                              Colors.purple,
                              0.55,
                            ) ??
                            Colors.purple,
                        secondaryColor,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor
                            .withValues(alpha: 0.22),
                        blurRadius: 22,
                        offset:
                            const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          color: Colors.white
                              .withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white
                                .withValues(alpha: 0.25),
                          ),
                        ),
                        child: const Icon(
                          Icons.lock_reset_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppText.get(
                                'change_password',
                              ),
                              style: appFont.copyWith(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppText.get(
                                'change_password_description',
                              ),
                              style: appFont.copyWith(
                                color: Colors.white
                                    .withValues(alpha: 0.88),
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ==================================================
                // CURRENT PASSWORD
                // ==================================================

                Text(
                  AppText.get(
                    'current_password',
                  ),
                  style: appFont.copyWith(
                    color: textColor,
                    fontSize: 15,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                _passwordField(
                  context: context,
                  controller:
                      currentPasswordController,
                  labelKey:
                      'current_password',
                  icon: Icons.lock_outline,
                  obscureText:
                      hideCurrentPassword,
                  onVisibilityPressed: () {
                    setState(() {
                      hideCurrentPassword =
                          !hideCurrentPassword;
                    });
                  },
                ),

                const SizedBox(height: 22),

                // ==================================================
                // NEW PASSWORD
                // ==================================================

                Text(
                  AppText.get(
                    'new_password',
                  ),
                  style: appFont.copyWith(
                    color: textColor,
                    fontSize: 15,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                _passwordField(
                  context: context,
                  controller:
                      newPasswordController,
                  labelKey:
                      'new_password',
                  icon: Icons.lock_reset_outlined,
                  obscureText:
                      hideNewPassword,
                  onVisibilityPressed: () {
                    setState(() {
                      hideNewPassword =
                          !hideNewPassword;
                    });
                  },
                ),

                const SizedBox(height: 14),

                // ==================================================
                // PASSWORD STRENGTH
                // ==================================================

                _passwordStrengthCard(
                  context,
                ),

                const SizedBox(height: 22),

                // ==================================================
                // CONFIRM PASSWORD
                // ==================================================

                Text(
                  AppText.get(
                    'confirm_password',
                  ),
                  style: appFont.copyWith(
                    color: textColor,
                    fontSize: 15,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                _passwordField(
                  context: context,
                  controller:
                      confirmPasswordController,
                  labelKey:
                      'confirm_password',
                  icon: Icons.verified_user_outlined,
                  obscureText:
                      hideConfirmPassword,
                  textInputAction:
                      TextInputAction.done,
                  onVisibilityPressed: () {
                    setState(() {
                      hideConfirmPassword =
                          !hideConfirmPassword;
                    });
                  },
                  onSubmitted:
                      _changePassword,
                ),

                const SizedBox(height: 22),

                // ==================================================
                // SECURITY INFO
                // ==================================================

                _securityInfoCard(
                  context,
                ),

                const SizedBox(height: 28),

                // ==================================================
                // CHANGE PASSWORD BUTTON
                // ==================================================

                SizedBox(
                  height: 58,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          primaryColor,
                          secondaryColor,
                        ],
                      ),
                      borderRadius:
                          BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor
                              .withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset:
                              const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed:
                          _changePassword,
                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            Colors.transparent,
                        foregroundColor:
                            Colors.white,
                        shadowColor:
                            Colors.transparent,
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(18),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.lock_reset_rounded,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            AppText.get(
                              'change_password',
                            ),
                            style: appFont.copyWith(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                Text(
                  AppText.get(
                    'password_security_reminder',
                  ),
                  textAlign: TextAlign.center,
                  style: appFont.copyWith(
                    color: secondaryTextColor,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}