class MyMorningRiseStyle {
  const MyMorningRiseStyle({
    this.id,
    this.name,
    this.durationMinutes,
    this.mode,
  });

  final String? id;
  final String? name;
  final int? durationMinutes;
  final String? mode;

  factory MyMorningRiseStyle.fromJson(Map<String, dynamic> json) {
    final rawDuration = json['duration'];
    int? minutes;
    if (rawDuration is int) {
      minutes = rawDuration;
    } else if (rawDuration != null) {
      minutes = int.tryParse(rawDuration.toString());
    }
    return MyMorningRiseStyle(
      id: json['_id']?.toString(),
      name: json['name']?.toString(),
      durationMinutes: minutes,
      mode: json['mode']?.toString(),
    );
  }
}

class MyMorningFlow {
  const MyMorningFlow({
    this.id,
    this.practise,
    this.soundId,
    this.soundName,
    this.soundUrl,
    this.riseSoundId,
    this.riseSoundName,
    this.riseSoundUrl,
    this.updatedAt,
    this.riseStyle,
  });

  final String? id;
  final String? practise;
  final String? soundId;
  final String? soundName;
  final String? soundUrl;
  final String? riseSoundId;
  final String? riseSoundName;
  final String? riseSoundUrl;
  final DateTime? updatedAt;
  final MyMorningRiseStyle? riseStyle;

  factory MyMorningFlow.fromJson(Map<String, dynamic> json) {
    final riseRaw = json['rise_style'];
    MyMorningRiseStyle? rise;
    if (riseRaw is Map<String, dynamic>) {
      rise = MyMorningRiseStyle.fromJson(riseRaw);
    } else if (riseRaw != null) {
      final id = riseRaw.toString().trim();
      if (id.isNotEmpty) {
        rise = MyMorningRiseStyle(id: id);
      }
    }

    var soundId = json['sound_id']?.toString();
    var soundName = json['sound_name']?.toString();
    var soundUrl =
        json['soundUrl']?.toString() ?? json['sound_url']?.toString();
    final soundRaw = json['sound'];
    if (soundRaw is Map) {
      final soundMap = Map<String, dynamic>.from(soundRaw);
      soundId ??= soundMap['_id']?.toString() ?? soundMap['id']?.toString();
      soundName ??= soundMap['name']?.toString();
      soundUrl ??=
          soundMap['soundUrl']?.toString() ?? soundMap['url']?.toString();
    } else if (soundRaw != null && (soundId == null || soundId.isEmpty)) {
      soundId = soundRaw.toString().trim();
    }

    var riseSoundId = json['rise_sound']?.toString();
    var riseSoundName = json['rise_soundname']?.toString();
    var riseSoundUrl = json['rise_soundurl']?.toString();
    final riseSoundRaw = json['riseSound'];
    if (riseSoundRaw is Map) {
      final riseSoundMap = Map<String, dynamic>.from(riseSoundRaw);
      riseSoundId ??=
          riseSoundMap['_id']?.toString() ?? riseSoundMap['id']?.toString();
      riseSoundName ??= riseSoundMap['name']?.toString();
      riseSoundUrl ??=
          riseSoundMap['soundUrl']?.toString() ??
          riseSoundMap['url']?.toString();
    }

    String? practise;
    final practiseRaw = json['practise'] ?? json['practice'];
    if (practiseRaw is Map) {
      final practiseMap = Map<String, dynamic>.from(practiseRaw);
      practise =
          practiseMap['practiceId']?.toString() ??
          practiseMap['name']?.toString() ??
          practiseMap['id']?.toString();
    } else if (practiseRaw != null) {
      practise = practiseRaw.toString().trim();
    }

    return MyMorningFlow(
      id: json['_id']?.toString(),
      practise: practise,
      soundId: soundId,
      soundName: soundName,
      soundUrl: soundUrl,
      riseSoundId: riseSoundId,
      riseSoundName: riseSoundName,
      riseSoundUrl: riseSoundUrl,
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      riseStyle: rise,
    );
  }
}
