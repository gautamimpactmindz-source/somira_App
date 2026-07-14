class HomeJourneyItem {
  const HomeJourneyItem({
    required this.id,
    required this.title,
    required this.totalDays,
    required this.status,
    required this.isActive,
  });

  final String id;
  final String title;
  final int totalDays;
  final bool isActive;
  final bool status;

  factory HomeJourneyItem.fromJson(Map<String, dynamic> json) {
    final days = json['totalDays'];
    int parsedDays = 0;
    if (days is int) {
      parsedDays = days;
    } else if (days is num) {
      parsedDays = days.round();
    }

    return HomeJourneyItem(
      id: (json['_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      totalDays: parsedDays,
      isActive: json['is_active'] == true,
      status: json['status'] == true,
    );
  }
}
