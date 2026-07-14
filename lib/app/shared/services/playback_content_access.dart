/// Identifies content that stays free for guests and logged-in freemium users.
class PlaybackContentAccess {
  PlaybackContentAccess._();

  static bool isOceanSound(String? name) {
    final normalized = name?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) return false;
    return normalized.contains('ocean');
  }

  /// Free calm flows: Breathing Timer, Grounding Exercise, one short guided meditation.
  static bool isFreeCalmFlowTitle(String title) {
    final normalized = title.trim().toLowerCase();
    switch (normalized) {
      case 'breathing timer':
      case 'grounding exercise':
      case '3-minute reset':
      case '3 min reset':
      case 'three-minute reset':
        return true;
    }
    if (normalized.contains('short guided meditation')) {
      return true;
    }
    return false;
  }
}
