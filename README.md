# Scogger

A frog-and-leaves puzzle game, built with Flutter, Flame and bloc.

## Run

```sh
flutter pub get
flutter run
```

In Android Studio, install the Flutter plugin and open this folder (not `android/`).

## Release

Create `android/key.properties`, which git ignores:

```properties
storeFile=/absolute/path/to/keystore.jks
storePassword=...
keyAlias=...
keyPassword=...
```

Then run `flutter build appbundle`. The music must be replaced before publishing: see `CLAUDE.md`.
