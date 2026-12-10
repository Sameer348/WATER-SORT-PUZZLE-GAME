import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../storage/settings_repository.dart';

/// Every sound in the game. All files are bundled in assets/audio and were
/// synthesised by tool/generate_audio.dart (original, licence-free).
enum Sfx {
  select('select.wav', 0.7),
  tap('tap.wav', 0.5),
  pour('pour.wav', 0.55),
  fill('fill.wav', 0.45),
  complete('complete.wav', 0.7),
  reveal('reveal.wav', 0.6),
  invalid('invalid.wav', 0.6),
  win('win.wav', 0.8);

  const Sfx(this.file, this.volume);
  final String file;
  final double volume;
}

/// Plays sound effects and background music from local assets only.
///
/// Uses the iOS *ambient* audio session category: game audio mixes with the
/// player's own music/podcasts instead of interrupting it, and respects the
/// silent switch. Any audio failure is swallowed – sound must never break
/// gameplay.
class AudioManager {
  AudioManager(this.settings, {this.enabled = true}) {
    settings.addListener(_onSettings);
  }

  /// A silent manager for tests (no platform channels touched).
  AudioManager.silent(this.settings) : enabled = false;

  final SettingsRepository settings;
  final bool enabled;

  static const _voices = 3;
  final Map<Sfx, List<AudioPlayer>> _pool = {};
  final Map<Sfx, int> _next = {};
  AudioPlayer? _music;
  bool _musicWanted = false;
  bool _appActive = true;
  bool _initialised = false;

  Future<void> init() async {
    if (!enabled || _initialised) return;
    _initialised = true;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
          android: const AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
      for (final s in Sfx.values) {
        final players = <AudioPlayer>[];
        for (var i = 0; i < _voices; i++) {
          final p = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
          await p.setSource(AssetSource('audio/${s.file}'));
          await p.setVolume(s.volume);
          players.add(p);
        }
        _pool[s] = players;
        _next[s] = 0;
      }
    } catch (e) {
      debugPrint('Audio init failed: $e');
    }
  }

  void play(Sfx s) {
    if (!enabled || !settings.sound || !_appActive) return;
    final players = _pool[s];
    if (players == null) return;
    final i = _next[s]!;
    _next[s] = (i + 1) % players.length;
    final p = players[i];
    () async {
      try {
        await p.stop();
        await p.seek(Duration.zero);
        await p.resume();
      } catch (_) {}
    }();
  }

  /// Starts the background music if it is enabled in settings.
  Future<void> startMusic() async {
    _musicWanted = true;
    await _applyMusic();
  }

  Future<void> _applyMusic() async {
    if (!enabled) return;
    try {
      final shouldPlay = _musicWanted && settings.music && _appActive;
      if (shouldPlay) {
        if (_music == null) {
          final m = AudioPlayer();
          await m.setReleaseMode(ReleaseMode.loop);
          await m.setVolume(0.32);
          await m.setSource(AssetSource('audio/music.m4a'));
          _music = m;
        }
        if (_music!.state != PlayerState.playing) await _music!.resume();
      } else {
        await _music?.pause();
      }
    } catch (e) {
      debugPrint('Music failed: $e');
    }
  }

  /// Called from the app lifecycle observer.
  void setAppActive(bool active) {
    _appActive = active;
    _applyMusic();
  }

  void _onSettings() => _applyMusic();

  Future<void> dispose() async {
    settings.removeListener(_onSettings);
    for (final ps in _pool.values) {
      for (final p in ps) {
        await p.dispose();
      }
    }
    await _music?.dispose();
  }
}
