import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../../../shared/services/app_audio_shutdown_service.dart';

/// Plays all sleep tracks sequentially, looping the full catalog continuously.
class SleepSessionPlayback {
  SleepSessionPlayback({this.onStateChanged});

  final VoidCallback? onStateChanged;

  AudioPlayer _player = AppAudioShutdownService.trackPlayer();

  StreamSubscription<PlayerState>? _stateSub;

  List<AudioSource> _sources = const [];
  bool _prepared = false;
  bool _disposed = false;

  bool get isPlaying => !_disposed && _player.playing;
  bool get isPrepared => _prepared && !_disposed;

  void _notify() => onStateChanged?.call();

  Future<void> _enableSkipSilence(AudioPlayer player) async {
    try {
      await player.setSkipSilenceEnabled(true);
    } catch (_) {}
  }

  bool _isPlayerAlreadyExistsError(Object error) {
    if (error is! PlatformException) return false;
    final message = error.message?.toLowerCase() ?? '';
    return message.contains('already exists');
  }

  Future<void> _recreatePlayer() async {
    _stateSub?.cancel();
    _stateSub = null;
    AppAudioShutdownService.untrackPlayer(_player);
    try {
      await _player.dispose();
    } catch (_) {}
    _player = AppAudioShutdownService.trackPlayer();
    bindStateListener();
  }

  Future<void> start(List<AudioSource> sources, {bool retried = false}) async {
    if (_disposed) return;
    if (sources.isEmpty) {
      throw StateError('Sleep session requires at least one audio source.');
    }

    try {
      await stop();
      _sources = List<AudioSource>.from(sources);
      _prepared = true;

      await _enableSkipSilence(_player);
      final playlist = ConcatenatingAudioSource(
        useLazyPreparation: true,
        children: _sources,
      );
      await _player.setAudioSource(playlist, preload: true);
      await _player.setLoopMode(LoopMode.all);
      unawaited(_player.play());
      if (kDebugMode) {
        debugPrint(
          '[SleepSessionPlayback] playlist started with ${_sources.length} '
          'tracks (sequential + LoopMode.all)',
        );
      }
      _notify();
    } catch (e) {
      _prepared = false;
      if (!retried && _isPlayerAlreadyExistsError(e)) {
        await _recreatePlayer();
        return start(sources, retried: true);
      }
      rethrow;
    }
  }

  Future<void> pause() async {
    if (_disposed) return;
    try {
      await _player.pause();
    } catch (_) {}
    _notify();
  }

  Future<void> resume() async {
    if (_disposed || !_prepared || _sources.isEmpty) return;
    try {
      if (_player.playing) return;
      await _player.setLoopMode(LoopMode.all);
      unawaited(_player.play());
    } catch (_) {}
    _notify();
  }

  Future<void> stop() async {
    if (_disposed) return;
    _prepared = false;
    _sources = const [];
    try {
      await _player.stop();
      await _player.setLoopMode(LoopMode.off);
    } catch (_) {}
    _notify();
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    _stateSub?.cancel();
    _stateSub = null;
    try {
      await _player.dispose();
    } catch (_) {}
    AppAudioShutdownService.untrackPlayer(_player);
  }

  void bindStateListener() {
    if (_disposed) return;
    _stateSub ??= _player.playerStateStream.listen((_) => _notify());
  }
}
