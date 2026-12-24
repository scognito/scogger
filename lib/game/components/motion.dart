import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/extensions.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/services.dart' show HapticFeedback;

import '../../data/audio_service.dart';
import '../scogger_game.dart';

/// Makes a button shrink while pressed, and bounce when released. Only the
/// drawing changes, so the area that reacts to taps stays the same.
mixin PressBounce on PositionComponent {
  static const _depth = 0.08;
  static const _pressSeconds = 0.06;
  static const _bounceSeconds = 0.5;

  /// Draws attention to the button.
  bool pulsing = false;
  double _pulseTime = 0;

  bool _pressed = false;
  double _shrink = 0;
  double _sinceRelease = _bounceSeconds;

  /// Point that stays in place, in local coordinates.
  Vector2 get bounceCenter => size / 2;

  void bouncePressed(bool pressed) {
    if (_pressed && !pressed) _sinceRelease = 0;
    _pressed = pressed;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _pulseTime = pulsing ? _pulseTime + dt : 0;
    if (_pressed) {
      _shrink = min(_depth, _shrink + _depth * dt / _pressSeconds);
    } else if (_sinceRelease < _bounceSeconds) {
      _sinceRelease += dt;
      _shrink = _sinceRelease >= _bounceSeconds
          ? 0
          : _depth * exp(-9 * _sinceRelease) * cos(24 * _sinceRelease);
    }
  }

  @override
  void renderTree(Canvas canvas) {
    final scale = 1 - _shrink + 0.06 * (1 - cos(7 * _pulseTime));
    if (scale == 1) return super.renderTree(canvas);
    final center = positionOf(bounceCenter);
    canvas
      ..save()
      ..translate(center.x, center.y)
      ..scale(scale)
      ..translate(-center.x, -center.y);
    super.renderTree(canvas);
    canvas.restore();
  }
}

/// Rings spreading over the water where a leaf went down.
class Ripple extends PositionComponent {
  Ripple({required Vector2 super.position, super.priority});

  static const _seconds = 0.8;
  static const _ringDelay = 0.18;

  final _paint = Paint()..style = PaintingStyle.stroke;
  double _time = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    if (_time > _seconds + _ringDelay) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    for (final delay in const [0.0, _ringDelay]) {
      final progress = (_time - delay) / _seconds;
      if (progress <= 0 || progress >= 1) continue;
      final width = 50 + 75 * Curves.easeOut.transform(progress);
      _paint
        ..color = Color.fromRGBO(255, 255, 255, 0.7 * (1 - progress))
        ..strokeWidth = 2.5 - 1.5 * progress;
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: width, height: width / 2),
        _paint,
      );
    }
  }
}

/// Star that lands on the level complete screen after [delay] seconds.
class LandingStar extends SpriteComponent with HasGameReference<ScoggerGame> {
  LandingStar({
    required Sprite super.sprite,
    required Vector2 super.position,
    required Vector2 super.size,
    required double delay,
  }) : _time = -delay,
       super(anchor: Anchor.center, scale: Vector2.zero());

  static const _seconds = 0.35;
  double _time;

  @override
  void update(double dt) {
    super.update(dt);
    if (_time >= _seconds) return;
    final wasWaiting = _time < 0;
    _time += dt;
    if (_time < 0) return;
    if (wasWaiting) {
      game.sound.playEffect(SoundEffect.jump);
      HapticFeedback.mediumImpact();
    }
    final progress = min(1.0, _time / _seconds);
    scale.setAll(Curves.easeOutBack.transform(progress));
  }
}

/// The previous screen, fading away over the new one.
class ScreenFade extends Component with HasGameReference<ScoggerGame> {
  ScreenFade(this._picture, this._screen) : super(priority: 100);

  /// Records what [game] shows now.
  factory ScreenFade.of(ScoggerGame game) {
    final recorder = PictureRecorder();
    game.render(Canvas(recorder));
    return ScreenFade(recorder.endRecording(), game.canvasSize.toSize());
  }

  static const _seconds = 0.25;

  final Picture _picture;
  final Size _screen;
  double _time = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    if (_time >= _seconds) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final opacity = 1 - _time / _seconds;
    if (opacity <= 0) return;
    // The picture is in screen coordinates, the canvas in those of the game.
    final area = game.visibleArea;
    canvas
      ..saveLayer(area, Paint()..color = Color.fromRGBO(0, 0, 0, opacity))
      ..translate(area.left, area.top)
      ..scale(area.width / _screen.width, area.height / _screen.height)
      ..drawPicture(_picture)
      ..restore();
  }

  @override
  void onRemove() {
    _picture.dispose();
    super.onRemove();
  }
}

/// Bouncing arrow that points down at its position.
class HintArrow extends PositionComponent {
  HintArrow({required Vector2 super.position, super.priority});

  static final _shape = Path()
    ..moveTo(0, 0)
    ..lineTo(-17, -18)
    ..lineTo(-7, -18)
    ..lineTo(-7, -36)
    ..lineTo(7, -36)
    ..lineTo(7, -18)
    ..lineTo(17, -18)
    ..close();
  static final _fill = Paint()..color = const Color(0xFFFF9A1A);
  static final _outline = Paint()
    ..color = const Color(0xFF8E0B00)
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = 3;

  double _time = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    canvas
      ..translate(0, -9 * sin(5 * _time).abs())
      ..drawPath(_shape, _fill)
      ..drawPath(_shape, _outline);
  }
}
