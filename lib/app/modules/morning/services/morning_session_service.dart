import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/morning_session_option.dart';

class MorningSessionService {
  MorningSessionService._();
  static final MorningSessionService instance = MorningSessionService._();

  static const _url = '${ApiConfig.apiBaseUrl}/getsession';

  List<MorningSessionOption>? _cache;
  String? _cacheToken;
  Future<List<MorningSessionOption>>? _inFlight;

  Future<List<MorningSessionOption>> fetchSessions({
    String? token,
    bool forceRefresh = false,
  }) async {
    final normalizedToken = token?.trim() ?? '';
    if (_cacheToken != normalizedToken) {
      _cache = null;
      _inFlight = null;
      _cacheToken = normalizedToken;
    }
    if (forceRefresh) {
      _cache = null;
      _inFlight = null;
    }
    if (_cache != null) {
      return List<MorningSessionOption>.from(_cache!);
    }
    _inFlight ??= _fetchFromNetwork(token: normalizedToken);
    try {
      final list = await _inFlight!;
      _cache = list;
      return List<MorningSessionOption>.from(list);
    } catch (_) {
      _inFlight = null;
      rethrow;
    } finally {
      _inFlight = null;
    }
  }

  Future<List<MorningSessionOption>> _fetchFromNetwork({
    required String token,
  }) async {
    final uri = Uri.parse(_url);
    final headers = <String, String>{'Accept': 'application/json'};
    if (token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    final response = await http.get(
      uri,
      headers: headers,
    );
    if (kDebugMode) {
      debugPrint(
        '[MorningSession] status=${response.statusCode} body=${response.body}',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load sessions (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid session response.');
    }

    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load sessions.';
      throw Exception(msg);
    }

    final rawList = decoded['data'];
    if (rawList is! List<dynamic>) {
      return [];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(MorningSessionOption.fromJson)
        .where((s) => s.id.isNotEmpty && s.nameRaw.trim().isNotEmpty)
        .toList();
  }
}
