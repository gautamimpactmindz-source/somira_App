import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/sub_feature_flow.dart';

class HomeSubFeaturesResult {
  const HomeSubFeaturesResult({
    required this.featureId,
    required this.flows,
  });

  final String featureId;
  final List<SubFeatureFlow> flows;
}

class HomeSubFeaturesService {
  HomeSubFeaturesService._();
  static final HomeSubFeaturesService instance = HomeSubFeaturesService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;

  Future<HomeSubFeaturesResult> fetchSubFeatures(String featureId) async {
    final id = featureId.trim();
    if (id.isEmpty) {
      throw ArgumentError('featureId is required');
    }

    final uri = Uri.parse('$_baseUrl/getSubFeatures/$id');
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load sub-features (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid sub-features response.');
    }
    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load sub-features.';
      throw Exception(msg);
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw Exception('Missing sub-features data.');
    }

    final fid = (data['featureId'] ?? '').toString();
    final rawFlows = data['flows'];
    final flows = <SubFeatureFlow>[];
    if (rawFlows is List<dynamic>) {
      for (final f in rawFlows) {
        if (f is Map<String, dynamic>) {
          flows.add(SubFeatureFlow.fromJson(f));
        }
      }
    }

    return HomeSubFeaturesResult(
      featureId: fid.isNotEmpty ? fid : id,
      flows: flows,
    );
  }
}
