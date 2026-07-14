import 'dart:convert';

import 'package:http/http.dart' as http;
import '../../../shared/config/api_config.dart';

class JourneyProgressService {
  JourneyProgressService._();
  static final JourneyProgressService instance = JourneyProgressService._();

  static const _baseUrl = '${ApiConfig.apiBaseUrl}/user';

  void _logApiResponse({
    required String method,
    required Uri uri,
    required int statusCode,
    required String body,
  }) {
    print(
      '[JourneyProgressService] $method $uri '
      'status=$statusCode body=$body',
    );
  }

  Future<StartJourneyResult> startJourney({
    required String token,
    required String journeyId,
  }) async {
    final id = journeyId.trim();
    final uri = Uri.parse('$_baseUrl/startjourney/$id');
    final decoded = await _patchNoBody(
      uri: uri,
      token: token,
      fallbackMessage: 'Could not start journey.',
    );
    final isCompleted = _isJourneyMarkedCompleted(decoded);
    final currentStreak = _readCurrentStreak(decoded);
    final data = _journeyDataMap(decoded);
    return StartJourneyResult(
      isCompletedFlagFromApi: isCompleted,
      currentStreak: currentStreak,
      currentDay: data != null ? _asInt(data['current_day']) : null,
      totalDays: data != null
          ? (_asInt(data['total_day']) ?? _asInt(data['total_days']))
          : null,
      lastCompletedDay:
          data != null ? _asInt(data['last_completed_day']) : null,
      lastCompletedAt: data != null
          ? _readDateTime(
              data['last_completed_at'] ?? data['lastCompletedAt'],
            )
          : null,
      updatedAt: data != null ? _readDateTime(data['updatedAt']) : null,
      createdAt: data != null ? _readDateTime(data['createdAt']) : null,
    );
  }

  Future<MyJourneyItem?> fetchMyJourney({
    required String token,
    String? journeyId,
  }) async {
    final uri = Uri.parse('$_baseUrl/myjourney');
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    _logApiResponse(
      method: 'GET',
      uri: uri,
      statusCode: response.statusCode,
      body: response.body,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Could not load journey progress (${response.statusCode}).');
    }

    if (response.body.trim().isEmpty) return null;

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) return null;

    final ok = decoded['success'] == true || decoded['status'] == true;
    if (!ok) {
      final msg = decoded['message']?.toString() ?? 'Could not load journey progress.';
      throw Exception(msg);
    }

    final data = decoded['data'];
    if (data is! List || data.isEmpty) return null;

    final items = data
        .whereType<Map>()
        .map((raw) => MyJourneyItem.fromJson(Map<String, dynamic>.from(raw)))
        .where((item) => item.journeyId.isNotEmpty)
        .toList();
    if (items.isEmpty) return null;

