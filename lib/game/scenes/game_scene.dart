import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/extensions.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:flutter/services.dart';

import '../../bloc/cubits.dart';
import '../../bloc/game_bloc.dart';
import '../../core/board.dart';
import '../../core/direction.dart';
import '../../core/rules.dart';
import '../components/frog.dart';
import '../components/leaf_button.dart';
import '../components/pond.dart';
import '../components/screen_edges.dart';
import '../components/sprites.dart';
import '../layout.dart';
import '../scogger_game.dart';

/// Gameplay, with the overlays shown when it is paused or completed.
class GameScene extends Component
    with
        HasGameReference<ScoggerGame>,
        FlameBlocListenable<GameBloc, GameState> {
  final _pond = _Pond();
  Component? _overlay;
  GameStatus? _shownStatus;

  @override
  void onLoad() {
    addAll([_pond, _Hud()]);
  }

  @override
  void onInitialState(GameState state) => onNewState(state);

  @override
  void onNewState(GameState state) {
    _pond.timeScale =
        state.status == GameStatus.playing ||
            state.status == GameStatus.levelComplete
        ? 1
        : 0;
    if (state.status == _shownStatus) return;
    _shownStatus = state.status;
    _overlay?.removeFromParent();
    _overlay = switch (state.status) {
      GameStatus.idle || GameStatus.playing => null,
      GameStatus.paused => _PauseOverlay(),
      GameStatus.levelComplete => _LevelCompleteOverlay(state.stars),
      GameStatus.gameComplete => _GameCompleteOverlay(),
    };
    if (_overlay case final overlay?) add(overlay..priority = 30);
  }
}

/// Everything that moves. Its time stops while the game is paused.
class _Pond extends Component
    with
        HasGameReference<ScoggerGame>,
        HasTimeScale,
        KeyboardHandler,
        FlameBlocListenable<GameBloc, GameState> {
  late final Frog _frog;
  final _leaves = <int, _Leaf>{};
  GameState? _shown;
  double _second = 0;

  @override
  void onLoad() {
    addAll([
      Backdrop('bg_water.png'),
      TapArea.fullScreen(onTap: _onTap),
      for (var i = 0; i < 8; i++) DriftingLeaf(priority: 2),
      _frog = Frog(
        onLanded: () => game.gameBloc.add(const JumpLanded()),
        priority: 6,
      ),
      for (var i = 0; i < 4; i++) Fly(toRight: i.isEven, priority: 8),
      for (final (file, x, y, edge) in const [
        ('overlay002.png', -10.0, 380.0, Anchor.bottomLeft),
        ('overlay003.png', 616.0, 380.0, Anchor.bottomRight),
        ('overlay001.png', -10.0, 92.0, Anchor.centerLeft),
        ('overlay004.png', 735.0, 189.0, Anchor.centerRight),
      ])
        EdgeGroup(
          edge,
          priority: 10,
          children: [grass(game, file, position: Vector2(x, y))],
        ),
      LightRays(priority: 11),
    ]);
  }

  void _onTap(Offset position) {
    final direction = game.boardLayout.directionFromTap(
      position,
      bloc.state.board.cell,
    );
    if (direction != null) bloc.add(JumpRequested(direction));
  }

  /// Arrow keys jump once per press. Returns whether other components may also
  /// handle the key.
  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => Direction.up,
      LogicalKeyboardKey.arrowDown => Direction.down,
      LogicalKeyboardKey.arrowLeft => Direction.left,
      LogicalKeyboardKey.arrowRight => Direction.right,
      _ => null,
    };
    if (direction == null) return true;
    if (event is KeyDownEvent) bloc.add(JumpRequested(direction));
    return false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _second += dt;
    if (_second >= 1) {
      _second -= 1;
      bloc.add(const SecondElapsed());
    }
  }

  @override
  void onInitialState(GameState state) => onNewState(state);

  @override
  void onNewState(GameState state) {
    final shown = _shown;
    _shown = state;
    if (shown?.attempt != state.attempt) {
      _second = 0;
      _growLeaves(state);
      _frog.place(state.board);
    } else if (shown?.board != state.board) {
      if (state.isJumping) {
        _frog.jump(state.history.last, state.board);
      } else {
        _frog.place(state.board);
      }
    }
    _showLeaves(state.board);
  }

  void _growLeaves(GameState state) {
    removeAll(_leaves.values);
    _leaves
      ..clear()
      ..addAll({for (final cell in state.level.leaves) cell: _Leaf(cell)});
    addAll(_leaves.values);
  }

  void _showLeaves(Board board) {
    for (final MapEntry(key: cell, value: leaf) in _leaves.entries) {
      leaf.isVisible = board.hasLeaf(cell);
    }
  }
}

