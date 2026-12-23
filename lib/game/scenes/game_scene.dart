import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/extensions.dart';
import 'package:flame_bloc/flame_bloc.dart';

import '../../bloc/cubits.dart';
import '../../bloc/game_bloc.dart';
import '../../core/board.dart';
import '../../core/rules.dart';
import '../components/frog.dart';
import '../components/leaf_button.dart';
import '../components/pond.dart';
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
      GameStatus.paused => _PauseOverlay(state.mode),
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
        FlameBlocListenable<GameBloc, GameState> {
  late final Frog _frog;
  final _leaves = <int, _Leaf>{};
  GameState? _shown;
  double _second = 0;

  @override
  void onLoad() {
    addAll([
      SpriteComponent(sprite: game.sprite('bg_water.png')),
      TapArea.fullScreen(onTap: _onTap),
      for (var i = 0; i < 8; i++) DriftingLeaf(priority: 2),
      _frog = Frog(
        onLanded: () => game.gameBloc.add(const JumpLanded()),
        priority: 6,
      ),
      for (var i = 0; i < 4; i++) Fly(toRight: i.isEven, priority: 8),
      for (final (file, x, y) in const [
        ('overlay002.png', -10.0, 380.0),
        ('overlay003.png', 616.0, 380.0),
        ('overlay001.png', -10.0, 92.0),
        ('overlay004.png', 735.0, 189.0),
      ])
        SpriteComponent(
          sprite: game.sprite(file),
          position: Vector2(x, y),
          priority: 10,
        ),
      LightRays(priority: 11),
    ]);
  }

  void _onTap(Offset position) {
    final direction = directionFromTap(position, bloc.state.board.cell);
    if (direction != null) bloc.add(JumpRequested(direction));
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
  _Leaf(this._cell) : super(priority: 4);

  static final _random = Random();
  final int _cell;

  @override
  void onLoad() {
    sprite = game.sprite('leaf00${_random.nextInt(6) + 1}.png');
    anchor = Anchor.center;
    position = leafPosition(_cell).toVector2() + size / 2;
    scale = Vector2(_random.nextBool() ? 1 : -1, _random.nextBool() ? 1 : -1);
  }
}

class _Hud extends Component
    with
        HasGameReference<ScoggerGame>,
        FlameBlocListenable<GameBloc, GameState> {
  _Hud() : super(priority: 12);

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
      onPressed: game.sound.toggle,
    );
    void showSound(bool enabled) => audioButton.baseFrame = enabled ? 0 : 1;

    addAll([
      word,
      _number,
      SpriteComponent(
        sprite: game.sprite('button_container.png'),
        position: Vector2(canvasWidth - 273, 0),
      ),
      // Taps between the buttons must not move the frog.
      TapArea(position: Vector2(canvasWidth - 273, 0), size: Vector2(273, 74)),
      SpriteButton(
        frames: game.frames('button_undo.png', 2),
        position: Vector2(554, 5),
        onPressed: () => bloc.add(const JumpUndone()),
      ),
      SpriteButton(
        frames: game.frames('button_pause.png', 2),
        position: Vector2(614, 5),
        onPressed: () => bloc.add(const GamePaused()),
      ),
      audioButton,
      SpriteButton(
        frames: game.frames('button_retry.png', 2),
        position: Vector2(732, 5),
        onPressed: () => bloc.add(const LevelRetried()),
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
      _number.text = '${state.number}/${state.total}';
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
      ),
      SpriteComponent(
        sprite: game.frames('starsbig.png', 3)[_stars - 1],
        position: Vector2(355, 222.7),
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
  _PauseOverlay(this._mode);

  final GameMode _mode;

  @override
  void onLoad() {
    final l10n = game.l10n;
    final hasLevelSelect = _mode == GameMode.hundred;
    addAll([
      TapArea.fullScreen(),
      SpriteComponent(sprite: game.sprite('bg_pausescreen.png')),
      Label(
        l10n.pause,
        fontSize: 90,
        color: lightBlueTextColor,
        position: Vector2(canvasWidth / 2, 160),
        anchor: Anchor.topCenter,
      ),
      LeafButton(
        text: l10n.resume,
        slot: hasLevelSelect ? -1 : -0.625,
        onPressed: () => game.gameBloc.add(const GameResumed()),
      ),
      if (hasLevelSelect)
        LeafButton(
          text: l10n.levelSelect,
          slot: 0,
          onPressed: () => _leave(game, AppScreen.levelSelect),
        ),
      LeafButton(
        text: l10n.mainMenu,
        slot: hasLevelSelect ? 1 : 0.625,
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
      SpriteComponent(sprite: game.sprite('bg_gamecomplete.png')),
      Label(
        game.l10n.congratulations,
        fontSize: 34,
        color: orangeTextColor,
        maxWidth: 260,
        position: Vector2(136, 309),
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

void _leave(ScoggerGame game, AppScreen screen) {
  game.gameBloc.add(const GameExited());
  game.navigation.show(screen);
}
