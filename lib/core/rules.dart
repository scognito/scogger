/// Constants and pure rules shared by the game.
library;

enum GameMode { ten, hundred }

const tenRunLength = 10;
const hundredLength = 100;

/// Marks a level that has not been completed in saved progress.
const notPlayed = -1;

/// First and last level index of each difficulty.
const _difficultyRanges = [(0, 31), (32, 65), (66, 99)];

/// Difficulty (1 to 3) of the level at [index].
int difficultyOf(int index) => switch (index) {
  < 32 => 1,
  < 66 => 2,
  _ => 3,
};

/// Range of level indices used for the [number]th level (from 1) of a 10-level
/// run.
(int, int) tenRunRange(int number) => switch (number) {
  < 4 => _difficultyRanges[0],
  < 7 => _difficultyRanges[1],
  _ => _difficultyRanges[2],
};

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
  final stars = 3 - penalties.where((lost) => lost).length;
  return stars < 1 ? 1 : stars;
}
