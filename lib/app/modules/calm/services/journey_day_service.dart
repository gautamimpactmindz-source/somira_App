import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/auth/auth_storage.dart';
import '../../../shared/config/api_config.dart';

class JourneyDayStepAudio {
  const JourneyDayStepAudio({
    required this.url,
    required this.name,
    required this.durationSeconds,
  });

  final String url;
  final String name;
  final int durationSeconds;

  factory JourneyDayStepAudio.fromJson(Map<String, dynamic> json) {
    var clipSeconds = 0;
    final d = json['duration'];
    if (d is int) {
      clipSeconds = d;
    } else if (d is num) {
      clipSeconds = d.round();
    }
    return JourneyDayStepAudio(
      url: (json['url'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      durationSeconds: clipSeconds,
    );
  }
}

class JourneyDayStep {
  const JourneyDayStep({
    required this.id,
    required this.stepType,
    required this.content,
    required this.durationSeconds,
    required this.audio,
  });

  final String id;
  final String stepType;
  final String content;
  final int durationSeconds;
  final JourneyDayStepAudio? audio;

  factory JourneyDayStep.fromJson(Map<String, dynamic> json) {
    var durationSeconds = 0;
    final dur = json['duration'];
    if (dur is int) {
      durationSeconds = dur;
    } else if (dur is num) {
      durationSeconds = dur.round();
    }

    JourneyDayStepAudio? audio;
    final audioRaw = json['audio'];
    if (audioRaw is Map<String, dynamic>) {
      audio = JourneyDayStepAudio.fromJson(audioRaw);
    }

    return JourneyDayStep(
      id: (json['_id'] ?? '').toString(),
      stepType: (json['stepType'] ?? json['step_type'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      durationSeconds: durationSeconds,
      audio: audio,
    );
  }
}

class JourneyDayFlow {
  const JourneyDayFlow({
    required this.id,
    required this.title,
    required this.description,
    required this.duration,
    required this.steps,
  });

  final String id;
  final String title;
  final String description;
  final int duration;
  final List<JourneyDayStep> steps;

  factory JourneyDayFlow.fromJson(Map<String, dynamic> json) {
    var duration = 0;
    final dv = json['duration'];
    if (dv is int) {
      duration = dv;
    } else if (dv is num) {
      duration = dv.round();
    }

    final steps = <JourneyDayStep>[];
    final rawSteps = json['steps'];
    if (rawSteps is List<dynamic>) {
      for (final s in rawSteps) {
        if (s is Map<String, dynamic>) {
          steps.add(JourneyDayStep.fromJson(s));
        }
      }
    }

    return JourneyDayFlow(
      id: (json['_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['desc'] ?? '').toString(),
      duration: duration,
      steps: steps,
    );
  }
}

class JourneyDayItem {
  const JourneyDayItem({
    required this.id,
    required this.journeyId,
    required this.dayNumber,
    required this.flows,
  });

  final String id;
  final String journeyId;
  final int dayNumber;
  final List<JourneyDayFlow> flows;

  List<String> get flowIds =>
      flows.map((f) => f.id).where((e) => e.isNotEmpty).toList();

  /// First step in day order that has a playable audio URL.
  JourneyDayStep? get firstPlayableStep {
    for (final f in flows) {
      for (final s in f.steps) {
        final url = s.audio?.url.trim() ?? '';
        if (url.isNotEmpty) return s;
      }
    }
    return null;
  }

  factory JourneyDayItem.fromJson(Map<String, dynamic> json) {
    var dayNumber = 1;
    final dn = json['day'] ?? json['dayNumber'];
    if (dn is int) {
      dayNumber = dn;
    } else if (dn is num) {
      dayNumber = dn.round();
    } else if (dn is String) {
      dayNumber = int.tryParse(dn.trim()) ?? 1;
    }

    final flows = <JourneyDayFlow>[];
    final flowsRaw = json['flows'];
    if (flowsRaw is List<dynamic>) {
      for (final f in flowsRaw) {
        if (f is Map<String, dynamic>) {
          flows.add(JourneyDayFlow.fromJson(f));
        } else {
          final idStr = f.toString().trim();
          if (idStr.isNotEmpty) {
            flows.add(
              JourneyDayFlow(
                id: idStr,
                title: '',
                description: '',
                duration: 0,
                steps: const [],
              ),
            );
          }
        }
      }
    }

    return JourneyDayItem(
      id: (json['_id'] ?? '').toString(),
      journeyId: (json['journey'] ?? '').toString(),
      dayNumber: dayNumber,
      flows: flows,
    );
  }
}

class JourneyDayService {
  JourneyDayService._();
  static final JourneyDayService instance = JourneyDayService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;

  static const _fetchTimeout = Duration(seconds: 45);

  Future<List<JourneyDayItem>> fetchJourneyDays(String journeyId) async {
    final result = await fetchJourneyDaysWithMeta(journeyId);
    return result.days;
  }

  Future<JourneyDaysFetchResult> fetchJourneyDaysWithMeta(
    String journeyId,
  ) async {
    final id = journeyId.trim();
    if (id.isEmpty) {
      return const JourneyDaysFetchResult(days: []);
    }

    final uri = Uri.parse('$_baseUrl/getjourneyday/$id');
    final token = AuthStorage.instance.accessToken?.trim();
    final headers = <String, String>{'Accept': 'application/json'};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    final response = await http.get(uri, headers: headers).timeout(
      _fetchTimeout,
      onTimeout: () {
        throw TimeoutException(
          'getjourneyday timed out after ${_fetchTimeout.inSeconds}s',
        );
      },
    );
    print(
      '[JourneyDayService] GET $uri '
      'status=${response.statusCode} body=${response.body}',
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load journey days (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid journey days response.');
    }
    if (decoded['status'] != true) {
      final msg = decoded['message']?.toString() ?? 'Failed to load journey days.';
      throw Exception(msg);
    }

    return JourneyDaysFetchResult(
      days: _parseJourneyDayList(decoded['data']),
      lastCompletedAt: _readLastCompletedAt(decoded),
      currentDay: _readProgressInt(
        decoded,
        const ['current_day', 'currentDay'],
      ),
      lastCompletedDay: _readProgressInt(
        decoded,
        const ['last_completed_day', 'lastCompletedDay'],
      ),
      totalDays: _readProgressInt(
        decoded,
        const ['total_day', 'total_days', 'totalDays'],
      ),
      currentStreak: _readProgressInt(
        decoded,
        const ['current_streak', 'currentStreak'],
      ),
    );
  }

  static int? _readProgressInt(
    Map<String, dynamic> decoded,
    List<String> keys,
  ) {
    for (final key in keys) {
      final top = decoded[key];
      final parsed = _asInt(top);
      if (parsed != null) return parsed;
    }

    final data = decoded['data'];
    if (data is Map<String, dynamic>) {
      for (final key in keys) {
        final parsed = _asInt(data[key]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static DateTime? _readLastCompletedAt(Map<String, dynamic> decoded) {
    final topLevel = decoded['last_completed_at'] ?? decoded['lastCompletedAt'];
    if (topLevel != null) {
      return DateTime.tryParse(topLevel.toString().trim());
    }

    final data = decoded['data'];
    if (data is Map<String, dynamic>) {
      final nested =
          data['last_completed_at'] ?? data['lastCompletedAt'];
      if (nested != null) {
        return DateTime.tryParse(nested.toString().trim());
      }
    }
    return null;
  }

  static List<JourneyDayItem> _parseJourneyDayList(dynamic rawData) {
    final List<dynamic> rawList;
    if (rawData is List<dynamic>) {
      rawList = rawData;
    } else if (rawData is Map<String, dynamic>) {
      final nested = rawData['days'] ??
          rawData['journey_days'] ??
          rawData['journeyDays'];
      if (nested is! List<dynamic>) {
        return [];
      }
      rawList = nested;
    } else {
      return [];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(JourneyDayItem.fromJson)
        .toList();
  }
}

class JourneyDaysFetchResult {
  const JourneyDaysFetchResult({
    required this.days,
    this.lastCompletedAt,
    this.currentDay,
    this.lastCompletedDay,
    this.totalDays,
    this.currentStreak,
  });

  final List<JourneyDayItem> days;
  final DateTime? lastCompletedAt;
  final int? currentDay;
  final int? lastCompletedDay;
  final int? totalDays;
  final int? currentStreak;
}
