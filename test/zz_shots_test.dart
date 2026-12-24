import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scogger/app/app.dart';
import 'package:scogger/app/game_page.dart';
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
import 'package:scogger/game/layout.dart';
import 'package:scogger/game/scogger_game.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'package:scogger/core/levels.dart';

import 'package:scogger/game/components/sprites.dart';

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

Future<void> shot(Robot r, String n) async {
  final layer = r.tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await r.tester.runAsync(() async {
    final im = await layer.toImage(Offset.zero & r.tester.view.physicalSize);
    final b = await im.toByteData(format: ui.ImageByteFormat.png);
    File('/private/tmp/claude-501/s/973590156702/scratchpad/shots/$n.png')
        .writeAsBytesSync(b!.buffer.asUint8List());
  });
}

final _fullest = List.generate(
  100,
  (i) => i,
).reduce((a, b) => levels[a].leaves.length >= levels[b].leaves.length ? a : b);
void main() {
  for (final (n, size) in const [
    ('a_wide', Size(1826, 818)),
    ('b_fold', Size(1000, 910)),
    ('c_orig', Size(1200, 720)),
    ('d_tablet', Size(1024, 768)),
  ]) {
    testWidgets(n, (tester) async {
      await tester.runAsync(() async {
        await (FontLoader(
          'Timoteo',
        )..addFont(rootBundle.load('assets/fonts/Timoteo.ttf'))).load();
      });
      tester.view.viewPadding = const FakeViewPadding(left: 80);
      final r = await Robot.launch(tester, size: size);
      await shot(r, '${n}_1title');
      r.bloc<GameBloc>().add(HundredLevelStarted(_fullest));
      r.bloc<NavigationCubit>().show(AppScreen.game);
      await r.wait(1);
      for (final level in [0, 3, 9, 49]) {
        r.bloc<GameBloc>().add(HundredLevelStarted(level));
        await r.wait(0.3);
        await shot(r, 'centre_${n}_$level');
      }
      await shot(r, '${n}_2game');
      r.bloc<GameBloc>().add(const GamePaused());
      await r.wait(0.2);
      await shot(r, '${n}_3pause');
      r.bloc<GameBloc>().emit(
        r.state.copyWith(status: GameStatus.gameComplete),
      );
      await r.wait(0.2);
      await shot(r, '${n}_4complete');
      r.bloc<NavigationCubit>().show(AppScreen.levelSelect);
      await r.wait(0.2);
      await shot(r, '${n}_5levels');
    });
  }
}

extension on WidgetTester {
  /// The game never settles, so wait for dialogs with a fixed time.
  Future<void> pumpAndSettleGame() async {
    for (var i = 0; i < 30; i++) {
      await pump(const Duration(milliseconds: 16));
    }
  }
}
