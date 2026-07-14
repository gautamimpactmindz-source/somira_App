import 'dart:convert';

import 'package:http/http.dart' as http;
import '../../../shared/config/api_config.dart';

class SaveNightFlowService {
  SaveNightFlowService._();
  static final SaveNightFlowService instance = SaveNightFlowService._();

  static const _url = '${ApiConfig.apiBaseUrl}/user/savenightflow';

  Future<void> save({
    required String token,
    required String soundId,
    required String soundBehaviour,
    required DateTime alarmTimeUtc,
  }) async {
    final uri = Uri.parse(_url);
    final body = jsonEncode({
      'sound': soundId,
      'sound_behaviour': soundBehaviour,
      'alarm_time': alarmTimeUtc.toUtc().toIso8601String(),
    });

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: body,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['status'] == false) {
        final msg = decoded['message']?.toString() ?? 'Could not save night flow.';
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
}
