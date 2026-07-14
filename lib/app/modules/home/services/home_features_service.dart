import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/home_feature_item.dart';

class HomeFeaturesService {
  HomeFeaturesService._();
  static final HomeFeaturesService instance = HomeFeaturesService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;

  List<HomeFeatureItem>? _cache;
  Future<List<HomeFeatureItem>>? _inFlight;

  void warmCache() {
    fetchFeatures(forceRefresh: false);
  }

  Future<List<HomeFeatureItem>> fetchFeatures({bool forceRefresh = false}) async {
    if (forceRefresh) {
      _cache = null;
      _inFlight = null;
    }
    if (_cache != null) {
      return List<HomeFeatureItem>.from(_cache!);
    }
    _inFlight ??= _fetchFromNetwork();
    try {
      final list = await _inFlight!;
      _cache = list;
      return List<HomeFeatureItem>.from(list);
    } catch (_) {
      _inFlight = null;
      rethrow;
    } finally {
      _inFlight = null;
    }
  }

  Future<List<HomeFeatureItem>> _fetchFromNetwork() async {
    final uri = Uri.parse('$_baseUrl/getAllFeatures');
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load features (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid features response.');
    }

    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load features.';
      throw Exception(msg);
    }

    final rawList = decoded['data'];
    if (rawList is! List<dynamic>) {
      return [];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(HomeFeatureItem.fromJson)
        .where((f) => f.title.isNotEmpty && f.bgImageUrl.isNotEmpty)
        .toList();
  }
}
