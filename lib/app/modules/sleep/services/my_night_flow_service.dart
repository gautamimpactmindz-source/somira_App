import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';
import '../models/my_night_flow.dart';

class MyNightFlowService {
  MyNightFlowService._();
  static final MyNightFlowService instance = MyNightFlowService._();

  static const _url = '${ApiConfig.apiBaseUrl}/user/mynightflow';

  Future<MyNightFlow?> fetch({required String token}) async {
    final uri = Uri.parse(_url);
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    // debugPrint(
    //   '[MyNightFlow] status=${response.statusCode} body=${response.body}',
    // );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw Exception('Please sign in again.');
    }

    if (response.statusCode == 404) {
      return null;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Could not load night flow (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid night flow response.');
    }

    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Could not load night flow.';
      throw Exception(msg);
    }

    final data = decoded['data'];
    if (data == null) {
      return null;
    }
    if (data is! Map<String, dynamic>) {
      return null;
    }

    return MyNightFlow.fromJson(data);
  }
}
