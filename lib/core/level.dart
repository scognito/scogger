import 'direction.dart';

const gridSize = 8;

/// Static definition of a puzzle.
class Level {
  const Level({
    required this.rows,
    required this.startX,
    required this.startY,
    required this.facing,
  });

  /// Eight strings of eight cells: `#` is a leaf, `.` is water.
  final List<String> rows;
  final int startX;
  final int startY;
  final Direction facing;

  /// Row-major indices of every leaf, including the starting one.
  Set<int> get leaves => {
    for (var y = 0; y < gridSize; y++)
      for (var x = 0; x < gridSize; x++)
        if (rows[y][x] == '#') y * gridSize + x,
  };
}
