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
- `GameBloc._start()` builds a new state with every counter at zero, so nothing carries over between levels.
- A jump has two steps: `JumpRequested` changes the board, and `JumpLanded` comes from the animation. Completion is only checked on landing.
- Movement uses pixels per second and `dt`, never pixels per frame.
- Every sound goes through `SoundCubit`, so that mute always applies.
- Import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.

## Game rules

- The frog jumps to the nearest remaining leaf in a direction, across any gap, and cannot reverse.
- **10 levels:** random levels with rising difficulty. A completed run starts again.
- **100 levels:** in order, with 1 to 3 stars.
- Stars start at 3, minimum 1. Levels 1-32 lose one each for any undo, any retry and more than 60 seconds. Levels 33-66 lose one each for more than 2 undos and any retry. Levels 67-100 always give 3.

## Saved data

`MainActivity.kt` exposes the old `ScoggerPrefs` file over a method channel. `ProgressRepository` imports it once. This only works for updates installed over version 1.x, with the same application ID and signing key.

## Before publishing

- **Replace the music.** The MIDI files are temporary, and some come from commercial games. The tracks are listed in `MusicTrack`. MIDI does not play on iOS.
- Confirm the rights for the font (Timotheos 2.10) and the sound effects.
- Add `android/key.properties` with the signing key. Without it, release builds use the debug key, which Google Play rejects. Never commit keys.
- The launcher icon was made from the title artwork; Google Play also needs a 512 px version.
