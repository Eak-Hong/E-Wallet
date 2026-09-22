import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';

class EmailOtpService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static const String _emailApiUrl =
      'https://script.google.com/macros/s/AKfycbwEj6AOwKnazoo7lPu0plMJzeVH5CzIEW5UBmIPpElG1j0FMKD2QiUqfpyAfmSGe4lC/exec';

  // ============================================================
  // GENERATE RANDOM 6-DIGIT OTP
  // ============================================================

  static String _generateOtp() {
    final random = Random.secure();

    return (100000 + random.nextInt(900000)).toString();
  }

  // ============================================================
  // HASH OTP
  // ============================================================

  static String _hashOtp(String otp) {
    final bytes = utf8.encode(otp);

    final digest = sha256.convert(bytes);

    return digest.toString();
  }

  // ============================================================
  // GENERATE AND SEND OTP
  // ============================================================

  static Future<String?> generateOtp({
    required String userId,
    required String email,
  }) async {
    if (userId.isEmpty || email.isEmpty) {
      return null;
    }

    try {
      // ========================================================
      // GENERATE OTP
      // ========================================================

      final String otp = _generateOtp();

      print('OTP GENERATED');

      // ========================================================
      // HASH OTP BEFORE SAVING
      // ========================================================

      final String otpHash = _hashOtp(otp);

      // ========================================================
      // OTP EXPIRES AFTER 5 MINUTES
      // ========================================================

      final DateTime expiresAt =
          DateTime.now().add(
        const Duration(minutes: 5),
      );

      // ========================================================
      // SAVE OTP TO FIRESTORE
      // ========================================================

      await _firestore
          .collection('email_otps')
          .doc(userId)
          .set({
        'userId': userId,
        'email': email,
        'otpHash': otpHash,
        'expiresAt': Timestamp.fromDate(
          expiresAt,
        ),
        'used': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('OTP SAVED TO FIRESTORE');

      // ========================================================
      // SEND OTP THROUGH GOOGLE APPS SCRIPT
      // ========================================================

        final response = await http.post(
          Uri.parse(_emailApiUrl),
          headers: {
            'Content-Type': 'application/x-www-form-urlencoded',
          },
          body: {
            'email': email,
            'otp': otp,
          },
        );

      print('================================');
      print('EMAIL API STATUS: ${response.statusCode}');
      print('EMAIL API RESPONSE: ${response.body}');
      print('================================');

      // ========================================================
      // HANDLE HTTP ERRORS
      // ========================================================

      if (response.statusCode != 200 &&
          response.statusCode != 302) {
        print('EMAIL OTP SEND FAILED');
        print(
          'Unexpected HTTP status: '
          '${response.statusCode}',
        );

        return null;
      }

      // ========================================================
      // GOOGLE APPS SCRIPT REDIRECT
      // ========================================================
      //
      // Google Apps Script Web Apps can return HTTP 302.
      //
      // If the response is 302 and has no body, we keep the OTP
      // because the request was accepted by the Apps Script
      // endpoint.
      //
      // This is still TEST MODE.
      // ========================================================

      if (response.statusCode == 302 &&
          response.body.trim().isEmpty) {
        print('GOOGLE APPS SCRIPT RETURNED 302');
        print('EMAIL REQUEST WAS REDIRECTED');

        // TEMPORARY TEST MODE
        return otp;
      }

      // ========================================================
      // PARSE JSON RESPONSE
      // ========================================================

      if (response.body.trim().isEmpty) {
        print('EMAIL API RETURNED EMPTY RESPONSE');

        // TEMPORARY TEST MODE
        return otp;
      }

      try {
        final dynamic decoded =
            jsonDecode(response.body);

        if (decoded is! Map<String, dynamic>) {
          print('EMAIL API RESPONSE IS NOT VALID JSON');

          return null;
        }

        final Map<String, dynamic> responseData =
            decoded;

        // ======================================================
        // CHECK APPS SCRIPT SUCCESS
        // ======================================================

        if (responseData['success'] != true) {
          print(
            'EMAIL OTP SEND FAILED: '
            '${responseData['message'] ?? 'Unknown error'}',
          );

          if (responseData['details'] != null) {
            print(
              'RESEND DETAILS: '
              '${responseData['details']}',
            );
          }

          return null;
        }

        print('EMAIL OTP SENT SUCCESSFULLY');

        // TEMPORARY TEST MODE
        return otp;
      } catch (e) {
        print(
          'EMAIL API JSON PARSE ERROR: $e',
        );

        return null;
      }
    } catch (e) {
      print('================================');
      print('GENERATE OTP ERROR');
      print('$e');
      print('================================');

      return null;
    }
  }

  // ============================================================
  // VERIFY OTP
  // ============================================================

  static Future<bool> verifyOtp({
    required String userId,
    required String otp,
  }) async {
    if (userId.isEmpty || otp.length != 6) {
      return false;
    }

    try {
      print('================================');
      print('OTP VERIFICATION START');
      print('USER ID: $userId');
      print('ENTERED OTP: $otp');
      print('================================');

      // ========================================================
      // GET OTP DOCUMENT
      // ========================================================

      final DocumentReference<
          Map<String, dynamic>> otpRef =
          _firestore
              .collection('email_otps')
              .doc(userId);

      final DocumentSnapshot<
          Map<String, dynamic>> otpDoc =
          await otpRef.get();

      // ========================================================
      // CHECK DOCUMENT
      // ========================================================

      if (!otpDoc.exists ||
          otpDoc.data() == null) {
        print('OTP DOCUMENT NOT FOUND');

        return false;
      }

      final Map<String, dynamic> data =
          otpDoc.data()!;

      // ========================================================
      // CHECK IF OTP WAS ALREADY USED
      // ========================================================

      if (data['used'] == true) {
        print('OTP HAS ALREADY BEEN USED');

        return false;
      }

      // ========================================================
      // CHECK EXPIRATION
      // ========================================================

      final Timestamp? expiresAt =
          data['expiresAt'] as Timestamp?;

      if (expiresAt == null) {
        print('OTP EXPIRATION TIME NOT FOUND');

        return false;
      }

      if (DateTime.now().isAfter(
        expiresAt.toDate(),
      )) {
        print('OTP HAS EXPIRED');

        return false;
      }

      // ========================================================
      // HASH ENTERED OTP
      // ========================================================

      final String enteredHash =
          _hashOtp(otp);

      // ========================================================
      // COMPARE HASH
      // ========================================================

      if (enteredHash != data['otpHash']) {
        print('INVALID OTP');

        return false;
      }

      // ========================================================
      // MARK OTP AS USED
      // ========================================================

      await otpRef.update({
        'used': true,
        'verifiedAt':
            FieldValue.serverTimestamp(),
      });

      print('================================');
      print('OTP VERIFIED SUCCESSFULLY');
      print('================================');

      return true;
    } catch (e) {
      print('================================');
      print('VERIFY OTP ERROR');
      print('$e');
      print('================================');

      return false;
    }
  }
}