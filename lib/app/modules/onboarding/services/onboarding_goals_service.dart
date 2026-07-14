import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/goal_model.dart';

/// API access for onboarding goals (MVC: service layer).
class OnboardingGoalsService {
  OnboardingGoalsService._();
  static final OnboardingGoalsService instance = OnboardingGoalsService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;

  List<GoalModel>? _cache;
  Future<List<GoalModel>>? _inFlight;

  /// Start loading goals as early as possible (e.g. splash). Safe to call often.
  void warmCache() {
    fetchGoals(forceRefresh: false);
  }

  Future<List<GoalModel>> fetchGoals({bool forceRefresh = false}) async {
    if (forceRefresh) {
      _cache = null;
      _inFlight = null;
    }
    if (_cache != null) {
      return List<GoalModel>.from(_cache!);
    }
    _inFlight ??= _fetchFromNetwork();
    try {
      final list = await _inFlight!;
      _cache = list;
      return List<GoalModel>.from(list);
    } catch (_) {
      _inFlight = null;
      rethrow;
    } finally {
      _inFlight = null;
    }
  }

  Future<List<GoalModel>> _fetchFromNetwork() async {
    final uri = Uri.parse('$_baseUrl/getAllGoals');
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load goals (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid goals response.');
    }

    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load goals.';
      throw Exception(msg);
    }

    final rawList = decoded['data'];
    if (rawList is! List<dynamic>) {
      return [];
    }

    return rawList
        .map((e) => GoalModel.fromJson(e as Map<String, dynamic>))
        .where((g) => g.isActive && g.status && g.title.isNotEmpty)
        .toList();
  }

}
