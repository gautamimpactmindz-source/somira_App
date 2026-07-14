import 'package:get_storage/get_storage.dart';

import '../models/onboarding_need.dart';

/// Persists onboarding preference locally for guest users and offline fallback.
class UserPreferenceStorage {
  UserPreferenceStorage._();

  static const _choiceIdKey = 'local_onboarding_choice_id';
  static const _needKey = 'local_onboarding_need';

  static final GetStorage _box = GetStorage();

  static String? readChoiceId() {
    final value = _box.read(_choiceIdKey);
    if (value == null) return null;
    final trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static OnboardingNeed? readNeed() {
    final value = _box.read(_needKey);
    if (value == null) return null;
    final name = value.toString().trim();
    if (name.isEmpty) return null;
    for (final need in OnboardingNeed.values) {
      if (need.name == name) return need;
    }
    return null;
  }

  static Future<void> save({
    required String choiceId,
    required OnboardingNeed need,
  }) async {
    final trimmed = choiceId.trim();
    if (trimmed.isEmpty) return;
    await _box.write(_choiceIdKey, trimmed);
    await _box.write(_needKey, need.name);
  }

  static Future<void> clear() async {
    await _box.remove(_choiceIdKey);
    await _box.remove(_needKey);
  }
}
