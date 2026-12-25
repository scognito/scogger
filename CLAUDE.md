# CLAUDE.md

Guidance for Claude Code when working in this repository.

## Project

Scogger is a puzzle game: a frog jumps between leaves on an 8x8 pond, and each leaf disappears once left. This is the Flutter port of an Android game from 2012, whose source is in the sibling folder `../scogger`. It will be published on Google Play as a free app, with the original application ID `it.scognito.scogger`.

## Commands

```sh
flutter pub get
flutter run                            # Android device or emulator
flutter analyze
flutter test                           # all tests
flutter test test/game_bloc_test.dart  # one file
flutter build appbundle                # release bundle
```

Translations are generated from `lib/l10n/*.arb` during the build, or with `flutter gen-l10n`.

## Architecture

State lives in blocs, Flame draws it, and Flutter provides the shell.

- `core/`: pure rules. `Board` is immutable, and `jump()` returns the next board or null. `levels.dart` holds the 100 levels.
- `data/`: `ProgressRepository` (saves, and import from version 1.x) and `AudioService`.
- `bloc/`: `GameBloc` runs a level; `cubits.dart` holds navigation, title menu, level page, progress and sound.
- `game/`: the Flame game. `_SceneHost` mounts one scene for each `AppScreen`. Everything uses an 800x480 canvas.
- `app/`: `GamePage` handles Back, the app lifecycle, dialogs and links. `SoundListener` maps state changes to audio.

Conventions:

- Components read state and send events; they never decide rules or save data. `ScoggerGame` is recreated when the language changes, so it must not hold state.
- `GameBloc._start()` builds a new state with undos at zero, so nothing carries over between attempts or levels.
- A jump has two steps: `JumpRequested` changes the board, and `JumpLanded` comes from the animation. Completion is only checked on landing.
- Back, Escape and a swipe from the left edge all call `goBack()`. The swipe is ignored while playing.
- iOS and the web have no Exit button. On the web, audio starts with the first click, tap or key press, because browsers block it before.
- Dialogs use `GameDialog`, which has the game's panel, font and buttons. Buttons in a level and on its overlays show Material icons.
- Each music track has its own player, loaded once at the start. Loading a track during play freezes the app for about 0.2 seconds on Android.
- The screen stays on while the app is open (`MainActivity.kt`, `AppDelegate.swift`).
- Movement uses pixels per second and `dt`, never pixels per frame.
- Every sound goes through `SoundCubit`, so that mute always applies.
- Import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.

## Game rules

- The frog jumps to the nearest remaining leaf in a direction, across any gap, and cannot reverse.
- There are 100 levels, played in order, with 1 to 3 stars each. The 10-level mode of version 1.x was removed.
- When no jump is possible, undo and retry pulse. Until level 1 is completed, arrows show the possible jumps there.
- The store's rating window is requested once, after a 3-star level, from 10 completed levels on (`RatingListener`). Do not add a custom rating dialog: Apple does not allow it.
- Progress can be reset on the level select screen, after a confirmation.
- Stars depend only on undos in the attempt that completes the level: none gives 3, up to 3 gives 2, more gives 1. A retry is free and sets the count back to zero. Time does not count. "How to play" explains this, so update it in every language when the rule changes.

## Saved data

`MainActivity.kt` exposes the old `ScoggerPrefs` file over a method channel. `ProgressRepository` imports it once. This only works for updates installed over version 1.x, with the same application ID and signing key.

## Before publishing

- **Replace the music.** The tracks are temporary, and some come from commercial games. They are listed in `MusicTrack`, and were made from the MIDI files in `art/music`. Use M4A (AAC), which plays on every platform.
- Set the signing team in the iOS and macOS projects.
- Confirm the rights for the font (Timotheos 2.10) and the sound effects.
- Add `android/key.properties` with the signing key. Without it, release builds use the debug key, which Google Play rejects. Never commit keys.
- The launcher icon was made from the title artwork; Google Play also needs a 512 px version.
