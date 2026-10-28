import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../services/app_text.dart';

enum TransactionAnimationType { pending, transferSuccess }

Future<void> showTransactionAnimationDialog({
  required BuildContext context,
  required TransactionAnimationType type,
  required String title,
  required String message,
  required String buttonText,
}) {
  final isPending = type == TransactionAnimationType.pending;

  const backgroundTop = Color(0xFF111C32);
  const backgroundBottom = Color(0xFF070B16);
  const accentBlue = Color(0xFF5B9DFF);
  const accentAmber = Color(0xFFFFC45C);
  const accentGreen = Color(0xFF43D9A3);

  final accent = isPending ? accentAmber : accentGreen;
  final animationPath = isPending
      ? 'assets/animations/pending.json'
      : 'assets/animations/transfer_success.json';

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Transaction status',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return Scaffold(
        backgroundColor: backgroundBottom,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [backgroundTop, backgroundBottom],
            ),
          ),
          child: Stack(
            children: [
              // Subtle decorative background lights.
              Positioned(
                top: -100,
                right: -90,
                child: _GlowCircle(
                  color: accentBlue.withValues(alpha: 0.12),
                  size: 260,
                ),
              ),
              Positioned(
                bottom: 100,
                left: -130,
                child: _GlowCircle(
                  color: accent.withValues(alpha: 0.07),
                  size: 280,
                ),
              ),

              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.07,
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.10,
                                          ),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.account_balance_wallet_rounded,
                                        color: accentBlue,
                                        size: 23,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'E-WALLET',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 2.2,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: 220,
                                  height: 220,
                                  child: Lottie.asset(
                                    animationPath,
                                    repeat: isPending,
                                    animate: true,
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Icon(
                                        isPending
                                            ? Icons.hourglass_top_rounded
                                            : Icons.check_circle_rounded,
                                        size: 100,
                                        color: accent,
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(
                                      color: accent.withValues(alpha: 0.30),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: accent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 9),
                                      Text(
                                        title.toUpperCase(),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: accent,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  message,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w600,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(17),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(
                                      alpha: 0.045,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.09,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        isPending
                                            ? Icons.hourglass_empty_rounded
                                            : Icons.verified_rounded,
                                        color: accent,
                                        size: 23,
                                      ),
                                      const SizedBox(width: 13),
                                      Expanded(
                                        child: Text(
                                          AppText.get(
                                            isPending
                                                ? 'your_request_awaiting_approval'
                                                : 'your_transfer_completed_successfully',
                                          ),
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.78,
                                            ),
                                            fontSize: 13,
                                            height: 1.5,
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
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                          child: SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: const Color(0xFF09111F),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(17),
                                ),
                                elevation: 0,
                              ),
                              onPressed: () {
                                Navigator.of(dialogContext).pop();
                              },
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    buttonText,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        child: child,
      );
    },
  );
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}
