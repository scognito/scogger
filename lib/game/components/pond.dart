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
    _reset(fromTop: false);
  }

  void _reset({required bool fromTop}) {
    position = Vector2(
      _between(-width * 2, canvasWidth - width),
      fromTop ? -height : _between(-height, canvasHeight - height * 2),
    );
    final speed = _between(60, 150);
    _velocity.setValues(speed * _between(-0.7, 0.7), speed);
  }

  @override
  void update(double dt) {
    super.update(dt);
    position += _velocity * dt;
    if (y >= canvasHeight || x >= canvasWidth) _reset(fromTop: true);
  }
}

/// Fly that crosses the pond in a wave, then waits before coming back.
class Fly extends SpriteAnimationComponent with HasGameReference<ScoggerGame> {
  Fly({required this._toRight, super.priority});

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
    _centerY = _between(76, canvasHeight - 20);
    _amplitude = _between(0, 60);
    scale.x = _toRight ? 1 : -1;
    position = Vector2(_toRight ? -width : canvasWidth + width, _centerY);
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
    if (_toRight ? x > canvasWidth + width : x < -width) {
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
    position = Vector2(30 * sin(_angle), -10 + 10 * sin(_angle));
  }
}
