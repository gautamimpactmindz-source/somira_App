import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../shared/config/api_config.dart';
import '../models/night_audio_item.dart';

class NightAudioService {
  NightAudioService._();
  static final NightAudioService instance = NightAudioService._();

  static const _baseUrl = ApiConfig.apiBaseUrl;

  List<NightAudioItem>? _cache;
  Future<List<NightAudioItem>>? _inFlight;
  Future<Directory>? _audioCacheDirInFlight;

  void warmCache() {
    fetchNightAudio(forceRefresh: false);
  }

  Future<List<NightAudioItem>> fetchNightAudio({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) {
      _cache = null;
      _inFlight = null;
    }
    if (_cache != null) {
      return List<NightAudioItem>.from(_cache!);
    }
    _inFlight ??= _fetchFromNetwork();
    try {
      final list = await _inFlight!;
      _cache = list;
      return List<NightAudioItem>.from(list);
    } catch (_) {
      _inFlight = null;
      rethrow;
    } finally {
      _inFlight = null;
    }
  }

  Future<List<NightAudioItem>> _fetchFromNetwork() async {
    final uri = Uri.parse('$_baseUrl/nightaudio');
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load night audio (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid night audio response.');
    }

    if (decoded['status'] != true) {
      final msg =
          decoded['message']?.toString() ?? 'Failed to load night audio.';
      throw Exception(msg);
    }

    final rawList = decoded['data'];
    if (rawList is! List<dynamic>) {
      return [];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(NightAudioItem.fromJson)
        .where(
          (a) =>
              a.name.isNotEmpty &&
              a.audioUrl.isNotEmpty &&
              a.isActive &&
              a.status,
        )
        .toList();
  }

  Future<String> resolvePlayablePathOrUrl({
    required String id,
    required String remoteUrl,
  }) async {
    final local = await _downloadAndCacheAudioIfNeeded(
      id: id,
      remoteUrl: remoteUrl,
    );
    return local ?? remoteUrl;
  }

  /// Night sounds in selection-screen order; [startSoundId] rotates to front.
  Future<List<NightAudioItem>> orderedSleepSessionItems({
    String? startSoundId,
  }) async {
    final items = await fetchNightAudio();
    if (items.isEmpty) return [];

    var ordered = List<NightAudioItem>.from(items);
    final startId = startSoundId?.trim();
    if (startId != null && startId.isNotEmpty) {
      final startIndex = ordered.indexWhere((e) => e.id == startId);
      if (startIndex > 0) {
        ordered = [
          ...ordered.sublist(startIndex),
          ...ordered.sublist(0, startIndex),
        ];
      }
    }
    return ordered;
  }

  /// Downloads if needed and returns a local file path (never a remote stream URL).
  Future<String?> resolveLocalPlayablePath({
    required String id,
    required String remoteUrl,
  }) async {
    final cached = await _cachedPlayablePathIfExists(
      id: id,
      remoteUrl: remoteUrl,
    );
    if (cached != null) return cached;

    final downloaded = await _downloadAndCacheAudioIfNeeded(
      id: id,
      remoteUrl: remoteUrl,
    );
    if (downloaded != null && downloaded.isNotEmpty) {
      return downloaded;
    }
    return null;
  }

  /// Local file preferred; falls back to streaming URL if cache is not ready.
  /// Cached file when available; otherwise stream URL (no blocking download).
  Future<AudioSource?> audioSourceForSleepPlayback(NightAudioItem item) async {
    try {
      final cached = await _cachedPlayablePathIfExists(
        id: item.id,
        remoteUrl: item.audioUrl,
      );
      if (cached != null && cached.isNotEmpty) {
        return AudioSource.file(cached);
      }

      final url = item.audioUrl.trim();
      if (url.isNotEmpty) {
        return AudioSource.uri(Uri.parse(url));
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[NightAudioService] skip "${item.name}" for sleep playlist: $e',
        );
      }
    }
    return null;
  }

