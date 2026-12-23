import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../core/rules.dart';
import '../data/audio_service.dart';
import '../data/progress.dart';
import '../data/progress_repository.dart';

enum AppScreen { title, levelSelect, game }

/// Which screen is visible.
class NavigationCubit extends Cubit<AppScreen> {
  NavigationCubit() : super(AppScreen.title);

  void show(AppScreen screen) => emit(screen);
}

/// Current page (from 0) of the 100-level selection.
class LevelSelectCubit extends Cubit<int> {
  LevelSelectCubit() : super(0);

  static const levelsPerPage = 20;
  static const pageCount = hundredLength ~/ levelsPerPage;

  void nextPage() {
    if (state < pageCount - 1) emit(state + 1);
  }

  void previousPage() {
    if (state > 0) emit(state - 1);
  }
}

/// Exposes saved progress to the interface.
class ProgressCubit extends Cubit<Progress> {
  ProgressCubit(this._repository) : super(_repository.progress) {
    _subscription = _repository.changes.listen(emit);
  }

  final ProgressRepository _repository;
  late final StreamSubscription<Progress> _subscription;

  Future<void> erase(GameMode mode) => _repository.save(state.erased(mode));

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}

enum TitleMenu { frog, main, modes }

enum TitleDialog { none, credits, howToPlay }

final class TitleState extends Equatable {
  const TitleState(this.menu, [this.dialog = TitleDialog.none]);

  final TitleMenu menu;
  final TitleDialog dialog;

  /// Whether Back has something to close before leaving the app.
  bool get canGoBack => dialog != TitleDialog.none || menu == TitleMenu.modes;

  @override
  List<Object?> get props => [menu, dialog];
}

/// Menu flow of the title screen.
class TitleCubit extends Cubit<TitleState> {
  TitleCubit() : super(const TitleState(TitleMenu.frog));

  void showMain() => emit(const TitleState(TitleMenu.main));
  void showModes() => emit(const TitleState(TitleMenu.modes));
  void showCredits() => emit(TitleState(state.menu, TitleDialog.credits));
  void showHowToPlay() => emit(TitleState(state.menu, TitleDialog.howToPlay));

  void back() {
    if (state.dialog != TitleDialog.none) {
      emit(TitleState(state.menu));
    } else if (state.menu == TitleMenu.modes) {
      showMain();
    }
  }
}

/// Whether sound is enabled. Every sound goes through here, so muting always
/// applies.
class SoundCubit extends Cubit<bool> {
  SoundCubit(this._audio) : super(true);

  final AudioService _audio;
  MusicTrack? _track;

  void toggle() {
    emit(!state);
    final track = _track;
    if (!state) {
      _audio.stopMusic();
    } else if (track != null && track.loops) {
      _audio.playMusic(track);
    }
  }

  /// Plays [track] from the beginning, or remembers it while muted.
  void playMusic(MusicTrack track) {
    _track = track;
    if (state) _audio.playMusic(track);
  }

  void stopMusic() {
    _track = null;
    _audio.stopMusic();
  }

  void playEffect(SoundEffect effect) {
    if (state) _audio.playEffect(effect);
  }

  void appHidden() => _audio.pauseMusic();

  void appShown() {
    if (state && (_track?.loops ?? false)) _audio.resumeMusic();
  }
}
