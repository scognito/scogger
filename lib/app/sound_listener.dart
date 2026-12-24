import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/cubits.dart';
import '../bloc/game_bloc.dart';
import '../data/audio_service.dart';

/// Plays music and effects, and vibrates, in response to what happens in the game.
class SoundListener extends StatelessWidget {
  const SoundListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<NavigationCubit, AppScreen>(
        // Moving between the title and level select keeps the same music.
        listenWhen: (before, after) =>
            before == AppScreen.game && after != AppScreen.game,
        listener: (context, _) =>
            context.read<SoundCubit>().playMusic(MusicTrack.title),
      ),
      BlocListener<GameBloc, GameState>(
        listenWhen: (before, after) => before.attempt != after.attempt,
        listener: (context, _) =>
            context.read<SoundCubit>().playEffect(SoundEffect.croak),
      ),
      BlocListener<GameBloc, GameState>(
        listenWhen: (before, after) => !before.isJumping && after.isJumping,
        listener: (context, _) =>
            context.read<SoundCubit>().playEffect(SoundEffect.jump),
      ),
      BlocListener<GameBloc, GameState>(
        // Undoing a jump also ends it, but shortens the history.
        listenWhen: (before, after) =>
            before.isJumping &&
            !after.isJumping &&
            before.history.length == after.history.length,
        listener: (_, _) => unawaited(HapticFeedback.lightImpact()),
      ),
      BlocListener<GameBloc, GameState>(
        // A retry changes neither value, so the music carries on.
        listenWhen: (before, after) =>
            before.status != after.status ||
            before.levelsStarted != after.levelsStarted,
        listener: (context, state) {
          final sound = context.read<SoundCubit>();
          switch (state.status) {
            case GameStatus.idle:
              break; // The next screen chooses its music.
            case GameStatus.playing:
              sound.playMusic(
                state.levelsStarted.isOdd ? MusicTrack.pondA : MusicTrack.pondB,
              );
            case GameStatus.paused:
              sound.stopMusic();
            case GameStatus.levelComplete:
              sound.playMusic(MusicTrack.levelComplete);
            case GameStatus.gameComplete:
              sound.playMusic(MusicTrack.gameComplete);
          }
        },
      ),
    ],
    child: child,
  );
}
