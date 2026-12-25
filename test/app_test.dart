import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scogger/app/app.dart';
import 'package:scogger/app/game_dialog.dart';
import 'package:scogger/app/game_page.dart';
import 'package:scogger/app/loading_screen.dart';
import 'package:scogger/bloc/cubits.dart';
import 'package:scogger/bloc/game_bloc.dart';
import 'package:scogger/core/board.dart';
import 'package:scogger/core/direction.dart';
import 'package:scogger/core/rules.dart';
import 'package:scogger/data/audio_service.dart';
import 'package:scogger/data/progress.dart';
import 'package:scogger/data/progress_repository.dart';
import 'package:scogger/game/components/frog.dart';
import 'package:scogger/game/components/leaf_button.dart';
import 'package:scogger/game/components/motion.dart';
import 'package:scogger/game/components/sprites.dart';
import 'package:scogger/game/layout.dart';
import 'package:scogger/game/scogger_game.dart';

import 'helpers.dart';

/// Drives the whole app by tapping on it.
class Robot {
  Robot(this.tester, this.audio, this.review);

  final WidgetTester tester;
  final FakeAudio audio;
  final FakeReview review;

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
      repository = await loadRepository();
      if (progress != null) await repository.save(progress);
    });
    final review = FakeReview();
    await tester.pumpWidget(
      ScoggerApp(repository: repository, audio: audio, review: review),
    );
    final robot = Robot(tester, audio, review);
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

  testWidgets('one star lands for each star earned', (tester) async {
    final robot = await Robot.launch(tester);
    final game = robot.bloc<GameBloc>()..add(const LevelStarted(0));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.2);
    game
      ..add(JumpRequested(solve(robot.state.level)!.first))
      ..add(const JumpUndone()); // Costs one of the three stars.
    await robot.wait(0.2);
    await tester.runAsync(() => playLevel(game));
    await robot.wait(0.1);
    robot.audio.effects.clear();
    expect(robot.all<LandingStar>().map((s) => s.scale.x), [0, 0]);
    await robot.wait(1.5);
    expect(
      robot.all<LandingStar>().map((s) => s.scale.x),
      everyElement(closeTo(1, 0.001)),
    );
    expect(robot.audio.effects, [SoundEffect.jump, SoundEffect.jump]);
  });

  testWidgets('the screens fade, but react at once', (tester) async {
    final robot = await Robot.launch(tester);
    robot.bloc<NavigationCubit>().show(AppScreen.levelSelect);
    await robot.wait(0.03);
    expect(robot.all<ScreenFade>(), hasLength(1));
    await robot.tap(156, 70); // Level 1
    expect(robot.bloc<NavigationCubit>().state, AppScreen.game);
    await robot.wait(0.5);
    expect(robot.all<ScreenFade>(), isEmpty);
  });

  testWidgets('undo and retry pulse when the frog is stuck', (tester) async {
    final robot = await Robot.launch(tester);
    final game = robot.bloc<GameBloc>()..add(const LevelStarted(0));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.2);
    Iterable<SpriteButton> pulsing() =>
        robot.all<SpriteButton>().where((b) => b.pulsing);

    // Look for a wrong way, then follow it.
    List<Direction>? wrongWay(Board board) {
      if (board.isStuck) return [];
      for (final direction in Direction.values) {
        final next = board.jump(direction);
        final rest = next == null ? null : wrongWay(next);
        if (rest != null) return [direction, ...rest];
      }
      return null;
    }

    for (final direction in wrongWay(robot.state.board)!) {
      expect(pulsing(), isEmpty);
      game.add(JumpRequested(direction));
      await robot.wait(1);
    }
    expect(pulsing(), hasLength(2));
    await robot.tap(578, 30); // Undo
    expect(pulsing(), isEmpty);
  });

  testWidgets('arrows show the possible jumps until level 1 is completed', (
    tester,
  ) async {
    final robot = await Robot.launch(tester);
    final game = robot.bloc<GameBloc>()..add(const LevelStarted(0));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.2);
    final jumps = Direction.values.where(
      (d) => robot.state.board.jump(d) != null,
    );
    expect(robot.all<HintArrow>(), hasLength(jumps.length));
    await tester.runAsync(() => playLevel(game));
    await robot.wait(0.2);
    expect(robot.all<HintArrow>(), isEmpty);
    game.add(const LevelRetried());
    await robot.wait(0.2);
    expect(robot.all<HintArrow>(), isEmpty);
  });

  testWidgets('Start opens the page of the next level', (tester) async {
    var progress = Progress.empty();
    for (var i = 0; i < 45; i++) {
      progress = progress.withStars(i, 2);
    }
    final robot = await Robot.launch(tester, progress: progress);
    await robot.openMenu();
    await robot.tapSlot(-1.275);
    expect(robot.bloc<LevelSelectCubit>().state, 2);
    expect(robot.all<SpriteButton>().where((b) => b.pulsing), hasLength(1));
    expect(robot.all<Label>().map((l) => l.text), contains('90/300'));
  });

  testWidgets('the big frog never stops in the air', (tester) async {
    final robot = await Robot.launch(tester);
    final frog = robot.all<SpriteComponent>().singleWhere(
      (c) => c.size == Vector2(265, 410),
    );
    final ground = frog.y;
    await robot.tap(490, 240);
    final heights = <double>[];
    final framesOnGround = <Sprite?>{};
    while (frog.isMounted) {
      heights.add(frog.y);
      if (frog.y == ground) framesOnGround.add(frog.sprite);
      await tester.pump(const Duration(milliseconds: 16));
    }
    final airborne = heights.skipWhile((y) => y == ground).toList();
    // The last two of the six frames show it in the air.
    expect(framesOnGround, hasLength(4));
    expect(airborne, isNotEmpty);
    for (var i = 1; i < airborne.length; i++) {
      expect(airborne[i - 1] - airborne[i], closeTo(1600 * 0.016, 1));
    }
  });

  testWidgets('asks once for a rating, after a perfect level', (tester) async {
    var progress = Progress.empty();
    for (var i = 0; i < 8; i++) {
      progress = progress.withStars(i, 3);
    }
    final robot = await Robot.launch(tester, progress: progress);
    final game = robot.bloc<GameBloc>();
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    Future<int> requestsAfter(int level, {bool undo = false}) async {
      game.add(LevelStarted(level));
      await robot.wait(0.1);
      if (undo) {
        game
          ..add(JumpRequested(solve(robot.state.level)!.first))
          ..add(const JumpUndone());
        await robot.wait(0.1);
      }
      await tester.runAsync(() => playLevel(game));
      await robot.wait(2.2);
      return robot.review.requests;
    }

    expect(await requestsAfter(8), 0, reason: 'only 9 levels completed');
    expect(await requestsAfter(9, undo: true), 0, reason: 'only 2 stars');
    expect(await requestsAfter(10), 1);
    expect(await requestsAfter(11), 1, reason: 'never twice');
  });

  testWidgets('does not ask for a rating after moving on', (tester) async {
    var progress = Progress.empty();
    for (var i = 0; i < 20; i++) {
      progress = progress.withStars(i, 3);
    }
    final robot = await Robot.launch(tester, progress: progress);
    final game = robot.bloc<GameBloc>()..add(const LevelStarted(0));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.1);
    await tester.runAsync(() => playLevel(game));
    await robot.wait(1);
    game.add(const NextLevelStarted());
    await robot.wait(2);
    expect(robot.review.requests, 0);
  });

  testWidgets('the final screen shows the total, with the last level', (
    tester,
  ) async {
    var progress = Progress.empty();
    for (var i = 0; i < levelCount - 1; i++) {
      progress = progress.withStars(i, 3);
    }
    final robot = await Robot.launch(tester, progress: progress);
    final game = robot.bloc<GameBloc>()..add(const LevelStarted(99));
    robot.bloc<NavigationCubit>().show(AppScreen.game);
    await robot.wait(0.1);
    await tester.runAsync(() => playLevel(game));
    await robot.wait(0.2);
    final texts = robot.all<Label>().map((l) => l.text);
    expect(texts, contains('300/300'));
    expect(texts, contains('You collected every star!'));
  });

  testWidgets('the loading screen shows the logo in the centre', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: LoadingScreen(),
      ),
    );
    await tester.runAsync(LoadingScreen.precache);
    await tester.pump();
    final logo = tester.getRect(find.byType(Image));
    expect(logo.width, 176);
    expect(logo.height, closeTo(62, 1));
    expect(logo.center, tester.getCenter(find.byType(LoadingScreen)));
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

  testWidgets('a tap on the dialog keeps it open', (tester) async {
    final robot = await Robot.launch(tester);
    robot.game.actions.confirmErase();
    await tester.pumpAndSettleGame();
    await robot.tap(400, 230);
    await tester.pumpAndSettleGame();
    expect(find.byType(GameDialog), findsOneWidget);
    await robot.tap(20, 20);
    await tester.pumpAndSettleGame();
    expect(find.byType(GameDialog), findsNothing);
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
