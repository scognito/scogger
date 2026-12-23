import 'package:flutter_test/flutter_test.dart';
import 'package:scogger/core/board.dart';
import 'package:scogger/core/direction.dart';
import 'package:scogger/core/level.dart';
import 'package:scogger/core/levels.dart';
import 'package:scogger/core/rules.dart';
import 'package:scogger/game/layout.dart';

import 'helpers.dart';

void main() {
  test('all 100 levels are well formed, unique and solvable', () {
    expect(levels, hasLength(hundredLength));
    expect(levels.map((l) => Board.fromLevel(l)).toSet(), hasLength(100));
    for (final (i, level) in levels.indexed) {
      expect(level.rows, hasLength(gridSize));
      expect(level.rows.every((r) => r.length == gridSize), isTrue);
      expect(
        level.leaves,
        contains(level.startY * gridSize + level.startX),
        reason: 'level ${i + 1} must start on a leaf',
      );
      expect(solve(level), isNotNull, reason: 'level ${i + 1}');
    }
  });

  group('jump', () {
    const level = Level(
      rows: [
        '#..#..#.',
        '........',
        '#.......',
        '........',
        '........',
        '........',
        '........',
        '........',
      ],
      startX: 3,
      startY: 0,
      facing: Direction.right,
    );
    final board = Board.fromLevel(level);

    test('reaches the nearest leaf across a gap', () {
      final next = board.jump(Direction.right)!;
      expect((next.x, next.y, next.facing), (6, 0, Direction.right));
      expect(next.hasLeaf(3), isFalse, reason: 'the left leaf disappears');
      expect(next.hasLeaf(6), isTrue);
    });

    test('cannot reverse', () => expect(board.jump(Direction.left), isNull));

    test('needs a leaf', () => expect(board.jump(Direction.down), isNull));
  });

  group('rate', () {
    int stars(int index, {int undos = 0, int retries = 0, int seconds = 0}) =>
        rate(index: index, undos: undos, retries: retries, seconds: seconds);

    test('easy levels lose a star for each penalty, down to one', () {
      expect(stars(0), 3);
      expect(stars(0, undos: 1), 2);
      expect(stars(0, seconds: 60), 3);
      expect(stars(31, retries: 1, seconds: 61), 1);
      expect(stars(0, undos: 9, retries: 9, seconds: 99), 1);
    });

    test('medium levels allow two undos and any time', () {
      expect(stars(32, undos: 2, seconds: 999), 3);
      expect(stars(65, undos: 3, retries: 1), 1);
    });

    test('hard levels always give three stars', () {
      expect(stars(66, undos: 9, retries: 9, seconds: 999), 3);
    });
  });

  test('taps beside the frog select a direction', () {
    const cell = 3 * gridSize + 3;
    final frog = frogPosition(cell) & frogSize;
    expect(
      directionFromTap(frog.centerRight.translate(20, 0), cell),
      Direction.right,
    );
    expect(
      directionFromTap(frog.centerLeft.translate(-20, 0), cell),
      Direction.left,
    );
    expect(
      directionFromTap(frog.topCenter.translate(0, -20), cell),
      Direction.up,
    );
    expect(
      directionFromTap(frog.bottomCenter.translate(0, 20), cell),
      Direction.down,
    );
    expect(directionFromTap(frog.topLeft.translate(-20, -20), cell), isNull);
  });
}
