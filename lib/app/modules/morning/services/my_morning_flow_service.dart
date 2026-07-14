import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/my_morning_flow.dart';

class MyMorningFlowService {
  MyMorningFlowService._();
  static final MyMorningFlowService instance = MyMorningFlowService._();

  static const _url = '${ApiConfig.apiBaseUrl}/user/mymorningflow';

  Future<MyMorningFlow?> fetchLatest({required String token}) async {
    final uri = Uri.parse(_url);
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
    );
    if (kDebugMode) {
      debugPrint(
        '[MyMorningFlow] status=${response.statusCode} body=${response.body}',
      );
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw Exception('Please sign in again.');
    }
    if (response.statusCode == 404) {
      return null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Could not load morning flow (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid morning flow response.');
    }
    if (decoded['status'] != true) {
      final msg =
          decoded['message']?.toString() ?? 'Could not load morning flow.';
      throw Exception(msg);
    }

    final candidate = _extractFlowCandidate(decoded);
    if (candidate == null) return null;

    MyMorningFlow? flow;
    if (candidate is Map<String, dynamic>) {
      flow = MyMorningFlow.fromJson(candidate);
    } else if (candidate is List) {
      final items = candidate
          .whereType<Map<String, dynamic>>()
          .map(MyMorningFlow.fromJson)
          .toList();
      if (items.isEmpty) return null;

      items.sort((a, b) {
        final at = a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bt = b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bt.compareTo(at);
      });
      flow = items.first;
    }

    if (kDebugMode && flow != null) {
      debugPrint(
        '[MyMorningFlow] parsed id=${flow.id} soundId=${flow.soundId} '
        'soundName=${flow.soundName} soundUrl=${flow.soundUrl} '
        'riseSoundId=${flow.riseSoundId} riseSoundName=${flow.riseSoundName} '
        'riseSoundUrl=${flow.riseSoundUrl} riseStyleId=${flow.riseStyle?.id} '
        'riseStyleName=${flow.riseStyle?.name} '
        'durationMinutes=${flow.riseStyle?.durationMinutes} '
        'mode=${flow.riseStyle?.mode} practise=${flow.practise}',
      );
    }

    return flow;
  }

  dynamic _extractFlowCandidate(Map<String, dynamic> decoded) {
    // Preferred key from current API contract.
    final data = decoded['data'];
    final direct = _normalizeCandidate(data);
    if (direct != null) return direct;

    // Backward/alternate payload shapes seen across environments.
    const rootKeys = ['morningFlow', 'myMorningFlow', 'flow', 'result'];
    for (final key in rootKeys) {
      final alt = _normalizeCandidate(decoded[key]);
      if (alt != null) return alt;
    }

    if (data is Map<String, dynamic>) {
      for (final key in rootKeys) {
        final nested = _normalizeCandidate(data[key]);
        if (nested != null) return nested;
      }
    }
    return null;
  }

  dynamic _normalizeCandidate(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map<String, dynamic>) {
      if (raw.isEmpty) return null;
      return raw;
    }
    if (raw is List) {
      if (raw.isEmpty) return null;
      return raw;
    }
    return null;
  }
}
