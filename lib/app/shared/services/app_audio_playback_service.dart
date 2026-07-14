import 'package:just_audio/just_audio.dart';

import 'app_audio_shutdown_service.dart';

/// Shared audio playback utility for all modules (calm/sleep/morning/...).
class AppAudioPlaybackService {
  AppAudioPlaybackService() : _player = AppAudioShutdownService.trackPlayer() {
    // Helps hide tiny encoded silences at loop boundaries when supported.
    _enableSkipSilence();
  }

  final AudioPlayer _player;
  String? _loadedUrl;
  static AppAudioPlaybackService? _activeService;

  bool get isPlaying => _player.playing;
  PlayerState get playerState => _player.playerState;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  Future<void> _enableSkipSilence() async {
    try {
      await _player.setSkipSilenceEnabled(true);
    } catch (_) {}
  }

  Future<void> _claimActivePlayback() async {
    if (!identical(_activeService, this)) {
      try {
        await _activeService?.stop();
      } catch (_) {}
    }
    _activeService = this;
  }

  Future<void> _waitUntilReady() async {
    if (_player.processingState == ProcessingState.ready ||
        _player.processingState == ProcessingState.completed) {
      return;
    }
    await _player.processingStateStream.firstWhere(
      (state) =>
          state == ProcessingState.ready ||
          state == ProcessingState.completed,
    );
  }

  /// Loads [url] and waits until the decoder is ready without starting playback.
  Future<void> prepareUrl(String url, {LoopMode loopMode = LoopMode.off}) async {
    await _claimActivePlayback();
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      throw Exception('Missing audio URL.');
    }
    if (_loadedUrl != trimmed) {
      await _player.setUrl(trimmed);
      _loadedUrl = trimmed;
    }
    await _player.setLoopMode(loopMode);
    await _waitUntilReady();
  }

  /// Starts playback for the URL prepared via [prepareUrl].
  Future<void> startPrepared() async {
    await _claimActivePlayback();
    await _player.seek(Duration.zero);
    await _player.play();
  }

  /// Loads [url] only when source changes, then starts playback.
  Future<void> playUrl(String url, {LoopMode loopMode = LoopMode.off}) async {
    await prepareUrl(url, loopMode: loopMode);
    await startPrepared();
  }

  Future<void> resume() async => _player.play();
  Future<void> pause() async => _player.pause();
  Future<void> stop() async => _player.stop();

  static Future<void> stopActivePlayback() async {
    try {
      await _activeService?.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    if (identical(_activeService, this)) {
      _activeService = null;
    }
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _player.dispose();
    } catch (_) {}
    AppAudioShutdownService.untrackPlayer(_player);
  }
}
