import 'package:flutter_test/flutter_test.dart';
import 'package:scogger/bloc/game_bloc.dart';
import 'package:scogger/core/board.dart';
import 'package:scogger/core/rules.dart';
import 'package:scogger/data/progress.dart';
import 'package:scogger/data/progress_repository.dart';

import 'helpers.dart';

void main() {
  late ProgressRepository repository;
  late GameBloc bloc;

  setUp(() async {
    repository = await loadRepository();
    bloc = GameBloc(repository);
  });
  tearDown(() => bloc.close());

  Future<void> send(GameEvent event) {
    bloc.add(event);
    return settle();
  }

  test('completing a level saves it and unlocks the next', () async {
    await send(const HundredLevelStarted(0));
    await playLevel(bloc);
    expect(bloc.state.status, GameStatus.levelComplete);
    expect(bloc.state.stars, 3);
    expect(repository.progress.hundred.first, 3);

    await send(const NextLevelStarted());
    expect((bloc.state.levelIndex, bloc.state.number), (1, 2));
    expect(bloc.state.status, GameStatus.playing);
  });

  test('undo restores the board and is counted', () async {
    await send(const HundredLevelStarted(0));
    final start = bloc.state.board;
    await send(JumpRequested(solve(bloc.state.level)!.first));
    expect(bloc.state.isJumping, isTrue);
    await send(const JumpUndone());
    expect(bloc.state.board, start);
    expect(bloc.state.isJumping, isFalse);
    expect(bloc.state.undos, 1);
    await send(const JumpUndone());
    expect(bloc.state.undos, 1, reason: 'nothing left to undo');
  });

  test('a second jump waits for the first to land', () async {
    await send(const HundredLevelStarted(0));
    final path = solve(bloc.state.level)!;
    await send(JumpRequested(path[0]));
    final board = bloc.state.board;
    await send(JumpRequested(path[1]));
    expect(bloc.state.board, board);
  });

  test('10-level run: rising difficulty, then a new run (defect 2)', () async {
    await send(const TenRunStarted());
    for (var number = 1; number <= tenRunLength; number++) {
      expect(bloc.state.number, number);
      final (first, last) = tenRunRange(number);
      expect(bloc.state.levelIndex, inInclusiveRange(first, last));
      await playLevel(bloc);
      if (number < tenRunLength) await send(const NextLevelStarted());
    }
    expect(bloc.state.status, GameStatus.gameComplete);
    expect(repository.progress.ten.toSet(), hasLength(tenRunLength));

    await send(const TenRunStarted());
    expect(bloc.state.number, 1);
    await playLevel(bloc);
    await send(const NextLevelStarted());
    expect(bloc.state.number, 2);
  });

  test('a 10-level run continues where it stopped', () async {
    await repository.save(Progress.empty().withTen(0, 3));
    await send(const TenRunStarted());
    expect(bloc.state.number, 2);
    expect(bloc.state.levelIndex, isNot(3));
  });

  test('level 100 gets its own stars (defect 3)', () async {
    await send(const HundredLevelStarted(99));
    await playLevel(bloc);
    expect(bloc.state.status, GameStatus.gameComplete);
    expect(repository.progress.hundred.last, 3);
  });

  test('retries never carry over to another level (defect 4)', () async {
    await send(const HundredLevelStarted(0));
    await send(const LevelRetried());
    await send(const LevelRetried());
    expect(bloc.state.retries, 2);
    await send(const GamePaused());
    await send(const GameExited());

    await send(const HundredLevelStarted(1));
    expect(bloc.state.retries, 0);
    await playLevel(bloc);
    expect(bloc.state.stars, 3);

    await send(const LevelReplayed());
    expect(bloc.state.retries, 0);
  });

  test('pausing can be repeated and stops the clock (defect 5)', () async {
    await send(const HundredLevelStarted(0));
    for (var i = 0; i < 2; i++) {
      await send(const GamePaused());
      expect(bloc.state.status, GameStatus.paused);
      await send(const SecondElapsed());
      expect(bloc.state.seconds, i);
      await send(const GameResumed());
      await send(const SecondElapsed());
      expect(bloc.state.seconds, i + 1);
    }
  });

  test('leaving during the last jump does not complete the level', () async {
    await send(const HundredLevelStarted(0));
    final path = solve(bloc.state.level)!;
    for (final direction in path.take(path.length - 1)) {
      await send(JumpRequested(direction));
      await send(const JumpLanded());
    }
    await send(JumpRequested(path.last));
    expect(bloc.state.board.isCleared, isTrue);

    await send(const GameExited());
    await send(const JumpLanded());
    expect(bloc.state.status, GameStatus.idle);
    expect(repository.progress, Progress.empty());
  });

  test('restarting restores the starting board', () async {
    await send(const HundredLevelStarted(4));
    await send(JumpRequested(solve(bloc.state.level)!.first));
    await send(const LevelRetried());
    expect(bloc.state.board, Board.fromLevel(bloc.state.level));
    expect(bloc.state.history, isEmpty);
  });
}
