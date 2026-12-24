/// Constants and pure rules shared by the game.
library;

const levelCount = 100;

/// Marks a level that has not been completed in saved progress.
const notPlayed = -1;

/// Difficulty (1 to 3) of the level at [index].
int difficultyOf(int index) => switch (index) {
  < 32 => 1,
  < 66 => 2,
  _ => 3,
};

const maxStars = 3;

/// Stars (1 to 3) earned on the level at [index].
int rate({
  required int index,
  required int undos,
  required int retries,
  required int seconds,
}) {
  final penalties = switch (difficultyOf(index)) {
    1 => [undos > 0, retries > 0, seconds > 60],
    2 => [undos > 2, retries > 0],
    _ => const <bool>[],
  };
  final stars = maxStars - penalties.where((lost) => lost).length;
  return stars < 1 ? 1 : stars;
}
