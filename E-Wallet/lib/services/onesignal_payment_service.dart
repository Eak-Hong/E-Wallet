import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Sends push notifications for saved E-Wallet payment transactions
/// through the existing Render-hosted OneSignal backend.
class OneSignalPaymentService {
  static const String _backendUrl =
      'https://ewallet-onesignal-backend.onrender.com';

  static Future<bool> sendForTransaction({
    required String transactionId,
  }) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint('Payment push skipped: user is not signed in.');
        return false;
      }

      if (transactionId.trim().isEmpty) {
        debugPrint('Payment push skipped: transaction ID is empty.');
        return false;
      }

      final String? idToken = await user.getIdToken();

      if (idToken == null || idToken.isEmpty) {
        debugPrint('Payment push skipped: Firebase ID token is missing.');
        return false;
      }

      final http.Response response = await http
          .post(
            Uri.parse('$_backendUrl/send-payment-notification'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({'transactionId': transactionId}),
          )
          .timeout(const Duration(seconds: 20));

      debugPrint(
        'OneSignal payment response: '
        '${response.statusCode} ${response.body}',
      );

      if (response.statusCode == 200) {
        final dynamic result = jsonDecode(response.body);

        return result is Map<String, dynamic> && result['success'] == true;
      }

      return false;
    } catch (e, stackTrace) {
      debugPrint('OneSignal payment notification error: $e');
      debugPrint('$stackTrace');
      return false;
    }
  }

  static Future<bool> sendForBusinessPayment({
    required String paymentId,
  }) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint('Business payment push skipped: user is not signed in.');
        return false;
      }

      if (paymentId.trim().isEmpty) {
        debugPrint('Business payment push skipped: payment ID is empty.');
        return false;
      }

      final String? idToken = await user.getIdToken();

      if (idToken == null || idToken.isEmpty) {
        debugPrint('Business payment push skipped: missing Firebase token.');
        return false;
      }

      final http.Response response = await http
          .post(
            Uri.parse('$_backendUrl/send-business-payment-notification'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({'paymentId': paymentId}),
          )
          .timeout(const Duration(seconds: 20));

      debugPrint(
        'OneSignal business payment response: '
        '${response.statusCode} ${response.body}',
      );

      if (response.statusCode != 200) {
        return false;
      }

      final dynamic result = jsonDecode(response.body);

      return result is Map<String, dynamic> && result['success'] == true;
    } catch (e, stackTrace) {
      debugPrint('OneSignal business payment notification error: $e');
      debugPrint('$stackTrace');
      return false;
    }
  }

  static Future<bool> sendForBusinessWalletTransfer({
    required String transferId,
  }) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint('Business transfer push skipped: user is not signed in.');
        return false;
      }

      if (transferId.trim().isEmpty) {
        debugPrint('Business transfer push skipped: transfer ID is empty.');
        return false;
      }

      final String? idToken = await user.getIdToken();

      if (idToken == null || idToken.isEmpty) {
        debugPrint('Business transfer push skipped: missing Firebase token.');
        return false;
      }

      final http.Response response = await http
          .post(
            Uri.parse(
              '$_backendUrl/send-business-wallet-transfer-notification',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({'transferId': transferId}),
          )
          .timeout(const Duration(seconds: 20));

      debugPrint(
        'OneSignal business wallet transfer response: '
        '${response.statusCode} ${response.body}',
      );

      if (response.statusCode != 200) {
        return false;
      }

      final dynamic result = jsonDecode(response.body);

      return result is Map<String, dynamic> && result['success'] == true;
    } catch (e, stackTrace) {
      debugPrint('Business wallet transfer notification error: $e');
      debugPrint('$stackTrace');
      return false;
    }
  }

  static Future<bool> sendForPendingRequest({
    required String requestId,
    required String requestType,
  }) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;

      if (user == null ||
          requestId.trim().isEmpty ||
          !['add_money', 'withdraw_money'].contains(requestType)) {
        debugPrint('Request submission push skipped: invalid input.');
        return false;
      }

      final String? idToken = await user.getIdToken();

      if (idToken == null || idToken.isEmpty) {
        debugPrint('Request submission push skipped: missing token.');
        return false;
      }

      final http.Response response = await http
          .post(
            Uri.parse('$_backendUrl/send-request-submitted-notification'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({
              'requestId': requestId,
              'requestType': requestType,
            }),
          )
          .timeout(const Duration(seconds: 20));

      debugPrint(
        'Request submission push response: '
        '${response.statusCode} ${response.body}',
      );

      if (response.statusCode != 200) {
        return false;
      }

      final dynamic result = jsonDecode(response.body);

      return result is Map<String, dynamic> &&
          result['success'] == true &&
          result['notificationSent'] == true;
    } catch (e, stackTrace) {
      debugPrint('Request submission push error: $e');
      debugPrint('$stackTrace');
      return false;
    }
  }
}
