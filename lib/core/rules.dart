/// Constants and pure rules shared by the game.
library;

const levelCount = 100;

/// Marks a level that has not been completed in saved progress.
const notPlayed = -1;

const maxStars = 3;

/// Stars (1 to 3) for completing a level after [undos] in the same attempt.
int rate({required int undos}) => switch (undos) {
  0 => maxStars,
  <= 3 => 2,
  _ => 1,
};

/// Whether the player knows the game well enough, and has just done well.
bool isRatingMoment({required int stars, required int completedLevels}) =>
    stars == maxStars && completedLevels >= 10;
