import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class FraudAlertService {
  static const String _baseUrl =
      'http://127.0.0.1:5001/demo-ewallet-test/us-central1';

  static Uri get _alertsUri => Uri.parse('$_baseUrl/getFraudAlerts');

  static Uri get _reviewUri => Uri.parse('$_baseUrl/reviewFraudAlert');

  static Future<String> _getToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please sign in again.');
    }

    final token = await user.getIdToken(true);

    if (token == null || token.isEmpty) {
      throw Exception('Unable to authenticate your account.');
    }

    return token;
  }

  static Future<Map<String, dynamic>> getAlerts({
    String riskLevel = 'all',
    String reviewStatus = 'all',
    int pageSize = 20,
    String? cursor,
  }) async {
    final token = await _getToken();

    final response = await http.post(
      _alertsUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'riskLevel': riskLevel,
        'reviewStatus': reviewStatus,
        'pageSize': pageSize,
        if (cursor != null) 'cursor': cursor,
      }),
    );

    final Map<String, dynamic> data =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Unable to load fraud alerts.');
    }

    return data;
  }

  static Future<void> reviewAlert({
    required String alertId,
    required String reviewStatus,
    String reviewNotes = '',
  }) async {
    const allowedStatuses = {'reviewed', 'dismissed', 'confirmed_fraud'};

    if (!allowedStatuses.contains(reviewStatus)) {
      throw ArgumentError('Invalid fraud review status.');
    }

    final token = await _getToken();

    final response = await http.post(
      _reviewUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'alertId': alertId,
        'reviewStatus': reviewStatus,
        'reviewNotes': reviewNotes,
      }),
    );

    final Map<String, dynamic> data =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Unable to save fraud review.');
    }
  }
}
