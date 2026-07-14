import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';

class SnoozeAlarmService {
  SnoozeAlarmService._();
  static final SnoozeAlarmService instance = SnoozeAlarmService._();

  static const _url = '${ApiConfig.apiBaseUrl}/user/snoozealarm';

  Future<Map<String, dynamic>?> snooze({required String token}) async {
    final response = await http.post(
      Uri.parse(_url),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: '{}',
    );

    if (kDebugMode) {
      debugPrint(
        '[SnoozeAlarm] POST $_url status=${response.statusCode} body=${response.body}',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        if (decoded['status'] == false) {
          final msg =
              decoded['message']?.toString() ?? 'Could not snooze alarm.';
          throw Exception(msg);
        }
        return decoded;
      }
      return null;
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw Exception('Please sign in again.');
    }

    String message = 'Could not snooze alarm (${response.statusCode}).';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final m = decoded['message']?.toString();
        if (m != null && m.isNotEmpty) message = m;
      }
    } catch (_) {}
    throw Exception(message);
  }
}
