import 'dart:ui';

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
    expect(levels, hasLength(levelCount));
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

    test('is stuck when no leaf can be reached', () {
      expect(board.isStuck, isFalse);
      expect(board.jump(Direction.right)!.isStuck, isTrue);
    });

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
    final layout = BoardLayout(visibleAreaFor(const Size(1826, 818)));
    final frog = layout.frogArea(cell);
    expect(
      layout.directionFromTap(frog.centerRight.translate(20, 0), cell),
      Direction.right,
    );
    expect(
      layout.directionFromTap(frog.centerLeft.translate(-20, 0), cell),
      Direction.left,
    );
    expect(
      layout.directionFromTap(frog.topCenter.translate(0, -20), cell),
      Direction.up,
    );
    expect(
      layout.directionFromTap(frog.bottomCenter.translate(0, 20), cell),
      Direction.down,
    );
    expect(
      layout.directionFromTap(frog.topLeft.translate(-20, -20), cell),
      isNull,
    );
  });

  test('leaves spread over the screen and never overlap', () {
    // The leaf images have transparent borders around these sizes.
    const drawnLeaf = Size(87, 43);
    for (final size in const [
      Size(800, 480),
      Size(1024, 768),
      Size(1000, 910),
      Size(1826, 818),
      Size(1680, 720),
    ]) {
      final area = visibleAreaFor(size);
      final layout = BoardLayout(area);
      final first = layout.leafPosition(0) & leafSize;
      final last = layout.leafPosition(gridSize * gridSize - 1) & leafSize;
      expect(first.center.dx + last.center.dx, closeTo(canvasWidth, 0.001));
      expect(
        (last.center.dx - first.center.dx) / area.width,
        closeTo(0.81, 0.001),
      );
      expect(layout.columnWidth, greaterThan(drawnLeaf.width));
      expect(layout.rowHeight, greaterThan(drawnLeaf.height));
      expect(first.top, closeTo(area.top + 76, 0.001), reason: 'below label');
      expect(last.bottom, closeTo(area.bottom - 32, 0.001));
    }
  });

  test('every level is centred, below the level label', () {
    for (final size in const [
      Size(1826, 818),
      Size(800, 480),
      Size(1000, 910),
    ]) {
      final area = visibleAreaFor(size);
      final top = area.top + 76;
      final bottom = area.bottom - 32;
      for (final (index, level) in levels.indexed) {
        final layout = BoardLayout(area, leaves: level.leaves);
        final board = level.leaves
            .map((cell) => layout.leafPosition(cell) & leafSize)
            .reduce((a, b) => a.expandToInclude(b));
        final reason = 'level ${index + 1}';
        expect(board.center.dx, closeTo(area.center.dx, 0.01), reason: reason);
        expect(
          board.center.dy,
          closeTo((top + bottom) / 2, 0.01),
          reason: reason,
        );
        expect(board.top, greaterThan(top - 0.01), reason: reason);
      }
    }
  });
}
