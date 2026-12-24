import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show EdgeInsets, KeyEventResult;

import '../bloc/cubits.dart';
import '../bloc/game_bloc.dart';
import '../data/progress.dart';
import '../l10n/app_localizations.dart';
import 'components/motion.dart';
import 'layout.dart';
import 'scenes/game_scene.dart';
import 'scenes/level_select_scene.dart';
import 'scenes/title_scene.dart';

/// Requests that the game hands over to the Flutter side.
abstract interface class PlatformActions {
  /// Does the same as the Back button of Android.
  void goBack();

  /// Whether the platform lets an app close itself.
  bool get canExit;
  void exitApp();
  void confirmErase();
  void maybeAskForRating();
  void openUrl(String url);

  /// Space taken by the camera cutout, in screen pixels.
  EdgeInsets get cutout;
}

/// Draws the current screen. All state lives in the blocs, so this object can
/// be recreated at any time, for example when the language changes.
class ScoggerGame extends FlameGame with HasKeyboardHandlerComponents {
  ScoggerGame({
    required this.l10n,
    required this.actions,
    required this.navigation,
    required this.gameBloc,
    required this.progress,
    required this.title,
    required this.levelSelect,
    required this.sound,
  });

  static const _images = [
    'bg_game_complete.jpg',
    'bg_pause.jpg',
    'bg_titlescreen.jpg',
    'bg_water.png',
    'bgleaf001.png',
    'bgleaf002.png',
    'bgleaf003.png',
    'button_arrow_left.png',
    'button_arrow_right.png',
    'button_audio.png',
    'button_container.png',
    'button_icon_level.png',
    'button_option.png',
    'button_pause.png',
    'button_retry.png',
    'button_undo.png',
    'fly.png',
    'frog_title_blink.png',
    'frog_title_jump.png',
    'frogFrames.png',
    'fx_lightrays.png',
    'leaf001.png',
    'leaf002.png',
    'leaf003.png',
    'leaf004.png',
    'leaf005.png',
    'leaf006.png',
    'overlay001.png',
    'overlay002.png',
    'overlay003.png',
    'overlay004.png',
    'overlay_l.png',
    'overlay_r.png',
    'select_blob.png',
    'splash_game_complete.png',
    'splash_levelcomplete.png',
    'splash_message.png',
    'splash_pause.png',
    'stars.png',
    'starsbig.png',
    'title_leaf.png',
    'title_leaf_bottom.png',
    'title_logo.png',
    'title_shadow.png',
    'tongue.png',
  ];

  final AppLocalizations l10n;
  final PlatformActions actions;
  final NavigationCubit navigation;
  final GameBloc gameBloc;
  final ProgressCubit progress;
  final TitleCubit title;
  final LevelSelectCubit levelSelect;
  final SoundCubit sound;

  /// Part of the world on screen. It always contains the 800x480 canvas.
  Rect get visibleArea => visibleAreaFor(canvasSize.toSize());

  /// Positions for the current level.
  BoardLayout get boardLayout =>
      BoardLayout(visibleArea, leaves: gameBloc.state.level.leaves);

  /// The [visibleArea] without the camera cutout.
  Rect get safeArea {
    final cutout = actions.cutout / zoomFor(canvasSize.toSize());
    return cutout.deflateRect(visibleArea);
  }

  @override
  Color backgroundColor() => waterColor;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..visibleGameSize = Vector2(canvasWidth, canvasHeight)
      ..position = Vector2(canvasWidth / 2, canvasHeight / 2);
    await images.loadAll(_images);
    await world.add(
      FlameMultiBlocProvider(
        providers: [
          FlameBlocProvider<NavigationCubit, AppScreen>.value(
            value: navigation,
          ),
          FlameBlocProvider<GameBloc, GameState>.value(value: gameBloc),
          FlameBlocProvider<ProgressCubit, Progress>.value(value: progress),
          FlameBlocProvider<TitleCubit, TitleState>.value(value: title),
          FlameBlocProvider<LevelSelectCubit, int>.value(value: levelSelect),
          FlameBlocProvider<SoundCubit, bool>.value(value: sound),
        ],
        children: [_SceneHost()],
      ),
    );
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event.logicalKey != LogicalKeyboardKey.escape) {
      return super.onKeyEvent(event, keysPressed);
    }
    if (event is KeyDownEvent) actions.goBack();
    return KeyEventResult.handled;
  }
}

/// Keeps only the scene of the current screen mounted.
class _SceneHost extends Component
    with
        HasGameReference<ScoggerGame>,
        FlameBlocListenable<NavigationCubit, AppScreen> {
  Component? _scene;

  @override
  void onInitialState(AppScreen state) => _show(state);

  @override
  void onNewState(AppScreen state) => _show(state);

  void _show(AppScreen screen) {
    if (_scene case final old?) {
      removeAll(children.whereType<ScreenFade>());
      add(ScreenFade.of(game));
      old.removeFromParent();
    }
    add(
      _scene = switch (screen) {
        AppScreen.title => TitleScene(),
        AppScreen.levelSelect => LevelSelectScene(),
        AppScreen.game => GameScene(),
      },
    );
  }
}
