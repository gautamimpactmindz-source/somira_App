class MorningAudioItem {
  const MorningAudioItem({
    required this.id,
    required this.name,
    required this.audioUrl,
    required this.audioIconUrl,
    required this.durationSeconds,
    required this.audioType,
    required this.isActive,
    required this.status,
  });

  final String id;
  final String name;
  final String audioUrl;
  final String audioIconUrl;
  final int durationSeconds;
  final String audioType;
  final bool isActive;
  final bool status;

  static bool _parseBool(dynamic value, {bool defaultValue = true}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    return defaultValue;
  }

  factory MorningAudioItem.fromJson(Map<String, dynamic> json) {
    final duration = json['duration'];
    var seconds = 0;
    if (duration is int) {
      seconds = duration;
    } else if (duration is num) {
      seconds = duration.round();
    }

    var url = '';
    final urlObj = json['audiourl'];
    if (urlObj is Map) {
      final u = urlObj['url'];
      if (u != null) {
        url = u.toString().trim();
      }
    }

    return MorningAudioItem(
      id: (json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      audioUrl: url,
      audioIconUrl: (json['audioicon'] ?? '').toString().trim(),
      durationSeconds: seconds,
      audioType: (json['audiotype'] ?? '').toString(),
      isActive: _parseBool(json['is_active']),
      status: _parseBool(json['status']),
    );
  }
}
