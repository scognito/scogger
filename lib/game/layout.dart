import 'dart:math';
import 'dart:ui';

import '../core/direction.dart';
import '../core/level.dart';

/// Size of the virtual canvas for which the artwork was drawn.
const canvasWidth = 800.0;
const canvasHeight = 480.0;

/// Backgrounds continue this far beyond each side of the canvas.
const backdropMargin = Offset(420, 200);

/// Part of the world shown on a screen of size [screen]: the whole canvas,
/// centred, plus whatever else fits. Its edges are the edges of the screen.
Rect visibleAreaFor(Size screen) {
  if (screen.isEmpty) {
    return Offset.zero & const Size(canvasWidth, canvasHeight);
  }
  final zoom = zoomFor(screen);
  return Rect.fromCenter(
    center: const Offset(canvasWidth / 2, canvasHeight / 2),
    width: screen.width / zoom,
    height: screen.height / zoom,
  );
}

/// Screen pixels for each canvas unit.
double zoomFor(Size screen) =>
    min(screen.width / canvasWidth, screen.height / canvasHeight);

const waterColor = Color(0xFF19A0E0);
const hudTextColor = Color(0xFF31659C);
const buttonTextColor = Color(0xFF990000);
const orangeTextColor = Color(0xFFFF6600);
const greenTextColor = Color(0xFF9BCC37);
const lightBlueTextColor = Color(0xFFB2EFFD);

const frogSize = Size(128, 110);
const leafSize = Size(94, 47);

/// Where the leaves and the frog are, in canvas units.
class BoardLayout {
  /// Spreads a full grid over the [visibleArea]. The centres of the first and
  /// the last column are 81% of its width apart. The rows go from just below
  /// the level label to just above most of the grass.
  ///
  /// A level that uses only some rows and columns, given by its [leaves], is
  /// centred in that space.
  BoardLayout(Rect visibleArea, {Iterable<int> leaves = const []})
    : columnWidth = visibleArea.width * 0.81 / (gridSize - 1),
      rowHeight =
          (visibleArea.height - _topMargin - leafSize.height - _bottomMargin) /
          (gridSize - 1),
      _top = visibleArea.top + _topMargin,
      _columnShift = _centring(leaves.map((cell) => cell % gridSize)),
      _rowShift = _centring(leaves.map((cell) => cell ~/ gridSize));

  /// Cells to move by, so that the used [lines] have equal space on both sides.
  static double _centring(Iterable<int> lines) => lines.isEmpty
      ? 0
      : (gridSize - 1 - lines.reduce(min) - lines.reduce(max)) / 2;

  static const _topMargin = 76.0;
  static const _bottomMargin = 32.0;

  final double columnWidth;
  final double rowHeight;
  final double _top;
  final double _columnShift;
  final double _rowShift;

  /// Top-left corner of the leaf at a row-major cell [index].
  Offset leafPosition(int index) => Offset(
    (canvasWidth - leafSize.width) / 2 +
        columnWidth * (index % gridSize + _columnShift - (gridSize - 1) / 2),
    _top + rowHeight * (index ~/ gridSize + _rowShift),
  );

  /// Area of the frog when it sits on a cell.
  Rect frogArea(int index) =>
      (leafPosition(index) + const Offset(-18, -64)) & frogSize;

  /// Direction chosen by tapping at [tap]: the tap must be beside the frog,
  /// within its row or column.
  Direction? directionFromTap(Offset tap, int frogCell) {
    final frog = frogArea(frogCell);
    if (tap.dy > frog.top && tap.dy < frog.bottom) {
      if (tap.dx > frog.right) return Direction.right;
      if (tap.dx < frog.left) return Direction.left;
    }
    if (tap.dx > frog.left && tap.dx < frog.right) {
      if (tap.dy < frog.center.dy) return Direction.up;
      if (tap.dy > frog.bottom) return Direction.down;
    }
    return null;
  }
}
