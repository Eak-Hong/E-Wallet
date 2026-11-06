
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/user_service.dart';
import '../services/account_service.dart';
import '../services/wallet_service.dart';
import '../services/app_text.dart';
import '../services/language_service.dart';

class ReceiveMoneyScreen extends StatefulWidget {
  const ReceiveMoneyScreen({super.key});

  @override
  State<ReceiveMoneyScreen> createState() =>
      _ReceiveMoneyScreenState();
}

class _ReceiveMoneyScreenState
    extends State<ReceiveMoneyScreen> {
  // ============================================================
  // ACCOUNT DATA
  // ============================================================

  Map<String, String>? account;
  bool isLoading = true;

  // Clean user-facing Wallet ID
  String walletId = '';

  // ============================================================
  // FONT
  // ============================================================

  TextStyle get appFont {
    final language =
        LanguageService.languageNotifier.value;

    if (language == 'Khmer') {
      return GoogleFonts.notoSansKhmer();
    }

    if (language == 'Chinese') {
      return GoogleFonts.notoSansSc();
    }

    return GoogleFonts.notoSans();
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  // ============================================================
  // LOAD ACCOUNT FROM FIREBASE
  // ============================================================

  Future<void> _loadAccount() async {
    final userId = UserService.currentUserId;

    if (userId.isEmpty) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      return;
    }

    final result =
        await AccountService.findAccountByUserId(userId);

    // Get clean Wallet ID from Firestore
    final generatedWalletId =
        await WalletService.getWalletId(userId);

    if (!mounted) return;

    setState(() {
      account = result;
      walletId = generatedWalletId;
      isLoading = false;
    });
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable:
          LanguageService.languageNotifier,
      builder: (context, language, child) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final isDark =
            theme.brightness == Brightness.dark;

        // --------------------------------------------------------
        // LOADING
        // --------------------------------------------------------

        if (isLoading) {
          return Scaffold(
            backgroundColor: isDark
                ? const Color(0xFF0F172A)
                : const Color(0xFFF5F7FB),
            body: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // --------------------------------------------------------
        // USER INFORMATION
        // --------------------------------------------------------

        final String userName =
            account?['name'] ??
            UserService.currentUserName;

        final String email =
            account?['email'] ??
            UserService.currentUserEmail;

        final String phone =
            account?['phone'] ??
            UserService.currentUserPhone;

        final String accountNumber =
            account?['accountNumber'] ??
            AppText.get('not_available');

        final String displayName =
            userName.trim().isEmpty
                ? AppText.get('unknown')
                : userName;

        return Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF0F172A)
              : const Color(0xFFF5F7FB),

          // ======================================================
          // APP BAR
          // ======================================================

          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            title: Text(
              AppText.get(
                'receive_money_title',
              ),
              style: appFont.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            centerTitle: true,
          ),

          // ======================================================
          // BODY
          // ======================================================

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
                // HERO HEADER
                // ==================================================

                _buildHeroCard(
                  context,
                  displayName,
                  accountNumber,
                ),

                const SizedBox(height: 22),

                // ==================================================
                // DESCRIPTION
                // ==================================================

                Text(
                  AppText.get(
                    'receive_money_description',
                  ),
                  textAlign: TextAlign.center,
                  style: appFont.copyWith(
                    fontSize: 14,
                    height: 1.5,
                    color: colorScheme
                        .onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 24),

                // ==================================================
                // ACCOUNT INFORMATION TITLE
                // ==================================================

                _buildSectionTitle(
                  context,
                  Icons.person_outline,
                  AppText.get(
                    'account_information',
                  ),
                ),

                const SizedBox(height: 12),

                // ==================================================
                // NAME
                // ==================================================

                _infoCard(
                  context: context,
                  icon: Icons.person_rounded,
                  iconColor:
                      Colors.deepPurple,
                  title:
                      AppText.get('name'),
                  value: displayName,
                  font: appFont,
                ),

                // ==================================================
                // WALLET ID
                // ==================================================

                _infoCard(
                  context: context,
                  icon: Icons
                      .account_balance_wallet_rounded,
                  iconColor: Colors.teal,
                  title:
                      AppText.get('wallet_id'),
                  value: walletId.isEmpty
                      ? AppText.get('not_available')
                      : walletId,
                  font: appFont,
                ),

                // ==================================================
                // ACCOUNT NUMBER
                // ==================================================

                _accountNumberCard(
                  context,
                  accountNumber,
                ),

                // ==================================================
                // EMAIL
                // ==================================================

                _infoCard(
                  context: context,
                  icon: Icons.email_rounded,
                  iconColor: Colors.blue,
                  title:
                      AppText.get('email'),
                  value: email,
                  font: appFont,
                ),

                // ==================================================
                // PHONE
                // ==================================================

                _infoCard(
                  context: context,
                  icon: Icons.phone_rounded,
                  iconColor: Colors.green,
                  title:
                      AppText.get('phone'),
                  value: phone,
                  font: appFont,
                ),

                const SizedBox(height: 18),

                // ==================================================
                // HOW TO RECEIVE
                // ==================================================

                _buildInstructionCard(
                  context,
                ),

                const SizedBox(height: 24),

                // ==================================================
                // DONE BUTTON
                // ==================================================

                SizedBox(
                  height: 56,
                  child: DecoratedBox(
                    decoration:
                        BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(
                        18,
                      ),
                      gradient:
                          LinearGradient(
                        colors: [
                          colorScheme.primary,
                          colorScheme.secondary,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme
                              .primary
                              .withValues(
                            alpha: 0.25,
                          ),
                          blurRadius: 14,
                          offset:
                              const Offset(
                            0,
                            7,
                          ),
                        ),
                      ],
                    ),
                    child:
                        ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(
                          context,
                        );
                      },
                      icon: const Icon(
                        Icons
                            .check_circle_outline,
                        size: 22,
                      ),
                      label: Text(
                        AppText.get(
                          'done',
                        ),
                        style:
                            appFont.copyWith(
                          fontSize: 17,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            Colors.transparent,
                        foregroundColor:
                            Colors.white,
                        shadowColor:
                            Colors.transparent,
                        elevation: 0,
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(
                            18,
                          ),
                        ),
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
  }

  // ============================================================
  // HERO CARD
  // ============================================================

  Widget _buildHeroCard(
    BuildContext context,
    String userName,
    String accountNumber,
  ) {
    final theme = Theme.of(context);
    final colorScheme =
        theme.colorScheme;

    return Container(
      padding:
          const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius:
            BorderRadius.circular(26),
        gradient: LinearGradient(
          begin:
              Alignment.topLeft,
          end:
              Alignment.bottomRight,
          colors: [
            colorScheme.primary,
            colorScheme.secondary,
            Colors.deepPurple,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary
                .withValues(
              alpha: 0.25,
            ),
            blurRadius: 22,
            offset:
                const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // ------------------------------------------------------
          // ICON
          // ------------------------------------------------------

          Container(
            width: 82,
            height: 82,
            decoration:
                BoxDecoration(
              color: Colors.white
                  .withValues(
                alpha: 0.18,
              ),
              shape:
                  BoxShape.circle,
              border: Border.all(
                color: Colors.white
                    .withValues(
                  alpha: 0.25,
                ),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons
                  .call_received_rounded,
              color: Colors.white,
              size: 42,
            ),
          ),

          const SizedBox(height: 18),

          // ------------------------------------------------------
          // TITLE
          // ------------------------------------------------------

          Text(
            AppText.get(
              'receive_money_title',
            ),
            textAlign:
                TextAlign.center,
            style: appFont.copyWith(
              color: Colors.white,
              fontSize: 25,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          // ------------------------------------------------------
          // USER NAME
          // ------------------------------------------------------

          Text(
            userName,
            textAlign:
                TextAlign.center,
            maxLines: 1,
            overflow:
                TextOverflow.ellipsis,
            style: appFont.copyWith(
              color: Colors.white
                  .withValues(
                alpha: 0.92,
              ),
              fontSize: 15,
              fontWeight:
                  FontWeight.w600,
            ),
          ),

          const SizedBox(height: 16),

          // ------------------------------------------------------
          // ACCOUNT NUMBER CHIP
          // ------------------------------------------------------

          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            decoration:
                BoxDecoration(
              color: Colors.white
                  .withValues(
                alpha: 0.14,
              ),
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              border: Border.all(
                color: Colors.white
                    .withValues(
                  alpha: 0.2,
                ),
              ),
            ),
            child: Row(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                const Icon(
                  Icons
                      .account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(
                    width: 8),
                Flexible(
                  child: Text(
                    accountNumber,
                    maxLines: 1,
                    overflow:
                        TextOverflow.ellipsis,
                    style:
                        appFont.copyWith(
                      color:
                          Colors.white,
                      fontWeight:
                          FontWeight.bold,
                      letterSpacing: 0.4,
                    ),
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

  Widget _buildSectionTitle(
    BuildContext context,
    IconData icon,
    String title,
  ) {
    final theme =
        Theme.of(context);
    final colorScheme =
        theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration:
              BoxDecoration(
            color: colorScheme
                .primary
                .withValues(
              alpha: 0.12,
            ),
            borderRadius:
                BorderRadius.circular(
              12,
            ),
          ),
          child: Icon(
            icon,
            color:
                colorScheme.primary,
            size: 21,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style:
                appFont.copyWith(
              color:
                  colorScheme.onSurface,
              fontSize: 18,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // INFORMATION CARD
  // ============================================================

  Widget _infoCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required TextStyle font,
  }) {
    final theme =
        Theme.of(context);
    final colorScheme =
        theme.colorScheme;

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(16),
      decoration:
          BoxDecoration(
        color:
            colorScheme.surface,
        borderRadius:
            BorderRadius.circular(
          18,
        ),
        border: Border.all(
          color: colorScheme
              .outline
              .withValues(
            alpha: 0.12,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withValues(
              alpha: theme
                          .brightness ==
                      Brightness.dark
                  ? 0.12
                  : 0.04,
            ),
            blurRadius: 12,
            offset:
                const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // ------------------------------------------------------
          // ICON
          // ------------------------------------------------------

          Container(
            width: 48,
            height: 48,
            decoration:
                BoxDecoration(
              color: iconColor
                  .withValues(
                alpha: 0.12,
              ),
              borderRadius:
                  BorderRadius.circular(
                15,
              ),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 23,
            ),
          ),

          const SizedBox(width: 14),

          // ------------------------------------------------------
          // TEXT
          // ------------------------------------------------------

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  title,
                  style:
                      font.copyWith(
                    color: colorScheme
                        .onSurfaceVariant,
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w500,
                  ),
                ),
                const SizedBox(
                    height: 4),
                Text(
                  value,
                  maxLines: 2,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                      font.copyWith(
                    color: colorScheme
                        .onSurface,
                    fontSize: 15,
                    fontWeight:
                        FontWeight.bold,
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
  // ACCOUNT NUMBER CARD
  // ============================================================

  Widget _accountNumberCard(
    BuildContext context,
    String accountNumber,
  ) {
    final theme =
        Theme.of(context);
    final colorScheme =
        theme.colorScheme;

    final bool canCopy =
        accountNumber !=
        AppText.get(
          'not_available',
        );

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(16),
      decoration:
          BoxDecoration(
        color:
            colorScheme.surface,
        borderRadius:
            BorderRadius.circular(
          18,
        ),
        border: Border.all(
          color: colorScheme
              .primary
              .withValues(
            alpha: 0.18,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme
                .primary
                .withValues(
              alpha: 0.07,
            ),
            blurRadius: 14,
            offset:
                const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // ------------------------------------------------------
          // ICON
          // ------------------------------------------------------

          Container(
            width: 48,
            height: 48,
            decoration:
                BoxDecoration(
              gradient:
                  LinearGradient(
                colors: [
                  colorScheme.primary,
                  colorScheme.secondary,
                ],
              ),
              borderRadius:
                  BorderRadius.circular(
                15,
              ),
            ),
            child: const Icon(
              Icons.numbers_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),

          const SizedBox(width: 14),

          // ------------------------------------------------------
          // ACCOUNT NUMBER
          // ------------------------------------------------------

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  AppText.get(
                    'account_number',
                  ),
                  style:
                      appFont.copyWith(
                    color: colorScheme
                        .onSurfaceVariant,
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w500,
                  ),
                ),
                const SizedBox(
                    height: 4),
                Text(
                  accountNumber,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                      appFont.copyWith(
                    color: colorScheme
                        .onSurface,
                    fontSize: 17,
                    fontWeight:
                        FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          // ------------------------------------------------------
          // COPY BUTTON
          // ------------------------------------------------------

          Container(
            decoration:
                BoxDecoration(
              color: colorScheme
                  .primary
                  .withValues(
                alpha: 0.1,
              ),
              borderRadius:
                  BorderRadius.circular(
                12,
              ),
            ),
            child: IconButton(
              tooltip:
                  AppText.get(
                'copy_account_number',
              ),
              onPressed: canCopy
                  ? () async {
                      await Clipboard
                          .setData(
                        ClipboardData(
                          text:
                              accountNumber,
                        ),
                      );

                      if (!context
                          .mounted) {
                        return;
                      }

                      ScaffoldMessenger
                          .of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            behavior:
                                SnackBarBehavior
                                    .floating,
                            margin:
                                const EdgeInsets
                                    .all(
                              16,
                            ),
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                14,
                              ),
                            ),
                            content: Row(
                              children: [
                                const Icon(
                                  Icons
                                      .check_circle,
                                  color:
                                      Colors.white,
                                ),
                                const SizedBox(
                                  width: 10,
                                ),
                                Expanded(
                                  child:
                                      Text(
                                    AppText
                                        .get(
                                      'account_number_copied',
                                    ),
                                    style: appFont
                                        .copyWith(
                                      color:
                                          Colors.white,
                                      fontWeight:
                                          FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                    }
                  : null,
              icon: Icon(
                Icons.copy_rounded,
                color: canCopy
                    ? colorScheme
                        .primary
                    : colorScheme
                        .onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INSTRUCTION CARD
  // ============================================================

  Widget _buildInstructionCard(
    BuildContext context,
  ) {
    final theme =
        Theme.of(context);
    final colorScheme =
        theme.colorScheme;

    return Container(
      padding:
          const EdgeInsets.all(20),
      decoration:
          BoxDecoration(
        color: colorScheme
            .primary
            .withValues(
          alpha: 0.07,
        ),
        borderRadius:
            BorderRadius.circular(
          22,
        ),
        border: Border.all(
          color: colorScheme
              .primary
              .withValues(
            alpha: 0.14,
          ),
        ),
      ),
      child: Column(
        children: [
          // ------------------------------------------------------
          // ICON
          // ------------------------------------------------------

          Container(
            width: 58,
            height: 58,
            decoration:
                BoxDecoration(
              color: colorScheme
                  .primary
                  .withValues(
                alpha: 0.12,
              ),
              shape:
                  BoxShape.circle,
            ),
            child: Icon(
              Icons
                  .info_outline_rounded,
              color:
                  colorScheme.primary,
              size: 30,
            ),
          ),

          const SizedBox(height: 14),

          // ------------------------------------------------------
          // TITLE
          // ------------------------------------------------------

          Text(
            AppText.get(
              'how_to_receive_money',
            ),
            textAlign:
                TextAlign.center,
            style:
                appFont.copyWith(
              color:
                  colorScheme.onSurface,
              fontSize: 18,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          // ------------------------------------------------------
          // INSTRUCTIONS
          // ------------------------------------------------------

          Text(
            AppText.get(
              'receive_money_instructions',
            ),
            textAlign:
                TextAlign.center,
            style:
                appFont.copyWith(
              color: colorScheme
                  .onSurfaceVariant,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
