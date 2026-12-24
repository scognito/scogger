import 'package:equatable/equatable.dart';

import 'direction.dart';
import 'level.dart';

/// Immutable position of a puzzle.
class Board extends Equatable {
  const Board._({
    required this.unvisited,
    required this.x,
    required this.y,
    required this.facing,
  });

  factory Board.fromLevel(Level level) => Board._(
    unvisited: Set.unmodifiable(
      level.leaves..remove(level.startY * gridSize + level.startX),
    ),
    x: level.startX,
    y: level.startY,
    facing: level.facing,
  );

  /// Leaves the frog still has to reach. Excludes the one it is sitting on.
  final Set<int> unvisited;
  final int x;
  final int y;
  final Direction facing;

  int get cell => y * gridSize + x;

  bool get isCleared => unvisited.isEmpty;

  /// Whether leaves remain, but none can be reached.
  bool get isStuck =>
      !isCleared && Direction.values.every((d) => jump(d) == null);

  bool hasLeaf(int index) => index == cell || unvisited.contains(index);

  /// Jumps to the nearest unvisited leaf in [direction], across any gap.
  ///
  /// Returns null when there is none, or when the frog would have to reverse.
  Board? jump(Direction direction) {
    if (direction == facing.opposite) return null;
    var nx = x + direction.dx;
    var ny = y + direction.dy;
    while (nx >= 0 && nx < gridSize && ny >= 0 && ny < gridSize) {
      final target = ny * gridSize + nx;
      if (unvisited.contains(target)) {
        return Board._(
          unvisited: Set.unmodifiable({...unvisited}..remove(target)),
          x: nx,
          y: ny,
          facing: direction,
        );
      }
      nx += direction.dx;
      ny += direction.dy;
    }
    return null;
  }

  @override
  List<Object?> get props => [unvisited, x, y, facing];
}
