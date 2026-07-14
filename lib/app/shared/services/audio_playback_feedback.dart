import '../widgets/app_bottom_nav_bar.dart';
import 'app_feedback.dart';

/// User-facing copy when audio is not ready yet (instead of "playback error").
abstract final class AudioPlaybackFeedback {
  static const popupTitle = 'Sound';
  static const loadingSoundMessage = 'Loading sound…';
  static const loadingSoundDuration = Duration(seconds: 3);

  static void dismissIfOpen() => AppFeedback.dismissIfOpen();

  static void showLoadingSoundSnackbar({bool enabled = true}) {
    if (!enabled) return;
    AppFeedback.showTransientMessage(
      title: popupTitle,
      message: loadingSoundMessage,
      duration: loadingSoundDuration,
    );
  }

  static void showLoadingSoundSnackbarUnlessCalmTab(AppBottomTab tab) {
    showLoadingSoundSnackbar(enabled: tab != AppBottomTab.calm);
  }
}
