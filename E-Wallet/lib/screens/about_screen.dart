import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/language_service.dart';
import '../services/app_text.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  // ============================================================
  // FONT
  // ============================================================

  TextStyle appFont(String language) {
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
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (
        context,
        language,
        child,
      ) {
        final theme = Theme.of(context);

        final primaryColor = theme.colorScheme.primary;

        final secondaryColor = theme.colorScheme.secondary;

        final textColor = theme.colorScheme.onSurface;

        final secondaryTextColor =
            theme.colorScheme.onSurfaceVariant;

        final cardColor =
            theme.colorScheme.surfaceContainerHighest;

        return Scaffold(
          backgroundColor: theme.colorScheme.surface,

          // ==================================================
          // APP BAR
          // ==================================================

          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            title: Text(
              AppText.get('about'),
              style: appFont(language).copyWith(
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),

          // ==================================================
          // BODY
          // ==================================================

          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              20,
              8,
              20,
              30,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ==================================================
                // APP HEADER
                // ==================================================

                Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        primaryColor,
                        Color.lerp(
                              primaryColor,
                              Colors.purple,
                              0.5,
                            ) ??
                            Colors.purple,
                        secondaryColor,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(
                          alpha: 0.24,
                        ),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // App icon
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(
                            alpha: 0.18,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(
                              alpha: 0.25,
                            ),
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 48,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // App name
                      Text(
                        'E-WALLET',
                        textAlign: TextAlign.center,
                        style: appFont(language).copyWith(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        AppText.get(
                          'ewallet_management_system',
                        ),
                        textAlign: TextAlign.center,
                        style: appFont(language).copyWith(
                          color: Colors.white.withValues(
                            alpha: 0.9,
                          ),
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Version pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(
                            alpha: 0.16,
                          ),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          'Version 1.0.0',
                          style: appFont(language).copyWith(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ==================================================
                // APPLICATION INFORMATION
                // ==================================================

                _sectionTitle(
                  context,
                  language,
                  AppText.get(
                    'application_information',
                  ),
                  Icons.info_outline_rounded,
                ),

                const SizedBox(height: 12),

                _infoCard(
                  context,
                  language,
                  icon: Icons.apps_rounded,
                  title: AppText.get('application'),
                  subtitle: AppText.get(
                    'ewallet_management_system',
                  ),
                  iconColor: primaryColor,
                ),

                const SizedBox(height: 10),

                _infoCard(
                  context,
                  language,
                  icon: Icons.code_rounded,
                  title: AppText.get('version'),
                  subtitle: '1.0.0',
                  iconColor: Colors.purple,
                ),

                const SizedBox(height: 10),

                _infoCard(
                  context,
                  language,
                  icon: Icons.phone_android_rounded,
                  title: AppText.get('platform'),
                  subtitle: 'Flutter',
                  iconColor: Colors.teal,
                ),

                const SizedBox(height: 26),

                // ==================================================
                // FEATURES
                // ==================================================

                _sectionTitle(
                  context,
                  language,
                  AppText.get('features'),
                  Icons.auto_awesome_rounded,
                ),

                const SizedBox(height: 12),

                _featureItem(
                  context,
                  language,
                  Icons.account_balance_wallet_rounded,
                  AppText.get(
                    'wallet_management',
                  ),
                  primaryColor,
                ),

                _featureItem(
                  context,
                  language,
                  Icons.send_rounded,
                  AppText.get(
                    'send_money',
                  ),
                  Colors.orange,
                ),

                _featureItem(
                  context,
                  language,
                  Icons.download_rounded,
                  AppText.get(
                    'receive_money',
                  ),
                  Colors.green,
                ),

                _featureItem(
                  context,
                  language,
                  Icons.qr_code_rounded,
                  AppText.get(
                    'qr_code_payments',
                  ),
                  Colors.purple,
                ),

                _featureItem(
                  context,
                  language,
                  Icons.receipt_long_rounded,
                  AppText.get(
                    'transaction_history',
                  ),
                  Colors.teal,
                ),

                _featureItem(
                  context,
                  language,
                  Icons.notifications_rounded,
                  AppText.get(
                    'transaction_notifications',
                  ),
                  Colors.amber,
                ),

                _featureItem(
                  context,
                  language,
                  Icons.security_rounded,
                  AppText.get(
                    'security_features',
                  ),
                  Colors.red,
                ),

                const SizedBox(height: 26),

                // ==================================================
                // DESCRIPTION
                // ==================================================

                _sectionTitle(
                  context,
                  language,
                  AppText.get(
                    'about_application',
                  ),
                  Icons.description_outlined,
                ),

                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(
                        alpha: 0.12,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.04,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius:
                              BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_outlined,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          AppText.get(
                            'ewallet_about_description',
                          ),
                          style: appFont(language).copyWith(
                            color: secondaryTextColor,
                            height: 1.55,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // ==================================================
                // TECHNOLOGY
                // ==================================================

                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        primaryColor.withValues(
                          alpha: 0.10,
                        ),
                        secondaryColor.withValues(
                          alpha: 0.08,
                        ),
                      ],
                    ),
                    border: Border.all(
                      color: primaryColor.withValues(
                        alpha: 0.12,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(
                            alpha: theme.brightness ==
                                    Brightness.dark
                                ? 0.08
                                : 0.55,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.developer_mode_rounded,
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
                                'built_with',
                              ),
                              style: appFont(language).copyWith(
                                color: textColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Flutter',
                              style: appFont(language).copyWith(
                                color: secondaryTextColor,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // ==================================================
                // COPYRIGHT
                // ==================================================

                Text(
                  '© 2026 E-Wallet Management System',
                  textAlign: TextAlign.center,
                  style: appFont(language).copyWith(
                    color: secondaryTextColor,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  AppText.get(
                    'all_rights_reserved',
                  ),
                  textAlign: TextAlign.center,
                  style: appFont(language).copyWith(
                    color: secondaryTextColor.withValues(
                      alpha: 0.8,
                    ),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(
    BuildContext context,
    String language,
    String title,
    IconData icon,
  ) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(
              alpha: 0.10,
            ),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 19,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: appFont(language).copyWith(
              color: theme.colorScheme.onSurface,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // INFO CARD
  // ============================================================

  Widget _infoCard(
    BuildContext context,
    String language, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
  }) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(
            alpha: 0.10,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconColor.withValues(
                alpha: 0.12,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 23,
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
                  style: appFont(language).copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: appFont(language).copyWith(
                    color:
                        theme.colorScheme.onSurfaceVariant,
                    fontSize: 12.5,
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
  // FEATURE ITEM
  // ============================================================

  Widget _featureItem(
    BuildContext context,
    String language,
    IconData icon,
    String title,
    Color iconColor,
  ) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(
            alpha: 0.10,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(
                alpha: 0.12,
              ),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: appFont(language).copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
          Icon(
            Icons.check_circle_rounded,
            color: iconColor,
            size: 20,
          ),
        ],
      ),
    );
  }
}