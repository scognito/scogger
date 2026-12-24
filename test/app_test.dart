import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scogger/app/app.dart';
import 'package:scogger/app/game_page.dart';
import 'package:scogger/bloc/cubits.dart';
import 'package:scogger/bloc/game_bloc.dart';
import 'package:scogger/core/board.dart';
import 'package:scogger/core/direction.dart';
import 'package:scogger/data/audio_service.dart';
import 'package:scogger/data/progress.dart';
import 'package:scogger/data/progress_repository.dart';
import 'package:scogger/game/components/frog.dart';
import 'package:scogger/game/components/leaf_button.dart';
import 'package:scogger/game/components/sprites.dart';
import 'package:scogger/game/layout.dart';
import 'package:scogger/game/scogger_game.dart';

import 'helpers.dart';

/// Drives the whole app by tapping on it.
class Robot {
  Robot(this.tester, this.audio);

  final WidgetTester tester;
  final FakeAudio audio;

  static Future<Robot> launch(
    WidgetTester tester, {
    Progress? progress,
    Size size = const Size(800, 480),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final audio = FakeAudio();
    late ProgressRepository repository;
    await tester.runAsync(() async {
      // An imported vote avoids the random rating prompt.
      repository = await loadRepository(legacy: {'voted': 1});
      if (progress != null) await repository.save(progress);
    });
    await tester.pumpWidget(ScoggerApp(repository: repository, audio: audio));
    final robot = Robot(tester, audio);
    // Images are decoded outside of the fake clock.
    for (var i = 0; i < 100 && !robot.game.isLoaded; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await robot.wait(0.2);
    return robot;
  }

  ScoggerGame get game => tester
      .state<GameWidgetState<ScoggerGame>>(find.byType(GameWidget<ScoggerGame>))
      .currentGame;

  BuildContext get _context => tester.element(find.byType(GamePage));
  B bloc<B extends StateStreamableSource<Object?>>() => _context.read<B>();
  GameState get state => bloc<GameBloc>().state;

  Iterable<T> all<T extends Component>() => game.descendants().whereType<T>();

  Future<void> wait(double seconds) async {
    for (var i = 0; i < (seconds * 60).ceil(); i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }
  }

  /// Taps at a position of the 800x480 canvas.
  Future<void> tap(double x, double y) async {
    final view = tester.view.physicalSize;
    final scale = (view.width / canvasWidth) < (view.height / canvasHeight)
        ? view.width / canvasWidth
        : view.height / canvasHeight;
    await tester.tapAt(
      Offset(
        (view.width - canvasWidth * scale) / 2 + x * scale,
        (view.height - canvasHeight * scale) / 2 + y * scale,
      ),
    );
    await wait(0.1);
  }

  Future<void> tapSlot(double slot) => tap(400 + slot * 200, 355);

  Future<void> openMenu() async {
    await tap(490, 240); // The frog.
    await wait(1.2);
  }

  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await wait(0.1);
  }

  Future<void> jump(Direction direction) async {
    final frog = game.boardLayout.frogArea(state.board.cell);
    final target = switch (direction) {
      Direction.right => frog.centerRight.translate(10, 10),
      Direction.left => frog.centerLeft.translate(-10, 10),
      Direction.up => frog.topCenter.translate(0, 20),
      Direction.down => frog.bottomCenter.translate(0, 10),
    };
    await tap(target.dx, target.dy);
    await wait(1.2);
  }
}

void main() {
  testWidgets('plays level 1 from the title, then goes on to level 2', (
    tester,
  ) async {
    final robot = await Robot.launch(tester);
    expect(robot.audio.music, MusicTrack.title);
    await robot.openMenu();
    expect(robot.bloc<TitleCubit>().state.menu, TitleMenu.main);

    await robot.tapSlot(-1.275); // Start
    expect(robot.bloc<NavigationCubit>().state, AppScreen.levelSelect);
    await robot.tap(300, 70); // Level 2 is locked.
    expect(robot.bloc<NavigationCubit>().state, AppScreen.levelSelect);
    await robot.tap(156, 70); // Level 1
    expect(robot.state.status, GameStatus.playing);
    expect(robot.audio.music, MusicTrack.pondA);
    expect(robot.audio.effects, contains(SoundEffect.croak));

    for (final direction in solve(robot.state.level)!) {
      final before = robot.state.board;
      await robot.jump(direction);
      expect(robot.state.board, before.jump(direction));
    }
    expect(robot.state.status, GameStatus.levelComplete);
    expect(robot.audio.music, MusicTrack.levelComplete);
    expect(robot.bloc<ProgressCubit>().state.stars.first, greaterThan(0));

    await robot.tapSlot(1); // Next
    expect(robot.state.number, 2);
    expect(robot.audio.music, MusicTrack.pondB);
  });

  testWidgets('taps land correctly on a wide screen', (tester) async {
    final robot = await Robot.launch(tester, size: const Size(1200, 540));
    await robot.openMenu();
    await robot.tapSlot(0.425); // Credits
    expect(robot.bloc<TitleCubit>().state.dialog, TitleDialog.credits);
    await robot.back();
    expect(robot.bloc<TitleCubit>().state.dialog, TitleDialog.none);
  });

  for (final (name, size) in const [
    ('5:3 phone', Size(800, 480)),
    ('20:9 phone', Size(1826, 818)),
    ('21:9 phone', Size(1680, 720)),
    ('4:3 tablet', Size(1024, 768)),
    ('foldable', Size(1000, 910)),
    ('split screen', Size(600, 900)),
  ]) {
    testWidgets('fills the screen of a $name', (tester) async {
      tester.view.viewPadding = const FakeViewPadding(left: 40, right: 40);
      final robot = await Robot.launch(tester, size: size);
      final game = robot.game;
      final area = game.visibleArea;
      expect(area.size.aspectRatio, closeTo(size.aspectRatio, 0.001));
      expect(area.width, greaterThanOrEqualTo(canvasWidth - 0.001));
      expect(area.height, greaterThanOrEqualTo(canvasHeight - 0.001));
      final camera = game.camera.visibleWorldRect;
      expect(camera.left, closeTo(area.left, 0.01));
      expect(camera.bottom, closeTo(area.bottom, 0.01));

      robot.bloc<GameBloc>().add(const LevelStarted(0));
      robot.bloc<NavigationCubit>().show(AppScreen.game);
      await robot.wait(0.2);
      // The buttons follow the corner of the screen, clear of the cutout.
      final safe = game.safeArea;
      expect(safe.right, lessThan(area.right));
      await robot.tap(safe.right - 162, safe.top + 30);
      expect(robot.state.status, GameStatus.paused);
      await robot.tapSlot(-1);
      expect(robot.state.status, GameStatus.playing);
      // The board still answers taps where the leaves are drawn.
      final direction = solve(robot.state.level)!.first;
      final before = robot.state.board;
      await robot.jump(direction);
      expect(robot.state.board, before.jump(direction));
    });
  }

  testWidgets('a jump still lands when the screen changes shape', (
    tester,
  ) async {
    final robot = await Robot.launch(tester);
    robot.bloc<GameBloc>().add(const LevelStarted(0));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.2);
    final direction = solve(robot.state.level)!.first;
    robot.bloc<GameBloc>().add(JumpRequested(direction));
    await robot.wait(0.05);
    expect(robot.state.isJumping, isTrue);
    tester.view.physicalSize = const Size(1826, 818);
    await robot.wait(0.1);
    expect(robot.state.isJumping, isFalse);
    final frog = robot.all<Frog>().single;
    final area = robot.game.boardLayout.frogArea(robot.state.board.cell);
    expect(frog.position.x, closeTo(area.center.dx, 0.01));
  });

