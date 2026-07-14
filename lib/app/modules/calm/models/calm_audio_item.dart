class CalmAudioItem {
  const CalmAudioItem({
    required this.id,
    required this.name,
    required this.audioUrl,
    required this.durationSeconds,
  });

  final String id;
  final String name;
  final String audioUrl;
  final int durationSeconds;

  factory CalmAudioItem.fromJson(Map<String, dynamic> json) {
    final audioUrlObj = json['audiourl'];
    var url = '';
    if (audioUrlObj is Map<String, dynamic>) {
      url = (audioUrlObj['url'] ?? '').toString().trim();
    }
    final dur = json['duration'];
    var seconds = 0;
    if (dur is int) {
      seconds = dur;
    } else if (dur is num) {
      seconds = dur.round();
    }
    return CalmAudioItem(
      id: (json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      audioUrl: url,
      durationSeconds: seconds,
    );
  }
}
