import 'dart:ui';

import '../core/direction.dart';
import '../core/level.dart';

/// Size of the virtual canvas for which the artwork was drawn.
const canvasWidth = 800.0;
const canvasHeight = 480.0;

const waterColor = Color(0xFF19A0E0);
const hudTextColor = Color(0xFF31659C);
const buttonTextColor = Color(0xFF990000);
const orangeTextColor = Color(0xFFFF6600);
const greenTextColor = Color(0xFF9BCC37);
const lightBlueTextColor = Color(0xFFB2EFFD);

const frogSize = Size(128, 110);

/// Top-left corner of the leaf at a row-major cell [index].
Offset leafPosition(int index) =>
    Offset(15 + 96.0 * (index % gridSize), 45 + 55.0 * (index ~/ gridSize));

/// Top-left corner of the frog when it sits on a cell.
Offset frogPosition(int index) => leafPosition(index) + const Offset(-18, -64);

/// Direction chosen by tapping at [tap]: the tap must be beside the frog,
/// within its row or column.
Direction? directionFromTap(Offset tap, int frogCell) {
  final frog = frogPosition(frogCell) & frogSize;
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