class _Leaf extends SpriteComponent
    with HasGameReference<ScoggerGame>, HasVisibility {
  /// The artwork is larger than [leafSize], to stay sharp on large screens.
  _Leaf(this._cell) : super(size: leafSize.toVector2(), priority: 4);

  static final _random = Random();
  final int _cell;

  @override
  void onLoad() {
    sprite = game.sprite('leaf00${_random.nextInt(6) + 1}.png');
    anchor = Anchor.center;
    scale = Vector2(_random.nextBool() ? 1 : -1, _random.nextBool() ? 1 : -1);
  }

  /// Also called when the leaf is added.
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    position = (game.boardLayout.leafPosition(_cell) & leafSize).center
        .toVector2();
  }
}

class _Hud extends Component
    with
        HasGameReference<ScoggerGame>,
        FlameBlocListenable<GameBloc, GameState> {
  _Hud() : super(priority: 12);

  static final _buttonSize = Vector2(49, 49.5);

  late final Label _number;

  @override
  void onLoad() {
    final word = Label(
      game.l10n.level,
      fontSize: 24,
      color: hudTextColor,
      position: Vector2(12, 18),
    );
    _number = Label(
      '',
      fontSize: 58,
      color: hudTextColor,
      position: Vector2(word.x + word.width + 8, 6),
    );
    final audioButton = SpriteButton(
      frames: game.frames('button_audio.png', 2),
      position: Vector2(671, 5),
      size: _buttonSize.clone(),
      onPressed: game.sound.toggle,
    );
    void showSound(bool enabled) => audioButton.baseFrame = enabled ? 0 : 1;

    addAll([
      EdgeGroup(Anchor.topLeft, avoidCutout: true, children: [word, _number]),
      _ButtonBar(),
      EdgeGroup(
        Anchor.topRight,
        avoidCutout: true,
        children: [
          SpriteButton(
            frames: game.frames('button_undo.png', 2),
            position: Vector2(554, 5),
            size: _buttonSize.clone(),
            onPressed: () => bloc.add(const JumpUndone()),
          ),
          SpriteButton(
            frames: game.frames('button_pause.png', 2),
            position: Vector2(614, 5),
            size: _buttonSize.clone(),
            onPressed: () => bloc.add(const GamePaused()),
          ),
          audioButton,
          SpriteButton(
            frames: game.frames('button_retry.png', 2),
            position: Vector2(732, 5),
            size: _buttonSize.clone(),
            onPressed: () => bloc.add(const LevelRetried()),
          ),
        ],
      ),
      FlameBlocListener<SoundCubit, bool>(
        bloc: game.sound,
        onInitialState: showSound,
        onNewState: showSound,
      ),
    ]);
  }

  @override
  void onInitialState(GameState state) => onNewState(state);

  @override
  void onNewState(GameState state) =>
      _number.text = '${state.number}/$levelCount';
}

/// Panel behind the buttons. It reaches the corner of the screen, even when a
/// camera cutout pushes the buttons inwards.
class _ButtonBar extends SpriteComponent
    with HasGameReference<ScoggerGame>, TapCallbacks {
  static const _width = 273.0;

  @override
  void onLoad() => sprite = game.sprite('button_container.png');

  @override
  void update(double dt) {
    super.update(dt);
    final left = game.safeArea.right - _width;
    position.setValues(left, game.visibleArea.top);
    size.setValues(
      game.visibleArea.right - left,
      74 + game.safeArea.top - game.visibleArea.top,
    );
  }

  /// Taps between the buttons must not move the frog.
  @override
  void onTapDown(TapDownEvent event) {}
}

