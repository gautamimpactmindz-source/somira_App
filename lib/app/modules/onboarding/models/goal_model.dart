import 'onboarding_need.dart';

class GoalIconModel {
  const GoalIconModel({required this.url, required this.key});

  final String url;
  final String key;

  factory GoalIconModel.fromJson(Map<String, dynamic> json) {
    return GoalIconModel(
      url: json['url'] as String? ?? '',
      key: json['key'] as String? ?? '',
    );
  }
}

class GoalModel {
  const GoalModel({
    required this.id,
    required this.title,
    required this.icon,
    required this.isActive,
    required this.status,
  });

  final String id;
  final String title;
  final GoalIconModel icon;
  final bool isActive;
  final bool status;

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    final iconRaw = json['icon'];
    return GoalModel(
      id: json['_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      icon: iconRaw is Map<String, dynamic>
          ? GoalIconModel.fromJson(iconRaw)
          : const GoalIconModel(url: '', key: ''),
      isActive: json['is_active'] as bool? ?? true,
      status: json['status'] as bool? ?? true,
    );
  }

  /// Maps known API titles to theme / flow behavior.
  OnboardingNeed toOnboardingNeed() {
    final normalized = title.trim().toLowerCase();
    const map = {
      'sleep deeply tonight': OnboardingNeed.sleepDeeplyTonight,
      'feel calm & steady': OnboardingNeed.feelCalmAndSteady,
      'clear my mind': OnboardingNeed.clearMyMind,
    };
    return map[normalized] ?? OnboardingNeed.feelCalmAndSteady;
  }
}
