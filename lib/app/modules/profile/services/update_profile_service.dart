import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../../shared/auth/auth_storage.dart';
import '../../../shared/config/api_config.dart';

class UpdateProfileService {
  UpdateProfileService._();
  static final UpdateProfileService instance = UpdateProfileService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;

  /// PATCH [user/updateprofile] with Bearer auth. Sends JSON when [imageFile]
  /// is null, else multipart with fields `name`, `email`, file field `image`.
  Future<void> updateProfile({
    required String name,
    required String email,
    XFile? imageFile,
  }) async {
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      throw Exception('Not signed in.');
    }

    final uri = Uri.parse('$_baseUrl/user/updateprofile');

    final request = http.MultipartRequest('PATCH', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';
    request.fields['name'] = name;
    request.fields['email'] = email;

    if (imageFile != null) {
      final bytes = await imageFile.readAsBytes();
      var filename = imageFile.name.trim();
      if (filename.isEmpty) filename = 'profile.jpg';
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: filename,
        ),
      );
    }

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg = _parseMessage(response.body) ??
          'Update failed (${response.statusCode}).';
      throw Exception(msg);
    }

    final body = response.body.trim();
    if (body.isEmpty) return;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['status'] == false) {
        final msg = decoded['message']?.toString() ?? 'Update failed.';
        throw Exception(msg);
      }
    } catch (e) {
      if (e is Exception) rethrow;
    }
  }

  String? _parseMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final m = decoded['message'];
        if (m is String && m.trim().isNotEmpty) return m.trim();
      }
    } catch (_) {}
    return null;
  }
}
