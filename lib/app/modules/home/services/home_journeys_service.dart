import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/home_journey_item.dart';

class HomeJourneysService {
  HomeJourneysService._();
  static final HomeJourneysService instance = HomeJourneysService._();
  static const _baseUrl = ApiConfig.apiBaseUrl;

  List<HomeJourneyItem>? _cache;
  Future<List<HomeJourneyItem>>? _inFlight;

  void warmCache() {
    fetchJourneys(forceRefresh: false);
  }

  Future<List<HomeJourneyItem>> fetchJourneys({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) {
      _cache = null;
      _inFlight = null;
    }
    if (_cache != null) {
      return List<HomeJourneyItem>.from(_cache!);
    }
    _inFlight ??= _fetchFromNetwork();
    try {
      final list = await _inFlight!;
      _cache = list;
      return List<HomeJourneyItem>.from(list);
    } catch (_) {
      _inFlight = null;
      rethrow;
    } finally {
      _inFlight = null;
    }
  }

  Future<List<HomeJourneyItem>> _fetchFromNetwork() async {
    final uri = Uri.parse('$_baseUrl/getAllJourneys');
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load journeys (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid journeys response.');
    }

    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load journeys.';
      throw Exception(msg);
    }

    final rawList = decoded['data'];
    if (rawList is! List<dynamic>) {
      return [];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(HomeJourneyItem.fromJson)
        .where((j) => j.title.isNotEmpty && j.isActive && j.status)
        .toList();
  }
}