    final id = journeyId?.trim();
    if (id != null && id.isNotEmpty) {
      for (final item in items) {
        if (item.journeyId == id) return item;
      }
    }
    return items.first;
  }

  Future<CompleteDayResult> completeDay({
    required String token,
    required String journeyId,
  }) async {
    final id = journeyId.trim();
    final uri = Uri.parse('$_baseUrl/completeday/$id');
    // print('[JourneyProgressService] completeDay PATCH $uri');
    final decoded = await _patchNoBody(
      uri: uri,
      token: token,
      fallbackMessage: 'Could not mark day complete.',
    );
    final data = _journeyDataMap(decoded);
    return CompleteDayResult(
      isJourneyFullyCompleted: _isJourneyFullyCompleted(decoded),
      currentDay: data != null ? _asInt(data['current_day']) : null,
      lastCompletedDay:
          data != null ? _asInt(data['last_completed_day']) : null,
      lastCompletedAt: data != null
          ? _readDateTime(
              data['last_completed_at'] ?? data['lastCompletedAt'],
            )
          : null,
      updatedAt: data != null ? _readDateTime(data['updatedAt']) : null,
    );
  }

  Future<void> _patchWithJourneyId({
    required Uri uri,
    required String token,
    required String journeyId,
    required String fallbackMessage,
  }) async {
    final response = await http.patch(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'journey_id': journeyId}),
    );
    _logApiResponse(
      method: response.request?.method ?? 'PATCH',
      uri: response.request?.url ?? uri,
      statusCode: response.statusCode,
      body: response.body,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return;
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final ok = decoded['success'] == true || decoded['status'] == true;
        // print('[JourneyProgressService] success=$ok body=${response.body}');
        if (!ok) {
          final msg = decoded['message']?.toString() ?? fallbackMessage;
          throw Exception(msg);
        }
      }
      // print('[JourneyProgressService] success=true body=${response.body}');
      return;
    }

    String message = '$fallbackMessage (${response.statusCode}).';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final m = decoded['message']?.toString();
        if (m != null && m.isNotEmpty) message = m;
      }
    } catch (_) {}
    // print('[JourneyProgressService] success=false body=${response.body}');
    throw Exception(message);
  }

  Future<Map<String, dynamic>?> _patchNoBody({
    required Uri uri,
    required String token,
    required String fallbackMessage,
  }) async {
    final response = await http.patch(
      uri,
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
    );
    _logApiResponse(
      method: response.request?.method ?? 'PATCH',
      uri: response.request?.url ?? uri,
      statusCode: response.statusCode,
      body: response.body,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final ok = decoded['success'] == true || decoded['status'] == true;
        // print('[JourneyProgressService] success=$ok body=${response.body}');
        if (!ok) {
          final msg = decoded['message']?.toString() ?? fallbackMessage;
          throw Exception(msg);
        }
      }
      // print('[JourneyProgressService] success=true body=${response.body}');
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    }

    String message = '$fallbackMessage (${response.statusCode}).';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final m = decoded['message']?.toString();
        if (m != null && m.isNotEmpty) message = m;
      }
    } catch (_) {}
    // print('[JourneyProgressService] success=false body=${response.body}');
    throw Exception(message);
  }

  Map<String, dynamic>? _journeyDataMap(Map<String, dynamic>? decoded) {
    if (decoded == null) return null;
    final data = decoded['data'];
    if (data == null) return null;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return null;
  }

  /// `startjourney` / journey state: only when `data.is_completed` (or `is_complete`) is true.
  bool _isJourneyMarkedCompleted(Map<String, dynamic>? decoded) {
    final data = _journeyDataMap(decoded);
    if (data == null) return false;
    final flag = data['is_completed'] ?? data['is_complete'];
    if (flag is bool) return flag;
    if (flag is num) return flag != 0;
    if (flag is String) {
      final v = flag.trim().toLowerCase();
      return v == 'true' || v == '1' || v == 'yes';
    }
    return false;
  }

  bool _isJourneyFullyCompleted(Map<String, dynamic>? decoded) {
    if (_isJourneyMarkedCompleted(decoded)) return true;
    final data = _journeyDataMap(decoded);
    if (data == null) return false;
    final totalDays =
        _asInt(data['total_days']) ?? _asInt(data['total_day']);
    final lastCompletedDay = _asInt(data['last_completed_day']);
    if (totalDays == null || lastCompletedDay == null) return false;
    return totalDays == lastCompletedDay;
  }

  int? _readCurrentStreak(Map<String, dynamic>? decoded) {
    final data = _journeyDataMap(decoded);
    if (data == null) return null;
    return _asInt(data['current_streak']);
  }

  DateTime? _readDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString().trim());
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}

class StartJourneyResult {
  const StartJourneyResult({
    required this.isCompletedFlagFromApi,
    required this.currentStreak,
    this.currentDay,
    this.totalDays,
    this.lastCompletedDay,
    this.lastCompletedAt,
    this.updatedAt,
    this.createdAt,
  });

  /// From `data.is_completed` / `data.is_complete` on `startjourney` (and the same
  /// flags on other journey responses when re-used).
  final bool isCompletedFlagFromApi;
  final int? currentStreak;
  final int? currentDay;
  final int? totalDays;
  final int? lastCompletedDay;
  final DateTime? lastCompletedAt;
  final DateTime? updatedAt;
  final DateTime? createdAt;

  /// True when `last_completed_at` falls on the same local calendar day as now.
  bool get isTodaySessionCompleted {
    return JourneyProgressDates.isSessionCompletedToday(lastCompletedAt);
  }

