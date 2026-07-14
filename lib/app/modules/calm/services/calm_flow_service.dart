import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/calm_flow_item.dart';
import '../models/calm_flow_journey.dart';
import '../models/calm_flow_step.dart';

class CalmFlowService {
  CalmFlowService._();
  static final CalmFlowService instance = CalmFlowService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;

  List<CalmFlowItem>? _cache;
  Future<List<CalmFlowItem>>? _inFlight;

  void warmCache() {
    fetchCalmFlows(forceRefresh: false);
  }

  Future<List<CalmFlowItem>> fetchCalmFlows({bool forceRefresh = false}) async {
    if (forceRefresh) {
      _cache = null;
      _inFlight = null;
    }
    if (_cache != null) {
      return List<CalmFlowItem>.from(_cache!);
    }
    _inFlight ??= _fetchFromNetwork();
    try {
      final list = await _inFlight!;
      _cache = list;
      return List<CalmFlowItem>.from(list);
    } catch (_) {
      _inFlight = null;
      rethrow;
    } finally {
      _inFlight = null;
    }
  }

  Future<List<CalmFlowItem>> _fetchFromNetwork() async {
    final uri = Uri.parse('$_baseUrl/getcalmflow');
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load calm flows (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid calm flows response.');
    }

    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load calm flows.';
      throw Exception(msg);
    }

    final rawList = decoded['data'];
    if (rawList is! List<dynamic>) {
      return [];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(CalmFlowItem.fromJson)
        .where((f) => f.title.isNotEmpty )
        .toList();
  }

  Future<CalmFlowJourney> fetchCalmFlowJourney(String flowId) async {
    final uri = Uri.parse('$_baseUrl/getFlowStep/$flowId');
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load flow journey (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid flow journey response.');
    }
    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load flow journey.';
      throw Exception(msg);
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw Exception('Missing flow journey data.');
    }

    return CalmFlowJourney.fromJson(data);
  }

  Future<CalmFlowStep> fetchFlowStep(String flowId) async {
    final uri = Uri.parse('$_baseUrl/getFlowStep/$flowId');
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load flow step (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid flow step response.');
    }
    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load flow step.';
      throw Exception(msg);
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw Exception('Missing flow step data.');
    }
    final steps = data['steps'];
    if (steps is! List || steps.isEmpty || steps.first is! Map<String, dynamic>) {
      throw Exception('Missing flow step content.');
    }

    final firstStep = steps.first as Map<String, dynamic>;
    final audio = firstStep['audio'];
    String audioUrl = '';
    if (audio is Map<String, dynamic>) {
      audioUrl = (audio['url'] ?? '').toString();
    }

    final durationValue = firstStep['duration'];
    int durationSeconds = 0;
    if (durationValue is int) {
      durationSeconds = durationValue;
    } else if (durationValue is num) {
      durationSeconds = durationValue.round();
    }

    return CalmFlowStep(
      id: (data['_id'] ?? '').toString(),
      title: (data['title'] ?? '').toString(),
      description: (data['desc'] ?? '').toString(),
      content: (firstStep['content'] ?? '').toString(),
      durationSeconds: durationSeconds,
      audioUrl: audioUrl,
    );
  }
}
