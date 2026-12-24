import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart' show TextStyle;

import 'motion.dart';

/// Sprite with smooth scaling, because screens are larger than the artwork.
class _SmoothSprite extends Sprite {
  _SmoothSprite(super.image, {super.srcPosition, super.srcSize});

  @override
  void render(
    Canvas canvas, {
    Vector2? position,
    Vector2? size,
    Anchor anchor = Anchor.topLeft,
    Paint? overridePaint,
    double? bleed,
  }) => super.render(
    canvas,
    position: position,
    size: size,
    anchor: anchor,
    overridePaint: (overridePaint ?? paint)
      ..filterQuality = FilterQuality.medium,
    bleed: bleed,
  );
}

extension SpriteLoading on FlameGame {
  Sprite sprite(String file) => _SmoothSprite(images.fromCache(file));

  /// Splits a sheet into frames, row by row.
  List<Sprite> frames(String file, int rows, {int columns = 1}) {
    final image = images.fromCache(file);
    final size = Vector2(image.width / columns, image.height / rows);
    return [
      for (var row = 0; row < rows; row++)
        for (var column = 0; column < columns; column++)
          _SmoothSprite(
            image,
            srcPosition: Vector2(column * size.x, row * size.y),
            srcSize: size,
          ),
    ];
  }
}

/// Text in the game's font, shrunk to [maxWidth] when needed.
class Label extends TextComponent<TextPaint> {
  Label(
    String text, {
    required double fontSize,
    required Color color,
    this.maxWidth = double.infinity,
    super.position,
    super.anchor,
    super.priority,
  }) : _fontSize = fontSize,
       super(text: text, textRenderer: _paint(fontSize, color)) {
    _fit();
  }

  final double maxWidth;
  final double _fontSize;

  static TextPaint _paint(double fontSize, Color color) => TextPaint(
    style: TextStyle(fontFamily: 'Timoteo', fontSize: fontSize, color: color),
  );

  set color(Color color) => textRenderer = _paint(_fontSize, color);

  @override
  set text(String value) {
    super.text = value;
    _fit();
  }

  void _fit() {
    if (size.x > maxWidth) {
      scale = Vector2.all(maxWidth / size.x);
    } else {
      scale = Vector2.all(1);
    }
  }
}

/// A button whose sheet holds a normal frame followed by a pressed one.
class SpriteButton extends SpriteComponent with TapCallbacks, PressBounce {
  SpriteButton({
    required this.frames,
    required this.onPressed,
    this.onDown,
    super.position,
    super.size,
    super.priority,
  }) : super(sprite: frames.first);

  final List<Sprite> frames;
  final void Function() onPressed;
  final void Function()? onDown;

  int _baseFrame = 0;

  /// Frame shown while the button is not pressed.
  set baseFrame(int frame) {
    _baseFrame = frame;
    sprite = frames[frame];
  }

  void showPressed(bool pressed) {
    bouncePressed(pressed);
    sprite = frames[pressed ? _pressedFrame : _baseFrame];
  }

  int get _pressedFrame =>
      _baseFrame + 1 < frames.length ? _baseFrame + 1 : _baseFrame;

  @override
  void onTapDown(TapDownEvent event) {
    showPressed(true);
    onDown?.call();
  }

  @override
  void onTapUp(TapUpEvent event) {
    showPressed(false);
    onPressed();
  }

  @override
  void onTapCancel(TapCancelEvent event) => showPressed(false);
}

/// Invisible area that reacts to taps, or just stops them.
class TapArea extends PositionComponent with TapCallbacks {
  TapArea({this.onTap, super.position, super.size, super.priority})
    : _isFullScreen = false;

  /// An area covering the whole screen, whatever its shape.
  TapArea.fullScreen({this.onTap, super.priority}) : _isFullScreen = true;

  final bool _isFullScreen;
  final void Function(Offset position)? onTap;

  @override
  bool containsLocalPoint(Vector2 point) =>
      _isFullScreen || super.containsLocalPoint(point);

  @override
  void onTapDown(TapDownEvent event) =>
      onTap?.call(event.localPosition.toOffset());
}
