
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/app_text.dart';
import '../services/language_service.dart';
import 'electricity_payment_screen.dart';
import 'water_payment_screen.dart';
import 'garbage_payment_screen.dart';
import 'phone_top_up_screen.dart';

class BillPaymentScreen extends StatelessWidget {
  const BillPaymentScreen({super.key});

  TextStyle _font(String language) {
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
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
        final theme = Theme.of(context);
        final font = _font(language);

        return Scaffold(
          backgroundColor: theme.brightness == Brightness.dark
              ? const Color(0xFF0F172A)
              : const Color(0xFFF5F7FB),
          appBar: AppBar(
            title: Text(
              AppText.get('bill_payment'),
              style: font.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            backgroundColor: Colors.transparent,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.colorScheme.primary,
                          Colors.deepPurple.shade500,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.receipt_long_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          AppText.get('pay_your_bills'),
                          style: font.copyWith(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppText.get(
                            'utilities_and_phone_payments',
                          ),
                          style: font.copyWith(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _ServiceButton(
                    title: AppText.get('electricity_bill'),
                    subtitle: AppText.get(
                      'enter_utility_customer_id',
                    ),
                    icon: Icons.bolt_rounded,
                    iconColor: const Color(0xFFE49A13),
                    iconBackground: const Color(0xFFFFF0D6),
                    font: font,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              const ElectricityPaymentScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  _ServiceButton(
                    title: AppText.get('water_bill'),
                    subtitle: AppText.get(
                      'enter_utility_customer_id',
                    ),
                    icon: Icons.water_drop_rounded,
                    iconColor: const Color(0xFF1686C9),
                    iconBackground: const Color(0xFFDDF4FF),
                    font: font,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              const WaterPaymentScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  _ServiceButton(
                    title: AppText.get('garbage_bill'),
                    subtitle: AppText.get(
                      'enter_utility_customer_id',
                    ),
                    icon: Icons.delete_outline_rounded,
                    iconColor: const Color(0xFF7150D8),
                    iconBackground: const Color(0xFFEAE3FF),
                    font: font,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              const GarbagePaymentScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  _ServiceButton(
                    title: AppText.get('top_up'),
                    subtitle: AppText.get(
                      'phone_payment_instructions',
                    ),
                    icon: Icons.phone_android_rounded,
                    iconColor: const Color(0xFF168553),
                    iconBackground: const Color(0xFFDDF6E8),
                    font: font,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const PhoneTopUpScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(
                        alpha: 0.10,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppText.get('demo_mode_notice'),
                            style: font.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ServiceButton extends StatelessWidget {
  const _ServiceButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.font,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final TextStyle font;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(
                alpha: 0.5,
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: font.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: font.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
