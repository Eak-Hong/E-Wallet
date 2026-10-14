import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:flutter/foundation.dart';
import '../services/onesignal_web_service.dart';
import '../services/session_service.dart';

import 'register_screen.dart';
import 'dashboard_screen.dart';
import 'email_otp_screen.dart';
import 'forgot_password_screen.dart';
import '../services/email_otp_service.dart';
import '../services/user_service.dart';
import '../services/settings_service.dart';
import '../services/language_service.dart';
import '../services/app_text.dart';
import '../services/fcm_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController =
      TextEditingController();

  final TextEditingController passwordController =
      TextEditingController();

  bool hidePassword = true;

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
    passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // LANGUAGE
  // ============================================================

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return ValueListenableBuilder<String>(
          valueListenable:
              LanguageService.languageNotifier,
          builder: (context, language, child) {
            final theme = Theme.of(context);
            final colors = theme.colorScheme;

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(24),
              ),
              title: Text(
                AppText.get('choose_language'),
                style: appFont.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _languageOption(
                    context: dialogContext,
                    flag: '🇬🇧',
                    title: 'English',
                    language: 'English',
                    selected:
                        language == 'English',
                  ),
                  _languageOption(
                    context: dialogContext,
                    flag: '🇰🇭',
                    title: 'ភាសាខ្មែរ',
                    language: 'Khmer',
                    selected:
                        language == 'Khmer',
                  ),
                  _languageOption(
                    context: dialogContext,
                    flag: '🇨🇳',
                    title: '中文',
                    language: 'Chinese',
                    selected:
                        language == 'Chinese',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _languageOption({
    required BuildContext context,
    required String flag,
    required String title,
    required String language,
    required bool selected,
  }) {
    final colors =
        Theme.of(context).colorScheme;

    TextStyle titleFont;

    if (language == 'Khmer') {
      titleFont =
          GoogleFonts.notoSansKhmer();
    } else if (language == 'Chinese') {
      titleFont =
          GoogleFonts.notoSansSc();
    } else {
      titleFont =
          GoogleFonts.notoSans();
    }

    return Container(
      margin:
          const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: selected
            ? colors.primary
                .withValues(alpha: 0.10)
            : colors.surface,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color: selected
              ? colors.primary
              : colors.outlineVariant,
        ),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(16),
        ),
        leading: Text(
          flag,
          style: const TextStyle(
            fontSize: 25,
          ),
        ),
        title: Text(
          title,
          style: titleFont.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        trailing: selected
            ? Icon(
                Icons.check_circle,
                color: colors.primary,
              )
            : null,
        onTap: () {
          LanguageService.setDefaultLanguage(
            language,
          );

          Navigator.pop(context);
        },
      ),
    );
  }

  // ============================================================
  // DARK MODE
  // ============================================================

  void _toggleDarkMode(
    bool currentValue,
  ) {
    SettingsService.setDarkModeEnabled(
      'guest',
      !currentValue,
    );
  }

  // ============================================================
  // LOGIN
  // ============================================================

  Future<void> _login() async {
    final String email =
        emailController.text.trim();

    final String password =
        passwordController.text.trim();

    final messenger =
        ScaffoldMessenger.of(context);

    // ==========================================================
    // VALIDATE INPUT
    // ==========================================================

    if (email.isEmpty || password.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          behavior:
              SnackBarBehavior.floating,
          margin:
              const EdgeInsets.all(16),
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
          ),
          content: Text(
            AppText.get(
              'please_enter_email_password',
            ),
            style: appFont,
          ),
        ),
      );

      return;
    }

    try {
      // ========================================================
      // FIREBASE AUTHENTICATION
      // ========================================================

      final UserCredential
          userCredential =
          await FirebaseAuth.instance
              .signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? firebaseUser =
          userCredential.user;

      if (firebaseUser == null) {
        throw Exception(
          'User not found.',
        );
      }

      final String userId =
          firebaseUser.uid;

      // ========================================================
      // GET USER PROFILE FROM FIRESTORE
      // ========================================================

      final DocumentSnapshot<
          Map<String, dynamic>> userDoc =
          await FirebaseFirestore
              .instance
              .collection('users')
              .doc(userId)
              .get();

      if (!userDoc.exists ||
          userDoc.data() == null) {
        await FirebaseAuth.instance
            .signOut();

        if (!mounted) return;

        messenger.showSnackBar(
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
              'User profile not found.',
              style: appFont.copyWith(
                color: Colors.white,
              ),
            ),
          ),
        );

        return;
      }

      final Map<String, dynamic> data =
          userDoc.data()!;

      // ========================================================
      // SET CURRENT USER
      // ========================================================

      UserService.setCurrentUser(
        userId: userId,
        userName:
            data['fullName'] ?? '',
        email:
            data['email'] ?? email,
        phone:
            data['phone'] ?? '',
        password: password,
      );

      // ========================================================
      // LOAD USER LANGUAGE
      // ========================================================

      await LanguageService
          .loadUserLanguage(
        userId,
      );

      // ========================================================
      // LOAD USER SETTINGS
      // ========================================================

      await SettingsService
          .loadUserSettings(
        userId,
      );

      // ========================================================
      // CHECK TWO-FACTOR AUTHENTICATION
      // ========================================================

      final bool twoFactorEnabled =
          SettingsService
              .isTwoFactorEnabled(
        userId,
      );

      // ========================================================
      // 2FA ENABLED
      // ========================================================

     if (twoFactorEnabled) {
      // Do not allow a pending OTP login to reuse an old
      // locally verified session.
      await SessionService.clearLocalSession(userId);

        // ------------------------------------------------------
        // GENERATE OTP
        // ------------------------------------------------------

        final String? generatedOtp =
            await EmailOtpService.generateOtp(
          userId: userId,
          email: firebaseUser.email ?? email,
        );

        if (generatedOtp == null) {
          throw Exception(
            'Failed to generate verification code.',
          );
        }

        if (!mounted) return;

        // ------------------------------------------------------
        // OPEN OTP SCREEN
        // ------------------------------------------------------

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => EmailOtpScreen(
              email: firebaseUser.email ?? email,
              userId: userId,
              isRegistration: false,
            ),
          ),
        );

        return;
      }

        // 2FA DISABLED
        // → CREATE SESSION AND CONNECT NOTIFICATIONS

        await SessionService.createSession(userId);

        try {
          if (kIsWeb) {
            await OneSignalWebService.login(userId);
          } else {
            OneSignal.login(userId);
          }
        } catch (e) {
          debugPrint('OneSignal login skipped: $e');
        }

        try {
          await FcmService.saveToken(userId: userId);
        } catch (e) {
          debugPrint('FCM token save skipped: $e');
        }

        if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              const DashboardScreen(),
        ),
      );
    }

    // ==========================================================
    // FIREBASE AUTH ERROR
    // ==========================================================

    on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'user-not-found':
          message = AppText.get(
            'invalid_email_password',
          );
          break;

        case 'wrong-password':
        case 'invalid-credential':
          message = AppText.get(
            'invalid_email_password',
          );
          break;

        case 'invalid-email':
          message =
              'Invalid email address.';
          break;

        case 'user-disabled':
          message =
              'This account has been disabled.';
          break;

        case 'too-many-requests':
          message =
              'Too many attempts. Please try again later.';
          break;

        default:
          message =
              e.message ?? 'Login failed.';
      }

      if (!mounted) return;

      messenger.showSnackBar(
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
            style: appFont.copyWith(
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    // ==========================================================
    // OTHER ERROR
    // ==========================================================

    catch (e) {
      debugPrint(
        'LOGIN ERROR: $e',
      );

      if (!mounted) return;

      messenger.showSnackBar(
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
            'Something went wrong. Please try again.',
            style: appFont.copyWith(
              color: Colors.white,
            ),
          ),
        ),
      );
    }
  }

  // ============================================================
  // INPUT FIELD
  // ============================================================

  Widget _inputField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    VoidCallback? onSubmitted,
  }) {
    final colors =
        Theme.of(context).colorScheme;

    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onSubmitted:
          onSubmitted == null
              ? null
              : (_) => onSubmitted(),
      style: appFont.copyWith(
        color: colors.onSurface,
        fontSize: 15,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: appFont.copyWith(
          color:
              colors.onSurfaceVariant,
        ),
        hintStyle: appFont.copyWith(
          color: colors
              .onSurfaceVariant
              .withValues(alpha: 0.65),
        ),
        prefixIcon: Icon(
          icon,
          color: colors.primary,
        ),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: colors
            .surfaceContainerHighest
            .withValues(alpha: 0.45),
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(16),
          borderSide: BorderSide(
            color:
                colors.outlineVariant,
          ),
        ),
        focusedBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(16),
          borderSide: BorderSide(
            color: colors.primary,
            width: 2,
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
      builder:
          (context, language, child) {
        return ValueListenableBuilder<bool>(
          valueListenable:
              SettingsService
                  .darkModeNotifier,
          builder:
              (context, isDarkMode, child) {
            final theme =
                Theme.of(context);

            final colors =
                theme.colorScheme;

            return Scaffold(
              backgroundColor:
                  colors.surface,
              body: Stack(
                children: [
                  // ==================================================
                  // TOP GRADIENT
                  // ==================================================

                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 260,
                      decoration:
                          BoxDecoration(
                        gradient:
                            LinearGradient(
                          begin:
                              Alignment.topLeft,
                          end:
                              Alignment
                                  .bottomRight,
                          colors: [
                            colors.primary,
                            Colors.indigo
                                .shade400,
                            Colors.purple
                                .shade400,
                          ],
                        ),
                        borderRadius:
                            const BorderRadius
                                .only(
                          bottomLeft:
                              Radius
                                  .circular(
                            70,
                          ),
                          bottomRight:
                              Radius
                                  .circular(
                            70,
                          ),
                        ),
                      ),
                    ),
                  ),

                  SafeArea(
                    child:
                        SingleChildScrollView(
                      padding:
                          const EdgeInsets
                              .fromLTRB(
                        20,
                        16,
                        20,
                        30,
                      ),
                      child: Center(
                        child:
                            ConstrainedBox(
                          constraints:
                              const BoxConstraints(
                            maxWidth: 470,
                          ),
                          child: Column(
                            children: [
                              // ==================================================
                              // TOP BAR
                              // ==================================================

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment
                                        .spaceBetween,
                                children: [
                                  Container(
                                    decoration:
                                        BoxDecoration(
                                      color: Colors
                                          .white
                                          .withValues(
                                        alpha: 0.16,
                                      ),
                                      borderRadius:
                                          BorderRadius
                                              .circular(
                                        14,
                                      ),
                                    ),
                                    child:
                                        IconButton(
                                      tooltip:
                                          isDarkMode
                                              ? 'Light Mode'
                                              : 'Dark Mode',
                                      onPressed:
                                          () {
                                        _toggleDarkMode(
                                          isDarkMode,
                                        );
                                      },
                                      icon:
                                          Icon(
                                        isDarkMode
                                            ? Icons
                                                .light_mode
                                            : Icons
                                                .dark_mode,
                                        color:
                                            Colors.white,
                                      ),
                                    ),
                                  ),

                                  Container(
                                    decoration:
                                        BoxDecoration(
                                      color: Colors
                                          .white
                                          .withValues(
                                        alpha: 0.16,
                                      ),
                                      borderRadius:
                                          BorderRadius
                                              .circular(
                                        14,
                                      ),
                                    ),
                                    child:
                                        TextButton
                                            .icon(
                                      onPressed:
                                          _showLanguageDialog,
                                      icon:
                                          const Icon(
                                        Icons
                                            .language,
                                        color:
                                            Colors.white,
                                      ),
                                      label:
                                          Text(
                                        language ==
                                                'Khmer'
                                            ? 'ភាសាខ្មែរ'
                                            : language ==
                                                    'Chinese'
                                                ? '中文'
                                                : 'English',
                                        style:
                                            appFont.copyWith(
                                          color:
                                              Colors.white,
                                          fontWeight:
                                              FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(
                                height: 35,
                              ),

                              // ==================================================
                              // LOGO
                              // ==================================================

                              Container(
                                width: 88,
                                height: 88,
                                decoration:
                                    BoxDecoration(
                                  color:
                                      Colors.white,
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    28,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors
                                          .black
                                          .withValues(
                                        alpha:
                                            0.18,
                                      ),
                                      blurRadius:
                                          25,
                                      offset:
                                          const Offset(
                                        0,
                                        10,
                                      ),
                                    ),
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Image.asset(
                                    'assets/images/ewallet_logo.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),

                              const SizedBox(
                                height: 18,
                              ),

                              Text(
                                'E-WALLET',
                                style:
                                    appFont.copyWith(
                                  color:
                                      Colors.white,
                                  fontSize: 29,
                                  fontWeight:
                                      FontWeight.w900,
                                  letterSpacing:
                                      1.2,
                                ),
                              ),

                              const SizedBox(
                                height: 7,
                              ),

                              Text(
                                AppText.get(
                                  'welcome_back',
                                ),
                                textAlign:
                                    TextAlign
                                        .center,
                                style:
                                    appFont.copyWith(
                                  color: Colors
                                      .white
                                      .withValues(
                                    alpha: 0.90,
                                  ),
                                  fontSize: 16,
                                ),
                              ),

                              const SizedBox(
                                height: 45,
                              ),

                              // ==================================================
                              // LOGIN CARD
                              // ==================================================

                              Container(
                                padding:
                                    const EdgeInsets
                                        .all(24),
                                decoration:
                                    BoxDecoration(
                                  color:
                                      colors.surface,
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    28,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors
                                          .black
                                          .withValues(
                                        alpha:
                                            isDarkMode
                                                ? 0.25
                                                : 0.10,
                                      ),
                                      blurRadius:
                                          30,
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
                                          .start,
                                  children: [
                                    // ==========================================
                                    // TITLE
                                    // ==========================================

                                    Text(
                                      AppText.get(
                                        'login',
                                      ),
                                      style:
                                          appFont.copyWith(
                                        color: colors
                                            .onSurface,
                                        fontSize: 25,
                                        fontWeight:
                                            FontWeight
                                                .bold,
                                      ),
                                    ),

                                    const SizedBox(
                                      height: 6,
                                    ),

                                    Text(
                                      AppText.get(
                                        'welcome_back',
                                      ),
                                      style:
                                          appFont.copyWith(
                                        color: colors
                                            .onSurfaceVariant,
                                        fontSize: 14,
                                      ),
                                    ),

                                    const SizedBox(
                                      height: 24,
                                    ),

                                    // ==========================================
                                    // EMAIL
                                    // ==========================================

                                    _inputField(
                                      context:
                                          context,
                                      controller:
                                          emailController,
                                      label:
                                          AppText.get(
                                        'email',
                                      ),
                                      hint:
                                          AppText.get(
                                        'enter_email',
                                      ),
                                      icon:
                                          Icons
                                              .email_outlined,
                                      keyboardType:
                                          TextInputType
                                              .emailAddress,
                                      textInputAction:
                                          TextInputAction
                                              .next,
                                    ),

                                    const SizedBox(
                                      height: 16,
                                    ),

                                    // ==========================================
                                    // PASSWORD
                                    // ==========================================

                                    _inputField(
                                      context:
                                          context,
                                      controller:
                                          passwordController,
                                      label:
                                          AppText.get(
                                        'password',
                                      ),
                                      hint:
                                          AppText.get(
                                        'enter_password',
                                      ),
                                      icon:
                                          Icons
                                              .lock_outline_rounded,
                                      obscureText:
                                          hidePassword,
                                      textInputAction:
                                          TextInputAction
                                              .done,
                                      onSubmitted:
                                          _login,
                                      suffixIcon:
                                          IconButton(
                                        icon:
                                            Icon(
                                          hidePassword
                                              ? Icons
                                                  .visibility_outlined
                                              : Icons
                                                  .visibility_off_outlined,
                                          color: colors
                                              .onSurfaceVariant,
                                        ),
                                        onPressed:
                                            () {
                                          setState(
                                            () {
                                              hidePassword =
                                                  !hidePassword;
                                            },
                                          );
                                        },
                                      ),
                                    ),

                                    const SizedBox(
                                      height: 25,
                                    ),

                                    // ==========================================
                                    // LOGIN BUTTON
                                    // ==========================================

                                    SizedBox(
                                      width:
                                          double.infinity,
                                      height: 54,
                                      child:
                                          DecoratedBox(
                                        decoration:
                                            BoxDecoration(
                                          gradient:
                                              LinearGradient(
                                            colors: [
                                              colors
                                                  .primary,
                                              Colors
                                                  .indigo
                                                  .shade400,
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius
                                                  .circular(
                                            16,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: colors
                                                  .primary
                                                  .withValues(
                                                alpha:
                                                    0.30,
                                              ),
                                              blurRadius:
                                                  14,
                                              offset:
                                                  const Offset(
                                                0,
                                                7,
                                              ),
                                            ),
                                          ],
                                        ),
                                        child:
                                            ElevatedButton(
                                          onPressed:
                                              _login,
                                          style:
                                              ElevatedButton
                                                  .styleFrom(
                                            backgroundColor:
                                                Colors
                                                    .transparent,
                                            foregroundColor:
                                                Colors
                                                    .white,
                                            shadowColor:
                                                Colors
                                                    .transparent,
                                            shape:
                                                RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius
                                                      .circular(
                                                16,
                                              ),
                                            ),
                                          ),
                                          child:
                                              Text(
                                            AppText.get(
                                              'login',
                                            ),
                                            style:
                                                appFont.copyWith(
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
                                    ),

                                      const SizedBox(
                                        height: 10,
                                      ),

                                      // ==========================================
                                      // FORGOT PASSWORD
                                      // ==========================================

                                      Center(
                                        child: TextButton(
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) =>
                                                    const ForgotPasswordScreen(),
                                              ),
                                            );
                                          },
                                          child: Text(
                                            AppText.get('forgot_password'),
                                            style: appFont.copyWith(
                                              color: colors.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),

                                      const SizedBox(
                                        height: 10,
                                      ),

                                    // ==========================================
                                    // DIVIDER
                                    // ==========================================

                                    Row(
                                      children: [
                                        Expanded(
                                          child:
                                              Divider(
                                            color: colors
                                                .outlineVariant,
                                          ),
                                        ),
                                        Padding(
                                          padding:
                                              const EdgeInsets
                                                  .symmetric(
                                            horizontal:
                                                12,
                                          ),
                                          child:
                                              Text(
                                            AppText.get(
                                              'or',
                                            ),
                                            style:
                                                appFont.copyWith(
                                              color: colors
                                                  .onSurfaceVariant,
                                              fontSize:
                                                  12,
                                              fontWeight:
                                                  FontWeight
                                                      .bold,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child:
                                              Divider(
                                            color: colors
                                                .outlineVariant,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(
                                      height: 20,
                                    ),

                                    // ==========================================
                                    // CREATE ACCOUNT
                                    // ==========================================

                                    SizedBox(
                                      width:
                                          double.infinity,
                                      height: 52,
                                      child:
                                          OutlinedButton
                                              .icon(
                                        onPressed:
                                            () {
                                          Navigator
                                              .push(
                                            context,
                                            MaterialPageRoute(
                                              builder:
                                                  (context) =>
                                                      const RegisterScreen(),
                                            ),
                                          );
                                        },
                                        icon:
                                            Icon(
                                          Icons
                                              .person_add_alt_1_rounded,
                                          color: colors
                                              .primary,
                                        ),
                                        label:
                                            Text(
                                          AppText.get(
                                            'create_account',
                                          ),
                                          style:
                                              appFont.copyWith(
                                            color: colors
                                                .primary,
                                            fontWeight:
                                                FontWeight
                                                    .bold,
                                          ),
                                        ),
                                        style:
                                            OutlinedButton
                                                .styleFrom(
                                          side:
                                              BorderSide(
                                            color: colors
                                                .primary,
                                          ),
                                          shape:
                                              RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius
                                                    .circular(
                                              16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(
                                height: 25,
                              ),

                              // ==================================================
                              // FOOTER
                              // ==================================================

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment
                                        .center,
                                children: [
                                  Icon(
                                    Icons
                                        .security_rounded,
                                    size: 16,
                                    color: colors
                                        .onSurfaceVariant,
                                  ),
                                  const SizedBox(
                                    width: 6,
                                  ),
                                  Text(
                                    AppText.get(
                                      'secure_ewallet',
                                    ),
                                    style:
                                        appFont.copyWith(
                                      color: colors
                                          .onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}