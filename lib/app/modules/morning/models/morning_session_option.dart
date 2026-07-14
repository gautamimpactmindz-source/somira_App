class MorningSessionOption {
  const MorningSessionOption({
    required this.id,
    required this.nameRaw,
    required this.durationMinutes,
    required this.modeRaw,
  });

  final String id;
  final String nameRaw;
  final int durationMinutes;
  final String modeRaw;

  /// First character upper case, rest unchanged (per product spec).
  String get displayName {
    final t = nameRaw.trim();
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }

  /// First character upper case, rest unchanged.
  String get displayMode {
    final t = modeRaw.trim();
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }

  String get minutesLabel =>
      durationMinutes <= 0 ? '—' : '$durationMinutes min';

  factory MorningSessionOption.fromJson(Map<String, dynamic> json) {
    final dur = json['duration'];
    var minutes = 0;
    if (dur is int) {
      minutes = dur;
    } else if (dur is num) {
      minutes = dur.round();
    }
    return MorningSessionOption(
      id: (json['_id'] ?? '').toString(),
      nameRaw: (json['name'] ?? '').toString(),
      durationMinutes: minutes,
      modeRaw: (json['mode'] ?? '').toString(),
    );
  }
}
