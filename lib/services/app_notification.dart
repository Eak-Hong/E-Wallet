import 'package:flutter/material.dart';

class AppNotification {
  static void show({
    required BuildContext context,
    required String title,
    required String message,
    IconData icon = Icons.notifications,
  }) {
    if (!context.mounted) {
      return;
    }

    final messenger =
        ScaffoldMessenger.maybeOf(context);

    if (messenger == null) {
      return;
    }

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,

        margin: EdgeInsets.only(
          left: 12,
          right: 12,
          top: MediaQuery.of(context).padding.top + 12,
          bottom:
              MediaQuery.of(context).size.height - 130,
        ),

        padding: EdgeInsets.zero,

        backgroundColor: Colors.transparent,

        elevation: 0,

        duration:
            const Duration(seconds: 4),

        content: Container(
          padding:
              const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),

          decoration: BoxDecoration(
            color: const Color.fromARGB(
              255,
              80,
              79,
              79,
            ),

            borderRadius:
                BorderRadius.circular(14),

            boxShadow: [
              BoxShadow(
                blurRadius: 12,
                offset:
                    const Offset(0, 4),
                color: Colors.black.withValues(
                  alpha: 0.20,
                ),
              ),
            ],
          ),

          child: Row(
            children: [
              CircleAvatar(
                radius: 22,

                child: Icon(icon),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  mainAxisSize:
                      MainAxisSize.min,

                  children: [
                    Text(
                      title,

                      style:
                          const TextStyle(
                        fontSize: 16,
                        fontWeight:
                            FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      message,

                      maxLines: 2,

                      overflow:
                          TextOverflow.ellipsis,

                      style:
                          const TextStyle(
                        fontSize: 13,
                        color: Colors.white,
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
  }
}