import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../services/user_service.dart';
import '../services/settings_service.dart';
import '../services/language_service.dart';
import '../services/app_text.dart';

import 'change_password_screen.dart';
import 'security_screen.dart';
import 'about_screen.dart';
import 'language_screen.dart';
import 'change_transfer_pin_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'login_screen.dart';
import '../services/onesignal_web_service.dart';
import 'package:share_plus/share_plus.dart';
import 'rating_screen.dart';

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  // ============================================================
  // FONT
  // ============================================================

  TextStyle get appFont {
    final language = LanguageService.languageNotifier.value;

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

  Color get backgroundColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB);
  }

  Color get cardColor {
    return Theme.of(context).colorScheme.surfaceContainer;
  }

  Color get primaryColor {
    return Theme.of(context).colorScheme.primary;
  }

  Color get textColor {
    return Theme.of(context).colorScheme.onSurface;
  }

  Color get secondaryTextColor {
    return Theme.of(context).colorScheme.onSurfaceVariant;
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colorScheme = theme.colorScheme;

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            AppText.get('sign_out'),
            style: appFont.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            AppText.get('confirm_sign_out'),
            style: appFont.copyWith(color: colorScheme.onSurface),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(AppText.get('cancel'), style: appFont),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                try {
                  if (kIsWeb) {
                    await OneSignalWebService.logout();
                  } else {
                    OneSignal.logout();
                  }
                } catch (e) {
                  debugPrint('OneSignal logout skipped: $e');
                }

                await FirebaseAuth.instance.signOut();

                UserService.currentUserId = '';
                UserService.currentUserName = '';
                UserService.currentUserEmail = '';
                UserService.currentUserPhone = '';
                UserService.currentUserPassword = '';

                if (!dialogContext.mounted) return;

                Navigator.of(dialogContext).pop();
                Navigator.of(dialogContext).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
              child: Text(AppText.get('sign_out'), style: appFont),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // SHARE APP
  // ============================================================

  Future<void> _shareApp() async {
    const appLink =
        'https://drive.google.com/file/d/1Y6Vz2qOyF1JmiSRwPD2wa0r07CmSFJcB/view?usp=sharing';

    await SharePlus.instance.share(
      ShareParams(
        subject: 'Download E-Wallet',
        text: 'Download E-Wallet App:\n\n'
            '$appLink\n\n'
            'Download the APK on your Android device and install it.',
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final String userId = UserService.currentUserId;

    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
        return ValueListenableBuilder<bool>(
          valueListenable: SettingsService.darkModeNotifier,
          builder: (context, isDarkMode, child) {
            return Scaffold(
              backgroundColor: backgroundColor,

              // ==================================================
              // APP BAR
              // ==================================================
              appBar: AppBar(
                elevation: 0,
                scrolledUnderElevation: 0,
                backgroundColor: backgroundColor,
                centerTitle: true,

                title: Text(
                  AppText.get('settings'),
                  style: appFont.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),

              // ==================================================
              // BODY
              // ==================================================
              body: ListView(
                physics: const BouncingScrollPhysics(),

                padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),

                children: [
                  // ==================================================
                  // SETTINGS HEADER
                  // ==================================================
                  _settingsHeader(language, isDarkMode),

                  const SizedBox(height: 24),

                  // ==================================================
                  // PREFERENCES
                  // ==================================================
                  _sectionTitle(
                    language,
                    AppText.get('preferences'),
                    Icons.tune_rounded,
                  ),

                  const SizedBox(height: 10),

                  // ==================================================
                  // NOTIFICATIONS
                  // ==================================================
                  _switchCard(
                    language: language,
                    icon: Icons.notifications_rounded,
                    iconColor: Colors.orange,
                    title: AppText.get('notifications'),
                    subtitle: AppText.get('notification_settings_description'),
                    value: SettingsService.areNotificationsEnabled(userId),
                    onChanged: (value) async {
                      // Update the local setting immediately.
                      SettingsService.notificationsEnabled[userId] = value;

                      if (mounted) {
                        setState(() {});
                      }

                      // Save the setting to Firestore.
                      await SettingsService.setNotificationsEnabled(
                        userId,
                        value,
                      );

                      // Update OneSignal push subscription.
                      try {
                        if (value) {
                          await OneSignal.Notifications.requestPermission(true);

                          if (!kIsWeb) {
                            await OneSignal.User.pushSubscription.optIn();
                          }
                        } else {
                          await OneSignal.User.pushSubscription.optOut();
                        }
                      } catch (e) {
                        debugPrint('OneSignal notification setting error: $e');
                      }
                    },
                  ),

                  const SizedBox(height: 10),

                  // ==================================================
                  // DARK MODE
                  // ==================================================
                  _switchCard(
                    language: language,
                    icon: isDarkMode
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    iconColor: isDarkMode ? Colors.deepPurple : Colors.amber,
                    title: AppText.get('dark_mode'),
                    subtitle: AppText.get('dark_mode_description'),
                    value: isDarkMode,
                    onChanged: (value) async {
                      await SettingsService.setDarkModeEnabled(userId, value);
                    },
                  ),

                  const SizedBox(height: 24),

                  // ==================================================
                  // SECURITY
                  // ==================================================
                  _sectionTitle(
                    language,
                    AppText.get('security'),
                    Icons.shield_rounded,
                  ),

                  const SizedBox(height: 10),

                  // ==================================================
                  // CHANGE PASSWORD
                  // ==================================================
                  _navigationCard(
                    language: language,
                    icon: Icons.lock_rounded,
                    iconColor: Colors.blue,
                    title: AppText.get('change_password'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ChangePasswordScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 10),

                  // ==================================================
                  // CHANGE TRANSFER PIN
                  // ==================================================
                  _navigationCard(
                    language: language,
                    icon: Icons.pin_rounded,
                    iconColor: Colors.orange,
                    title: AppText.get('change_transfer_pin'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ChangeTransferPinScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 10),

                  // ==================================================
                  // SECURITY
                  // ==================================================
                  _navigationCard(
                    language: language,
                    icon: Icons.security_rounded,
                    iconColor: Colors.green,
                    title: AppText.get('security'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SecurityScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // ==================================================
                  // OTHER
                  // ==================================================
                  _sectionTitle(
                    language,
                    AppText.get('other'),
                    Icons.more_horiz_rounded,
                  ),

                  const SizedBox(height: 10),

                  // ==================================================
                  // LANGUAGE
                  // ==================================================
                  _languageCard(language, userId),

                  const SizedBox(height: 10),

                  // ==================================================
                  // ABOUT
                  // ==================================================
                  _navigationCard(
                    language: language,
                    icon: Icons.info_rounded,
                    iconColor: Colors.purple,
                    title: AppText.get('about'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AboutScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 10),
                  // ==================================================
                  // SHARE APP
                  // ==================================================
                  _navigationCard(
                    language: language,
                    icon: Icons.share_rounded,
                    iconColor: Colors.blue,
                    title: 'Share E-Wallet App',
                    onTap: _shareApp,
                  ),

                  const SizedBox(height: 10),

                  // RATE APP
                  _navigationCard(
                    language: language,
                    icon: Icons.star_rounded,
                    iconColor: Colors.amber,
                    title: 'Rate E-Wallet',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RatingScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 10),
                  _navigationCard(
                    language: language,
                    icon: Icons.logout_rounded,
                    iconColor: Colors.red,
                    title: AppText.get('sign_out'),
                    onTap: () => _showSignOutDialog(context),
                  ),

                  const SizedBox(height: 25),

                  // ==================================================
                  // APP VERSION
                  // ==================================================
                  Center(
                    child: Text(
                      AppText.get('e_wallet'),
                      style: appFont.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: secondaryTextColor,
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

  // ============================================================
  // SETTINGS HEADER
  // ============================================================

  Widget _settingsHeader(String language, bool isDarkMode) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colorScheme.primary, colorScheme.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(26),

        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),

      child: Row(
        children: [
          // ========================================================
          // ICON
          // ========================================================
          Container(
            width: 58,
            height: 58,

            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(18),
            ),

            child: const Icon(
              Icons.settings_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),

          const SizedBox(width: 15),

          // ========================================================
          // TEXT
          // ========================================================
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppText.get('settings'),
                  style: appFont.copyWith(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  isDarkMode
                      ? AppText.get('dark_mode')
                      : AppText.get('settings'),
                  style: appFont.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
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
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(String language, String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,

          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),

          child: Icon(icon, color: primaryColor, size: 20),
        ),

        const SizedBox(width: 10),

        Text(
          title,
          style: appFont.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // SWITCH CARD
  // ============================================================

  Widget _switchCard({
    required String language,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),

      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),

        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.08),
        ),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark
                  ? 0.08
                  : 0.035,
            ),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Row(
        children: [
          // ========================================================
          // ICON
          // ========================================================
          Container(
            width: 48,
            height: 48,

            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
            ),

            child: Icon(icon, color: iconColor, size: 23),
          ),

          const SizedBox(width: 14),

          // ========================================================
          // TEXT
          // ========================================================
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: appFont.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: textColor,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: appFont.copyWith(
                    fontSize: 12,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // ========================================================
          // SWITCH
          // ========================================================
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  // ============================================================
  // NAVIGATION CARD
  // ============================================================

  Widget _navigationCard({
    required String language,
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,

      child: Container(
        padding: const EdgeInsets.all(15),

        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),

          border: Border.all(
            color: Theme.of(
              context,
            ).colorScheme.outline.withValues(alpha: 0.08),
          ),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark
                    ? 0.08
                    : 0.035,
              ),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),

        child: Row(
          children: [
            // ======================================================
            // ICON
            // ======================================================
            Container(
              width: 48,
              height: 48,

              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(15),
              ),

              child: Icon(icon, color: iconColor, size: 23),
            ),

            const SizedBox(width: 14),

            // ======================================================
            // TITLE
            // ======================================================
            Expanded(
              child: Text(
                title,
                style: appFont.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),

            // ======================================================
            // ARROW
            // ======================================================
            Container(
              width: 32,
              height: 32,

              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),

              child: Icon(
                Icons.chevron_right_rounded,
                color: primaryColor,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // LANGUAGE CARD
  // ============================================================

  Widget _languageCard(String language, String userId) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),

      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const LanguageScreen()),
        );

        if (!mounted) {
          return;
        }

        setState(() {});
      },

      child: Container(
        padding: const EdgeInsets.all(15),

        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),

          border: Border.all(
            color: Theme.of(
              context,
            ).colorScheme.outline.withValues(alpha: 0.08),
          ),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark
                    ? 0.08
                    : 0.035,
              ),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),

        child: Row(
          children: [
            // ======================================================
            // LANGUAGE ICON
            // ======================================================
            Container(
              width: 48,
              height: 48,

              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(15),
              ),

              child: const Icon(
                Icons.language_rounded,
                color: Colors.teal,
                size: 23,
              ),
            ),

            const SizedBox(width: 14),

            // ======================================================
            // LANGUAGE
            // ======================================================
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppText.get('language'),
                    style: appFont.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    LanguageService.getLanguage(userId),
                    style: appFont.copyWith(
                      fontSize: 12,
                      color: secondaryTextColor,
                    ),
                  ),
                ],
              ),
            ),

            // ======================================================
            // ARROW
            // ======================================================
            Container(
              width: 32,
              height: 32,

              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),

              child: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.teal,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
