import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short UI feedback; plays are fire-and-forget and never throw to callers.
abstract final class SleepyUiSounds {
  static const String _uiTapAsset = 'sounds/ui_pop.mp3';
  static const String _achievementPopAsset = 'sounds/achievement_pop.mp3';

  static final AudioPlayer _player = AudioPlayer();

  static AudioContext? _uiAudioContext;

  /// One chain so tap + achievement never fight for the same native player.
  static Future<void> _fxChain = Future<void>.value();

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
        await _player.setAudioContext(_uiAudioContext!);
      } else {
        _uiAudioContext = null;
      }

      await _player.setPlayerMode(PlayerMode.mediaPlayer);
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setVolume(1);
    } catch (e, st) {
      debugPrint('SleepyUiSounds._configurePlayback failed: $e');
      debugPrint('$st');
    }
  }

  static void playClick() {
    if (!_enabled) return;
    _fxChain = _fxChain.then((_) => _playAsset(_uiTapAsset));
  }

  static void playAchievement() {
    if (!_enabled) return;
    _fxChain = _fxChain.then((_) => _playAsset(_achievementPopAsset));
  }

  static Future<void> _playAsset(String assetPath, {double volume = 1}) async {
    try {
      await _ensurePlaybackReady();
      await _player.stop();
      await _player.play(AssetSource(assetPath), volume: volume);
    } catch (e, st) {
      debugPrint('SleepyUiSounds._playAsset failed ($assetPath): $e');
      debugPrint('$st');
    }
  }
}
