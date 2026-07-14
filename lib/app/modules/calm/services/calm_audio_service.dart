import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/calm_audio_item.dart';

class CalmAudioService {
  CalmAudioService._();
  static final CalmAudioService instance = CalmAudioService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;

  Future<CalmAudioItem> fetchCalmAudio() async {
    final uri = Uri.parse('$_baseUrl/calmaudio');
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load audio (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid calmaudio response.');
    }

    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load audio.';
      throw Exception(msg);
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw Exception('Missing calmaudio data.');
    }

    final item = CalmAudioItem.fromJson(data);
    if (item.audioUrl.isEmpty) {
      throw Exception('No audio URL in response.');
    }
    return item;
  }
}
