import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/widgets.dart' show Color, IconData;

import '../../data/audio_service.dart';
import '../layout.dart';
import '../scogger_game.dart';
import 'motion.dart';
import 'sprites.dart';

/// Oval menu button. When pressed, the frog's tongue hits it.
class LeafButton extends PositionComponent
    with HasGameReference<ScoggerGame>, TapCallbacks, PressBounce {
  LeafButton({
    required this.text,
    required this.slot,
    required this.onPressed,
    this.icon,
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

  /// Shown instead of the text.
  final IconData? icon;
  final double slot;
  final void Function() onPressed;
  final bool withTongue;

  late final SpriteComponent _background;
  late final Label _label;
  final _pressEffects = <Component>[];

  /// The middle of the oval, because the image also holds its shadow.
  @override
  Vector2 get bounceCenter => Vector2(_width / 2, _labelY);

  @override
  void onLoad() {
    add(_background = SpriteComponent(size: Vector2(_width, 134)));
    _background.sprite = game.frames('button_option.png', 2).first;
    final center = Vector2(_width / 2, _labelY);
    final icon = this.icon;
    add(
      _label = icon == null
          ? Label(
              text,
              fontSize: 24,
              color: buttonTextColor,
              maxWidth: _width * 0.78,
              position: center,
              anchor: Anchor.center,
              priority: 2,
            )
          : Label.icon(
              icon,
              size: 46,
              color: buttonTextColor,
              position: center,
              priority: 2,
            ),
    );
  }

  void _setPressed(bool pressed) {
    bouncePressed(pressed);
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
  void onTapDown(TapDownEvent event) => _setPressed(true);

  @override
  void onTapUp(TapUpEvent event) {
    _setPressed(false);
    onPressed();
  }

  @override
  void onTapCancel(TapCancelEvent event) => _setPressed(false);
}
