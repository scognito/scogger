import 'package:equatable/equatable.dart';

import '../core/rules.dart';

/// Saved progress of both modes. The two never affect each other.
class Progress extends Equatable {
  const Progress({required this.ten, required this.hundred});

  factory Progress.empty() => Progress(
    ten: List.filled(tenRunLength, notPlayed),
    hundred: List.filled(hundredLength, notPlayed),
  );

  /// Level index completed at each step of the current 10-level run.
  final List<int> ten;

  /// Best stars for each of the 100 levels.
  final List<int> hundred;

  bool get isEmpty =>
      ten.every((v) => v == notPlayed) && hundred.every((v) => v == notPlayed);

  /// Next open step of the 10-level run, or -1 when the run is complete.
  int get openTenStep => ten.indexOf(notPlayed);

  /// A level is unlocked once played, or when it is the first unplayed one.
  bool isUnlocked(int index) =>
      hundred[index] != notPlayed || index == hundred.indexOf(notPlayed);

  Progress withTen(int step, int levelIndex) =>
      Progress(ten: [...ten]..[step] = levelIndex, hundred: hundred);

  /// Records [stars], keeping an earlier better result.
  Progress withHundred(int index, int stars) => stars > hundred[index]
      ? Progress(ten: ten, hundred: [...hundred]..[index] = stars)
      : this;

  Progress erased(GameMode mode) => switch (mode) {
    GameMode.ten => Progress(ten: Progress.empty().ten, hundred: hundred),
    GameMode.hundred => Progress(ten: ten, hundred: Progress.empty().hundred),
  };

  @override
  List<Object?> get props => [ten, hundred];
}
