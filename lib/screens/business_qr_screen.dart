import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/language_service.dart';

class BusinessQrScreen extends StatelessWidget {
  final String businessId;
  final String staffId;
  final String businessName;
  final String staffName;

  const BusinessQrScreen({
    super.key,
    required this.businessId,
    required this.staffId,
    required this.businessName,
    required this.staffName,
  });

  TextStyle _font() {
    final language = LanguageService.languageNotifier.value;

    if (language == 'Khmer') {
      return GoogleFonts.notoSansKhmer();
    }

    if (language == 'Chinese') {
      return GoogleFonts.notoSansSc();
    }

    return GoogleFonts.notoSans();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final qrData = jsonEncode({
      'type': 'business_payment',
      'businessId': businessId,
      'staffId': staffId,
      'businessName': businessName,
      'staffName': staffName,
    });

    final font = _font();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Business QR Code',
          style: font.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.secondary,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.store, color: Colors.white, size: 42),
                    const SizedBox(height: 14),
                    Text(
                      businessName,
                      textAlign: TextAlign.center,
                      style: font.copyWith(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Scan to pay this business',
                      textAlign: TextAlign.center,
                      style: font.copyWith(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.15,
                          ),
                          width: 2,
                        ),
                      ),
                      child: QrImageView(
                        data: qrData,
                        version: QrVersions.auto,
                        size: 240,
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Colors.black,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Business Payment QR',
                      style: font.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Customers can scan this code to pay '
                      'your business using their E-Wallet.',
                      textAlign: TextAlign.center,
                      style: font.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Staff Information',
                      style: font.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _infoRow('Staff Name', staffName, font),
                    const SizedBox(height: 12),
                    _infoRow('Business Name', businessName, font),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, TextStyle font) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: font.copyWith(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(value, style: font.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
