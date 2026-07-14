import 'package:get_storage/get_storage.dart';

/// Local cache of the API `updatedAt` timestamp from the last [completeday] call.
class JourneyCompletionStorage {
  JourneyCompletionStorage._();

  static final GetStorage _box = GetStorage();

  static String _key(String journeyId) =>
      'journey_last_completed_at_${journeyId.trim()}';

  static DateTime? readLastCompletedAt(String journeyId) {
    final id = journeyId.trim();
    if (id.isEmpty) return null;
    final raw = _box.read(_key(id));
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString().trim());
  }

  static Future<void> saveLastCompletedAt(
    String journeyId,
    DateTime updatedAt,
  ) async {
    final id = journeyId.trim();
    if (id.isEmpty) return;
    await _box.write(_key(id), updatedAt.toUtc().toIso8601String());
  }
}
