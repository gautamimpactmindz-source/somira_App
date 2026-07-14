class MyNightFlow {
  const MyNightFlow({
    this.id,
    this.alarmTimeUtc,
    this.soundBehaviour,
    this.soundName,
    this.soundId,
    this.soundIcon,
    this.soundUrl,
    this.alarmIcon
  });

  final String? id;
  final DateTime? alarmTimeUtc;
  final String? soundBehaviour;
  final String? soundName;
  /// Night audio document id from `savenightflow` / `mynightflow`.
  final String? soundId;
  final String? soundIcon;
  final String? soundUrl;
  final String? alarmIcon;

  factory MyNightFlow.fromJson(Map<String, dynamic> json) {
    final at = json['alarm_time']?.toString();
    DateTime? alarmUtc;
    if (at != null && at.isNotEmpty) {
      alarmUtc = DateTime.tryParse(at)?.toUtc();
    }
    final soundRaw = json['sound'];
    String? sid;
    if (soundRaw is Map) {
      sid = soundRaw['_id']?.toString() ?? soundRaw['id']?.toString();
    } else if (soundRaw != null) {
      sid = soundRaw.toString().trim();
      if (sid.isEmpty) sid = null;
    }
    sid ??= json['soundId']?.toString().trim();
    sid ??= json['sound_id']?.toString().trim();
    if (sid != null && sid.isEmpty) sid = null;
    return MyNightFlow(
      id: json['_id']?.toString(),
      alarmTimeUtc: alarmUtc,
      soundBehaviour: json['sound_behaviour']?.toString(),
      soundName: json['sound_name']?.toString(),
      soundId: sid,
      soundIcon: json['soundIcon']?.toString(),
      soundUrl: json['soundUrl']?.toString(),
      alarmIcon : json['alarmIcon']?.toString()
    );
  }
}