  Future<AudioSource?> audioSourceForSleepItem(NightAudioItem item) async {
    try {
      final localPath = await resolveLocalPlayablePath(
        id: item.id,
        remoteUrl: item.audioUrl,
      );
      if (localPath != null && localPath.isNotEmpty) {
        return AudioSource.file(localPath);
      }

      final url = item.audioUrl.trim();
      if (url.isNotEmpty) {
        return AudioSource.uri(Uri.parse(url));
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[NightAudioService] skip "${item.name}" for sleep playlist: $e',
        );
      }
    }
    return null;
  }

  /// Caches sleep tracks on disk (no playback). [trackCount] null = entire catalog.
  Future<void> prewarmSleepSessionCache({
    String? startSoundId,
    int? trackCount,
  }) async {
    try {
      final items = await orderedSleepSessionItems(startSoundId: startSoundId);
      if (items.isEmpty) return;
      final target = trackCount == null
          ? items
          : items.take(trackCount.clamp(0, items.length));
      for (final item in target) {
        try {
          await resolveLocalPlayablePath(
            id: item.id,
            remoteUrl: item.audioUrl,
          );
        } catch (_) {}
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
    } catch (_) {}
  }

  /// All [items] in order for sequential looping sleep playback.
  Future<List<AudioSource>> buildSleepSessionSources({
    required List<NightAudioItem> items,
  }) async {
    if (items.isEmpty) return const [];

    final sources = <AudioSource>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      AudioSource? source;
      if (i == 0) {
        source = await audioSourceForSleepItem(item);
      }
      source ??= await audioSourceForSleepPlayback(item);
      if (source != null) sources.add(source);
    }

    if (kDebugMode) {
      final names = items.take(sources.length).map((e) => e.name).join(', ');
      debugPrint(
        '[NightAudioService] sleep playlist ${sources.length}/${items.length} '
        'tracks: $names',
      );
    }
    return sources;
  }

  Future<String?> _cachedPlayablePathIfExists({
    required String id,
    required String remoteUrl,
  }) async {
    final uri = Uri.tryParse(remoteUrl);
    if (uri == null || !uri.hasScheme) return null;
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return null;

    try {
      final cacheDir = await _audioCacheDirectory();
      final ext = _safeAudioExtension(uri.path);
      final file = File('${cacheDir.path}/${_safeFileName(id)}$ext');
      if (await file.exists() && await file.length() > 0) {
        return file.path;
      }
    } catch (_) {}
    return null;
  }

  Future<String?> _downloadAndCacheAudioIfNeeded({
    required String id,
    required String remoteUrl,
  }) async {
    final uri = Uri.tryParse(remoteUrl);
    if (uri == null || !uri.hasScheme) return null;
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return null;

    try {
      final cacheDir = await _audioCacheDirectory();
      final ext = _safeAudioExtension(uri.path);
      final file = File('${cacheDir.path}/${_safeFileName(id)}$ext');
      if (await file.exists() && await file.length() > 0) {
        return file.path;
      }

      final response = await http
          .get(uri, headers: const {'Accept': '*/*'})
          .timeout(const Duration(seconds: 25));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      if (response.bodyBytes.isEmpty) return null;
      await file.writeAsBytes(response.bodyBytes, flush: true);
      return file.path;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[NightAudioService] local cache failed: $e');
      }
      return null;
    }
  }

  Future<Directory> _audioCacheDirectory() async {
    _audioCacheDirInFlight ??= () async {
      final base = await getApplicationSupportDirectory();
      final dir = Directory('${base.path}/sleep_sounds');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }();
    return _audioCacheDirInFlight!;
  }

  String _safeFileName(String input) {
    final trimmed = input.trim();
    final normalized = trimmed.isEmpty ? 'sleep_sound' : trimmed;
    return normalized.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  }

  String _safeAudioExtension(String path) {
    final dot = path.lastIndexOf('.');
    if (dot <= 0 || dot >= path.length - 1) return '.audio';
    final ext = path.substring(dot).toLowerCase();
    const allowed = {'.mp3', '.wav', '.m4a', '.aac', '.ogg', '.flac'};
    return allowed.contains(ext) ? ext : '.audio';
  }
}
