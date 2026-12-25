import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/text.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:flutter/painting.dart' show EdgeInsets, TextStyle;

import '../../bloc/cubits.dart';
import '../../data/audio_service.dart';
import '../components/leaf_button.dart';
import '../components/screen_edges.dart';
import '../components/sprites.dart';
import '../layout.dart';
import '../scogger_game.dart';

const _black = Color(0xFF000000);
const _authorUrl = 'https://pietrodivita.it';
const _artistUrl = 'https://2dgameartguru.com/';

class TitleScene extends Component
    with
        HasGameReference<ScoggerGame>,
        FlameBlocListenable<TitleCubit, TitleState> {
  final _menu = Component(priority: 12);
  final _dialog = Component(priority: 20);

  @override
  void onLoad() {
    addAll([
      Backdrop('bg_titlescreen.jpg'),
      _art('title_leaf.png', 163.75, 330.6),
      EdgeGroup(
        Anchor.bottomCenter,
        children: [
          _art('title_shadow.png', -60, 400),
          _art('title_leaf_bottom.png', 134.4, 430),
          _art('title_leaf_bottom.png', 641.9, 430),
        ],
      ),
      _art('title_logo.png', 0, 113.75),
      _menu,
      _dialog,
      ...edgeGrass(game, priority: 13),
    ]);
  }

  /// Title artwork, drawn at 1.6 times the size of the canvas.
  SpriteComponent _art(String file, double x, double y) {
    final sprite = game.sprite(file);
    return SpriteComponent(
      sprite: sprite,
      position: Vector2(x, y),
      size: sprite.srcSize / 1.6,
    );
  }

  @override
  void onInitialState(TitleState state) => onNewState(state);

  @override
  void onNewState(TitleState state) {
    _menu
      ..removeAll(_menu.children)
      ..addAll(switch (state.menu) {
        TitleMenu.frog => [_TitleFrog(onGone: bloc.showMain)],
        TitleMenu.main => _mainMenu(),
      });
    _dialog
      ..removeAll(_dialog.children)
      ..addAll(switch (state.dialog) {
        TitleDialog.none => const [],
        TitleDialog.credits => _credits(),
        TitleDialog.howToPlay => _howToPlay(),
      });
  }

  List<Component> _mainMenu() {
    final buttons = [
      (
        game.l10n.start,
        () {
          game.levelSelect.showLevel(max(0, game.progress.state.nextLevel));
          game.navigation.show(AppScreen.levelSelect);
          game.actions.maybeAskForRating();
        },
      ),
      (game.l10n.howToPlay, bloc.showHowToPlay),
      (game.l10n.credits, bloc.showCredits),
      if (game.actions.canExit) (game.l10n.exit, game.actions.exitApp),
    ];
    // Four buttons need to be closer together than three.
    final spacing = buttons.length > 3 ? 0.85 : 1.0;
    return [
      for (final (i, (text, onPressed)) in buttons.indexed)
        LeafButton(
          text: text,
          slot: (i - (buttons.length - 1) / 2) * spacing,
          onPressed: onPressed,
        ),
    ];
  }

  /// Panel closed by tapping anywhere.
  List<Component> _panel() => [
    TapArea.fullScreen(onTap: (_) => bloc.back()),
    SpriteComponent(
      sprite: game.sprite('splash_message.png'),
      position: Vector2(85, 40),
      size: Vector2(630, 400),
    ),
  ];

  List<Component> _credits() {
    Label text(String text, double x, double y, double size, Color color) =>
        Label(
          text,
          fontSize: size,
          color: color,
          maxWidth: 225,
          position: Vector2(x, y),
          anchor: Anchor.topCenter,
        );
    const left = 242.5;
    const right = 557.5;
    const heading = Color(0xFF69CC33);
    final l10n = game.l10n;
    return [
      ..._panel(),
      text(l10n.credits, canvasWidth / 2, 155, 34, hudTextColor),
      text(l10n.programming, left, 215, 34, heading),
      text(l10n.graphics, right, 215, 34, heading),
      text('Scognito', left, 260, 34, orangeTextColor),
      text('2D Game Art Guru', right, 260, 34, orangeTextColor),
      text('pietrodivita.it', left, 310, 15, _black),
      text('2dgameartguru.com', right, 310, 15, _black),
      for (final (x, url) in const [(left, _authorUrl), (right, _artistUrl)])
        TapArea(
          position: Vector2(x - 130, 255),
          size: Vector2(260, 85),
          onTap: (_) => game.actions.openUrl(url),
        ),
    ];
  }

  List<Component> _howToPlay() => [
    ..._panel(),
    TextBoxComponent(
      text: game.l10n.instructions,
      textRenderer: TextPaint(
        style: const TextStyle(
          fontFamily: 'Timoteo',
          fontSize: 20,
          color: buttonTextColor,
        ),
      ),
      boxConfig: const TextBoxConfig(maxWidth: 490, margins: EdgeInsets.zero),
      position: Vector2(158, 172),
      pixelRatio: 3,
    ),
  ];
}

