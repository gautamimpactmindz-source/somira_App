import 'package:http/http.dart' as http;

import '../../../shared/config/api_config.dart';

class LogoutService {
  LogoutService._();
  static final LogoutService instance = LogoutService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;

  Future<void> logout({required String token}) async {
    final uri = Uri.parse('$_baseUrl/logout');
    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Logout failed (${response.statusCode}).');
    }
  }
}
