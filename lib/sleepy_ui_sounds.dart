import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short UI feedback; plays are fire-and-forget and never throw to callers.
abstract final class SleepyUiSounds {
  /// Achievement uses one [AudioPlayer]; UI clicks use [AudioPool] (short, rapid taps).
  static final AudioPlayer _achievementPlayer = AudioPlayer();

  static AudioContext? _uiAudioContext;

  static Future<AudioPool>? _clickPoolFuture;

  /// Serialize achievement plays only (single stream).
  static Future<void> _achievementChain = Future<void>.value();

  /// Master switch from Settings (persisted). Default on.
  static bool _enabled = true;

  static Future<void>? _readyFuture;

  static bool get soundsEnabled => _enabled;

  static void setSoundsEnabled(bool value) {
    _enabled = value;
  }

  static Future<void> _ensurePlaybackReady() async {
    _readyFuture ??= _configurePlayback();
    await _readyFuture!;
  }

  static Future<void> _configurePlayback() async {
    try {
      await AudioPlayer.global.ensureInitialized();

      if (!kIsWeb) {
        _uiAudioContext = AudioContext(
          android: const AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
          iOS: AudioContextIOS(
            options: {AVAudioSessionOptions.mixWithOthers},
          ),
        );
        await AudioPlayer.global.setAudioContext(_uiAudioContext!);
        await _achievementPlayer.setAudioContext(_uiAudioContext!);
      } else {
        _uiAudioContext = null;
      }

      await _achievementPlayer.setPlayerMode(PlayerMode.mediaPlayer);
      await _achievementPlayer.setReleaseMode(ReleaseMode.stop);
      await _achievementPlayer.setVolume(1);
    } catch (e, st) {
      debugPrint('SleepyUiSounds._configurePlayback failed: $e');
      debugPrint('$st');
    }
  }

  static Future<AudioPool> _ensureClickPool() async {
    _clickPoolFuture ??= AudioPool.create(
      source: AssetSource('sounds/ui_click.mp3'),
      maxPlayers: 8,
      minPlayers: 2,
      playerMode: PlayerMode.lowLatency,
      audioContext: _uiAudioContext,
    );
    return _clickPoolFuture!;
  }

  static void playClick() {
    if (!_enabled) return;
    unawaited(_playClickOnce());
  }

  static void playAchievement() {
    if (!_enabled) return;
    _achievementChain = _achievementChain.then((_) => _playAchievementOnce());
  }

  static Future<void> _playClickOnce() async {
    try {
      await _ensurePlaybackReady();
      final pool = await _ensureClickPool();
      await pool.start(volume: 1);
    } catch (e, st) {
      debugPrint('SleepyUiSounds.playClick failed: $e');
      debugPrint('$st');
    }
  }

  static Future<void> _playAchievementOnce() async {
    try {
      await _ensurePlaybackReady();
      await _achievementPlayer.stop();
      await _achievementPlayer.play(AssetSource('sounds/achievement_pop.mp3'));
    } catch (e, st) {
      debugPrint('SleepyUiSounds.playAchievement failed: $e');
      debugPrint('$st');
    }
  }
}
