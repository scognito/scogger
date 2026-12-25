import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' show IconData, TextStyle;

import '../layout.dart';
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
    this._fontFamily = 'Timoteo',
  }) : _fontSize = fontSize,
       super(text: text, textRenderer: _paint(_fontFamily, fontSize, color)) {
    _fit();
  }

  /// An icon centred on [position].
  Label.icon(
    IconData icon, {
    required double size,
    required Color color,
    Vector2? position,
    int? priority,
  }) : this(
         _character(icon),
         fontSize: size,
         color: color,
         position: position,
         anchor: Anchor.center,
         priority: priority,
         fontFamily: icon.fontFamily!,
       );

  static String _character(IconData icon) =>
      String.fromCharCode(icon.codePoint);

  final double maxWidth;
  final double _fontSize;
  final String _fontFamily;

  static TextPaint _paint(String font, double fontSize, Color color) =>
      TextPaint(
        style: TextStyle(fontFamily: font, fontSize: fontSize, color: color),
      );

  set color(Color color) =>
      textRenderer = _paint(_fontFamily, _fontSize, color);

  set icon(IconData icon) => text = _character(icon);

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

/// Square orange button with an icon.
class IconTile extends SpriteButton {
  IconTile({
    required FlameGame game,
    required IconData icon,
    required Vector2 center,
    required super.onPressed,
  }) : _icon = Label.icon(
         icon,
         size: 38,
         color: iconColor,
         position: Vector2.all(_size / 2),
       ),
       super(
         frames: game.frames('button_icon_level.png', 4),
         position: center - Vector2.all(_size / 2),
         size: Vector2.all(_size),
       ) {
    add(_icon);
  }

  static const _size = 68.0;
  final Label _icon;

  set icon(IconData icon) => _icon.icon = icon;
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
