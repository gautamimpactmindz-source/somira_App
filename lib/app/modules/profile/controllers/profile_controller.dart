import 'package:get/get.dart';

import '../../../app.dart';
import '../../../shared/auth/auth_storage.dart';
import '../../../shared/auth/google_auth_service.dart';
import '../../../shared/services/alarm_session_cleanup.dart';
import '../../onboarding/controllers/onboarding_controller.dart';
import '../models/user_me.dart';
import '../services/logout_service.dart';
import '../services/user_me_service.dart';


class ProfileController extends GetxController {
  UserMe? user;
  bool loading = true;
  String? error;

  bool get isLoggedIn {
    final t = AuthStorage.instance.accessToken?.trim();
    return t != null && t.isNotEmpty;
  }

  bool get isSubscribed => AuthStorage.instance.isSubscribed;

  @override
void onInit() {
  super.onInit();
  print('ProfileController INIT');
  refreshUser();
}

@override
void onReady() {
  super.onReady();
  refreshUser(forceRefresh: true);
}

  Future<void> refreshUser({bool forceRefresh = false}) async {
    print('refreshUser called');
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      user = null;
      error = null;
      loading = false;
      update();
      return;
    }

    if (user == null || forceRefresh) {
      loading = true;
    }
    error = null;
    update();
    try {
      user = await UserMeService.instance.fetchMe(forceRefresh: forceRefresh);
      error = null;
       print('USER LOADED => ${user?.name}');
    } catch (e) {
       print('USER LOADED => ${user?.name}');
      user = null;
      error = e.toString();
    } finally {
      loading = false;
      update();
    }
  }

  String get displayName {
  if (!isLoggedIn) return 'Sign in';

  final n = user?.name?.trim() ?? '';

  if (loading) return 'Loading...';

  return n.isEmpty ? 'User' : n;
}

  /// Shown on the Morning tab; rebuild via [GetBuilder<ProfileController>] when `/me` loads.
  String get goodMorningGreetingLine {
    final n = user?.name?.trim() ?? '';
    if (n.isEmpty) return 'Good morning';
    return 'Good morning, $n';
  }

  /// Shown on the Night tab.
  String get goodEveningGreetingLine {
    final n = user?.name?.trim() ?? '';
    if (n.isEmpty) return 'Good evening';
    return 'Good evening, $n';
  }

  String get displayEmail {
    final e = user?.email.trim() ?? '';
    return e.isNotEmpty ? e : '';
  }

  String get displaySubtitle {
    if (!isLoggedIn) return '';
    final email = displayEmail;
    if (email.isNotEmpty) {
      return email;
    }
    return 'Your calm space';
  }

  /// Calls `/api/logout`, clears the session, and starts onboarding from screen 1.
  Future<void> logOut() async {
    final token = AuthStorage.instance.accessToken?.trim();
    if (token != null && token.isNotEmpty) {
      try {
        await LogoutService.instance.logout(token: token);
      } catch (_) {}
    }
    try {
      await GoogleAuthService.instance.signOut();
    } catch (_) {}
    await AlarmSessionCleanup.clearForLogout();
    await AuthStorage.instance.clear();
    UserMeService.instance.clearCache();
    user = null;
    error = null;
    loading = false;
    update();
    OnboardingController.disposeRegistered();
    Get.offAllNamed(AppRoutes.onboardingScreen1);
  }
}
