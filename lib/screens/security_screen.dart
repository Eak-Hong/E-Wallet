
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/wallet_service.dart';
import '../services/user_service.dart';
import '../services/settings_service.dart';
import '../services/language_service.dart';
import '../services/app_text.dart';
import 'change_password_screen.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() =>
      _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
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
  // COLORS
  // ============================================================

  Color get primaryTextColor =>
      Theme.of(context).colorScheme.onSurface;

  Color get secondaryTextColor =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  Color get backgroundColor =>
      Theme.of(context).colorScheme.surface;

  Color get cardColor {
    return Theme.of(context).brightness == Brightness.dark
        ? Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
        : Theme.of(context).colorScheme.surface;
  }

  Color get primaryColor =>
      Theme.of(context).colorScheme.primary;

  // ============================================================
  // STATE
  // ============================================================

  bool _transferVerificationEnabled = true;
  bool _isUpdatingVerification = false;

  bool _twoFactorEnabled = false;
  bool _isUpdatingTwoFactor = false;

  String walletId = '';

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadSecuritySettings();
  }

  Future<void> _loadSecuritySettings() async {
    final String userId =
        UserService.currentUserId;

    if (userId.isEmpty) {
      return;
    }

    await SettingsService.loadUserSettings(
      userId,
    );

    final String generatedWalletId =
        await WalletService.getWalletId(userId);

    if (!mounted) {
      return;
    }

    setState(() {
      _transferVerificationEnabled =
          SettingsService.isTransferVerificationEnabled(
        userId,
      );

      _twoFactorEnabled =
          SettingsService.isTwoFactorEnabled(
        userId,
      );

      walletId = generatedWalletId;
    });
  }

  // ============================================================
  // TRANSFER VERIFICATION
  // ============================================================

  Future<void> _setTransferVerification(
    bool value,
  ) async {
    if (_isUpdatingVerification) {
      return;
    }

    final String userId =
        UserService.currentUserId;

    if (userId.isEmpty) {
      return;
    }

    // ==========================================================
    // TURN ON
    // ==========================================================

    if (value) {
      setState(() {
        _isUpdatingVerification = true;
      });

      try {
        await SettingsService
            .setTransferVerificationEnabled(
          userId,
          true,
        );

        if (!mounted) {
          return;
        }

        setState(() {
          _transferVerificationEnabled = true;
        });

        _showMessage(
          AppText.get(
            'transfer_verification_enabled',
          ),
        );
      } catch (e) {
        debugPrint(
          'Error enabling transfer verification: $e',
        );

        if (!mounted) {
          return;
        }

        _showMessage(
          AppText.get(
            'settings_update_failed',
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isUpdatingVerification = false;
          });
        }
      }

      return;
    }

    // ==========================================================
    // TURN OFF
    // ==========================================================

    final bool? verified =
        await _showDisableVerificationDialog();

    if (!mounted) {
      return;
    }

    if (verified != true) {
      return;
    }

    setState(() {
      _isUpdatingVerification = true;
    });

    try {
      await SettingsService
          .setTransferVerificationEnabled(
        userId,
        false,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _transferVerificationEnabled = false;
      });

      _showMessage(
        AppText.get(
          'transfer_verification_disabled',
        ),
      );
    } catch (e) {
      debugPrint(
        'Error disabling transfer verification: $e',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _transferVerificationEnabled = true;
      });

      _showMessage(
        AppText.get(
          'settings_update_failed',
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingVerification = false;
        });
      }
    }
  }

  // ============================================================
  // TWO-FACTOR AUTHENTICATION
  // ============================================================

  Future<void> _setTwoFactor(bool value) async {
    if (_isUpdatingTwoFactor) {
      return;
    }

    final String userId =
        UserService.currentUserId;

    if (userId.isEmpty) {
      _showMessage(
        AppText.get('user_not_signed_in'),
      );
      return;
    }

    // ==========================================================
    // TURN ON
    // ==========================================================

    if (value) {
      setState(() {
        _isUpdatingTwoFactor = true;
      });

      try {
        await SettingsService.setTwoFactorEnabled(
          userId,
          true,
        );

        if (!mounted) {
          return;
        }

        setState(() {
          _twoFactorEnabled = true;
        });

        _showMessage(
          AppText.get(
            'two_factor_enabled_message',
          ),
        );
      } catch (e) {
        debugPrint(
          'Error enabling 2FA: $e',
        );

        if (!mounted) {
          return;
        }

        _showMessage(
          AppText.get(
            'settings_update_failed',
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isUpdatingTwoFactor = false;
          });
        }
      }

      return;
    }

    // ==========================================================
    // TURN OFF
    // ==========================================================

    final bool? verified =
        await _showDisableTwoFactorDialog();

    if (!mounted) {
      return;
    }

    // User cancelled or password was incorrect.
    // Keep 2FA ON.
    if (verified != true) {
      return;
    }

    setState(() {
      _isUpdatingTwoFactor = true;
    });

    try {
      await SettingsService.setTwoFactorEnabled(
        userId,
        false,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _twoFactorEnabled = false;
      });

      _showMessage(
        AppText.get(
          'two_factor_disabled_message',
        ),
      );
    } catch (e) {
      debugPrint(
        'Error disabling 2FA: $e',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _twoFactorEnabled = true;
      });

      _showMessage(
        AppText.get(
          'settings_update_failed',
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingTwoFactor = false;
        });
      }
    }
  }

  // ============================================================
  // DISABLE TWO-FACTOR DIALOG
  // ============================================================

  Future<bool?> _showDisableTwoFactorDialog() {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return const _DisableTwoFactorDialog();
      },
    );
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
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
            message,
            style: appFont.copyWith(
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ),
      );
  }

  // ============================================================
  // DISABLE TRANSFER VERIFICATION DIALOG
  // ============================================================

  Future<bool?> _showDisableVerificationDialog() {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return const _DisableVerificationDialog();
      },
    );
  }

  // ============================================================
  // CHANGE PASSWORD
  // ============================================================

  Future<void> _openChangePassword() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const ChangePasswordScreen(),
      ),
    );

    if (!mounted) {
      return;
    }

    setState(() {});
  }

  // ============================================================
  // SECURITY CARD
  // ============================================================

  Widget _securityCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Card(
      color: cardColor,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape:
          RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(20),
        side: BorderSide(
          color: Theme.of(context)
              .colorScheme
              .outline
              .withValues(alpha: 0.08),
        ),
      ),
      child: InkWell(
        borderRadius:
            BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding:
              const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration:
                    BoxDecoration(
                  color: iconColor
                      .withValues(
                    alpha: 0.12,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    16,
                  ),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 25,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style:
                          appFont.copyWith(
                        fontSize: 15,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            primaryTextColor,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      subtitle,
                      style:
                          appFont.copyWith(
                        fontSize: 12.5,
                        height: 1.35,
                        color:
                            secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),

              if (trailing != null) ...[
                const SizedBox(width: 10),
                trailing,
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle({
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: primaryColor,
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: appFont.copyWith(
            fontSize: 16,
            fontWeight:
                FontWeight.bold,
            color:
                primaryTextColor,
          ),
        ),
      ],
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
            return Scaffold(
              backgroundColor:
                  backgroundColor,

              // ==================================================
              // APP BAR
              // ==================================================

              appBar: AppBar(
                backgroundColor:
                    backgroundColor,
                elevation: 0,
                centerTitle: true,
                title: Text(
                  AppText.get('security'),
                  style:
                      appFont.copyWith(
                    fontWeight:
                        FontWeight.bold,
                    color:
                        primaryTextColor,
                  ),
                ),
              ),

              // ==================================================
              // BODY
              // ==================================================

              body: ListView(
                padding:
                    const EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  30,
                ),
                children: [
                  // ==================================================
                  // HEADER
                  // ==================================================

                  Container(
                    padding:
                        const EdgeInsets.all(22),
                    decoration:
                        BoxDecoration(
                      gradient:
                          LinearGradient(
                        begin:
                            Alignment.topLeft,
                        end:
                            Alignment.bottomRight,
                        colors: [
                          primaryColor,
                          Color.lerp(
                                primaryColor,
                                Colors.purple,
                                0.45,
                              ) ??
                              primaryColor,
                        ],
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        26,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration:
                              BoxDecoration(
                            color: Colors.white
                                .withValues(
                              alpha: 0.16,
                            ),
                            borderRadius:
                                BorderRadius.circular(
                              20,
                            ),
                          ),
                          child:
                              const Icon(
                            Icons
                                .security_rounded,
                            color:
                                Colors.white,
                            size: 34,
                          ),
                        ),

                        const SizedBox(
                          width: 16,
                        ),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Text(
                                AppText.get(
                                  'security_settings_title',
                                ),
                                style:
                                    appFont.copyWith(
                                  color:
                                      Colors.white,
                                  fontSize: 21,
                                  fontWeight:
                                      FontWeight.bold,
                                ),
                              ),

                              const SizedBox(
                                height: 6,
                              ),

                              Text(
                                AppText.get(
                                  'security_settings_description',
                                ),
                                style:
                                    appFont.copyWith(
                                  color: Colors
                                      .white
                                      .withValues(
                                    alpha: 0.86,
                                  ),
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

                  const SizedBox(height: 26),

                  // ==================================================
                  // SECURITY STATUS
                  // ==================================================

                  _sectionTitle(
                    icon: Icons
                        .verified_user_outlined,
                    title: AppText.get(
                      'security_status',
                    ),
                  ),

                  const SizedBox(height: 12),

                  _securityCard(
                    icon:
                        Icons.verified_user,
                    iconColor:
                        Colors.green,
                    title: AppText.get(
                      'security_status',
                    ),
                    subtitle: AppText.get(
                      'security_status_description',
                    ),
                    trailing:
                        Container(
                      padding:
                          const EdgeInsets.all(
                        7,
                      ),
                      decoration:
                          BoxDecoration(
                        color: Colors
                            .green
                            .withValues(
                          alpha: 0.12,
                        ),
                        shape:
                            BoxShape.circle,
                      ),
                      child:
                          const Icon(
                        Icons.check,
                        size: 18,
                        color:
                            Colors.green,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ==================================================
                  // PASSWORD PROTECTION
                  // ==================================================

                  _securityCard(
                    icon:
                        Icons.lock_outline,
                    iconColor:
                        Colors.deepPurple,
                    title: AppText.get(
                      'password_protection',
                    ),
                    subtitle: AppText.get(
                      'password_protection_description',
                    ),
                    trailing:
                        Container(
                      padding:
                          const EdgeInsets.all(
                        7,
                      ),
                      decoration:
                          BoxDecoration(
                        color: Colors
                            .green
                            .withValues(
                          alpha: 0.12,
                        ),
                        shape:
                            BoxShape.circle,
                      ),
                      child:
                          const Icon(
                        Icons.check,
                        size: 18,
                        color:
                            Colors.green,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ==================================================
                  // CHANGE PASSWORD
                  // ==================================================

                  _securityCard(
                    icon:
                        Icons.lock_reset_rounded,
                    iconColor:
                        Colors.orange,
                    title: AppText.get(
                      'change_password',
                    ),
                    subtitle:
                        AppText.get(
                      'change_password_description',
                    ),
                    trailing: Icon(
                      Icons
                          .arrow_forward_ios_rounded,
                      size: 17,
                      color:
                          secondaryTextColor,
                    ),
                    onTap:
                        _openChangePassword,
                  ),

                  const SizedBox(height: 26),

                  // ==================================================
                  // TRANSFER SECURITY
                  // ==================================================

                  _sectionTitle(
                    icon: Icons
                        .swap_horiz_rounded,
                    title: AppText.get(
                      'transfer_security',
                    ),
                  ),

                  const SizedBox(height: 12),

                  Card(
                    color: cardColor,
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                      side: BorderSide(
                        color: Theme.of(
                          context,
                        )
                            .colorScheme
                            .outline
                            .withValues(
                          alpha: 0.08,
                        ),
                      ),
                    ),
                    child:
                        SwitchListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      secondary:
                          Container(
                        width: 50,
                        height: 50,
                        decoration:
                            BoxDecoration(
                          color: Colors.teal
                              .withValues(
                            alpha: 0.12,
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            16,
                          ),
                        ),
                        child:
                            const Icon(
                          Icons
                              .verified_rounded,
                          color:
                              Colors.teal,
                        ),
                      ),
                      title: Text(
                        AppText.get(
                          'transfer_verification',
                        ),
                        style:
                            appFont.copyWith(
                          fontSize: 15,
                          fontWeight:
                              FontWeight.bold,
                          color:
                              primaryTextColor,
                        ),
                      ),
                      subtitle:
                          Padding(
                        padding:
                            const EdgeInsets
                                .only(
                          top: 5,
                        ),
                        child: Text(
                          AppText.get(
                            'transfer_verification_description',
                          ),
                          style:
                              appFont.copyWith(
                            fontSize: 12.5,
                            height: 1.35,
                            color:
                                secondaryTextColor,
                          ),
                        ),
                      ),
                      value:
                          _transferVerificationEnabled,
                      onChanged:
                          _isUpdatingVerification
                              ? null
                              : _setTransferVerification,
                    ),
                  ),

                  const SizedBox(height: 26),

                  // ==================================================
                  // ACCOUNT SECURITY
                  // ==================================================

                  _sectionTitle(
                    icon: Icons
                        .account_circle_outlined,
                    title: AppText.get(
                      'account_security',
                    ),
                  ),

                  const SizedBox(height: 12),

                  _securityCard(
                    icon: Icons
                        .account_balance_wallet_outlined,
                    iconColor: Colors.blue,
                    title: AppText.get(
                      'wallet_id',
                    ),
                    subtitle: walletId.isEmpty
                        ? AppText.get(
                            'not_available',
                          )
                        : walletId,
                  ),

                  const SizedBox(height: 12),

                  // ==================================================
                  // TWO-FACTOR AUTHENTICATION
                  // ==================================================

                  Card(
                    color: cardColor,
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                      side: BorderSide(
                        color: Theme.of(context)
                            .colorScheme
                            .outline
                            .withValues(
                              alpha: 0.08,
                            ),
                      ),
                    ),
                    child:
                        SwitchListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      secondary:
                          Container(
                        width: 50,
                        height: 50,
                        decoration:
                            BoxDecoration(
                          color: Colors.green
                              .withValues(
                            alpha: 0.12,
                          ),
                          borderRadius:
                              BorderRadius.circular(
                            16,
                          ),
                        ),
                        child:
                            const Icon(
                          Icons
                              .mark_email_read_outlined,
                          color:
                              Colors.green,
                        ),
                      ),
                      title: Text(
                        AppText.get(
                          'two_factor_authentication',
                        ),
                        style:
                            appFont.copyWith(
                          fontSize: 15,
                          fontWeight:
                              FontWeight.bold,
                          color:
                              primaryTextColor,
                        ),
                      ),
                      subtitle:
                          Padding(
                        padding:
                            const EdgeInsets
                                .only(
                          top: 5,
                        ),
                        child: Text(
                          AppText.get(
                            'two_factor_authentication_description',
                          ),
                          style:
                              appFont.copyWith(
                            fontSize: 12.5,
                            height: 1.35,
                            color:
                                secondaryTextColor,
                          ),
                        ),
                      ),
                      value:
                          _twoFactorEnabled,
                      onChanged:
                          _isUpdatingTwoFactor
                              ? null
                              : _setTwoFactor,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ==================================================
                  // DARK MODE
                  // ==================================================

                  _securityCard(
                    icon: Icons
                        .dark_mode_outlined,
                    iconColor:
                        Colors.indigo,
                    title: AppText.get(
                      'dark_mode',
                    ),
                    subtitle: isDarkMode
                        ? AppText.get(
                            'enabled',
                          )
                        : AppText.get(
                            'disabled',
                          ),
                    trailing: Icon(
                      isDarkMode
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                      color: isDarkMode
                          ? Colors.green
                          : secondaryTextColor,
                    ),
                  ),

                  const SizedBox(height: 26),

                  // ==================================================
                  // SECURITY INFORMATION
                  // ==================================================

                  Container(
                    padding:
                        const EdgeInsets.all(18),
                    decoration:
                        BoxDecoration(
                      color: primaryColor
                          .withValues(
                        alpha: 0.07,
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                      border: Border.all(
                        color: primaryColor
                            .withValues(
                          alpha: 0.12,
                        ),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration:
                              BoxDecoration(
                            color: primaryColor
                                .withValues(
                              alpha: 0.12,
                            ),
                            borderRadius:
                                BorderRadius.circular(
                              13,
                            ),
                          ),
                          child: Icon(
                            Icons
                                .info_outline_rounded,
                            color:
                                primaryColor,
                          ),
                        ),

                        const SizedBox(
                          width: 12,
                        ),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Text(
                                AppText.get(
                                  'security_information',
                                ),
                                style:
                                    appFont.copyWith(
                                  fontSize: 14,
                                  fontWeight:
                                      FontWeight.bold,
                                  color:
                                      primaryTextColor,
                                ),
                              ),

                              const SizedBox(
                                height: 6,
                              ),

                              Text(
                                AppText.get(
                                  'security_information_description',
                                ),
                                style:
                                    appFont.copyWith(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color:
                                      secondaryTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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

// ==================================================================
// DISABLE TRANSFER VERIFICATION DIALOG
// ==================================================================

class _DisableVerificationDialog
    extends StatefulWidget {
  const _DisableVerificationDialog();

  @override
  State<_DisableVerificationDialog>
      createState() =>
          _DisableVerificationDialogState();
}

class _DisableVerificationDialogState
    extends State<_DisableVerificationDialog> {
  final TextEditingController
      passwordController =
      TextEditingController();

  bool hidePassword = true;
  String errorMessage = '';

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
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // CONFIRM
  // ============================================================

  void _confirm() {
    final String password =
        passwordController.text.trim();

    if (password.isEmpty) {
      setState(() {
        errorMessage =
            AppText.get(
          'enter_password',
        );
      });

      return;
    }

    final bool correct =
        UserService.verifyPassword(
      password,
    );

    if (!correct) {
      setState(() {
        errorMessage =
            AppText.get(
          'incorrect_password',
        );
      });

      return;
    }

    Navigator.of(context).pop(true);
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final ThemeData theme =
        Theme.of(context);

    return AlertDialog(
      backgroundColor:
          theme.colorScheme.surface,

      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(24),
      ),

      title: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration:
                BoxDecoration(
              color: theme
                  .colorScheme
                  .primary
                  .withValues(
                alpha: 0.12,
              ),
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.lock_outline,
              color: theme
                  .colorScheme
                  .primary,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              AppText.get(
                'confirm_security_change',
              ),
              style: appFont.copyWith(
                fontSize: 18,
                fontWeight:
                    FontWeight.bold,
                color: theme
                    .colorScheme
                    .onSurface,
              ),
            ),
          ),
        ],
      ),

      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppText.get(
              'disable_transfer_verification_message',
            ),
            textAlign:
                TextAlign.center,
            style: appFont.copyWith(
              color: theme
                  .colorScheme
                  .onSurfaceVariant,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 20),

          TextField(
            controller:
                passwordController,
            obscureText:
                hidePassword,
            keyboardType:
                TextInputType.text,
            textInputAction:
                TextInputAction.done,
            onChanged: (_) {
              if (errorMessage.isNotEmpty) {
                setState(() {
                  errorMessage = '';
                });
              }
            },
            onSubmitted: (_) {
              _confirm();
            },
            style: appFont.copyWith(
              color: theme
                  .colorScheme
                  .onSurface,
            ),
            decoration:
                InputDecoration(
              labelText:
                  AppText.get(
                'password',
              ),
              hintText:
                  AppText.get(
                'enter_password',
              ),
              prefixIcon:
                  const Icon(
                Icons.lock_outline,
              ),
              suffixIcon:
                  IconButton(
                icon: Icon(
                  hidePassword
                      ? Icons
                          .visibility_outlined
                      : Icons
                          .visibility_off_outlined,
                ),
                onPressed: () {
                  setState(() {
                    hidePassword =
                        !hidePassword;
                  });
                },
              ),
              errorText:
                  errorMessage.isEmpty
                      ? null
                      : errorMessage,
              filled: true,
              fillColor: theme
                  .colorScheme
                  .surfaceContainerHighest,
              border:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(
                  16,
                ),
                borderSide:
                    BorderSide.none,
              ),
              enabledBorder:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(
                  16,
                ),
                borderSide:
                    BorderSide.none,
              ),
              focusedBorder:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(
                  16,
                ),
                borderSide:
                    BorderSide(
                  color: theme
                      .colorScheme
                      .primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),

      actionsPadding:
          const EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20,
      ),

      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context)
                .pop(false);
          },
          child: Text(
            AppText.get('cancel'),
            style: appFont.copyWith(
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ),

        ElevatedButton(
          onPressed: _confirm,
          style:
              ElevatedButton.styleFrom(
            elevation: 0,
            padding:
                const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 12,
            ),
            shape:
                RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(14),
            ),
          ),
          child: Text(
            AppText.get('confirm'),
            style: appFont.copyWith(
              fontWeight:
                  FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

// ==================================================================
// DISABLE TWO-FACTOR AUTHENTICATION DIALOG
// ==================================================================

class _DisableTwoFactorDialog
    extends StatefulWidget {
  const _DisableTwoFactorDialog();

  @override
  State<_DisableTwoFactorDialog>
      createState() =>
          _DisableTwoFactorDialogState();
}

class _DisableTwoFactorDialogState
    extends State<_DisableTwoFactorDialog> {
  final TextEditingController
      passwordController =
      TextEditingController();

  bool hidePassword = true;
  bool isVerifying = false;
  String errorMessage = '';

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
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // CONFIRM
  // ============================================================

  Future<void> _confirm() async {
    if (isVerifying) {
      return;
    }

    final String password =
        passwordController.text.trim();

    if (password.isEmpty) {
      setState(() {
        errorMessage =
            AppText.get('enter_password');
      });

      return;
    }

    setState(() {
      isVerifying = true;
      errorMessage = '';
    });

    try {
      final User? user =
          FirebaseAuth.instance.currentUser;

      if (user == null) {
        setState(() {
          errorMessage =
              AppText.get(
            'user_not_signed_in',
          );
          isVerifying = false;
        });

        return;
      }

      final String? email =
          user.email;

      if (email == null ||
          email.isEmpty) {
        setState(() {
          errorMessage =
              AppText.get(
            'account_email_not_found',
          );
          isVerifying = false;
        });

        return;
      }

      // ========================================================
      // FIREBASE RE-AUTHENTICATION
      // ========================================================

      final AuthCredential credential =
          EmailAuthProvider.credential(
        email: email,
        password: password,
      );

      await user.reauthenticateWithCredential(
        credential,
      );

      if (!mounted) {
        return;
      }

      // Password is correct.
      Navigator.of(context).pop(true);
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '2FA password verification error: ${e.code}',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        isVerifying = false;

        if (e.code == 'wrong-password' ||
            e.code == 'invalid-credential') {
          errorMessage =
              AppText.get(
            'incorrect_password',
          );
        } else if (e.code ==
            'too-many-requests') {
          errorMessage =
              AppText.get(
            'too_many_attempts',
          );
        } else {
          errorMessage =
              AppText.get(
            'password_verification_failed',
          );
        }
      });
    } catch (e) {
      debugPrint(
        '2FA password verification error: $e',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        isVerifying = false;
        errorMessage =
            AppText.get(
          'password_verification_failed',
        );
      });
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final ThemeData theme =
        Theme.of(context);

    return AlertDialog(
      backgroundColor:
          theme.colorScheme.surface,

      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(24),
      ),

      title: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration:
                BoxDecoration(
              color: theme
                  .colorScheme
                  .primary
                  .withValues(
                alpha: 0.12,
              ),
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.security_outlined,
              color: theme
                  .colorScheme
                  .primary,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              AppText.get(
                'disable_two_factor_authentication',
              ),
              style: appFont.copyWith(
                fontSize: 18,
                fontWeight:
                    FontWeight.bold,
                color: theme
                    .colorScheme
                    .onSurface,
              ),
            ),
          ),
        ],
      ),

      content: Column(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          Text(
            AppText.get(
              'disable_two_factor_message',
            ),
            textAlign:
                TextAlign.center,
            style: appFont.copyWith(
              color: theme
                  .colorScheme
                  .onSurfaceVariant,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 20),

          TextField(
            controller:
                passwordController,
            obscureText:
                hidePassword,
            enabled:
                !isVerifying,
            keyboardType:
                TextInputType.text,
            textInputAction:
                TextInputAction.done,
            onChanged: (_) {
              if (errorMessage.isNotEmpty) {
                setState(() {
                  errorMessage = '';
                });
              }
            },
            onSubmitted: (_) {
              _confirm();
            },
            style: appFont.copyWith(
              color: theme
                  .colorScheme
                  .onSurface,
            ),
            decoration:
                InputDecoration(
              labelText:
                  AppText.get('password'),

              hintText:
                  AppText.get('enter_password'),

              prefixIcon:
                  const Icon(
                Icons.lock_outline,
              ),

              suffixIcon:
                  IconButton(
                icon: Icon(
                  hidePassword
                      ? Icons
                          .visibility_outlined
                      : Icons
                          .visibility_off_outlined,
                ),
                onPressed:
                    isVerifying
                        ? null
                        : () {
                            setState(() {
                              hidePassword =
                                  !hidePassword;
                            });
                          },
              ),

              errorText:
                  errorMessage.isEmpty
                      ? null
                      : errorMessage,

              filled: true,

              fillColor: theme
                  .colorScheme
                  .surfaceContainerHighest,

              border:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(
                  16,
                ),
                borderSide:
                    BorderSide.none,
              ),

              enabledBorder:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(
                  16,
                ),
                borderSide:
                    BorderSide.none,
              ),

              focusedBorder:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(
                  16,
                ),
                borderSide:
                    BorderSide(
                  color: theme
                      .colorScheme
                      .primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),

      actionsPadding:
          const EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20,
      ),

      actions: [
        TextButton(
          onPressed: isVerifying
              ? null
              : () {
                  Navigator.of(context)
                      .pop(false);
                },
          child: Text(
            AppText.get('cancel'),
            style: appFont.copyWith(
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ),

        ElevatedButton(
          onPressed:
              isVerifying
                  ? null
                  : _confirm,
          style:
              ElevatedButton.styleFrom(
            elevation: 0,
            padding:
                const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 12,
            ),
            shape:
                RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(14),
            ),
          ),
          child: isVerifying
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child:
                      CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  AppText.get('confirm'),
                  style:
                      appFont.copyWith(
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
        ),
      ],
    );
  }
}
