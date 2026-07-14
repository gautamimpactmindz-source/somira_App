import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/morning_ritual_option.dart';

class MorningRitualsService {
  MorningRitualsService._();
  static final MorningRitualsService instance = MorningRitualsService._();

  static const _url = '${ApiConfig.apiBaseUrl}/allrituals';

  List<MorningRitualOption>? _cache;
  Future<List<MorningRitualOption>>? _inFlight;

  Future<List<MorningRitualOption>> fetchRituals({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) {
      _cache = null;
      _inFlight = null;
    }
    if (_cache != null) {
      return List<MorningRitualOption>.from(_cache!);
    }
    _inFlight ??= _fetchFromNetwork();
    try {
      final list = await _inFlight!;
      _cache = list;
      return List<MorningRitualOption>.from(list);
    } catch (_) {
      _inFlight = null;
      rethrow;
    } finally {
      _inFlight = null;
    }
  }

  Future<List<MorningRitualOption>> _fetchFromNetwork() async {
    final uri = Uri.parse(_url);
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load rituals (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid rituals response.');
    }

    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load rituals.';
      throw Exception(msg);
    }

    final rawList = decoded['data'];
    if (rawList is! List<dynamic>) {
      return [];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(MorningRitualOption.fromJson)
        .where((r) => r.id.isNotEmpty && r.name.isNotEmpty)
        .toList();
  }
}
