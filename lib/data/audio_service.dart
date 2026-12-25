import 'dart:async';
import 'dart:math';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

/// Temporary tracks from the original game: they must be replaced before the
/// app is published. They were made from the MIDI files in `art/music`.
enum MusicTrack {
  title('titlescreen.m4a'),
  pondA('music0.m4a'),
  pondB('music2.m4a'),
  levelComplete('clear.m4a', loops: false),
  gameComplete('gamecomplete.m4a', loops: false);

  const MusicTrack(this.file, {this.loops = true});

  final String file;
  final bool loops;
}

enum SoundEffect {
  croak(['cra.wav']),
  splat(['splat.wav']),
  jump(['flop0.wav', 'flop1.wav', 'flop2.wav', 'flop3.wav']);

  const SoundEffect(this.files);

  /// Variants, one of which is picked at random.
  final List<String> files;
}

abstract interface class AudioService {
  Future<void> playMusic(MusicTrack track);
  Future<void> stopMusic();
  Future<void> pauseMusic();
  Future<void> resumeMusic();
  Future<void> playEffect(SoundEffect effect);
}

class FlameAudioService implements AudioService {
  FlameAudioService._(this._queue);

  static const _volume = 0.2;

  /// Loads in the background, so that the app does not wait for sound.
  factory FlameAudioService.start() {
    final unlocked = kIsWeb ? _firstInteraction() : Future<void>.value();
    final service = FlameAudioService._(unlocked);
    unawaited(unlocked.then((_) => service._load()));
    return service;
  }

  /// Browsers block sound until the player clicks, taps or presses a key.
  static Future<void> _firstInteraction() {
    final done = Completer<void>();
    final pointers = GestureBinding.instance.pointerRouter;
    final keyboard = HardwareKeyboard.instance;
    late final PointerRoute onPointer;
    late final KeyEventCallback onKey;
    void finish() {
      pointers.removeGlobalRoute(onPointer);
      keyboard.removeHandler(onKey);
      done.complete();
    }

    // On touch screens, only the end of a touch counts.
    onPointer = (event) {
      if (event is PointerUpEvent) finish();
    };
    onKey = (_) {
      finish();
      return false;
    };
    pointers.addGlobalRoute(onPointer);
    keyboard.addHandler(onKey);
    return done.future;
  }

  /// The title music is requested before this, so it does not have to wait.
  Future<void> _load() async {
    await _loadEffects();
    // On the web, tracks are only downloaded when they are needed.
    if (!kIsWeb) MusicTrack.values.forEach(_preload);
  }

  Future<void> _loadEffects() async {
    for (final file in SoundEffect.values.expand((e) => e.files)) {
      try {
        _pools[file] = await FlameAudio.createPool(file, maxPlayers: 2);
      } on Object catch (e) {
        debugPrint('Cannot load $file: $e');
      }
    }
  }

  final _pools = <String, AudioPool>{};

  /// One player for each track. Loading a track blocks the app for a moment on
  /// Android, so it must not happen when the music changes.
  final _players = <MusicTrack, AudioPlayer>{};
  AudioPlayer? _current;
  final _random = Random();
  Future<void> _queue;

  /// Runs music commands one at a time, so that quick changes cannot overlap.
  Future<void> _enqueue(Future<void> Function() action) =>
      _queue = _queue.then((_) async {
        try {
          await action();
        } on Object catch (e) {
          // Browser errors are not Exceptions.
          debugPrint('Music error: $e'); // Never fatal: play without music.
        }
      });

  void _preload(MusicTrack track) =>
      unawaited(_enqueue(() => _playerFor(track)));

  Future<AudioPlayer> _playerFor(MusicTrack track) async {
    if (_players[track] case final player?) return player;
    final player = AudioPlayer()..audioCache = FlameAudio.audioCache;
    await player.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    await player.setReleaseMode(
      track.loops ? ReleaseMode.loop : ReleaseMode.stop,
    );
    await player.setVolume(_volume);
    await player.setSource(AssetSource(track.file));
    return _players[track] = player;
  }

  @override
  Future<void> playMusic(MusicTrack track) => _enqueue(() async {
    await _current?.stop();
    _current = null;
    final player = await _playerFor(track);
    _current = player;
    await player.resume();
  });

  @override
  Future<void> stopMusic() => _enqueue(() async {
    await _current?.stop();
    _current = null;
  });

  @override
  Future<void> pauseMusic() => _enqueue(() async => _current?.pause());

  @override
  Future<void> resumeMusic() => _enqueue(() async => _current?.resume());

  @override
  Future<void> playEffect(SoundEffect effect) async {
    final file = effect.files[_random.nextInt(effect.files.length)];
    try {
      await _pools[file]?.start(volume: _volume);
    } on Object catch (e) {
      debugPrint('Cannot play $file: $e');
    }
  }
}
