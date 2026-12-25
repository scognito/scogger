part of 'game_bloc.dart';

sealed class GameEvent {
  const GameEvent();
}

/// Starts the level at [index].
final class LevelStarted extends GameEvent {
  const LevelStarted(this.index);
  final int index;
}

/// Moves on from a completed level.
final class NextLevelStarted extends GameEvent {
  const NextLevelStarted();
}

/// Starts the current level again, whether or not it is completed.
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
