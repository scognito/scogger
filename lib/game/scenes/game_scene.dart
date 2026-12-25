import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/extensions.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:flutter/animation.dart' show Cubic, Curves;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' show IconData, Icons;

import '../../bloc/cubits.dart';
import '../../bloc/game_bloc.dart';
import '../../core/board.dart';
import '../../core/direction.dart';
import '../../core/level.dart' show gridSize;
import '../../core/rules.dart';
import '../../data/progress.dart';
import '../components/frog.dart';
import '../components/leaf_button.dart';
import '../components/motion.dart';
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
  final _hints = Component(priority: 12);
  GameState? _shown;

  @override
  void onLoad() {
    addAll([
      Backdrop('bg_water.png'),
      TapArea.fullScreen(onTap: _onTap),
      for (var i = 0; i < 8; i++) DriftingLeaf(priority: 2),
      _frog = Frog(
        onLanded: () {
          _leaves[bloc.state.board.cell]?.dip();
          bloc.add(const JumpLanded());
        },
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
      _hints,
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
  void onInitialState(GameState state) => onNewState(state);

  @override
  void onNewState(GameState state) {
    final shown = _shown;
    _shown = state;
    if (shown?.attempt != state.attempt) {
      _growLeaves(state);
      _frog.place(state.board);
    } else if (shown?.board != state.board) {
      if (state.isJumping) {
        final left = state.history.last;
        _frog.jump(left, state.board);
        add(Ripple(position: _centerOf(left.cell), priority: 3));
      } else {
        _frog.place(state.board);
      }
    }
    _showLeaves(state.board);
    _showHints(state);
  }

  Vector2 _centerOf(int cell) =>
      (game.boardLayout.leafPosition(cell) & leafSize).center.toVector2();

  void _growLeaves(GameState state) {
    removeAll(_leaves.values);
    _leaves
      ..clear()
      ..addAll({
        for (final cell in state.level.leaves)
          cell: _Leaf(cell, delay: _growDelay(cell, state.board)),
      });
    addAll(_leaves.values);
  }

  /// Until level 1 has been completed, arrows show where the frog can go.
  void _showHints(GameState state) {
    _hints.removeAll(_hints.children);
    if (state.levelIndex != 0 ||
        state.isJumping ||
        game.progress.state.stars.first != notPlayed) {
      return;
    }
    for (final direction in Direction.values) {
      final next = state.board.jump(direction);
      if (next == null) continue;
      _hints.add(HintArrow(position: _centerOf(next.cell)));
    }
  }

  /// Leaves come up one after another, starting from the frog.
  double _growDelay(int cell, Board board) {
    final dx = cell % gridSize - board.x;
    final dy = cell ~/ gridSize - board.y;
    return 0.045 * sqrt(dx * dx + dy * dy);
  }

  void _showLeaves(Board board) {
    for (final MapEntry(key: cell, value: leaf) in _leaves.entries) {
      leaf.isUp = board.hasLeaf(cell);
    }
  }
}

class _Leaf extends SpriteComponent
    with HasGameReference<ScoggerGame>, HasVisibility {
  /// The artwork is larger than [leafSize], to stay sharp on large screens.
  _Leaf(this._cell, {required this._delay})
    : super(size: leafSize.toVector2(), priority: 4);

  static const _growSeconds = 0.3;
  static const _sinkSeconds = 0.35;
  static const _dipSeconds = 0.3;

  static final _random = Random();
  final int _cell;
  final _flip = Vector2(
    _random.nextBool() ? 1 : -1,
    _random.nextBool() ? 1 : -1,
  );
  double _delay;

  /// Whether the leaf floats, or has gone under water.
  bool isUp = true;

  /// From 0 (under water) to 1 (floating).
  double _height = 0;
  double _sinceDip = _dipSeconds;

  /// Shrinks for a moment, under the weight of the landing frog.
  void dip() => _sinceDip = 0;

  @override
  void onLoad() {
    sprite = game.sprite('leaf00${_random.nextInt(6) + 1}.png');
    anchor = Anchor.center;
    _pose();
  }

  /// Also called when the leaf is added.
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _pose();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_delay > 0 && isUp) {
      _delay -= dt;
      return;
    }
    final isDipping = _sinceDip < _dipSeconds;
    if (isDipping) _sinceDip = min(_dipSeconds, _sinceDip + dt);
    if (!isDipping && _height == (isUp ? 1 : 0)) return;
    final change = isUp ? dt / _growSeconds : -dt / _sinkSeconds;
    _height = (_height + change).clamp(0, 1);
    _pose();
  }

  void _pose() {
    isVisible = _height > 0;
    opacity = _height;
    final dip = 1 - 0.18 * sin(pi * _sinceDip / _dipSeconds);
    scale =
        _flip *
        dip *
        (isUp ? Curves.easeOutBack.transform(_height) : 0.7 + 0.3 * _height);
    position = (game.boardLayout.leafPosition(_cell) & leafSize).center
        .toVector2();
    if (!isUp) position.y += 10 * (1 - _height);
  }
}

class _Hud extends Component
    with
        HasGameReference<ScoggerGame>,
        FlameBlocListenable<GameBloc, GameState> {
  _Hud() : super(priority: 12);

  late final Label _number;
  late final IconTile _undo;
  late final IconTile _retry;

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
      fontSize: 47,
      color: hudTextColor,
      position: Vector2(word.x + word.width + 8, 13),
    );
    final audioButton = _button(
      Icons.volume_up_rounded,
      x: 698,
      onPressed: game.sound.toggle,
    );
    _undo = _button(
      Icons.undo_rounded,
      x: 578,
      onPressed: () => bloc.add(const JumpUndone()),
    );
    _retry = _button(
      Icons.refresh_rounded,
      x: 758,
      onPressed: () => bloc.add(const LevelRetried()),
    );
    void showSound(bool enabled) => audioButton.icon = enabled
        ? Icons.volume_up_rounded
        : Icons.volume_off_rounded;

    addAll([
      EdgeGroup(Anchor.topLeft, avoidCutout: true, children: [word, _number]),
      EdgeGroup(
        Anchor.topRight,
        avoidCutout: true,
        children: [
          _undo,
          _button(
            Icons.pause_rounded,
            x: 638,
            onPressed: () => bloc.add(const GamePaused()),
          ),
          audioButton,
          _retry,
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
  void onNewState(GameState state) {
    _number.text = '${state.number}/$levelCount';
    _undo.pulsing = _retry.pulsing = state.isStuck;
  }

  IconTile _button(
    IconData icon, {
    required double x,
    required void Function() onPressed,
  }) => IconTile(
    game: game,
    icon: icon,
    center: Vector2(x, 33),
    onPressed: onPressed,
  );
}

class _LevelCompleteOverlay extends Component
    with HasGameReference<ScoggerGame> {
  _LevelCompleteOverlay(this._stars);

  final int _stars;
  static final _starSize = Vector2(196 / maxStars, 63);

  /// The last row of the sheet shows all three stars.
  Sprite _starSprite(int i) =>
      game.frames('starsbig.png', 3, columns: maxStars)[6 + i];

  Vector2 _starCenter(int i) =>
      Vector2(437.6 + _starSize.x * (i + 0.5), 60.2 + _starSize.y / 2);

  @override
  void onLoad() {
    final l10n = game.l10n;
    addAll([
      TapArea.fullScreen(),
      _panel(),
      for (var i = 0; i < _stars; i++)
        LandingStar(
          sprite: _starSprite(i),
          position: _starCenter(i),
          size: _starSize.clone(),
          delay: 0.45 + 0.28 * i,
        ),
      LeafButton(
        text: l10n.mainMenu,
        icon: Icons.home_rounded,
        slot: -1,
        withTongue: false,
        onPressed: () => _leave(game, AppScreen.title),
      ),
      LeafButton(
        text: l10n.retry,
        icon: Icons.refresh_rounded,
        slot: 0,
        withTongue: false,
        onPressed: () => game.gameBloc.add(const LevelRetried()),
      ),
      LeafButton(
        text: l10n.next,
        icon: Icons.arrow_forward_rounded,
        slot: 1,
        withTongue: false,
        onPressed: () => game.gameBloc.add(const NextLevelStarted()),
      ),
    ]);
  }

  /// Panel that drops in from above the screen.
  Component _panel() {
    final distance = Vector2(0, 340 - game.visibleArea.top);
    return PositionComponent(
      position: -distance,
      children: [
        SpriteComponent(
          sprite: game.sprite('splash_levelcomplete.png'),
          position: Vector2(165, 50.7),
          size: Vector2(470, 284),
        ),
        // Empty places, which the earned stars cover.
        for (var i = 0; i < maxStars; i++)
          SpriteComponent(
            sprite: _starSprite(i),
            position: _starCenter(i),
            size: _starSize.clone(),
            anchor: Anchor.center,
            paint: Paint()
              ..color = const Color(0x59000000)
              ..colorFilter = const ColorFilter.mode(
                hudTextColor,
                BlendMode.srcIn,
              ),
          ),
        Label(
          game.l10n.wellDone,
          fontSize: 58,
          color: orangeTextColor,
          maxWidth: 400,
          position: Vector2(canvasWidth / 2, 130),
          anchor: Anchor.topCenter,
        ),
        Label(
          game.l10n.levelComplete,
          fontSize: 34,
          color: greenTextColor,
          maxWidth: 400,
          position: Vector2(canvasWidth / 2, 190),
          anchor: Anchor.topCenter,
        ),
        MoveByEffect(
          distance,
          EffectController(
            duration: 0.5,
            curve: const Cubic(0.2, 1.25, 0.4, 1),
          ),
        ),
      ],
    );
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
        color: hudTextColor,
        position: Vector2(canvasWidth / 2, 160),
        anchor: Anchor.topCenter,
      ),
      LeafButton(
        text: l10n.resume,
        icon: Icons.play_arrow_rounded,
        slot: -1,
        onPressed: () => game.gameBloc.add(const GameResumed()),
      ),
      LeafButton(
        text: l10n.levelSelect,
        icon: Icons.apps_rounded,
        slot: 0,
        onPressed: () {
          game.levelSelect.showLevel(game.gameBloc.state.levelIndex);
          _leave(game, AppScreen.levelSelect);
        },
      ),
      LeafButton(
        text: l10n.mainMenu,
        icon: Icons.home_rounded,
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
      _TotalStars(),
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

/// Stars earned in the whole game, on a panel like the frog's speech bubble.
class _TotalStars extends PositionComponent with HasGameReference<ScoggerGame> {
  _TotalStars() : super(position: Vector2(132, 384), size: Vector2(290, 80));

  static final _fill = Paint()..color = const Color(0xFFFFFFFF);
  static final _border = Paint()
    ..color = const Color(0xFF35B5F0)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4;

  final _content = Component();

  @override
  void onLoad() {
    addAll([
      _content,
      // The last level is saved just after this screen appears.
      FlameBlocListener<ProgressCubit, Progress>(
        bloc: game.progress,
        onInitialState: _show,
        onNewState: _show,
      ),
    ]);
  }

  void _show(Progress progress) {
    const max = levelCount * maxStars;
    final total = progress.totalStars;
    final label = Label(
      '$total/$max',
      fontSize: 34,
      color: hudTextColor,
      position: Vector2(width / 2 + 20, 27),
      anchor: Anchor.center,
    );
    _content
      ..removeAll(_content.children)
      ..addAll([
        label,
        SpriteComponent(
          sprite: game.frames('starsbig.png', 3, columns: maxStars)[6],
          position: Vector2(label.x - label.width / 2 - 24, 25),
          size: Vector2(41, 40),
          anchor: Anchor.center,
        ),
        Label(
          total == max ? game.l10n.allStars : game.l10n.missingStars,
          fontSize: 20,
          color: orangeTextColor,
          maxWidth: width - 30,
          position: Vector2(width / 2, 60),
          anchor: Anchor.center,
        ),
      ]);
  }

  @override
  void render(Canvas canvas) {
    final shape = RRect.fromRectAndRadius(
      size.toRect(),
      const Radius.circular(16),
    );
    canvas
      ..drawRRect(shape, _fill)
      ..drawRRect(shape, _border);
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
