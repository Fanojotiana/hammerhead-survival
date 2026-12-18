import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

import 'storage_service.dart';

/// Effets sonores du jeu (fichiers dans `assets/audio/`).
enum GameSound {
  bite('sfx_bite.wav', 0.8, 4),
  eat('sfx_eat.wav', 0.9, 4),
  golden('sfx_golden.wav', 1.0, 2),
  hurt('sfx_hurt.wav', 1.0, 2),
  sprint('sfx_sprint.wav', 0.6, 2),
  danger('sfx_danger.wav', 0.8, 2),
  phase('sfx_phase.wav', 0.7, 1),
  tick('sfx_tick.wav', 0.7, 2),
  go('sfx_go.wav', 0.8, 1),
  button('sfx_button.wav', 0.6, 3),
  gameOver('sfx_gameover.wav', 1.0, 1),
  victory('sfx_victory.wav', 1.0, 1);

  const GameSound(this.file, this.gain, this.maxPlayers);

  final String file;
  final double gain;
  final int maxPlayers;
}

/// Service audio global (singleton) : musique d'ambiance en boucle + effets.
///
/// Toutes les méthodes sont sûres à appeler même si l'audio n'est pas
/// disponible (tests, plateforme non supportée) : elles ne font alors rien.
class AudioService {
  AudioService._();
  static final AudioService _instance = AudioService._();
  factory AudioService() => _instance;

  static const String _bgmFile = 'bgm_ocean.wav';

  final StorageService _storage = StorageService();
  final Map<GameSound, AudioPool> _pools = {};
  AudioPlayer? _bgm;
  AppLifecycleListener? _lifecycle;

  bool _initialized = false;
  bool _ready = false;
  bool _isMuted = false;
  bool _bgmWanted = false;
  bool _ducked = false;
  bool _inBackground = false;
  double _bgmVolume = 0.5;
  double _sfxVolume = 0.7;

  bool get isMuted => _isMuted;
  bool get isReady => _ready;
  double get bgmVolume => _bgmVolume;
  double get sfxVolume => _sfxVolume;

  /// Charge les réglages et précharge tous les sons.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _storage.initialize();
    _bgmVolume = _storage.getBGMVolume();
    _sfxVolume = _storage.getSFXVolume();
    _isMuted = _storage.getIsMuted();

    try {
      // Les sons se mélangent entre eux et ne coupent pas la musique.
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            usageType: AndroidUsageType.game,
            contentType: AndroidContentType.sonification,
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
        ),
      );

      final bgm = AudioPlayer(playerId: 'bgm');
      await bgm.setReleaseMode(ReleaseMode.loop);
      await bgm.setSource(AssetSource('audio/$_bgmFile'));
      _bgm = bgm;

      await Future.wait(
        GameSound.values.map((s) async {
          _pools[s] = await AudioPool.create(
            source: AssetSource('audio/${s.file}'),
            maxPlayers: s.maxPlayers,
          );
        }),
      );

      _ready = true;
      _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
      if (_bgmWanted) await _applyBgm();
    } catch (e) {
      _ready = false;
      debugPrint('AudioService indisponible : $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Effets
  // ---------------------------------------------------------------------------

  void play(GameSound sound) {
    if (!_ready || _isMuted || _sfxVolume <= 0) return;
    final pool = _pools[sound];
    if (pool == null) return;
    // Sur le web, la musique ne peut démarrer qu'après une interaction.
    if (_bgmWanted && _bgm?.state != PlayerState.playing) {
      unawaited(_applyBgm());
    }
    unawaited(
      pool
          .start(volume: (_sfxVolume * sound.gain).clamp(0.0, 1.0))
          .then<void>(
            (_) {},
            onError: (Object e) => debugPrint('SFX $sound : $e'),
          ),
    );
  }

  // ---------------------------------------------------------------------------
  // Musique
  // ---------------------------------------------------------------------------

  Future<void> playBgm() async {
    _bgmWanted = true;
    await _applyBgm();
  }

  Future<void> stopBgm() async {
    _bgmWanted = false;
    await _applyBgm();
  }

  /// Baisse la musique (pause, écran de fin).
  Future<void> setDucked(bool ducked) async {
    _ducked = ducked;
    await _applyBgm();
  }

  Future<void> _applyBgm() async {
    final bgm = _bgm;
    if (!_ready || bgm == null) return;
    try {
      final shouldPlay =
          _bgmWanted && !_isMuted && !_inBackground && _bgmVolume > 0;
      if (shouldPlay) {
        await bgm.setVolume(_bgmVolume * (_ducked ? 0.35 : 1.0));
        if (bgm.state != PlayerState.playing) await bgm.resume();
      } else if (bgm.state == PlayerState.playing) {
        await bgm.pause();
      }
    } catch (e) {
      debugPrint('BGM : $e');
    }
  }

  void _onLifecycle(AppLifecycleState state) {
    final background =
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    if (background == _inBackground) return;
    _inBackground = background;
    unawaited(_applyBgm());
  }

  // ---------------------------------------------------------------------------
  // Réglages (appliqués immédiatement et sauvegardés)
  // ---------------------------------------------------------------------------

  Future<void> setBgmVolume(double volume) async {
    _bgmVolume = volume.clamp(0.0, 1.0);
    await _applyBgm();
    await _storage.setBGMVolume(_bgmVolume);
  }

  Future<void> setSfxVolume(double volume) async {
    _sfxVolume = volume.clamp(0.0, 1.0);
    await _storage.setSFXVolume(_sfxVolume);
  }

  Future<void> setMuted(bool muted) async {
    _isMuted = muted;
    await _applyBgm();
    await _storage.setIsMuted(muted);
  }

  Future<void> toggleMute() => setMuted(!_isMuted);

  /// Recharge les réglages depuis le stockage (après « effacer les données »).
  Future<void> reloadSettings() async {
    await _storage.initialize();
    _bgmVolume = _storage.getBGMVolume();
    _sfxVolume = _storage.getSFXVolume();
    _isMuted = _storage.getIsMuted();
    await _applyBgm();
  }

  Future<void> dispose() async {
    _lifecycle?.dispose();
    await _bgm?.dispose();
    for (final p in _pools.values) {
      await p.dispose();
    }
    _pools.clear();
    _ready = false;
    _initialized = false;
  }
}
