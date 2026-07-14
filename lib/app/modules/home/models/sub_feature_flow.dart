class SubFeatureFlow {
  const SubFeatureFlow({
    required this.id,
    required this.title,
    required this.description,
    required this.duration,
    required this.iconUrl,
    required this.iconKey,
  });

  final String id;
  final String title;
  final String description;
  final int duration;
  final String iconUrl;
  final String iconKey;

  factory SubFeatureFlow.fromJson(Map<String, dynamic> json) {
    var duration = 0;
    final dv = json['duration'];
    if (dv is int) {
      duration = dv;
    } else if (dv is num) {
      duration = dv.round();
    }

    var iconUrl = '';
    var iconKey = '';
    final icon = json['icon'];
    if (icon is Map<String, dynamic>) {
      iconUrl = (icon['url'] ?? '').toString();
      iconKey = (icon['key'] ?? '').toString();
    }

    return SubFeatureFlow(
      id: (json['_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['desc'] ?? '').toString(),
      duration: duration,
      iconUrl: iconUrl,
      iconKey: iconKey,
    );
  }
}
