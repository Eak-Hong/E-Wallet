import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/user_service.dart';
import '../services/language_service.dart';
import '../services/app_text.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  // ============================================================
  // FONT
  // ============================================================

  TextStyle _getFontStyle(String language) {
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
  // LANGUAGE DISPLAY NAME
  // ============================================================

  String _getLanguageName(String language) {
    switch (language) {
      case 'English':
        return 'English';

      case 'Khmer':
        return 'ភាសាខ្មែរ';

      case 'Chinese':
        return '中文';

      default:
        return language;
    }
  }

  // ============================================================
  // LANGUAGE DESCRIPTION
  // ============================================================

  String _getLanguageDescription(String language) {
    switch (language) {
      case 'English':
        return AppText.get(
          'english_language',
        );

      case 'Khmer':
        return AppText.get(
          'khmer_language',
        );

      case 'Chinese':
        return AppText.get(
          'chinese_language',
        );

      default:
        return '';
    }
  }

  // ============================================================
  // LANGUAGE CODE
  // ============================================================

  String _getLanguageCode(String language) {
    switch (language) {
      case 'English':
        return 'EN';

      case 'Khmer':
        return 'ខ្មែរ';

      case 'Chinese':
        return '中';

      default:
        return '';
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final String userId = UserService.currentUserId;

    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (
        context,
        language,
        child,
      ) {
        final theme = Theme.of(context);

        final primaryColor =
            theme.colorScheme.primary;

        final secondaryColor =
            theme.colorScheme.secondary;

        final textColor =
            theme.colorScheme.onSurface;

        final secondaryTextColor =
            theme.colorScheme.onSurfaceVariant;

        final cardColor =
            theme.colorScheme.surfaceContainerHighest;

        final String selectedLanguage =
            LanguageService.getLanguage(
          userId,
        );

        return Scaffold(
          backgroundColor:
              theme.colorScheme.surface,

          // ==================================================
          // APP BAR
          // ==================================================

          appBar: AppBar(
            elevation: 0,
            backgroundColor:
                Colors.transparent,
            surfaceTintColor:
                Colors.transparent,
            centerTitle: true,
            title: Text(
              AppText.get('language'),
              style: _getFontStyle(language).copyWith(
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // ==================================================
          // BODY
          // ==================================================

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
              children: [
                // ==================================================
                // HEADER
                // ==================================================

                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(28),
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
                        blurRadius: 24,
                        offset:
                            const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 82,
                        height: 82,
                        decoration:
                            BoxDecoration(
                          color: Colors.white
                              .withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border:
                              Border.all(
                            color: Colors.white
                                .withValues(alpha: 0.25),
                            width: 1.5,
                          ),
                        ),
                        child:
                            const Icon(
                          Icons
                              .language_rounded,
                          color:
                              Colors.white,
                          size: 44,
                        ),
                      ),

                      const SizedBox(
                        height: 18,
                      ),

                      Text(
                        AppText.get(
                          'choose_language',
                        ),
                        textAlign:
                            TextAlign.center,
                        style:
                            _getFontStyle(
                          language,
                        ).copyWith(
                          color:
                              Colors.white,
                          fontSize: 24,
                          fontWeight:
                              FontWeight.w800,
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      Text(
                        AppText.get(
                          'language_selection_description',
                        ),
                        textAlign:
                            TextAlign.center,
                        style:
                            _getFontStyle(
                          language,
                        ).copyWith(
                          color: Colors.white
                              .withValues(
                            alpha: 0.88,
                          ),
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  height: 24,
                ),

                // ==================================================
                // LANGUAGE OPTIONS
                // ==================================================

                _languageCard(
                  context: context,
                  language: 'English',
                  title:
                      _getLanguageName('English'),
                  subtitle:
                      _getLanguageDescription(
                    'English',
                  ),
                  code:
                      _getLanguageCode(
                    'English',
                  ),
                  selectedLanguage:
                      selectedLanguage,
                  userId: userId,
                  icon:
                      Icons.language_rounded,
                  iconColor:
                      primaryColor,
                  fontLanguage:
                      'English',
                ),

                const SizedBox(
                  height: 12,
                ),

                _languageCard(
                  context: context,
                  language: 'Khmer',
                  title:
                      _getLanguageName('Khmer'),
                  subtitle:
                      _getLanguageDescription(
                    'Khmer',
                  ),
                  code:
                      _getLanguageCode(
                    'Khmer',
                  ),
                  selectedLanguage:
                      selectedLanguage,
                  userId: userId,
                  icon:
                      Icons.translate_rounded,
                  iconColor:
                      Colors.orange,
                  fontLanguage:
                      'Khmer',
                ),

                const SizedBox(
                  height: 12,
                ),

                _languageCard(
                  context: context,
                  language: 'Chinese',
                  title:
                      _getLanguageName('Chinese'),
                  subtitle:
                      _getLanguageDescription(
                    'Chinese',
                  ),
                  code:
                      _getLanguageCode(
                    'Chinese',
                  ),
                  selectedLanguage:
                      selectedLanguage,
                  userId: userId,
                  icon:
                      Icons.translate_rounded,
                  iconColor:
                      Colors.red,
                  fontLanguage:
                      'Chinese',
                ),

                const SizedBox(
                  height: 24,
                ),

                // ==================================================
                // CURRENT LANGUAGE
                // ==================================================

                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius:
                        BorderRadius.circular(20),
                    border:
                        Border.all(
                      color: primaryColor
                          .withValues(
                        alpha: 0.14,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration:
                            BoxDecoration(
                          color: primaryColor
                              .withValues(
                            alpha: 0.12,
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            14,
                          ),
                        ),
                        child: Icon(
                          Icons
                              .check_circle_outline_rounded,
                          color:
                              primaryColor,
                        ),
                      ),

                      const SizedBox(
                        width: 14,
                      ),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              AppText.get(
                                'selected_language',
                              ),
                              style:
                                  _getFontStyle(
                                language,
                              ).copyWith(
                                color:
                                    secondaryTextColor,
                                fontSize: 12,
                                fontWeight:
                                    FontWeight.w500,
                              ),
                            ),
                            const SizedBox(
                              height: 4,
                            ),
                            Text(
                              _getLanguageName(
                                selectedLanguage,
                              ),
                              style:
                                  _getFontStyle(
                                selectedLanguage,
                              ).copyWith(
                                color:
                                    textColor,
                                fontSize: 16,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration:
                            BoxDecoration(
                          color: primaryColor
                              .withValues(
                            alpha: 0.10,
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            20,
                          ),
                        ),
                        child: Text(
                          _getLanguageCode(
                            selectedLanguage,
                          ),
                          style:
                              _getFontStyle(
                            selectedLanguage,
                          ).copyWith(
                            color:
                                primaryColor,
                            fontWeight:
                                FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  height: 20,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // LANGUAGE CARD
  // ============================================================

  Widget _languageCard({
    required BuildContext context,
    required String language,
    required String title,
    required String subtitle,
    required String code,
    required String selectedLanguage,
    required String userId,
    required IconData icon,
    required Color iconColor,
    required String fontLanguage,
  }) {
    final theme =
        Theme.of(context);

    final bool isSelected =
        selectedLanguage == language;

    final textColor =
        theme.colorScheme.onSurface;

    final secondaryTextColor =
        theme.colorScheme
            .onSurfaceVariant;

    final cardColor =
        theme.colorScheme
            .surfaceContainerHighest;

    return AnimatedContainer(
      duration:
          const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color: isSelected
              ? iconColor
              : theme.colorScheme.outline
                  .withValues(alpha: 0.10),
          width:
              isSelected ? 1.7 : 1,
        ),
        boxShadow: [
          if (isSelected)
            BoxShadow(
              color:
                  iconColor.withValues(alpha: 0.16),
              blurRadius: 18,
              offset:
                  const Offset(0, 7),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius:
              BorderRadius.circular(22),
          onTap: () {
            _changeLanguage(
              userId,
              language,
            );
          },
          child: Padding(
            padding:
                const EdgeInsets.all(15),
            child: Row(
              children: [
                // ==================================================
                // ICON
                // ==================================================

                Container(
                  width: 50,
                  height: 50,
                  decoration:
                      BoxDecoration(
                    color:
                        iconColor.withValues(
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
                    size: 24,
                  ),
                ),

                const SizedBox(
                  width: 14,
                ),

                // ==================================================
                // TEXT
                // ==================================================

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        title,
                        style:
                            _getFontStyle(
                          fontLanguage,
                        ).copyWith(
                          color:
                              textColor,
                          fontSize: 15,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                      const SizedBox(
                        height: 4,
                      ),
                      Text(
                        subtitle,
                        style:
                            _getFontStyle(
                          fontLanguage,
                        ).copyWith(
                          color:
                              secondaryTextColor,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  width: 8,
                ),

                // ==================================================
                // CODE
                // ==================================================

                Container(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration:
                      BoxDecoration(
                    color: isSelected
                        ? iconColor
                            .withValues(
                            alpha: 0.12,
                          )
                        : theme
                            .colorScheme
                            .surface,
                    borderRadius:
                        BorderRadius.circular(
                      10,
                    ),
                  ),
                  child: Text(
                    code,
                    style:
                        _getFontStyle(
                      fontLanguage,
                    ).copyWith(
                      color: iconColor,
                      fontSize: 11,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(
                  width: 8,
                ),

                // ==================================================
                // CHECK
                // ==================================================

                AnimatedContainer(
                  duration:
                      const Duration(
                    milliseconds: 200,
                  ),
                  width: 26,
                  height: 26,
                  decoration:
                      BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? iconColor
                        : Colors.transparent,
                    border: isSelected
                        ? null
                        : Border.all(
                            color: theme
                                .colorScheme
                                .outline
                                .withValues(
                              alpha: 0.35,
                            ),
                            width: 1.5,
                          ),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check_rounded,
                          color:
                              Colors.white,
                          size: 17,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CHANGE LANGUAGE
  // ============================================================

  void _changeLanguage(
    String userId,
    String language,
  ) {
    if (LanguageService.getLanguage(
          userId,
        ) ==
        language) {
      return;
    }

    LanguageService.setLanguage(
      userId,
      language,
    );

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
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
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppText.get(
                  'language_changed',
                ),
                style:
                    _getFontStyle(
                  language,
                ).copyWith(
                  color: Colors.white,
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
}