  @Deprecated('Use isCompletedFlagFromApi')
  bool get isJourneyCompleted => isCompletedFlagFromApi;
}

class CompleteDayResult {
  const CompleteDayResult({
    required this.isJourneyFullyCompleted,
    this.currentDay,
    this.lastCompletedDay,
    this.lastCompletedAt,
    this.updatedAt,
  });

  final bool isJourneyFullyCompleted;
  final int? currentDay;
  final int? lastCompletedDay;
  final DateTime? lastCompletedAt;
  final DateTime? updatedAt;
}

class JourneyProgressDates {
  JourneyProgressDates._();

  /// Today's guided session is done when `last_completed_at` is on the same
  /// local calendar day as now.
  static bool isSessionCompletedToday(DateTime? lastCompletedAt) {
    if (lastCompletedAt == null) return false;
    return isSameLocalDay(lastCompletedAt, DateTime.now());
  }

  static bool isSameLocalDay(DateTime a, DateTime b) {
    final localA = a.toLocal();
    final localB = b.toLocal();
    return localA.year == localB.year &&
        localA.month == localB.month &&
        localA.day == localB.day;
  }

  /// After [completeday], backend advances `current_day` to `last_completed_day + 1`.
  /// Uses `updatedAt` from the first `startjourney` response (completion time) and
  /// `lastAccessedAt` from `GET /user/myjourney` when `updatedAt` is unavailable.
  static bool isTodayProgressCompletedFromApis({
    required int? currentDay,
    required int? lastCompletedDay,
    DateTime? updatedAt,
    DateTime? lastAccessedAt,
  }) {
    final last = lastCompletedDay;
    final current = currentDay;
    final referenceTime = updatedAt ?? lastAccessedAt;
    if (last == null || last <= 0 || current == null || referenceTime == null) {
      return false;
    }
    if (current != last + 1) return false;
    return isSameLocalDay(referenceTime, DateTime.now());
  }

  /// After [completeday], backend advances `current_day` to `last_completed_day + 1`.
  /// If that happened on the same local calendar day as now, today's session is done.
  static bool isTodayProgressCompleted({
    required int? currentDay,
    required int? lastCompletedDay,
    required DateTime? updatedAt,
  }) {
    final last = lastCompletedDay;
    final current = currentDay;
    final updated = updatedAt;
    if (last == null || last <= 0 || current == null || updated == null) {
      return false;
    }
    if (current != last + 1) return false;
    return isSameLocalDay(updated, DateTime.now());
  }
}

class MyJourneyItem {
  const MyJourneyItem({
    required this.journeyId,
    required this.title,
    required this.currentDay,
    required this.totalDays,
    required this.status,
    required this.currentStreak,
    required this.completionPercentage,
    this.lastAccessedAt,
  });

  final String journeyId;
  final String title;
  final int currentDay;
  final int totalDays;
  final String status;
  final int currentStreak;
  final int completionPercentage;
  final DateTime? lastAccessedAt;

  factory MyJourneyItem.fromJson(Map<String, dynamic> json) {
    int readInt(dynamic value, {int fallback = 0}) {
      if (value is int) return value;
      if (value is num) return value.round();
      if (value is String) return int.tryParse(value.trim()) ?? fallback;
      return fallback;
    }

    DateTime? readDateTime(dynamic value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString().trim());
    }

    return MyJourneyItem(
      journeyId: (json['journey_id'] ?? json['journeyId'] ?? '').toString().trim(),
      title: (json['title'] ?? '').toString().trim(),
      currentDay: readInt(json['current_day'] ?? json['currentDay'], fallback: 1),
      totalDays: readInt(json['total_days'] ?? json['totalDays'], fallback: 7),
      status: (json['status'] ?? '').toString().trim(),
      currentStreak: readInt(json['current_streak'] ?? json['currentStreak']),
      completionPercentage: readInt(
        json['completion_percentage'] ?? json['completionPercentage'],
      ),
      lastAccessedAt: readDateTime(
        json['last_accessed_at'] ?? json['lastAccessedAt'],
      ),
    );
  }
}
