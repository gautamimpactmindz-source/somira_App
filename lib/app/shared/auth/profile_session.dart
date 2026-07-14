import 'package:get/get.dart';

import '../../modules/profile/controllers/profile_controller.dart';
import 'auth_storage.dart';

/// Registers [ProfileController] while the user has a token so Discover / Morning /
/// Night / Home can read their name before the Profile tab is opened.
void ensureProfileControllerIfLoggedIn() {
  final token = AuthStorage.instance.accessToken?.trim();
  if (token == null || token.isEmpty) return;
  if (!Get.isRegistered<ProfileController>()) {
    Get.put(ProfileController(), permanent: true);
  }
}
