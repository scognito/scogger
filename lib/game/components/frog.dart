import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/extensions.dart';

import '../../core/board.dart';
import '../../core/direction.dart';
import '../layout.dart';
import '../scogger_game.dart';
import 'sprites.dart';

/// The player's frog. Speeds are per second, so the refresh rate of the screen
/// does not matter.
class Frog extends SpriteComponent with HasGameReference<ScoggerGame> {
  Frog({required this.onLanded, super.priority})
    : super(size: _frameSize.clone(), anchor: Anchor.center);

  /// A frame of the artwork, which has empty margins beside the frog. It is
  /// therefore wider than [frogSize].
  static final _frameSize = Vector2(165, frogSize.height);

  static const _idleFrameTime = 0.5;
  static const _squashSeconds = 0.22;

  /// Where the frog would be without the height of the jump.
  Vector2 _ground = Vector2.zero();
  double _jumpLength = 0;
  double _jumpHeight = 0;
  double _sinceLanding = _squashSeconds;

  final void Function() onLanded;

  late final List<Sprite> _frames;
  Direction _facing = Direction.right;
  int? _cell;
  Vector2? _target;
  double _speed = 0;
  bool _isLongJump = false;
  double _idleTime = 0;

  @override
  void onLoad() {
    _frames = game.frames('frogFrames.png', 12);
    _updateFrame();
  }

  /// Puts the frog on its cell at once.
  void place(Board board) {
    _target = null;
    _cell = board.cell;
    _ground = _centerAt(board.cell);
    _sinceLanding = _squashSeconds;
    _face(board.facing);
    _pose();
  }

  /// Animates a jump from [from] to [to].
  void jump(Board from, Board to) {
    place(from);
    final gap = (to.x - from.x).abs() + (to.y - from.y).abs() - 1;
    _isLongJump = gap > 0;
    _speed = switch (gap) {
      0 => 660,
      1 => 720,
      _ => 780,
    };
    // The speeds suit cells of 96x55, so adapt them to keep the same duration.
    final layout = game.boardLayout;
    _speed *= to.y == from.y ? layout.columnWidth / 96 : layout.rowHeight / 55;
    _cell = to.cell;
    final target = _target = _centerAt(to.cell);
    _jumpLength = target.distanceTo(_ground);
    _jumpHeight = _isLongJump ? 34 : 20;
    _face(to.facing);
  }

  /// Follows the leaves when the screen changes shape. A jump in progress ends
  /// at once, but still lands.
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    final cell = _cell;
    if (cell == null) return;
    _ground = _centerAt(cell);
    if (_target != null) _target = _ground.clone();
    _pose();
  }

  Vector2 _centerAt(int cell) =>
      game.boardLayout.frogArea(cell).center.toVector2();

  void _face(Direction facing) {
    _facing = facing;
    _idleTime = 0;
    if (isLoaded) _updateFrame();
  }

  @override
  void update(double dt) {
    super.update(dt);
    final target = _target;
    if (target == null) {
      _idleTime += dt;
      _sinceLanding += dt;
    } else {
      final remaining = target - _ground;
      final step = _speed * dt;
      if (remaining.length <= step) {
        _ground = target;
        _target = null;
        _idleTime = 0;
        _sinceLanding = 0;
        onLanded();
      } else {
        _ground += remaining.normalized() * step;
      }
    }
    _pose();
    _updateFrame();
  }

  /// Lifts and stretches the frog during a jump, and squashes it on landing.
  void _pose() {
    var lift = 0.0;
    var stretch = 0.0;
    final target = _target;
    if (target != null && _jumpLength > 0) {
      final progress = 1 - target.distanceTo(_ground) / _jumpLength;
      final arc = sin(pi * progress.clamp(0, 1));
      lift = _jumpHeight * arc;
      stretch = 0.1 * arc;
    } else if (_sinceLanding < _squashSeconds) {
      stretch = -0.16 * sin(pi * _sinceLanding / _squashSeconds);
    }
    scale.setValues(
      (_facing == Direction.left ? -1 : 1) * (1 - stretch * 0.7),
      1 + stretch,
    );
    // Squashing keeps the feet in place.
    final feet = min(0, stretch) * size.y / 2;
    position.setValues(_ground.x, _ground.y - lift - feet);
  }

  void _updateFrame() {
    final row = switch (_facing) {
      Direction.left || Direction.right => 0,
      Direction.down => 4,
      Direction.up => 8,
    };
    final frame = _target == null
        ? (_idleTime ~/ _idleFrameTime) % 2
        : (_isLongJump ? 3 : 2);
    sprite = _frames[row + frame];
  }
}
