import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:flutter/painting.dart' show Color;

import '../../bloc/cubits.dart';
import '../../bloc/game_bloc.dart';
import '../../core/rules.dart';
import '../../data/progress.dart';
import '../components/screen_edges.dart';
import '../components/sprites.dart';
import '../layout.dart';
import '../scogger_game.dart';

const _white = Color(0xFFFFFFFF);

/// Pages of 20 levels, with the stars earned so far.
class LevelSelectScene extends Component
    with
        HasGameReference<ScoggerGame>,
        FlameBlocListenable<LevelSelectCubit, int> {
  final _tiles = Component();
  late final Label _pageLabel;

  @override
  void onLoad() {
    const arrowY = (canvasHeight - 68) / 2;
    addAll([
      Backdrop('bg_water.png'),
      SpriteButton(
        frames: game.frames('button_arrow_left.png', 2),
        position: Vector2(20, arrowY),
        onPressed: game.levelSelect.previousPage,
      ),
      SpriteButton(
        frames: game.frames('button_arrow_right.png', 2),
        position: Vector2(canvasWidth - 88, arrowY),
        onPressed: game.levelSelect.nextPage,
      ),
      _pageLabel = Label(
        '',
        fontSize: 34,
        color: _white,
        position: Vector2(canvasWidth / 2, 420),
        anchor: Anchor.topCenter,
      ),
      _tiles,
    ]);
  }

  @override
  void onInitialState(int state) => onNewState(state);

  @override
  void onNewState(int state) {
    _pageLabel.text = '${state + 1}/${LevelSelectCubit.pageCount}';
    _tiles.removeAll(_tiles.children);
    final progress = game.progress.state;
    for (var i = 0; i < LevelSelectCubit.levelsPerPage; i++) {
      _tiles.add(
        _tile(
          state * LevelSelectCubit.levelsPerPage + i,
          Vector2(122 + 122.0 * (i % 5), 38 + 102.0 * (i ~/ 5)),
          progress,
        ),
      );
    }
  }

  Component _tile(int index, Vector2 position, Progress progress) {
    final unlocked = progress.isUnlocked(index);
    final stars = progress.hundred[index];
    return SpriteButton(
        frames: game.frames('button_icon_level.png', 4),
        position: position,
        onPressed: () {
          if (!unlocked) return;
          game.gameBloc.add(HundredLevelStarted(index));
          game.navigation.show(AppScreen.game);
        },
      )
      ..baseFrame = unlocked ? 0 : 2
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
            anchor: Anchor.center,
          ),
      ]);
  }
}
