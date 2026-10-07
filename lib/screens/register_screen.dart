import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/language_service.dart';
import '../services/settings_service.dart';
import '../services/app_text.dart';
import '../services/email_otp_service.dart';
import 'email_otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController nameController =
      TextEditingController();

  final TextEditingController emailController =
      TextEditingController();

  final TextEditingController phoneController =
      TextEditingController();

  final TextEditingController passwordController =
      TextEditingController();

  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool hidePassword = true;
  bool hideConfirmPassword = true;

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

  Color get primaryColor {
    return const Color(0xFF4F46E5);
  }

  Color get secondaryColor {
    return const Color(0xFF7C3AED);
  }

  Color get backgroundColor {
    return Theme.of(context).brightness ==
            Brightness.dark
        ? const Color(0xFF0F172A)
        : const Color(0xFFF5F7FF);
  }

  Color get cardColor {
    return Theme.of(context).brightness ==
            Brightness.dark
        ? const Color(0xFF1E293B)
        : Colors.white;
  }

  Color get textColor {
    return Theme.of(context).brightness ==
            Brightness.dark
        ? Colors.white
        : const Color(0xFF172033);
  }

  Color get secondaryTextColor {
    return Theme.of(context).brightness ==
            Brightness.dark
        ? Colors.white70
        : const Color(0xFF64748B);
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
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
          behavior:
              SnackBarBehavior.floating,
          margin:
              const EdgeInsets.all(16),
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
          ),
        ),
      );
  }

    Future<void> _register() async {
      final name =
          nameController.text.trim();

      final email =
          emailController.text.trim().toLowerCase();

      final phone =
          phoneController.text.trim();

      final password =
          passwordController.text.trim();

      final confirmPassword =
          confirmPasswordController.text.trim();

      // ============================================================
      // CHECK EMPTY FIELDS
      // ============================================================

      if (name.isEmpty ||
          email.isEmpty ||
          phone.isEmpty ||
          password.isEmpty ||
          confirmPassword.isEmpty) {
        _showMessage(
          AppText.get(
            'please_fill_all_fields',
          ),
        );
        return;
      }

      // ============================================================
      // CHECK PASSWORD
      // ============================================================

      if (password != confirmPassword) {
        _showMessage(
          AppText.get(
            'passwords_do_not_match',
          ),
        );
        return;
      }

      // ============================================================
      // CHECK MINIMUM PASSWORD LENGTH
      // ============================================================

      if (password.length < 6) {
        _showMessage(
          AppText.get(
            'password_too_short',
          ),
        );
        return;
      }

      try {
        final FirebaseFirestore firestore =
            FirebaseFirestore.instance;

        // ==========================================================
        // 1. CREATE FIREBASE AUTH ACCOUNT
        // ==========================================================

        final UserCredential userCredential =
            await FirebaseAuth.instance
                .createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        final User? firebaseUser =
            userCredential.user;

        if (firebaseUser == null) {
          _showMessage(
            'Registration failed.',
          );
          return;
        }

        final String userId =
            firebaseUser.uid;

        // ==========================================================
        // 2. GENERATE ACCOUNT NUMBER
        // ==========================================================

        final int accountNumber =
            int.parse(
              DateTime.now()
                  .millisecondsSinceEpoch
                  .toString()
                  .substring(7),
            );

        // ==========================================================
        // 3. CREATE USER DOCUMENT
        // ==========================================================

        await firestore
            .collection('users')
            .doc(userId)
            .set({
          'fullName': name,
          'phone': phone,
          'email': email,
          'accountNumber': accountNumber,
          'createdAt':
              FieldValue.serverTimestamp(),
        });

        // ==========================================================
        // 4. CREATE WALLET
        // ==========================================================

        await firestore
            .collection('wallets')
            .doc(userId)
            .set({
          'balance': 0.0,
          'currency': 'USD',
          'updatedAt':
              FieldValue.serverTimestamp(),
        });

        // ==========================================================
        // 5. CREATE SETTINGS
        // ==========================================================

      await firestore
          .collection('settings')
          .doc(userId)
          .set({
        'language':
            LanguageService
                .languageNotifier
                .value,
        'darkMode': false,
        'notificationsEnabled': true,

        // Enable 2FA automatically for new users
        'twoFactorEnabled': true,
      });

        // ==========================================================
        // 6. GENERATE AND SEND EMAIL OTP
        // ==========================================================

        final String? otp =
            await EmailOtpService.generateOtp(
          userId: userId,
          email: email,
        );

        if (!mounted) return;

        if (otp == null) {
          _showMessage(
            'Unable to send verification code.',
          );
          return;
        }

        // ==========================================================
        // 7. GO TO OTP SCREEN
        // ==========================================================

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                EmailOtpScreen(
              email: email,
              userId: userId,
              isRegistration: true,
            ),
          ),
        );
      } on FirebaseAuthException catch (e) {
        String message;

        switch (e.code) {
          case 'email-already-in-use':
            message = AppText.get(
              'email_already_exists',
            );
            break;

          case 'invalid-email':
            message =
                'Invalid email address.';
            break;

          case 'weak-password':
            message =
                'Password is too weak.';
            break;

          default:
            message =
                e.message ??
                'Registration failed.';
        }

        if (!mounted) return;

        _showMessage(message);
      } catch (e) {
        if (!mounted) return;

        _showMessage(
          'Error: $e',
        );
      }
    }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: appFont.copyWith(
        color: textColor,
        fontSize: 15,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: appFont.copyWith(
          color: secondaryTextColor,
        ),
        hintStyle: appFont.copyWith(
          color: secondaryTextColor
              .withValues(alpha: 0.75),
        ),
        prefixIcon: Icon(
          icon,
          color: primaryColor,
        ),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor:
            Theme.of(context).brightness ==
                    Brightness.dark
                ? const Color(0xFF172033)
                : const Color(0xFFF8FAFC),
        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(16),
          borderSide:
              BorderSide.none,
        ),
        enabledBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(16),
          borderSide: BorderSide(
            color:
                Theme.of(context).brightness ==
                        Brightness.dark
                    ? Colors.white10
                    : const Color(0xFFE2E8F0),
          ),
        ),
        focusedBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(16),
          borderSide: BorderSide(
            color: primaryColor,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordStrengthHint() {
    final password =
        passwordController.text;

    if (password.isEmpty) {
      return const SizedBox.shrink();
    }

    String message;
    IconData icon;
    Color color;

    if (password.length < 6) {
      message = AppText.get(
        'password_too_short',
      );
      icon =
          Icons.warning_amber_rounded;
      color = Colors.orange;
    } else {
      message = AppText.get(
        'password_looks_good',
      );
      icon =
          Icons.check_circle_outline;
      color = Colors.green;
    }

    return Padding(
      padding: const EdgeInsets.only(
        left: 6,
        top: 8,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 17,
            color: color,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              message,
              style: appFont.copyWith(
                fontSize: 12,
                color: color,
                fontWeight:
                    FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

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
            return Scaffold(
              backgroundColor:
                  backgroundColor,
              body: SafeArea(
                child: Stack(
                  children: [
                    // ==================================================
                    // DECORATIVE BACKGROUND
                    // ==================================================

                    Positioned(
                      top: -100,
                      right: -90,
                      child: Container(
                        width: 240,
                        height: 240,
                        decoration:
                            BoxDecoration(
                          shape:
                              BoxShape.circle,
                          color: secondaryColor
                              .withValues(
                            alpha: 0.12,
                          ),
                        ),
                      ),
                    ),

                    Positioned(
                      top: 250,
                      left: -130,
                      child: Container(
                        width: 260,
                        height: 260,
                        decoration:
                            BoxDecoration(
                          shape:
                              BoxShape.circle,
                          color: primaryColor
                              .withValues(
                            alpha: 0.08,
                          ),
                        ),
                      ),
                    ),

                    SingleChildScrollView(
                      physics:
                          const BouncingScrollPhysics(),
                      padding:
                          const EdgeInsets
                              .fromLTRB(
                        20,
                        16,
                        20,
                        30,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints:
                              const BoxConstraints(
                            maxWidth: 500,
                          ),
                          child: Column(
                            children: [
                              // ==================================================
                              // TOP BAR
                              // ==================================================

                              Row(
                                children: [
                                  Material(
                                    color:
                                        cardColor,
                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      14,
                                    ),
                                    child:
                                        InkWell(
                                      borderRadius:
                                          BorderRadius
                                              .circular(
                                        14,
                                      ),
                                      onTap: () {
                                        Navigator.pop(
                                          context,
                                        );
                                      },
                                      child:
                                          Padding(
                                        padding:
                                            const EdgeInsets
                                                .all(
                                          11,
                                        ),
                                        child:
                                            Icon(
                                          Icons
                                              .arrow_back_rounded,
                                          color:
                                              textColor,
                                        ),
                                      ),
                                    ),
                                  ),

                                  const Spacer(),

                                  Material(
                                    color:
                                        cardColor,
                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      14,
                                    ),
                                    child:
                                        InkWell(
                                      borderRadius:
                                          BorderRadius
                                              .circular(
                                        14,
                                      ),
                                      onTap: () {
                                        SettingsService
                                            .setDarkModeEnabled(
                                          'guest',
                                          !isDarkMode,
                                        );
                                      },
                                      child:
                                          Padding(
                                        padding:
                                            const EdgeInsets
                                                .all(
                                          11,
                                        ),
                                        child:
                                            Icon(
                                          isDarkMode
                                              ? Icons
                                                  .light_mode_rounded
                                              : Icons
                                                  .dark_mode_rounded,
                                          color:
                                              primaryColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(
                                height: 25,
                              ),

                              // ==================================================
                              // HEADER
                              // ==================================================

                              Container(
                                width:
                                    double.infinity,
                                padding:
                                    const EdgeInsets
                                        .symmetric(
                                  vertical: 28,
                                  horizontal: 24,
                                ),
                                decoration:
                                    BoxDecoration(
                                  gradient:
                                      LinearGradient(
                                    colors: [
                                      primaryColor,
                                      secondaryColor,
                                    ],
                                    begin:
                                        Alignment
                                            .topLeft,
                                    end:
                                        Alignment
                                            .bottomRight,
                                  ),
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    28,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          primaryColor
                                              .withValues(
                                        alpha:
                                            0.25,
                                      ),
                                      blurRadius:
                                          25,
                                      offset:
                                          const Offset(
                                        0,
                                        12,
                                      ),
                                    ),
                                  ],
                                ),
                                child:
                                    Column(
                                  children: [
                                    Container(
                                      width: 76,
                                      height: 76,
                                      decoration:
                                          BoxDecoration(
                                        color:
                                            Colors
                                                .white
                                                .withValues(
                                          alpha:
                                              0.18,
                                        ),
                                        shape:
                                            BoxShape
                                                .circle,
                                      ),
                                      child:
                                          const Icon(
                                        Icons
                                            .person_add_alt_1_rounded,
                                        color:
                                            Colors
                                                .white,
                                        size: 38,
                                      ),
                                    ),

                                    const SizedBox(
                                      height: 18,
                                    ),

                                    Text(
                                      AppText.get(
                                        'create_your_account',
                                      ),
                                      textAlign:
                                          TextAlign
                                              .center,
                                      style:
                                          appFont
                                              .copyWith(
                                        color:
                                            Colors
                                                .white,
                                        fontSize:
                                            25,
                                        fontWeight:
                                            FontWeight
                                                .w800,
                                      ),
                                    ),

                                    const SizedBox(
                                      height: 8,
                                    ),

                                    Text(
                                      AppText.get(
                                        'register_description',
                                      ),
                                      textAlign:
                                          TextAlign
                                              .center,
                                      style:
                                          appFont
                                              .copyWith(
                                        color: Colors
                                            .white
                                            .withValues(
                                          alpha:
                                              0.85,
                                        ),
                                        fontSize:
                                            13,
                                        height:
                                            1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(
                                height: 22,
                              ),

                              // ==================================================
                              // FORM CARD
                              // ==================================================

                              Container(
                                width:
                                    double.infinity,
                                padding:
                                    const EdgeInsets
                                        .all(
                                  22,
                                ),
                                decoration:
                                    BoxDecoration(
                                  color:
                                      cardColor,
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    24,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors
                                              .black
                                              .withValues(
                                        alpha:
                                            isDarkMode
                                                ? 0.18
                                                : 0.06,
                                      ),
                                      blurRadius:
                                          24,
                                      offset:
                                          const Offset(
                                        0,
                                        8,
                                      ),
                                    ),
                                  ],
                                ),
                                child:
                                    Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                  children: [
                                    Text(
                                      AppText.get(
                                        'personal_information',
                                      ),
                                      style:
                                          appFont
                                              .copyWith(
                                        color:
                                            textColor,
                                        fontSize:
                                            18,
                                        fontWeight:
                                            FontWeight
                                                .w700,
                                      ),
                                    ),

                                    const SizedBox(
                                      height: 16,
                                    ),

                                    _buildTextField(
                                      controller:
                                          nameController,
                                      label:
                                          AppText.get(
                                        'full_name',
                                      ),
                                      icon: Icons
                                          .person_outline_rounded,
                                    ),

                                    const SizedBox(
                                      height: 15,
                                    ),

                                    _buildTextField(
                                      controller:
                                          emailController,
                                      label:
                                          AppText.get(
                                        'email',
                                      ),
                                      icon: Icons
                                          .email_outlined,
                                      keyboardType:
                                          TextInputType
                                              .emailAddress,
                                    ),

                                    const SizedBox(
                                      height: 15,
                                    ),

                                    _buildTextField(
                                      controller:
                                          phoneController,
                                      label:
                                          AppText.get(
                                        'phone_number',
                                      ),
                                      hint:
                                          AppText.get(
                                        'enter_phone',
                                      ),
                                      icon: Icons
                                          .phone_outlined,
                                      keyboardType:
                                          TextInputType
                                              .phone,
                                    ),

                                    const SizedBox(
                                      height: 25,
                                    ),

                                    Text(
                                      AppText.get(
                                        'security_information',
                                      ),
                                      style:
                                          appFont
                                              .copyWith(
                                        color:
                                            textColor,
                                        fontSize:
                                            18,
                                        fontWeight:
                                            FontWeight
                                                .w700,
                                      ),
                                    ),

                                    const SizedBox(
                                      height: 16,
                                    ),

                                    _buildTextField(
                                      controller:
                                          passwordController,
                                      label:
                                          AppText.get(
                                        'password',
                                      ),
                                      icon: Icons
                                          .lock_outline_rounded,
                                      obscureText:
                                          hidePassword,
                                      suffixIcon:
                                          IconButton(
                                        onPressed:
                                            () {
                                          setState(
                                            () {
                                              hidePassword =
                                                  !hidePassword;
                                            },
                                          );
                                        },
                                        icon:
                                            Icon(
                                          hidePassword
                                              ? Icons
                                                  .visibility_outlined
                                              : Icons
                                                  .visibility_off_outlined,
                                          color:
                                              secondaryTextColor,
                                        ),
                                      ),
                                    ),

                                    _buildPasswordStrengthHint(),

                                    const SizedBox(
                                      height: 15,
                                    ),

                                    _buildTextField(
                                      controller:
                                          confirmPasswordController,
                                      label:
                                          AppText.get(
                                        'confirm_password',
                                      ),
                                      icon: Icons
                                          .lock_reset_outlined,
                                      obscureText:
                                          hideConfirmPassword,
                                      suffixIcon:
                                          IconButton(
                                        onPressed:
                                            () {
                                          setState(
                                            () {
                                              hideConfirmPassword =
                                                  !hideConfirmPassword;
                                            },
                                          );
                                        },
                                        icon:
                                            Icon(
                                          hideConfirmPassword
                                              ? Icons
                                                  .visibility_outlined
                                              : Icons
                                                  .visibility_off_outlined,
                                          color:
                                              secondaryTextColor,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(
                                      height: 25,
                                    ),

                                    // ==================================================
                                    // REGISTER BUTTON
                                    // ==================================================

                                    SizedBox(
                                      width:
                                          double.infinity,
                                      height: 56,
                                      child:
                                          DecoratedBox(
                                        decoration:
                                            BoxDecoration(
                                          gradient:
                                              LinearGradient(
                                            colors: [
                                              primaryColor,
                                              secondaryColor,
                                            ],
                                            begin:
                                                Alignment
                                                    .centerLeft,
                                            end:
                                                Alignment
                                                    .centerRight,
                                          ),
                                          borderRadius:
                                              BorderRadius
                                                  .circular(
                                            16,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                                  primaryColor
                                                      .withValues(
                                                alpha:
                                                    0.25,
                                              ),
                                              blurRadius:
                                                  15,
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
                                              _register,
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
                                              'register',
                                            ),
                                            style:
                                                appFont
                                                    .copyWith(
                                              color:
                                                  Colors
                                                      .white,
                                              fontSize:
                                                  16,
                                              fontWeight:
                                                  FontWeight
                                                      .w700,
                                              letterSpacing:
                                                  0.4,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(
                                      height: 18,
                                    ),

                                    // ==================================================
                                    // LOGIN BUTTON
                                    // ==================================================

                                    SizedBox(
                                      width:
                                          double.infinity,
                                      child:
                                          TextButton(
                                        onPressed:
                                            () {
                                          Navigator.pop(
                                            context,
                                          );
                                        },
                                        style:
                                            TextButton
                                                .styleFrom(
                                          padding:
                                              const EdgeInsets
                                                  .symmetric(
                                            vertical:
                                                14,
                                          ),
                                        ),
                                        child:
                                            Text(
                                          AppText.get(
                                            'already_have_account_login',
                                          ),
                                          textAlign:
                                              TextAlign
                                                  .center,
                                          style:
                                              appFont
                                                  .copyWith(
                                            color:
                                                primaryColor,
                                            fontSize:
                                                14,
                                            fontWeight:
                                                FontWeight
                                                    .w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(
                                height: 22,
                              ),

                              // ==================================================
                              // SECURE FOOTER
                              // ==================================================

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment
                                        .center,
                                children: [
                                  Icon(
                                    Icons
                                        .verified_user_outlined,
                                    size: 17,
                                    color:
                                        secondaryTextColor,
                                  ),
                                  const SizedBox(
                                    width: 7,
                                  ),
                                  Text(
                                    AppText.get(
                                      'secure_ewallet',
                                    ),
                                    style:
                                        appFont
                                            .copyWith(
                                      color:
                                          secondaryTextColor,
                                      fontSize:
                                          12,
                                      fontWeight:
                                          FontWeight
                                              .w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}