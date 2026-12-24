part of 'game_bloc.dart';

sealed class GameEvent {
  const GameEvent();
}

/// Starts the level at [index].
final class LevelStarted extends GameEvent {
  const LevelStarted(this.index);
  final int index;
}

/// Shows the end of the game without playing it. Only for debug builds.
final class GameCompletePreviewed extends GameEvent {
  const GameCompletePreviewed();
}

/// Moves on from a completed level.
final class NextLevelStarted extends GameEvent {
  const NextLevelStarted();
}

/// Plays a completed level again, without the retry penalty.
final class LevelReplayed extends GameEvent {
  const LevelReplayed();
}

/// Restarts an unfinished level, which costs a star.
final class LevelRetried extends GameEvent {
  const LevelRetried();
}

final class JumpRequested extends GameEvent {
  const JumpRequested(this.direction);
  final Direction direction;
}

/// The jump animation has finished.
final class JumpLanded extends GameEvent {
  const JumpLanded();
}

final class JumpUndone extends GameEvent {
  const JumpUndone();
}

final class SecondElapsed extends GameEvent {
  const SecondElapsed();
}

final class GamePaused extends GameEvent {
  const GamePaused();
}

final class GameResumed extends GameEvent {
  const GameResumed();
}

/// The player left for another screen.
final class GameExited extends GameEvent {
  const GameExited();
}
