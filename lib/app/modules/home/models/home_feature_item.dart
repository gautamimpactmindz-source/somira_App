class HomeFeatureItem {
  const HomeFeatureItem({
    required this.id,
    required this.title,
    required this.description,
    required this.bgImageUrl,
    required this.isPremium,
  });

  final String id;
  final String title;
  final String description;
  final String bgImageUrl;
  final bool isPremium;

  factory HomeFeatureItem.fromJson(Map<String, dynamic> json) {
    final bg = json['bgImage'];
    String url = '';
    if (bg is Map<String, dynamic>) {
      url = (bg['url'] ?? '').toString();
    }

    return HomeFeatureItem(
      id: (json['_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['desc'] ?? '').toString(),
      bgImageUrl: url,
      isPremium: json['is_premium'] == true,
    );
  }
}
