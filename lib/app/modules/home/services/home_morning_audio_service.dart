import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/morning_audio_item.dart';

class HomeMorningAudioService {
  HomeMorningAudioService._();
  static final HomeMorningAudioService instance = HomeMorningAudioService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;

  List<MorningAudioItem>? _cache;
  Future<List<MorningAudioItem>>? _inFlight;

  void warmCache() {
    fetchMorningAudio(forceRefresh: false);
  }

  Future<List<MorningAudioItem>> fetchMorningAudio({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) {
      _cache = null;
      _inFlight = null;
    }
    if (_cache != null) {
      return List<MorningAudioItem>.from(_cache!);
    }
    _inFlight ??= _fetchFromNetwork();
    try {
      final list = await _inFlight!;
      _cache = list;
      return List<MorningAudioItem>.from(list);
    } catch (_) {
      _inFlight = null;
      rethrow;
    } finally {
      _inFlight = null;
    }
  }

  Future<List<MorningAudioItem>> _fetchFromNetwork() async {
    final uri = Uri.parse('$_baseUrl/morningaudio');
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );
    if (kDebugMode) {
      debugPrint(
        '[MorningAudio] status=${response.statusCode} body=${response.body}',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Failed to load morning audio (${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid morning audio response.');
    }

    if (decoded['status'] != true) {
      final msg =
          decoded['message']?.toString() ?? 'Failed to load morning audio.';
      throw Exception(msg);
    }

    final rawList = decoded['data'];
    if (rawList is! List<dynamic>) {
      return [];
    }

    final items = <MorningAudioItem>[];
    for (final e in rawList) {
      if (e is Map) {
        items.add(
          MorningAudioItem.fromJson(Map<String, dynamic>.from(e)),
        );
      }
    }

    return items
        .where(
          (a) =>
              a.name.isNotEmpty &&
              a.audioUrl.isNotEmpty &&
              a.isActive &&
              a.status,
        )
        .toList();
  }
}
