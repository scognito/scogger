import 'dart:math';

import 'package:flame/components.dart';

import '../layout.dart';
import '../scogger_game.dart';
import 'sprites.dart';

final _random = Random();

double _between(num min, num max) => min + _random.nextDouble() * (max - min);

/// Leaf drifting down the pond behind the game.
class DriftingLeaf extends SpriteComponent with HasGameReference<ScoggerGame> {
  DriftingLeaf({super.priority});

  final _velocity = Vector2.zero();

  @override
  void onLoad() {
    sprite = game.sprite('bgleaf00${_random.nextInt(3) + 1}.png');
    size = sprite!.srcSize / 5; // The artwork is 5 times larger.
    _reset(fromTop: false);
  }

  void _reset({required bool fromTop}) {
    final area = game.visibleArea;
    position = Vector2(
      _between(area.left - width * 2, area.right - width),
      fromTop
          ? area.top - height
          : _between(area.top - height, area.bottom - height * 2),
    );
    final speed = _between(60, 150);
    _velocity.setValues(speed * _between(-0.7, 0.7), speed);
  }

  @override
  void update(double dt) {
    super.update(dt);
    position += _velocity * dt;
    final area = game.visibleArea;
    if (y >= area.bottom || x >= area.right) _reset(fromTop: true);
  }
}

/// Fly that crosses the pond in a wave, then waits before coming back.
class Fly extends SpriteAnimationComponent with HasGameReference<ScoggerGame> {
  Fly({required this._toRight, super.priority}) : super(size: Vector2.all(40));

  bool _toRight;
  double _wait = 0;
  double _speed = 0;
  double _centerY = 0;
  double _amplitude = 0;
  double _angle = 0;

  @override
  void onLoad() {
    animation = SpriteAnimation.spriteList(
      game.frames('fly.png', 4),
      stepTime: 0.05,
    );
    anchor = Anchor.center;
    _prepare();
  }

  void _prepare() {
    _wait = _between(2, 15);
    _speed = _between(240, 360);
    final area = game.visibleArea;
    _centerY = _between(area.top + 76, area.bottom - 20);
    _amplitude = _between(0, 60);
    scale.x = _toRight ? 1 : -1;
    position = Vector2(
      _toRight ? area.left - width : area.right + width,
      _centerY,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_wait > 0) {
      _wait -= dt;
      return;
    }
    _angle += dt * 240 * degrees2Radians;
    x += (_toRight ? _speed : -_speed) * dt;
    y = _centerY - _amplitude * cos(_angle);
    final area = game.visibleArea;
    if (_toRight ? x > area.right + width : x < area.left - width) {
      _toRight = !_toRight;
      _prepare();
    }
  }
}

/// Light rays swaying over the water.
class LightRays extends SpriteComponent with HasGameReference<ScoggerGame> {
  LightRays({super.priority});

  double _angle = 0;

  @override
  void onLoad() => sprite = game.sprite('fx_lightrays.png');

  @override
  void update(double dt) {
    super.update(dt);
    _angle += dt * 60 * degrees2Radians;
    final area = game.visibleArea;
    scale.setAll(max(area.width / canvasWidth, area.height / canvasHeight));
    position.setValues(
      area.left + 30 * sin(_angle),
      area.top - 10 + 10 * sin(_angle),
    );
  }
}