class _LevelCompleteOverlay extends Component
    with HasGameReference<ScoggerGame> {
  _LevelCompleteOverlay(this._stars);

  final int _stars;

  @override
  void onLoad() {
    final l10n = game.l10n;
    addAll([
      TapArea.fullScreen(),
      SpriteComponent(
        sprite: game.sprite('splash_levelcomplete.png'),
        position: Vector2(165, 50.7),
        size: Vector2(470, 284),
      ),
      SpriteComponent(
        sprite: game.frames('starsbig.png', 3)[_stars - 1],
        position: Vector2(437.6, 60.2),
        size: Vector2(196, 63),
      ),
      Label(
        l10n.wellDone,
        fontSize: 58,
        color: orangeTextColor,
        maxWidth: 400,
        position: Vector2(canvasWidth / 2, 130),
        anchor: Anchor.topCenter,
      ),
      Label(
        l10n.levelComplete,
        fontSize: 34,
        color: greenTextColor,
        maxWidth: 400,
        position: Vector2(canvasWidth / 2, 190),
        anchor: Anchor.topCenter,
      ),
      LeafButton(
        text: l10n.mainMenu,
        slot: -1,
        withTongue: false,
        onPressed: () => _leave(game, AppScreen.title),
      ),
      LeafButton(
        text: l10n.retry,
        slot: 0,
        withTongue: false,
        onPressed: () => game.gameBloc.add(const LevelReplayed()),
      ),
      LeafButton(
        text: l10n.next,
        slot: 1,
        withTongue: false,
        onPressed: () => game.gameBloc.add(const NextLevelStarted()),
      ),
    ]);
  }
}

class _PauseOverlay extends Component with HasGameReference<ScoggerGame> {
  @override
  void onLoad() {
    final l10n = game.l10n;
    addAll([
      TapArea.fullScreen(),
      Backdrop('bg_pause.jpg'),
      SpriteComponent(
        sprite: game.sprite('splash_pause.png'),
        position: Vector2(78.5, 38.3),
        size: Vector2(638.4, 342.7),
      ),
      Label(
        l10n.pause,
        fontSize: 90,
        color: lightBlueTextColor,
        position: Vector2(canvasWidth / 2, 160),
        anchor: Anchor.topCenter,
      ),
      LeafButton(
        text: l10n.resume,
        slot: -1,
        onPressed: () => game.gameBloc.add(const GameResumed()),
      ),
      LeafButton(
        text: l10n.levelSelect,
        slot: 0,
        onPressed: () => _leave(game, AppScreen.levelSelect),
      ),
      LeafButton(
        text: l10n.mainMenu,
        slot: 1,
        onPressed: () => _leave(game, AppScreen.title),
      ),
    ]);
  }
}

class _GameCompleteOverlay extends Component
    with HasGameReference<ScoggerGame> {
  /// Ignores taps at first, so that the screen is not skipped by accident.
  double _untilTap = 3;

  @override
  void onLoad() {
    addAll([
      Backdrop('bg_titlescreen.jpg'),
      _FadedPicture('bg_game_complete.jpg'),
      ...edgeGrass(game),
      SpriteComponent(
        sprite: game.sprite('splash_game_complete.png'),
        size: Vector2(canvasWidth, canvasHeight),
      ),
      Label(
        game.l10n.congratulations,
        fontSize: 34,
        color: orangeTextColor,
        maxWidth: 250,
        position: Vector2(277, 309),
        anchor: Anchor.topCenter,
      ),
      TapArea.fullScreen(
        onTap: (_) {
          if (_untilTap <= 0) _leave(game, AppScreen.title);
        },
      ),
    ]);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _untilTap -= dt;
  }
}

/// Canvas-sized picture that fades out where the screen continues beyond it.
class _FadedPicture extends SpriteComponent with HasGameReference<ScoggerGame> {
  _FadedPicture(this._file) : super(size: Vector2(canvasWidth, canvasHeight));

  static const _fade = 60.0;
  final String _file;

  @override
  void onLoad() => sprite = game.sprite(_file);

  @override
  void render(Canvas canvas) {
    final area = game.visibleArea;
    canvas.saveLayer(size.toRect(), Paint());
    super.render(canvas);
    if (area.left < 0) _mask(canvas, Offset(size.x, 0), _fade / size.x);
    if (area.top < 0) _mask(canvas, Offset(0, size.y), _fade / size.y);
    canvas.restore();
  }

  /// Makes both ends transparent along [axis].
  void _mask(Canvas canvas, Offset axis, double fade) => canvas.drawRect(
    size.toRect(),
    Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = Gradient.linear(
        Offset.zero,
        axis,
        const [
          Color(0x00000000),
          Color(0xFF000000),
          Color(0xFF000000),
          Color(0x00000000),
        ],
        [0, fade, 1 - fade, 1],
      ),
  );
}

void _leave(ScoggerGame game, AppScreen screen) {
  game.gameBloc.add(const GameExited());
  game.navigation.show(screen);
}
