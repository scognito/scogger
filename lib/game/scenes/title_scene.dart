import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/text.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:flutter/painting.dart' show Color, EdgeInsets, TextStyle;

import '../../bloc/cubits.dart';
import '../../bloc/game_bloc.dart';
import '../../data/audio_service.dart';
import '../../data/progress.dart';
import '../components/leaf_button.dart';
import '../components/screen_edges.dart';
import '../components/sprites.dart';
import '../layout.dart';
import '../scogger_game.dart';

const _black = Color(0xFF000000);
const _facebookUrl = 'https://www.facebook.com/ScoggerGame';
const _twitterUrl = 'https://twitter.com/ScoggerGame';
const _authorUrl = 'https://scognito.wordpress.com';

class TitleScene extends Component
    with
        HasGameReference<ScoggerGame>,
        FlameBlocListenable<TitleCubit, TitleState> {
  final _menu = Component(priority: 12);
  final _dialog = Component(priority: 20);
  Component? _eraseButton;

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
      EdgeGroup(
        Anchor.topLeft,
        avoidCutout: true,
        priority: 14,
        children: [
          SpriteButton(
            frames: [game.sprite('share_fb.png')],
            position: Vector2(15, 15),
            onPressed: () => game.actions.openUrl(_facebookUrl),
          ),
          SpriteButton(
            frames: [game.sprite('share_twitter.png')],
            position: Vector2(75, 15),
            onPressed: () => game.actions.openUrl(_twitterUrl),
          ),
        ],
      ),
      EdgeGroup(
        Anchor.topRight,
        avoidCutout: true,
        priority: 14,
        children: [
          SpriteButton(
            frames: [game.sprite('share_friends.png')],
            position: Vector2(canvasWidth - 63, 15),
            onPressed: game.actions.share,
          ),
          Label(
            game.l10n.share,
            fontSize: 19,
            color: _black,
            position: Vector2(canvasWidth - 75, 39),
            anchor: Anchor.centerRight,
          ),
        ],
      ),
      FlameBlocListener<ProgressCubit, Progress>(
        bloc: game.progress,
        onNewState: (_) => _updateEraseButton(),
      ),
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
        TitleMenu.modes => _modesMenu(),
      });
    _dialog
      ..removeAll(_dialog.children)
      ..addAll(switch (state.dialog) {
        TitleDialog.none => const [],
        TitleDialog.credits => _credits(),
        TitleDialog.howToPlay => _howToPlay(),
      });
    _updateEraseButton();
  }

  void _updateEraseButton() {
    final visible =
        bloc.state.menu == TitleMenu.modes && !game.progress.state.isEmpty;
    if (visible && _eraseButton == null) {
      add(
        _eraseButton = EdgeGroup(
          Anchor.topCenter,
          avoidCutout: true,
          priority: 14,
          children: [
            SpriteButton(
              frames: [game.sprite('button_poison.png')],
              position: Vector2((canvasWidth - 60) / 2, 12),
              onPressed: game.actions.confirmErase,
            ),
          ],
        ),
      );
    } else if (!visible) {
      _eraseButton?.removeFromParent();
      _eraseButton = null;
    }
  }

  List<Component> _mainMenu() => [
    LeafButton(
      text: game.l10n.start,
      slot: -1,
      onPressed: () {
        bloc.showModes();
        game.actions.maybeAskForRating();
      },
    ),
    LeafButton(text: game.l10n.credits, slot: 0, onPressed: bloc.showCredits),
    LeafButton(text: game.l10n.exit, slot: 1, onPressed: game.actions.exitApp),
  ];

  List<Component> _modesMenu() => [
    LeafButton(
      text: game.l10n.lvl10,
      slot: -1,
      onPressed: () {
        game.gameBloc.add(const TenRunStarted());
        game.navigation.show(AppScreen.game);
        bloc.showMain();
      },
    ),
    LeafButton(
      text: game.l10n.lvl100,
      slot: 0,
      onPressed: () {
        game.navigation.show(AppScreen.levelSelect);
        bloc.showMain();
      },
    ),
    LeafButton(
      text: game.l10n.howToPlay,
      slot: 1,
      onPressed: bloc.showHowToPlay,
    ),
  ];

  /// Panel closed by tapping anywhere.
  List<Component> _panel() => [
    TapArea.fullScreen(onTap: (_) => bloc.back()),
    SpriteComponent(
      sprite: game.sprite('splash_message.png'),
      position: Vector2(85, 40),
    ),
  ];

  List<Component> _credits() {
    Label text(String text, double x, double y, double size, Color color) =>
        Label(
          text,
          fontSize: size,
          color: color,
          maxWidth: 260,
          position: Vector2(x, y),
          anchor: Anchor.topCenter,
        );
    const left = 242.5;
    const right = 557.5;
    const heading = Color(0xFF69CC33);
    final l10n = game.l10n;
    return [
      ..._panel(),
      text(l10n.credits, canvasWidth / 2, 155, 34, lightBlueTextColor),
      text(l10n.programming, left, 215, 34, heading),
      text(l10n.graphics, right, 215, 34, heading),
      text('Scognito', left, 260, 34, orangeTextColor),
      text('SpriteAttack', right, 260, 34, orangeTextColor),
      text('scognito.wordpress.com', left, 310, 15, _black),
      TapArea(
        position: Vector2(left - 130, 255),
        size: Vector2(260, 85),
        onTap: (_) => game.actions.openUrl(_authorUrl),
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
          fontSize: 24,
          color: buttonTextColor,
        ),
      ),
      boxConfig: const TextBoxConfig(maxWidth: 520, margins: EdgeInsets.zero),
      position: Vector2(142, 158),
      pixelRatio: 3,
    ),
  ];
}

/// Frog that blinks until tapped, then jumps away to reveal the menu.
class _TitleFrog extends SpriteComponent
    with HasGameReference<ScoggerGame>, TapCallbacks {
  _TitleFrog({required this.onGone}) : super(position: Vector2(359, 37));

  static const _blinkTimes = [0.1, 0.1, 3.0];
  static const _jumpFrameTime = 0.07;
  static const _jumpSpeed = 1500.0;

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
    final frame = _time ~/ _jumpFrameTime;
    if (frame < _jump.length) {
      sprite = _jump[frame];
      return;
    }
    y -= _jumpSpeed * dt;
    if (y + height <= game.visibleArea.top) {
      removeFromParent();
      onGone();
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_isJumping) return;
    _isJumping = true;
    _time = 0;
    game.sound.playEffect(SoundEffect.jump);
  }
}