  testWidgets('arrow keys move the frog, but not while paused', (tester) async {
    final robot = await Robot.launch(tester);
    robot.bloc<GameBloc>().add(const LevelStarted(0));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.2);
    Future<void> press(Direction direction) async {
      await tester.sendKeyEvent(switch (direction) {
        Direction.up => LogicalKeyboardKey.arrowUp,
        Direction.down => LogicalKeyboardKey.arrowDown,
        Direction.left => LogicalKeyboardKey.arrowLeft,
        Direction.right => LogicalKeyboardKey.arrowRight,
      });
      await robot.wait(1.2);
    }

    final solution = solve(robot.state.level)!;
    await robot.back();
    final start = robot.state.board;
    await press(solution.first);
    expect(robot.state.board, start);
    await robot.back();

    for (final direction in solution) {
      final before = robot.state.board;
      await press(direction);
      expect(robot.state.board, before.jump(direction));
    }
    expect(robot.state.status, GameStatus.levelComplete);
  });

  testWidgets('pause works again after resuming, with music (defect 5)', (
    tester,
  ) async {
    final robot = await Robot.launch(tester);
    robot.bloc<GameBloc>().add(const LevelStarted(0));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.2);

    await robot.tap(638, 30); // Pause button
    expect(robot.state.status, GameStatus.paused);
    expect(robot.audio.music, isNull);
    await robot.tapSlot(-1); // Resume button
    expect(robot.state.status, GameStatus.playing);
    expect(robot.audio.music, MusicTrack.pondA);

    await robot.back();
    expect(robot.state.status, GameStatus.paused);
    await robot.back();
    expect(robot.state.status, GameStatus.playing);
    expect(robot.audio.music, MusicTrack.pondA);
  });

  testWidgets('iOS has no Exit button', (tester) async {
    final robot = await Robot.launch(tester);
    await robot.openMenu();
    expect(robot.all<LeafButton>().map((b) => b.text), [
      'Start',
      'How to play',
      'Credits',
    ]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('mute silences effects and survives a pause', (tester) async {
    final robot = await Robot.launch(tester);
    robot.bloc<GameBloc>().add(const LevelStarted(0));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.2);
    await robot.tap(695, 30); // Audio button
    expect(robot.audio.music, isNull);
    robot.audio.effects.clear();
    await robot.jump(solve(robot.state.level)!.first);
    await robot.back();
    await robot.back();
    expect(robot.audio.music, isNull);
    expect(robot.audio.effects, isEmpty);
    await robot.tap(695, 30);
    expect(robot.audio.music, MusicTrack.pondA);
  });

  testWidgets('going to the background pauses the level', (tester) async {
    final robot = await Robot.launch(tester);
    robot.bloc<GameBloc>().add(const LevelStarted(0));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.2);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await robot.wait(0.1);
    expect(robot.state.status, GameStatus.paused);
  });

  testWidgets('swiping from the left edge goes back, except while playing', (
    tester,
  ) async {
    final robot = await Robot.launch(tester);
    Future<void> swipe(double x) async {
      await tester.dragFrom(Offset(x, 300), const Offset(200, 0));
      await robot.wait(0.1);
    }

    final navigation = robot.bloc<NavigationCubit>()
      ..show(AppScreen.levelSelect);
    await robot.wait(0.2);
    await swipe(400);
    expect(navigation.state, AppScreen.levelSelect);
    await swipe(10);
    expect(navigation.state, AppScreen.title);

    robot.bloc<GameBloc>().add(const LevelStarted(0));
    navigation.show(AppScreen.game);
    await robot.wait(0.2);
    await swipe(10);
    expect(robot.state.status, GameStatus.playing);
  });

  testWidgets('swiping changes the page of levels', (tester) async {
    final robot = await Robot.launch(tester);
    robot.bloc<NavigationCubit>().show(AppScreen.levelSelect);
    await robot.wait(0.2);
    final page = robot.bloc<LevelSelectCubit>();
    Future<void> swipe(Offset from, Offset by) async {
      await tester.dragFrom(from, by);
      await robot.wait(0.1);
    }

    const levelOne = Offset(156, 70);
    await swipe(levelOne, const Offset(200, 0));
    expect(page.state, 0, reason: 'there is no earlier page');
    await swipe(const Offset(600, 70), const Offset(-200, 0));
    expect(page.state, 1);
    await swipe(const Offset(400, 100), const Offset(-70, 200));
    expect(page.state, 1, reason: 'mostly vertical');
    await swipe(levelOne, const Offset(200, 0));
    expect(page.state, 0);
    expect(robot.bloc<NavigationCubit>().state, AppScreen.levelSelect);

    // From the edge, a swipe goes back instead.
    page.nextPage();
    await swipe(const Offset(10, 300), const Offset(200, 0));
    expect(page.state, 1);
    expect(robot.bloc<NavigationCubit>().state, AppScreen.title);
  });

  testWidgets('pages slide, even when changed quickly', (tester) async {
    final robot = await Robot.launch(tester);
    robot.bloc<NavigationCubit>().show(AppScreen.levelSelect);
    await robot.wait(0.2);
    const arrows = 2;
    const perPage = LevelSelectCubit.levelsPerPage;
    expect(robot.all<SpriteButton>(), hasLength(arrows + perPage));

    final page = robot.bloc<LevelSelectCubit>()..nextPage();
    await robot.wait(0.1);
    expect(robot.all<SpriteButton>(), hasLength(arrows + 2 * perPage));
    page
      ..nextPage()
      ..previousPage();
    await robot.wait(0.5);
    final tiles = robot.all<SpriteButton>().where(
      (b) => b.absolutePosition.y < 40,
    );
    expect(robot.all<SpriteButton>(), hasLength(arrows + perPage));
    expect(tiles.first.absolutePosition.x, closeTo(122, 0.01));
  });

  testWidgets('holding Credits previews the end of the game', (tester) async {
    final robot = await Robot.launch(tester);
    await robot.openMenu();
    final touch = await tester.startGesture(const Offset(485, 355));
    await robot.wait(1);
    expect(robot.state.status, GameStatus.gameComplete);
    expect(robot.bloc<NavigationCubit>().state, AppScreen.game);
    await touch.up();
    await robot.wait(0.1);
    expect(robot.bloc<TitleCubit>().state.dialog, TitleDialog.none);

    await robot.wait(3);
    await robot.tap(400, 240);
    expect(robot.bloc<NavigationCubit>().state, AppScreen.title);
    expect(robot.bloc<ProgressCubit>().state.isEmpty, isTrue);
  });

  testWidgets('Escape goes back', (tester) async {
    final robot = await Robot.launch(tester);
    robot.bloc<NavigationCubit>().show(AppScreen.levelSelect);
    await robot.wait(0.2);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await robot.wait(0.1);
    expect(robot.bloc<NavigationCubit>().state, AppScreen.title);
  });

  testWidgets('resetting progress needs a confirmation', (tester) async {
    final robot = await Robot.launch(
      tester,
      progress: Progress.empty().withStars(0, 2),
    );
    Progress progress() => robot.bloc<ProgressCubit>().state;
    robot.bloc<NavigationCubit>().show(AppScreen.levelSelect);
    robot.bloc<LevelSelectCubit>().nextPage();
    await robot.wait(0.2);

    await robot.tap(736, 452); // Reset
    await tester.pumpAndSettleGame();
    expect(progress().stars.first, 2);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettleGame();
    expect(progress().stars.first, 2);

    await robot.tap(736, 452);
    await tester.pumpAndSettleGame();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettleGame();
    expect(progress(), Progress.empty());
    expect(robot.bloc<LevelSelectCubit>().state, 0);
    // Nothing is left to reset, so only the way back remains.
    expect(robot.all<LeafButton>().map((b) => b.text), ['Main Menu']);
    await robot.tap(64, 452);
    expect(robot.bloc<NavigationCubit>().state, AppScreen.title);
  });

  testWidgets('a jump lasts the same at 60 and 120 Hz (defect 7)', (
    tester,
  ) async {
    final robot = await Robot.launch(tester);
    robot.bloc<GameBloc>().add(const LevelStarted(0));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.2);
    robot.game.pauseEngine();

    double duration(int hertz) {
      var landed = false;
      final frog = Frog(onLanded: () => landed = true)..game = robot.game;
      frog.onLoad();
      final from = Board.fromLevel(robot.state.level);
      frog.jump(from, from.jump(solve(robot.state.level)!.first)!);
      var frames = 0;
      while (!landed && frames < 1000) {
        frog.update(1 / hertz);
        frames++;
      }
      return frames / hertz;
    }

    expect(duration(60), closeTo(duration(120), 1 / 60));
  });
}

extension on WidgetTester {
  /// The game never settles, so wait for dialogs with a fixed time.
  Future<void> pumpAndSettleGame() async {
    for (var i = 0; i < 30; i++) {
      await pump(const Duration(milliseconds: 16));
    }
  }
}
