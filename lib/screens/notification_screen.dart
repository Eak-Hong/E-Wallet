import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/notification_service.dart';
import '../services/user_service.dart';
import '../services/language_service.dart';
import '../services/app_text.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() =>
      _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  // ============================================================
  // USER NOTIFICATIONS
  // ============================================================

  List<Map<String, dynamic>> get userNotifications {
    return NotificationService.notifications
        .where(
          (notification) =>
              notification['userId'] ==
              UserService.currentUserId,
        )
        .toList();
  }

  // ============================================================
  // APP FONT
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

  Color get backgroundColor {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    return isDark
        ? const Color(0xFF0F172A)
        : const Color(0xFFF5F7FB);
  }

  Color get cardColor {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    return isDark
        ? const Color(0xFF1E293B)
        : Colors.white;
  }

  Color get primaryTextColor {
    return Theme.of(context).colorScheme.onSurface;
  }

  Color get secondaryTextColor {
    return Theme.of(context)
        .colorScheme
        .onSurfaceVariant;
  }

  Color get receivedColor {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    return isDark
        ? Colors.greenAccent
        : Colors.green;
  }

  Color get sentColor {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    return isDark
        ? Colors.redAccent
        : Colors.red;
  }

  Color get primaryColor {
    return Theme.of(context).colorScheme.primary;
  }

  // ============================================================
  // DATE
  // ============================================================

  String _formatDate(dynamic date) {
    if (date is DateTime) {
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    return date?.toString() ?? '';
  }

  // ============================================================
  // NOTIFICATION TITLE
  // ============================================================

      String _getNotificationTitle(String type) {
        if (type == 'received') {
          return AppText.get('money_received');
        }

        if (type == 'sent') {
          return AppText.get('money_sent');
        }

        if (type == 'added') {
          return AppText.get('money_added');
        }

        if (type == 'withdrawn') {
          return AppText.get('money_withdrawn');
        }

        return AppText.get('notifications');
      }

  // ============================================================
  // NOTIFICATION MESSAGE
  // ============================================================

      String _getNotificationMessage(
      Map<String, dynamic> notification,
    ) {
      final String type =
          notification['type']?.toString() ?? '';

      final String personName =
          notification['personName']?.toString() ?? '';

      final dynamic amountData =
          notification['amount'];

      double amount = 0;

      if (amountData is num) {
        amount = amountData.toDouble();
      } else {
        amount =
            double.tryParse(
                  amountData?.toString() ?? '',
                ) ??
                0;
      }

      final String formattedAmount =
          '\$${amount.toStringAsFixed(2)}';

      String message;

      if (type == 'received') {
        message = AppText.get(
          'received_notification_message',
        );
      } else if (type == 'sent') {
        message = AppText.get(
          'sent_notification_message',
        );
      } else if (type == 'added') {
        message = AppText.get(
          'money_added_message',
        );
      } else if (type == 'withdrawn') {
        message = AppText.get(
          'money_withdrawn_message',
        );
      } else {
        return '';
      }

      return message
          .replaceAll(
            '{amount}',
            formattedAmount,
          )
          .replaceAll(
            '{name}',
            personName,
          )
          .replaceAll(
            '{method}',
            personName,
          );
    }

  // ============================================================
  // MARK ONE AS READ
  // ============================================================

    Future<void> _markAsRead(
      Map<String, dynamic> notification,
    ) async {
      if (notification['isRead'] == true) {
        return;
      }

      await NotificationService.markNotificationAsRead(
        notification,
      );

      if (mounted) {
        setState(() {});
      }
    }

  // ============================================================
  // MARK ALL AS READ
  // ============================================================

    Future<void> _markAllAsRead() async {
      await NotificationService.markAsRead(
        UserService.currentUserId,
      );

      if (mounted) {
        setState(() {});
      }
    }

  // ============================================================
  // INIT
  // ============================================================

    @override
    void initState() {
      super.initState();

      NotificationService.notificationNotifier.addListener(
        _onNotificationChanged,
      );

      _loadNotifications();
    }

    Future<void> _loadNotifications() async {
      final userId = UserService.currentUserId;

      if (userId.isEmpty) {
        return;
      }

      await NotificationService.loadNotifications(userId);

      if (mounted) {
        setState(() {});
      }
    }

  // ============================================================
  // NOTIFICATION LISTENER
  // ============================================================

  void _onNotificationChanged() {
    if (!mounted) {
      return;
    }

    setState(() {});
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    NotificationService.notificationNotifier.removeListener(
      _onNotificationChanged,
    );

    super.dispose();
  }

  // ============================================================
  // NOTIFICATION ICON
  // ============================================================

  IconData _getNotificationIcon(String type) {
    if (type == 'received') {
      return Icons.arrow_downward_rounded;
    }

    if (type == 'sent') {
      return Icons.arrow_upward_rounded;
    }

    return Icons.notifications_rounded;
  }

  // ============================================================
  // NOTIFICATION COLOR
  // ============================================================

  Color _getNotificationColor(String type) {
    if (type == 'received') {
      return receivedColor;
    }

    if (type == 'sent') {
      return sentColor;
    }

    return primaryColor;
  }

  // ============================================================
  // NOTIFICATION CARD
  // ============================================================

  Widget _notificationCard(
    BuildContext context,
    Map<String, dynamic> notification,
  ) {
    final String type =
        notification['type']?.toString() ?? '';

    final bool isRead =
        notification['isRead'] == true;

    final Color notificationColor =
        _getNotificationColor(type);

    final IconData notificationIcon =
        _getNotificationIcon(type);

    final String title =
        _getNotificationTitle(type);

    final String message =
        _getNotificationMessage(notification);

    return GestureDetector(
      onTap: () {
        _markAsRead(notification);
      },
      child: AnimatedContainer(
        duration:
            const Duration(milliseconds: 200),
        margin:
            const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: isRead
              ? cardColor
              : notificationColor.withValues(
                  alpha: 0.10,
                ),
          borderRadius:
              BorderRadius.circular(20),
          border: Border.all(
            color: isRead
                ? Theme.of(context)
                    .dividerColor
                    .withValues(alpha: 0.08)
                : notificationColor.withValues(
                    alpha: 0.35,
                  ),
            width: isRead ? 1 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha:
                    Theme.of(context).brightness ==
                            Brightness.dark
                        ? 0.12
                        : 0.05,
              ),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding:
              const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              // ==================================================
              // ICON
              // ==================================================

              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: notificationColor
                      .withValues(alpha: 0.13),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  notificationIcon,
                  color: notificationColor,
                  size: 27,
                ),
              ),

              const SizedBox(width: 14),

              // ==================================================
              // CONTENT
              // ==================================================

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    // ==========================================
                    // TITLE + UNREAD
                    // ==========================================

                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style:
                                appFont.copyWith(
                              fontSize: 16,
                              fontWeight:
                                  FontWeight.w800,
                              color:
                                  notificationColor,
                            ),
                          ),
                        ),

                        if (!isRead)
                          Container(
                            width: 9,
                            height: 9,
                            margin:
                                const EdgeInsets
                                    .only(
                              top: 5,
                              left: 8,
                            ),
                            decoration:
                                BoxDecoration(
                              color:
                                  notificationColor,
                              shape:
                                  BoxShape.circle,
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // ==========================================
                    // MESSAGE
                    // ==========================================

                    Text(
                      message,
                      style:
                          appFont.copyWith(
                        fontSize: 14,
                        height: 1.4,
                        color:
                            primaryTextColor,
                        fontWeight:
                            isRead
                                ? FontWeight.w400
                                : FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 10),

                    // ==========================================
                    // DATE
                    // ==========================================

                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color:
                              secondaryTextColor,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _formatDate(
                            notification['date'],
                          ),
                          style:
                              appFont.copyWith(
                            fontSize: 12,
                            color:
                                secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _emptyNotifications() {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: primaryColor
                    .withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                size: 58,
                color: primaryColor,
              ),
            ),

            const SizedBox(height: 24),

            Text(
              AppText.get(
                'no_notifications',
              ),
              textAlign: TextAlign.center,
              style: appFont.copyWith(
                fontSize: 19,
                fontWeight:
                    FontWeight.w700,
                color: primaryTextColor,
              ),
            ),

            const SizedBox(height: 8),

              Text(
                AppText.get(
                  'notifications_empty_message',
                ),
                textAlign: TextAlign.center,
                style: appFont.copyWith(
                  fontSize: 14,
                  color: secondaryTextColor,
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
    return ValueListenableBuilder<String>(
      valueListenable:
          LanguageService.languageNotifier,
      builder: (
        context,
        language,
        child,
      ) {
        final notifications =
            userNotifications;

        final bool hasUnread =
            notifications.any(
          (notification) =>
              notification['isRead'] != true,
        );

        return Scaffold(
          backgroundColor:
              backgroundColor,

          // ==================================================
          // APP BAR
          // ==================================================

          appBar: AppBar(
            elevation: 0,
            backgroundColor:
                backgroundColor,

            title: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration:
                      BoxDecoration(
                    gradient:
                        LinearGradient(
                      colors: [
                        primaryColor,
                        Theme.of(context)
                            .colorScheme
                            .secondary,
                      ],
                    ),
                    shape:
                        BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),

                const SizedBox(width: 12),

                Text(
                  AppText.get(
                    'notifications_title',
                  ),
                  style:
                      appFont.copyWith(
                    fontWeight:
                        FontWeight.w800,
                    fontSize: 20,
                    color:
                        primaryTextColor,
                  ),
                ),
              ],
            ),

            actions: [
              if (hasUnread)
                Padding(
                  padding:
                      const EdgeInsets.only(
                    right: 12,
                  ),
                  child: IconButton(
                    tooltip:
                        AppText.get(
                      'mark_all_as_read',
                    ),
                    style:
                        IconButton.styleFrom(
                      backgroundColor:
                          primaryColor
                              .withValues(
                        alpha: 0.10,
                      ),
                    ),
                    icon: Icon(
                      Icons.done_all_rounded,
                      color: primaryColor,
                    ),
                    onPressed:
                        _markAllAsRead,
                  ),
                ),
            ],
          ),

          // ==================================================
          // BODY
          // ==================================================

          body: notifications.isEmpty
              ? _emptyNotifications()
              : ListView.builder(
                  padding:
                      const EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    30,
                  ),
                  itemCount:
                      notifications.length,
                  itemBuilder:
                      (context, index) {
                    return _notificationCard(
                      context,
                      notifications[index],
                    );
                  },
                ),
        );
      },
    );
  }
}