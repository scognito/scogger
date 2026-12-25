import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:material_ui/material_ui.dart' show Color, IconData, Icons;

import '../../bloc/cubits.dart';
import '../../bloc/game_bloc.dart';
import '../../core/rules.dart';
import '../../data/progress.dart';
import '../components/leaf_button.dart';
import '../components/screen_edges.dart';
import '../components/sprites.dart';
import '../layout.dart';
import '../scogger_game.dart';

const _white = Color(0xFFFFFFFF);
const _buttonSize = 68.0;
const _smallScale = 0.75;

/// Pages of 20 levels, with the stars earned so far.
class LevelSelectScene extends Component
    with
        HasGameReference<ScoggerGame>,
        FlameBlocListenable<LevelSelectCubit, int> {
  static const _slideSeconds = 0.3;

  final _pages = Component();
  PositionComponent? _page;
  int _shownPage = 0;
  final _reset = EdgeGroup(Anchor.bottomRight, avoidCutout: true);
  final _total = Component();
  late final Label _pageLabel;

  @override
  void onLoad() {
    const arrowY = (canvasHeight - _buttonSize) / 2;
    addAll([
      Backdrop('bg_water.png'),
      _SwipeArea(
        onLeft: game.levelSelect.nextPage,
        onRight: game.levelSelect.previousPage,
      ),
      _pages,
      SpriteButton(
        frames: game.frames('button_arrow_left.png', 2),
        position: Vector2(20, arrowY),
        size: Vector2.all(_buttonSize),
        onPressed: game.levelSelect.previousPage,
      ),
      SpriteButton(
        frames: game.frames('button_arrow_right.png', 2),
        position: Vector2(canvasWidth - 88, arrowY),
        size: Vector2.all(_buttonSize),
        onPressed: game.levelSelect.nextPage,
      ),
      _pageLabel = Label(
        '',
        fontSize: 34,
        color: _white,
        position: Vector2(canvasWidth / 2, 420),
        anchor: Anchor.topCenter,
      ),
      EdgeGroup(
        Anchor.bottomLeft,
        avoidCutout: true,
        children: [
          _smallButton(
            game.l10n.mainMenu,
            icon: Icons.home_rounded,
            x: 8,
            onPressed: () => game.navigation.show(AppScreen.title),
          ),
        ],
      ),
      _reset,
      _total,
      FlameBlocListener<ProgressCubit, Progress>(
        bloc: game.progress,
        onNewState: (_) => _show(),
      ),
    ]);
  }

  /// Button in a bottom corner. Its shadow falls outside the screen.
  Component _smallButton(
    String text, {
    IconData? icon,
    required double x,
    required void Function() onPressed,
  }) =>
      LeafButton(
          text: text,
          icon: icon,
          slot: 0,
          withTongue: false,
          onPressed: onPressed,
        )
        ..position = Vector2(x, 427)
        ..scale = Vector2.all(_smallScale);

  @override
  void onInitialState(int state) => _show();

  @override
  void onNewState(int state) {
    final leaving = _page;
    final direction = (state - _shownPage).sign;
    _show(keepOld: true);
    final distance = Vector2(direction * game.visibleArea.width, 0);
    if (leaving != null) {
      leaving
        ..removeAll(leaving.children.whereType<Effect>())
        ..add(_slide(-distance, onComplete: leaving.removeFromParent));
    }
    _page!
      ..position = distance
      ..add(_slide(-distance));
  }

  Effect _slide(Vector2 distance, {void Function()? onComplete}) =>
      MoveByEffect(
        distance,
        EffectController(duration: _slideSeconds, curve: Curves.easeOutCubic),
        onComplete: onComplete,
      );

  /// Builds the current page, in place of the old one unless that slides out.
  void _show({bool keepOld = false}) {
    final page = bloc.state;
    _pageLabel.text = '${page + 1}/${LevelSelectCubit.pageCount}';
    if (!keepOld) _pages.removeAll(_pages.children);
    _shownPage = page;
    final tiles = _page = PositionComponent();
    _pages.add(tiles);
    final progress = game.progress.state;
    final total = Label(
      '${progress.totalStars}/${levelCount * maxStars}',
      fontSize: 24,
      color: hudTextColor,
      position: Vector2(canvasWidth / 2 + 17, 20),
      anchor: Anchor.center,
    );
    _total
      ..removeAll(_total.children)
      ..addAll([
        total,
        SpriteComponent(
          sprite: game.frames('starsbig.png', 3, columns: 3)[6],
          position: Vector2(total.x - total.width / 2 - 19, 18),
          size: Vector2(35, 34),
          anchor: Anchor.center,
        ),
      ]);
    _reset.removeAll(_reset.children);
    if (!progress.isEmpty) {
      _reset.add(
        _smallButton(
          game.l10n.reset,
          x: canvasWidth - 8 - 150 * _smallScale,
          onPressed: game.actions.confirmErase,
        ),
      );
    }
    for (var i = 0; i < LevelSelectCubit.levelsPerPage; i++) {
      tiles.add(
        _tile(
          page * LevelSelectCubit.levelsPerPage + i,
          Vector2(122 + 122.0 * (i % 5), 38 + 102.0 * (i ~/ 5)),
          progress,
        ),
      );
    }
  }

  Component _tile(int index, Vector2 position, Progress progress) {
    final unlocked = progress.isUnlocked(index);
    final stars = progress.stars[index];
    return SpriteButton(
        frames: game.frames('button_icon_level.png', 4),
        position: position,
        size: Vector2.all(_buttonSize),
        onPressed: () {
          if (!unlocked) return;
          game.gameBloc.add(LevelStarted(index));
          game.navigation.show(AppScreen.game);
        },
      )
      ..baseFrame = unlocked ? 0 : 2
      ..pulsing = index == progress.nextLevel
      ..addAll([
        if (unlocked)
          Label(
            '${index + 1}',
            fontSize: 34,
            color: _white,
            maxWidth: 44,
            position: Vector2.all(34),
            anchor: Anchor.center,
          ),
        if (stars != notPlayed && stars > 0)
          SpriteComponent(
            sprite: game.frames('stars.png', 3)[stars - 1],
            position: Vector2(34, 68),
            size: Vector2(102, 43),
            anchor: Anchor.center,
          ),
      ]);
  }
}

/// Covers the whole screen and reports horizontal swipes. Taps on the levels
/// are not affected.
class _SwipeArea extends PositionComponent with DragCallbacks {
  _SwipeArea({required this.onLeft, required this.onRight});

  static const _minDistance = 60.0;

  final void Function() onLeft;
  final void Function() onRight;
  final _moved = Vector2.zero();

  @override
  bool containsLocalPoint(Vector2 point) => true;

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _moved.setZero();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) => _moved.add(event.localDelta);

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (_moved.x.abs() < _minDistance || _moved.x.abs() < _moved.y.abs()) {
      return;
    }
    _moved.x < 0 ? onLeft() : onRight();
  }
}
