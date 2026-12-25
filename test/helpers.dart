import 'package:scogger/bloc/game_bloc.dart';
import 'package:scogger/core/board.dart';
import 'package:scogger/core/direction.dart';
import 'package:scogger/core/level.dart';
import 'package:scogger/data/audio_service.dart';
import 'package:scogger/data/progress_repository.dart';
import 'package:scogger/data/review_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Finds the jumps that clear [level], or null when there is no solution.
List<Direction>? solve(Level level) => _solve(Board.fromLevel(level));

List<Direction>? _solve(Board board) {
  if (board.isCleared) return [];
  for (final direction in Direction.values) {
    final next = board.jump(direction);
    if (next == null) continue;
    final rest = _solve(next);
    if (rest != null) return [direction, ...rest];
  }
  return null;
}

/// Waits until queued bloc events have been handled.
Future<void> settle() => Future<void>.delayed(Duration.zero);

/// Plays the current level to the end.
Future<void> playLevel(GameBloc bloc) async {
  for (final direction in solve(bloc.state.level)!) {
    bloc
      ..add(JumpRequested(direction))
      ..add(const JumpLanded());
  }
  await settle();
}

Future<ProgressRepository> loadRepository({
  Map<String, Object> stored = const {},
  Map<String, Object?> legacy = const {},
}) {
  SharedPreferences.setMockInitialValues(stored);
  return ProgressRepository.load(readLegacy: () async => legacy);
}

/// Records what would be heard.
class FakeAudio implements AudioService {
  MusicTrack? music;
  bool paused = false;
  final effects = <SoundEffect>[];

  @override
  Future<void> playMusic(MusicTrack track) async => music = track;

  @override
  Future<void> stopMusic() async => music = null;

  @override
  Future<void> pauseMusic() async => paused = true;

  @override
  Future<void> resumeMusic() async => paused = false;

  @override
  Future<void> playEffect(SoundEffect effect) async => effects.add(effect);
}

class FakeReview implements ReviewService {
  int requests = 0;

  @override
  Future<bool> request() async {
    requests++;
    return true;
  }
}