/// Frog that blinks until tapped, then jumps away to reveal the menu.
class _TitleFrog extends SpriteComponent
    with HasGameReference<ScoggerGame>, TapCallbacks {
  _TitleFrog({required this.onGone})
    : super(position: Vector2(359, _groundY), size: Vector2(265, 410));

  static const _blinkTimes = [0.1, 0.1, 3.0];

  /// When each jump frame starts. The frog rises within the first frames, and
  /// is in the air from [_takeOffFrame], where it must keep moving.
  static const _jumpStarts = [0.0, 0.12, 0.18, 0.24, 0.3, 0.36];
  static const _takeOffFrame = 4;
  static const _jumpSpeed = 1600.0;

  static const _groundY = 37.0;

  /// The take-off frame also holds the shadow, below this height.
  static const _shadowTop = 365.0;
  static const _shadowSeconds = 0.15;

  final void Function() onGone;

  late final List<Sprite> _blink;
  late final List<Sprite> _jump;
  double _time = 0;
  int _blinkFrame = 0;
  bool _isJumping = false;

  @override
  void onLoad() {
    _blink = game.frames('frog_title_blink.png', 3);
    _jump = game.frames('frog_title_jump.png', 3, columns: 2);
    sprite = _blink.first;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    if (!_isJumping) {
      if (_time >= _blinkTimes[_blinkFrame]) {
        _time = 0;
        _blinkFrame = (_blinkFrame + 1) % _blink.length;
        sprite = _blink[_blinkFrame];
      }
      return;
    }
    sprite = _jump[_jumpStarts.lastIndexWhere((start) => _time >= start)];
    if (_airTime < 0) return;
    y = _groundY - _jumpSpeed * _airTime;
    if (y + height <= game.visibleArea.top) {
      removeFromParent();
      onGone();
    }
  }

  /// Seconds since the take-off, negative before it.
  double get _airTime => _isJumping ? _time - _jumpStarts[_takeOffFrame] : -1;

  /// In the air, the shadow stays on the ground and fades.
  @override
  void render(Canvas canvas) {
    if (_airTime < 0) return super.render(canvas);
    final takeOff = _jump[_takeOffFrame];
    canvas.save();
    if (sprite == takeOff) {
      canvas.clipRect(Rect.fromLTWH(0, 0, width, _shadowTop));
    }
    super.render(canvas);
    canvas.restore();

    final opacity = 1 - _airTime / _shadowSeconds;
    if (opacity <= 0) return;
    canvas
      ..save()
      ..translate(0, _groundY - y)
      ..clipRect(Rect.fromLTRB(0, _shadowTop, width, height));
    takeOff.render(
      canvas,
      size: size,
      overridePaint: Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
    );
    canvas.restore();
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_isJumping) return;
    _isJumping = true;
    _time = 0;
    game.sound.playEffect(SoundEffect.jump);
  }
}
