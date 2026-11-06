import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:google_fonts/google_fonts.dart';


import '../services/app_text.dart';
import '../services/language_service.dart';

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
    @override
  void initState() {
    super.initState();

    if (kIsWeb) {
      MobileScannerPlatform.instance.setWebBarcodeReader(
        WebBarcodeReader.zxingWasm,
      );
    }
  }
  final MobileScannerController scannerController =
      MobileScannerController(
    facing: CameraFacing.back,
  );

  bool isScanned = false;
  bool isFlashOn = false;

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

  // ============================================================
  // COLORS
  // ============================================================

  Color backgroundColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF0F172A)
        : const Color(0xFFF5F7FB);
  }

  Color primaryColor(BuildContext context) {
    return Theme.of(context).colorScheme.primary;
  }

  Color textColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurface;
  }

  // ============================================================
  // MOBILE QR SCAN
  // ============================================================

  void _handleScan(BarcodeCapture capture) {
    if (isScanned) {
      return;
    }

    final List<Barcode> barcodes = capture.barcodes;

    if (barcodes.isEmpty) {
      return;
    }

    final String? qrData = barcodes.first.rawValue;

    if (qrData == null || qrData.isEmpty) {
      return;
    }

    setState(() {
      isScanned = true;
    });

    scannerController.stop();

    Navigator.pop(context, qrData);
  }

  // ============================================================
  // WEB QR SCAN
  // ============================================================

  // ============================================================
  // TOGGLE FLASH
  // ============================================================

  Future<void> _toggleFlash() async {
    // Web browsers do not support the mobile_scanner
    // torch controller, so don't call it on Web.
    if (kIsWeb) {
      return;
    }

    await scannerController.toggleTorch();

    if (!mounted) {
      return;
    }

    setState(() {
      isFlashOn = !isFlashOn;
    });
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    scannerController.dispose();
    super.dispose();
  }

  // ============================================================
  // CAMERA WIDGET
  // ============================================================

        Widget _buildCamera() {
        return MobileScanner(
          controller: scannerController,
          onDetect: _handleScan,
          errorBuilder: (context, error) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Camera error:\n\n'
                  '${error.errorDetails?.message ?? error.errorCode.name}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ),
            );
          },
        );
      }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
        final theme = Theme.of(context);

        return Scaffold(
          backgroundColor: Colors.black,

          // ======================================================
          // APP BAR
          // ======================================================

          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,

            leading: IconButton(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
              ),
            ),

            title: Text(
              AppText.get('scan_qr_code'),
              style: appFont.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),

            actions: [
              IconButton(
                tooltip: AppText.get('flash'),
                onPressed: kIsWeb ? null : _toggleFlash,
                icon: Icon(
                  isFlashOn
                      ? Icons.flash_on_rounded
                      : Icons.flash_off_rounded,
                  color: kIsWeb
                      ? Colors.white38
                      : (isFlashOn
                          ? Colors.amber
                          : Colors.white),
                ),
              ),
            ],
          ),

          // ======================================================
          // CAMERA
          // ======================================================

          body: Stack(
            children: [
              Positioned.fill(
                child: _buildCamera(),
              ),

              // ====================================================
              // DARK OVERLAY
              // ====================================================

              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(
                        alpha: 0.28,
                      ),
                    ),
                  ),
                ),
              ),

              // ====================================================
              // TOP INSTRUCTION
              // ====================================================

              Positioned(
                top: 30,
                left: 24,
                right: 24,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(
                      alpha: 0.58,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: 0.12,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: primaryColor(context).withValues(
                            alpha: 0.2,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: Colors.white,
                          size: 23,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Text(
                          AppText.get(
                            'point_camera_wallet_qr',
                          ),
                          style: appFont.copyWith(
                            color: Colors.white,
                            fontSize: 14,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ====================================================
              // SCANNING FRAME
              // ====================================================

              Center(
                child: SizedBox(
                  width: 285,
                  height: 285,
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        child: _corner(
                          context,
                          top: true,
                          left: true,
                        ),
                      ),

                      Positioned(
                        top: 0,
                        right: 0,
                        child: _corner(
                          context,
                          top: true,
                          left: false,
                        ),
                      ),

                      Positioned(
                        bottom: 0,
                        left: 0,
                        child: _corner(
                          context,
                          top: false,
                          left: true,
                        ),
                      ),

                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: _corner(
                          context,
                          top: false,
                          left: false,
                        ),
                      ),

                      if (!isScanned)
                        Positioned(
                          left: 18,
                          right: 18,
                          top: 140,
                          child: Container(
                            height: 2,
                            decoration: BoxDecoration(
                              color: primaryColor(context),
                              boxShadow: [
                                BoxShadow(
                                  color: primaryColor(context)
                                      .withValues(
                                    alpha: 0.8,
                                  ),
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // ====================================================
              // QR LABEL
              // ====================================================

              Positioned(
                top: MediaQuery.of(context).size.height * 0.50,
                left: 30,
                right: 30,
                child: Text(
                  AppText.get('scan_qr_instruction'),
                  textAlign: TextAlign.center,
                  style: appFont.copyWith(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    shadows: const [
                      Shadow(
                        blurRadius: 6,
                        color: Colors.black,
                      ),
                    ],
                  ),
                ),
              ),

              // ====================================================
              // BOTTOM CONTROLS
              // ====================================================

              Positioned(
                left: 24,
                right: 24,
                bottom: 30,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(
                      alpha: 0.65,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: 0.12,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceEvenly,
                    children: [
                      _scannerButton(
                        context: context,
                        icon: isFlashOn
                            ? Icons.flash_on_rounded
                            : Icons.flash_off_rounded,
                        label: AppText.get('flash'),
                        active: isFlashOn,
                        onTap: _toggleFlash,
                      ),
                    ],
                  ),
                ),
              ),

              // ====================================================
              // SCANNING STATUS
              // ====================================================

              if (isScanned)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(
                      alpha: 0.65,
                    ),
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 40,
                        ),
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius:
                              BorderRadius.circular(26),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(
                                  alpha: 0.12,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 48,
                              ),
                            ),

                            const SizedBox(height: 18),

                            Text(
                              AppText.get('qr_scanned'),
                              textAlign: TextAlign.center,
                              style: appFont.copyWith(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: textColor(context),
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              AppText.get('processing_qr'),
                              textAlign: TextAlign.center,
                              style: appFont.copyWith(
                                fontSize: 14,
                                color: theme
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // SCANNER CORNER
  // ============================================================

  Widget _corner(
    BuildContext context, {
    required bool top,
    required bool left,
  }) {
    const double size = 42;
    const double thickness = 4;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ScannerCornerPainter(
          color: Colors.white,
          thickness: thickness,
          top: top,
          left: left,
        ),
      ),
    );
  }

  // ============================================================
  // SCANNER BUTTON
  // ============================================================

  Widget _scannerButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: active
                  ? Colors.amber
                  : Colors.white,
              size: 27,
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: appFont.copyWith(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================================================================
// SCANNER CORNER PAINTER
// ================================================================

class _ScannerCornerPainter extends CustomPainter {
  final Color color;
  final double thickness;
  final bool top;
  final bool left;

  _ScannerCornerPainter({
    required this.color,
    required this.thickness,
    required this.top,
    required this.left,
  });

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();

    if (top && left) {
      path.moveTo(size.width, 0);
      path.lineTo(0, 0);
      path.lineTo(0, size.height);
    } else if (top && !left) {
      path.moveTo(0, 0);
      path.lineTo(size.width, 0);
      path.lineTo(size.width, size.height);
    } else if (!top && left) {
      path.moveTo(0, 0);
      path.lineTo(0, size.height);
      path.lineTo(size.width, size.height);
    } else {
      path.moveTo(0, size.height);
      path.lineTo(size.width, size.height);
      path.lineTo(size.width, 0);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(
    covariant _ScannerCornerPainter oldDelegate,
  ) {
    return oldDelegate.color != color ||
        oldDelegate.thickness != thickness ||
        oldDelegate.top != top ||
        oldDelegate.left != left;
  }
}