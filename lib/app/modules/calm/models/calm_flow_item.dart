class CalmFlowItem {
  const CalmFlowItem({
    required this.id,
    required this.title,
    required this.description,
    required this.iconUrl,
    required this.duration,
  });

  final String id;
  final String title;
  final String description;
  final String iconUrl;
  final int duration;

  factory CalmFlowItem.fromJson(Map<String, dynamic> json) {
    final durationValue = json['duration'];
    int parsedDuration = 0;
    if (durationValue is int) {
      parsedDuration = durationValue;
    } else if (durationValue is num) {
      parsedDuration = durationValue.round();
    }

    final iconObj = json['icon'];
    String iconUrl = '';
    if (iconObj is Map<String, dynamic>) {
      iconUrl = (iconObj['url'] ?? '').toString();
    }

    return CalmFlowItem(
      id: (json['_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['desc'] ?? '').toString(),
      iconUrl: iconUrl,
      duration: parsedDuration,
    );
  }
}
