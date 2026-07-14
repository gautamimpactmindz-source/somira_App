import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/auth/auth_storage.dart';
import '../../../shared/config/api_config.dart';
import '../models/user_me.dart';

class UserMeService {
  UserMeService._();
  static final UserMeService instance = UserMeService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;
  UserMe? _cache;
  Future<UserMe>? _inFlight;
  String? _cachedToken;

  Future<UserMe> fetchMe({bool forceRefresh = false}) async {
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      clearCache();
      throw Exception('Not signed in.');
    }
    if (_cachedToken != null && _cachedToken != token) {
      clearCache();
    }
    if (!forceRefresh && _cache != null) {
      return _cache!;
    }
    if (!forceRefresh && _inFlight != null) {
      return _inFlight!;
    }
    _cachedToken = token;
    _inFlight = _fetchMeFromNetwork(token);
    try {
      final user = await _inFlight!;
      _cache = user;
      return user;
    } finally {
      _inFlight = null;
    }
  }

  Future<UserMe> _fetchMeFromNetwork(String token) async {
    final uri = Uri.parse('$_baseUrl/user/me');
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    // if (kDebugMode) {
    //   debugPrint(
    //    // '[UserMeService] GET /user/me → ${response.statusCode}\n'
    //     '${response.body}',
    //   );
    // }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Failed to load profile (${response.statusCode}).',
      );
    }

    final decodedRaw = jsonDecode(response.body);
    if (decodedRaw is! Map) {
      throw Exception('Invalid profile response.');
    }
    final decoded = _stringKeyedMap(decodedRaw);

    final data = decoded['data'];
    final explicitFail = _isExplicitFailure(decoded['status']);
    if (explicitFail) {
      final msg = decoded['message']?.toString() ?? 'Failed to load profile.';
      throw Exception(msg);
    }

    Map<String, dynamic>? map = _coerceProfileDataMap(data);
    // Some APIs return the user object at the root (no `data` wrapper).
    if (map == null && data == null && decoded['_id'] != null) {
      map = Map<String, dynamic>.from(decoded)
        ..remove('message')
        ..remove('status');
    }
    if (map == null) {
      throw Exception('Missing profile data.');
    }

    var user = UserMe.fromJson(map);
    if (user.email.isEmpty) {
      final fallback = _findEmailInJson(data) ?? _findEmailInJson(map);
      if (fallback != null && fallback.isNotEmpty) {
        user = UserMe(
          id: user.id,
          name: user.name,
          email: fallback,
          profileImageUrl: user.profileImageUrl,
        );
      }
    }
    return user;
  }

  void clearCache() {
    _cache = null;
    _inFlight = null;
    _cachedToken = null;
  }

  bool _isExplicitFailure(dynamic status) {
    if (status == null) return false;
    if (status == false) return true;
    if (status == 0) return true;
    if (status is String) {
      final s = status.trim().toLowerCase();
      return s == 'false' || s == '0' || s == 'no';
    }
    return false;
  }

  /// Finds a string value for keys like `email` anywhere under [node].
  String? _findEmailInJson(dynamic node, [int depth = 0]) {
    if (depth > 8 || node == null) return null;
    if (node is Map) {
      for (final e in node.entries) {
        final k = e.key.toString().toLowerCase();
        final v = e.value;
        if ((k == 'email' ||
                k == 'useremail' ||
                k == 'user_email' ||
                k == 'e_mail') &&
            v != null) {
          final s = v.toString().trim();
          if (s.contains('@')) return s;
        }
        final nested = _findEmailInJson(v, depth + 1);
        if (nested != null) return nested;
      }
    } else if (node is List) {
      for (final x in node) {
        final nested = _findEmailInJson(x, depth + 1);
        if (nested != null) return nested;
      }
    }
    return null;
  }

  /// Normalizes `data` from `{ message, status, data: { _id, name, email } }`
  /// and common variants (nested `user`, list of one object).
  Map<String, dynamic>? _coerceProfileDataMap(dynamic data) {
    if (data is Map) {
      final top = _stringKeyedMap(data);
      final inner = top['user'];
      if (inner is Map) {
        final merged = {...top, ..._stringKeyedMap(inner)};
        merged.remove('user');
        return merged;
      }
      return top;
    }
    if (data is List && data.isNotEmpty && data.first is Map) {
      return _stringKeyedMap(data.first);
    }
    return null;
  }

  Map<String, dynamic> _stringKeyedMap(dynamic raw) {
    final m = Map<dynamic, dynamic>.from(raw as Map);
    return m.map((k, v) => MapEntry(k.toString(), v));
  }
}
