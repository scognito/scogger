import 'package:equatable/equatable.dart';

import '../core/rules.dart';

/// Saved progress of the player.
class Progress extends Equatable {
  const Progress(this.stars);

  factory Progress.empty() => Progress(List.filled(levelCount, notPlayed));

  /// Best stars for each level.
  final List<int> stars;

  bool get isEmpty => stars.every((v) => v == notPlayed);

  /// A level is unlocked once played, or when it is the first unplayed one.
  bool isUnlocked(int index) =>
      stars[index] != notPlayed || index == stars.indexOf(notPlayed);

  /// Records [earned] stars, keeping an earlier better result.
  Progress withStars(int index, int earned) =>
      earned > stars[index] ? Progress([...stars]..[index] = earned) : this;

  @override
  List<Object?> get props => [stars];
}
