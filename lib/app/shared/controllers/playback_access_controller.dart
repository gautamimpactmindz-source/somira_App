import 'package:get/get.dart';

import '../auth/auth_storage.dart';
import '../services/playback_access_gate.dart';

/// Rebuilds UI when guest or playback freemium state changes.
class PlaybackAccessController extends GetxController {
  bool get shouldApplyGuestLocks => PlaybackAccessGate.shouldApplyGuestLocks;

  bool get shouldApplyFreemiumLocks => PlaybackAccessGate.shouldApplyFreemiumLocks;

  bool get shouldShowContentLocks => PlaybackAccessGate.shouldShowContentLocks;

  bool get hasFullAccess => PlaybackAccessGate.hasFullAccess;

  bool isPlaybackRestricted() => AuthStorage.instance.isPlaybackRestricted;
}
