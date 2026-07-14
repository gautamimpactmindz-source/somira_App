import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../shared/config/api_config.dart';

class SaveMorningFlowService {
  SaveMorningFlowService._();
  static final SaveMorningFlowService instance = SaveMorningFlowService._();

  static const _url = '${ApiConfig.apiBaseUrl}/user/savemorning';

  Future<void> save({
    required String token,
    required String sound,
    required String practiceId,
    required String practiceSoundId,
    required String riseStyle,
  }) async {
    final uri = Uri.parse(_url);
    final normalizedSound = _normalizeObjectId(sound);
    final normalizedPracticeSoundId = _normalizeObjectId(practiceSoundId);
    final body = jsonEncode({
      'sound': normalizedSound,
      'practise': {
        'practiceId': practiceId,
        'soundId': normalizedPracticeSoundId,
      },
      'rise_style': riseStyle,
    });
    debugPrint('[SaveMorning] payload=$body');

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: body,
    );
    debugPrint('[SaveMorning] status=${response.statusCode} body=${response.body}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return;
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['status'] == false) {
        final msg =
            decoded['message']?.toString() ?? 'Could not save morning ritual.';
        throw Exception(msg);
      }
      return;
    }

    String message = 'Could not save (${response.statusCode}).';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final m = decoded['message']?.toString();
        if (m != null && m.isNotEmpty) message = m;
      }
    } catch (_) {}
    throw Exception(message);
  }

  String _normalizeObjectId(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '';
    final match = RegExp(r'[a-fA-F0-9]{24}').firstMatch(value);
    if (match != null) {
      return match.group(0) ?? '';
    }
    return value;
  }
}
