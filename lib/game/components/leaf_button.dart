import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/painting.dart' show Color;

import '../../data/audio_service.dart';
import '../layout.dart';
import '../scogger_game.dart';
import 'sprites.dart';

/// Oval menu button. When pressed, the frog's tongue hits it.
class LeafButton extends PositionComponent
    with HasGameReference<ScoggerGame>, TapCallbacks {
  LeafButton({
    required this.text,
    required this.slot,
    required this.onPressed,
    this.onHeld,
    this.withTongue = true,
  }) : super(
         position: Vector2(_centerX(slot) - _width / 2, 325),
         size: Vector2(_width, 134),
       );

  static const _width = 150.0;
  static const _labelY = 33.5;

  /// Horizontal slots: -1 left, 0 centre and 1 right. Halves are allowed.
  static double _centerX(double slot) => canvasWidth / 2 + slot * 200;

  final String text;
  final double slot;
  final void Function() onPressed;

  /// Replaces [onPressed] when the button is held down.
  final void Function()? onHeld;
  bool _wasHeld = false;

  final bool withTongue;

  late final SpriteComponent _background;
  late final Label _label;
  final _pressEffects = <Component>[];

  @override
  void onLoad() {
    add(_background = SpriteComponent(size: Vector2(_width, 134)));
    _background.sprite = game.frames('button_option.png', 2).first;
    add(
      _label = Label(
        text,
        fontSize: 24,
        color: buttonTextColor,
        maxWidth: _width * 0.78,
        position: Vector2(_width / 2, _labelY),
        anchor: Anchor.center,
        priority: 2,
      ),
    );
  }

  void _setPressed(bool pressed) {
    _background.sprite = game.frames('button_option.png', 2)[pressed ? 1 : 0];
    _label.color = pressed ? const Color(0xFFFFFFFF) : buttonTextColor;
    priority = pressed ? 1 : 0;
    removeAll(_pressEffects);
    _pressEffects.clear();
    if (!pressed || !withTongue) return;

    final (frame, tongueX) = switch (slot) {
      < 0 => (0, 0.0),
      0 => (1, _width / 2 - 99),
      _ => (2, -99.0),
    };
    _pressEffects.addAll([
      SpriteComponent(
        sprite: game.sprite('select_blob.png'),
        position: Vector2(_width / 2, _labelY),
        size: Vector2(164, 111),
        anchor: Anchor.center,
        priority: 1,
      ),
      SpriteComponent(
        sprite: game.frames('tongue.png', 3)[frame],
        position: Vector2(tongueX, 0),
        size: Vector2(198, 187),
        priority: 3,
      ),
    ]);
    addAll(_pressEffects);
    game.sound.playEffect(SoundEffect.splat);
  }

  @override
  void onTapDown(TapDownEvent event) {
    _wasHeld = false;
    _setPressed(true);
  }

  @override
  void onLongTapDown(TapDownEvent event) {
    final onHeld = this.onHeld;
    if (onHeld == null) return;
    _wasHeld = true;
    _setPressed(false);
    onHeld();
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (_wasHeld) return;
    _setPressed(false);
    onPressed();
  }

  @override
  void onTapCancel(TapCancelEvent event) => _setPressed(false);
}
