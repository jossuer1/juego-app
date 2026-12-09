import 'dart:async';
import 'dart:math' show max;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'levels.dart';

enum ControlMode { tilt, touch, keyboard }

class GameProfile extends ChangeNotifier {
  GameProfile({this.storage});

  final SharedPreferencesAsync? storage;
  int unlocked = 0;
  final scores = List.filled(Challenge.values.length, 0);
  final stars = List.filled(Challenge.values.length, 0);
  ControlMode? savedControl;
  double musicVolume = .65;
  double effectsVolume = .8;
  bool muted = false;
  String? storageError;
  Future<void> _saving = Future.value();

  Future<void> load() async {
    final store = storage;
    if (store == null) return;
    try {
      unlocked = (await store.getInt('unlocked') ?? 0).clamp(
        0,
        scores.length - 1,
      );
      musicVolume = (await store.getDouble('music') ?? .65).clamp(0.0, 1.0);
      effectsVolume = (await store.getDouble('effects') ?? .8).clamp(0.0, 1.0);
      muted = await store.getBool('muted') ?? false;
      final saved = await store.getInt('control');
      if (saved != null && saved >= 0 && saved < ControlMode.values.length) {
        savedControl = ControlMode.values[saved];
      }
      for (var i = 0; i < scores.length; i++) {
        scores[i] = await store.getInt('score_$i') ?? 0;
        stars[i] = (await store.getInt('stars_$i') ?? 0).clamp(0, 3);
      }
    } catch (error) {
      storageError = 'No se pudo cargar el progreso local.';
      debugPrint('Progreso: $error');
    }
  }

  void settings({
    ControlMode? control,
    double? music,
    double? effects,
    bool? mute,
  }) {
    savedControl = control ?? savedControl;
    musicVolume = music ?? musicVolume;
    effectsVolume = effects ?? effectsVolume;
    muted = mute ?? muted;
    notifyListeners();
    final selected = savedControl?.index;
    final volumes = (musicVolume, effectsVolume, muted);
    _save((store) async {
      if (selected != null) await store.setInt('control', selected);
      await store.setDouble('music', volumes.$1);
      await store.setDouble('effects', volumes.$2);
      await store.setBool('muted', volumes.$3);
    });
  }

  int record(Challenge level, int score, int lives, int bonusGems) {
    final i = level.index;
    final earned = 1 + (lives == 3 ? 1 : 0) + (bonusGems > 0 ? 1 : 0);
    scores[i] = max(score, scores[i]);
    stars[i] = max(earned, stars[i]);
    unlocked = max(unlocked, (i + 1).clamp(0, scores.length - 1));
    final result = (scores[i], stars[i], unlocked);
    _save((store) async {
      await store.setInt('score_$i', result.$1);
      await store.setInt('stars_$i', result.$2);
      await store.setInt('unlocked', result.$3);
    });
    notifyListeners();
    return earned;
  }

  void _save(Future<void> Function(SharedPreferencesAsync) write) {
    final store = storage;
    if (store == null) return;
    _saving = _saving.then((_) => write(store)).catchError((Object error) {
      storageError = 'No se pudieron guardar los últimos cambios.';
      notifyListeners();
      debugPrint('Progreso: $error');
    });
  }
}

class GameAudio {
  GameAudio(this.profile, {bool enabled = false})
    : _music = enabled ? AudioPlayer() : null,
      _effect = enabled ? AudioPlayer() : null {
    profile.addListener(_applySettings);
  }

  final GameProfile profile;
  final AudioPlayer? _music;
  final AudioPlayer? _effect;
  Future<void> _musicQueue = Future.value();
  Future<void> _effectQueue = Future.value();
  String? _track;
  String? _loadedTrack;
  bool _paused = false;
  bool _foreground = true;
  bool get _audible => _foreground && !profile.muted;
  bool get _canPlayMusic => _audible && !_paused && profile.musicVolume > 0;

  void preload() {
    if (_music == null) return;
    unawaited(
      AudioCache.instance
          .loadAll([
            for (var i = 1; i <= 5; i++) 'audio/world_$i.wav',
            for (final effect in [
              'jump',
              'coin',
              'gem',
              'hurt',
              'mechanism',
              'win',
            ])
              'audio/$effect.wav',
          ])
          .then<void>((_) {})
          .catchError(_log),
    );
  }

  void level(Challenge? level) {
    _track = level == null ? null : 'audio/world_${level.index + 1}.wav';
    _updateMusic();
  }

  void pause(bool paused) {
    _paused = paused;
    _updateMusic();
    if (paused) _stopEffect();
  }

  void foreground(bool active) {
    _foreground = active;
    _updateMusic();
    if (!active) _stopEffect();
  }

  void _applySettings() {
    _updateMusic();
    if (profile.muted || profile.effectsVolume == 0) _stopEffect();
  }

  void _updateMusic() {
    final player = _music;
    if (player == null) return;
    _musicQueue = _musicQueue
        .then((_) async {
          final requested = _track;
          if (requested == null) {
            await player.stop();
            _loadedTrack = null;
            return;
          }
          if (!_canPlayMusic) {
            if (_loadedTrack != null) await player.pause();
            return;
          }
          await player.setVolume(profile.musicVolume);
          if (_loadedTrack == requested) {
            await player.resume();
          } else {
            await player.stop();
            await player.setReleaseMode(ReleaseMode.loop);
            await player.play(AssetSource(requested));
            _loadedTrack = requested;
          }
        })
        .catchError(_log);
  }

  void sound(String effect) {
    final player = _effect;
    if (player == null || !_audible || _paused || profile.effectsVolume == 0) {
      return;
    }
    _effectQueue = _effectQueue
        .then((_) async {
          if (!_audible || _paused || profile.effectsVolume == 0) return;
          await player.stop();
          await player.play(
            AssetSource('audio/$effect.wav'),
            volume: profile.effectsVolume,
          );
        })
        .catchError(_log);
  }

  void _stopEffect() {
    final player = _effect;
    if (player != null) {
      _effectQueue = _effectQueue.then((_) => player.stop()).catchError(_log);
    }
  }

  void dispose() {
    profile.removeListener(_applySettings);
    final music = _music;
    final effect = _effect;
    if (music != null) {
      unawaited(_musicQueue.then((_) => music.dispose()).catchError(_log));
    }
    if (effect != null) {
      unawaited(_effectQueue.then((_) => effect.dispose()).catchError(_log));
    }
  }

  static void _log(Object error) => debugPrint('Audio: $error');
}
