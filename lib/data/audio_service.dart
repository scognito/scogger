import 'dart:async';
import 'dart:math';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

/// Temporary tracks from the original game: they must be replaced before the
/// app is published. Android plays MIDI files, iOS does not.
enum MusicTrack {
  title('titlescreen.mid'),
  pondA('music0.mid'),
  pondB('music2.mid'),
  levelComplete('clear.mid', loops: false),
  gameComplete('gamecomplete.mid', loops: false);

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
  FlameAudioService._(this._pools);

  static const _volume = 0.2;

  static Future<FlameAudioService> load() async {
    final pools = <String, AudioPool>{};
    for (final file in SoundEffect.values.expand((e) => e.files)) {
      try {
        pools[file] = await FlameAudio.createPool(file, maxPlayers: 2);
      } on Exception catch (e) {
        debugPrint('Cannot load $file: $e');
      }
    }
    final service = FlameAudioService._(pools);
    await service._music.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    return service;
  }

  final Map<String, AudioPool> _pools;
  final _music = AudioPlayer()..audioCache = FlameAudio.audioCache;
  final _random = Random();
  Future<void> _queue = Future.value();

  /// Runs music commands one at a time, so that quick changes cannot overlap.
  Future<void> _enqueue(Future<void> Function() action) =>
      _queue = _queue.then((_) async {
        try {
          await action();
        } on Exception catch (e) {
          debugPrint('Music error: $e'); // Never fatal: play without music.
        }
      });

  @override
  Future<void> playMusic(MusicTrack track) => _enqueue(() async {
    await _music.stop();
    await _music.setReleaseMode(
      track.loops ? ReleaseMode.loop : ReleaseMode.stop,
    );
    await _music.play(AssetSource(track.file), volume: _volume);
  });

  @override
  Future<void> stopMusic() => _enqueue(_music.stop);

  @override
  Future<void> pauseMusic() => _enqueue(_music.pause);

  @override
  Future<void> resumeMusic() => _enqueue(_music.resume);

  @override
  Future<void> playEffect(SoundEffect effect) async {
    final file = effect.files[_random.nextInt(effect.files.length)];
    try {
      await _pools[file]?.start(volume: _volume);
    } on Exception catch (e) {
      debugPrint('Cannot play $file: $e');
    }
  }
}
