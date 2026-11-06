
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/user_service.dart';
import '../services/account_service.dart';
import '../services/wallet_service.dart';
import '../services/app_text.dart';
import '../services/language_service.dart';

class QrCodeScreen extends StatefulWidget {
  const QrCodeScreen({super.key});

  @override
  State<QrCodeScreen> createState() => _QrCodeScreenState();
}

class _QrCodeScreenState extends State<QrCodeScreen> {
  Map<String, String>? account;
  String walletId = '';
  bool isLoading = true;

  TextStyle get appFont {
    final language = LanguageService.languageNotifier.value;

    if (language == 'Khmer') {
      return GoogleFonts.notoSansKhmer();
    }

    if (language == 'Chinese') {
      return GoogleFonts.notoSansSc();
    }

    return GoogleFonts.notoSans();
  }

  Color backgroundColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF0F172A)
        : const Color(0xFFF5F7FB);
  }

  Color cardColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF1E293B)
        : Colors.white;
  }

  Color textColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurface;
  }

  Color secondaryTextColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurfaceVariant;
  }

  Color primaryColor(BuildContext context) {
    return Theme.of(context).colorScheme.primary;
  }

  // ============================================================
  // LOAD ACCOUNT + WALLET ID
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  Future<void> _loadAccount() async {
    final userId = UserService.currentUserId;

    if (userId.isEmpty) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      return;
    }

    try {
      // Get account information
      final result =
          await AccountService.findAccountByUserId(userId);

      // Get clean Wallet ID
      final generatedWalletId =
          await WalletService.getWalletId(userId);

      if (!mounted) return;

      setState(() {
        account = result;
        walletId = generatedWalletId;
        isLoading = false;
      });
    } catch (e) {
      print('LOAD QR ACCOUNT ERROR: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  // ============================================================
  // COPY WALLET ID
  // ============================================================

  Future<void> _copyWalletId(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(
        text: walletId,
      ),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.check_circle,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                AppText.get('wallet_id_copied'),
                style: appFont.copyWith(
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
  // COPY ACCOUNT NUMBER
  // ============================================================

  Future<void> _copyAccountNumber(
    BuildContext context,
    String accountNumber,
  ) async {
    await Clipboard.setData(
      ClipboardData(text: accountNumber),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.check_circle,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                AppText.get('account_number_copied'),
                style: appFont.copyWith(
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
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final String qrData = jsonEncode({
      'type': 'ewallet',

      // IMPORTANT:
      // Keep Firebase UID inside QR data.
      // Do NOT replace this with walletId.
      'userId': account?['userId'] ??
          UserService.currentUserId,

      'accountNumber':
          account?['accountNumber'] ?? '',

      'name': account?['name'] ??
          UserService.currentUserName,
    });

    final String accountNumber =
        account?['accountNumber'] ??
            AppText.get('not_available');

    return ValueListenableBuilder<String>(
      valueListenable:
          LanguageService.languageNotifier,
      builder: (context, language, child) {
        final theme = Theme.of(context);

        if (isLoading) {
          return Scaffold(
            backgroundColor:
                backgroundColor(context),
            appBar: AppBar(
              elevation: 0,
              backgroundColor:
                  backgroundColor(context),
              surfaceTintColor:
                  Colors.transparent,
              title: Text(
                AppText.get('my_qr_code'),
                style: appFont.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor(context),
                ),
              ),
              centerTitle: true,
            ),
            body: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        return Scaffold(
          backgroundColor:
              backgroundColor(context),

          appBar: AppBar(
            elevation: 0,
            backgroundColor:
                backgroundColor(context),
            surfaceTintColor:
                Colors.transparent,
            title: Text(
              AppText.get('my_qr_code'),
              style: appFont.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textColor(context),
              ),
            ),
            centerTitle: true,
          ),

          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                20,
                10,
                20,
                30,
              ),
              child: Column(
                children: [
                  // ========================================================
                  // HEADER
                  // ========================================================

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          primaryColor(context),
                          theme.colorScheme.secondary,
                        ],
                      ),
                      borderRadius:
                          BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color:
                              primaryColor(context)
                                  .withValues(alpha: 0.25),
                          blurRadius: 20,
                          offset:
                              const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color:
                                Colors.white.withValues(
                              alpha: 0.18,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.qr_code_2,
                            size: 34,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 16),

                        Text(
                          AppText.get(
                            'my_ewallet_qr',
                          ),
                          textAlign:
                              TextAlign.center,
                          style: appFont.copyWith(
                            fontSize: 23,
                            fontWeight:
                                FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          AppText.get(
                            'show_qr_receive_money',
                          ),
                          textAlign:
                              TextAlign.center,
                          style: appFont.copyWith(
                            fontSize: 14,
                            height: 1.5,
                            color:
                                Colors.white.withValues(
                              alpha: 0.9,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ========================================================
                  // QR CODE CARD
                  // ========================================================

                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: cardColor(context),
                      borderRadius:
                          BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color:
                              Colors.black.withValues(
                            alpha:
                                theme.brightness ==
                                        Brightness.dark
                                    ? 0.15
                                    : 0.06,
                          ),
                          blurRadius: 20,
                          offset:
                              const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding:
                              const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(
                                    22),
                            border: Border.all(
                              color:
                                  primaryColor(context)
                                      .withValues(
                                alpha: 0.12,
                              ),
                              width: 2,
                            ),
                          ),
                          child: QrImageView(
                            data: qrData,
                            version:
                                QrVersions.auto,
                            size: 240,
                            backgroundColor:
                                Colors.white,
                            eyeStyle:
                                const QrEyeStyle(
                              eyeShape:
                                  QrEyeShape.square,
                              color: Colors.black,
                            ),
                            dataModuleStyle:
                                const QrDataModuleStyle(
                              dataModuleShape:
                                  QrDataModuleShape
                                      .square,
                              color: Colors.black,
                            ),
                          ),
                        ),

                        const SizedBox(height: 22),

                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.qr_code_scanner,
                              size: 20,
                              color:
                                  primaryColor(context),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                AppText.get(
                                  'qr_identify_wallet',
                                ),
                                textAlign:
                                    TextAlign.center,
                                style: appFont.copyWith(
                                  fontSize: 14,
                                  color:
                                      secondaryTextColor(
                                    context,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ========================================================
                  // USER INFORMATION
                  // ========================================================

                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: cardColor(context),
                      borderRadius:
                          BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color:
                              Colors.black.withValues(
                            alpha:
                                theme.brightness ==
                                        Brightness.dark
                                    ? 0.12
                                    : 0.05,
                          ),
                          blurRadius: 16,
                          offset:
                              const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration:
                                  BoxDecoration(
                                gradient:
                                    LinearGradient(
                                  colors: [
                                    primaryColor(
                                        context),
                                    theme
                                        .colorScheme
                                        .secondary,
                                  ],
                                ),
                                shape:
                                    BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 27,
                              ),
                            ),

                            const SizedBox(width: 14),

                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment
                                        .start,
                                children: [
                                  Text(
                                    AppText.get(
                                        'name'),
                                    style:
                                        appFont.copyWith(
                                      fontSize: 12,
                                      color:
                                          secondaryTextColor(
                                        context,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(
                                      height: 3),
                                  Text(
                                    UserService
                                        .currentUserName,
                                    maxLines: 2,
                                    overflow:
                                        TextOverflow
                                            .ellipsis,
                                    style:
                                        appFont.copyWith(
                                      fontSize: 17,
                                      fontWeight:
                                          FontWeight
                                              .bold,
                                      color:
                                          textColor(
                                              context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        Divider(
                          color: theme
                              .dividerColor
                              .withValues(
                                  alpha: 0.5),
                        ),

                        const SizedBox(height: 14),

                        // ====================================================
                        // WALLET ID
                        // ====================================================

                        _informationRow(
                          context: context,
                          icon: Icons
                              .account_balance_wallet,
                          iconColor:
                              Colors.deepPurple,
                          title: AppText.get(
                              'wallet_id'),

                          // DISPLAY CLEAN WALLET ID
                          value: walletId.isEmpty
                              ? AppText.get(
                                  'not_available')
                              : walletId,

                          trailing:
                              walletId.isEmpty
                                  ? null
                                  : IconButton(
                                      onPressed: () {
                                        _copyWalletId(
                                            context);
                                      },
                                      icon: Icon(
                                        Icons
                                            .copy_rounded,
                                        color:
                                            primaryColor(
                                                context),
                                        size: 20,
                                      ),
                                    ),
                        ),

                        const SizedBox(height: 14),

                        // ====================================================
                        // ACCOUNT NUMBER
                        // ====================================================

                        _informationRow(
                          context: context,
                          icon: Icons.numbers,
                          iconColor: Colors.teal,
                          title: AppText.get(
                            'account_number',
                          ),
                          value: accountNumber,
                          trailing:
                              accountNumber ==
                                      AppText.get(
                                        'not_available',
                                      )
                                  ? null
                                  : IconButton(
                                      onPressed: () {
                                        _copyAccountNumber(
                                          context,
                                          accountNumber,
                                        );
                                      },
                                      icon: Icon(
                                        Icons
                                            .copy_rounded,
                                        color:
                                            primaryColor(
                                          context,
                                        ),
                                        size: 20,
                                      ),
                                    ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ========================================================
                  // INFORMATION CARD
                  // ========================================================

                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color:
                          primaryColor(context)
                              .withValues(
                        alpha:
                            theme.brightness ==
                                    Brightness.dark
                                ? 0.12
                                : 0.07,
                      ),
                      borderRadius:
                          BorderRadius.circular(20),
                      border: Border.all(
                        color:
                            primaryColor(context)
                                .withValues(
                          alpha: 0.15,
                        ),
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
                            color:
                                primaryColor(context)
                                    .withValues(
                              alpha: 0.14,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.info_outline,
                            color:
                                primaryColor(context),
                            size: 23,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Text(
                            AppText.get(
                              'qr_identify_wallet',
                            ),
                            style: appFont.copyWith(
                              fontSize: 13,
                              height: 1.5,
                              color:
                                  textColor(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ========================================================
                  // DONE BUTTON
                  // ========================================================

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(
                        Icons.check_circle_outline,
                      ),
                      label: Text(
                        AppText.get('done'),
                        style: appFont.copyWith(
                          fontSize: 16,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            primaryColor(context),
                        foregroundColor:
                            Colors.white,
                        elevation: 0,
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(
                                  18),
                        ),
                      ),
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

  // ============================================================
  // INFORMATION ROW
  // ============================================================

  Widget _informationRow({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: iconColor.withValues(
              alpha: 0.12,
            ),
            borderRadius:
                BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 22,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: appFont.copyWith(
                  fontSize: 12,
                  color:
                      secondaryTextColor(context),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 2,
                overflow:
                    TextOverflow.ellipsis,
                style: appFont.copyWith(
                  fontSize: 15,
                  fontWeight:
                      FontWeight.w600,
                  color: textColor(context),
                ),
              ),
            ],
          ),
        ),

        if (trailing != null) trailing,
      ],
    );
  }
}

