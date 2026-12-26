# Scogger

A puzzle game about a frog, a pond and 100 levels of disappearing leaves.

**[Try it now in your browser](https://www.pietrodivita.it/scogger/)**: it is free, with nothing to install.

[![Get it on Google Play](https://img.shields.io/badge/Google_Play-Android-34A853?style=for-the-badge&logo=googleplay&logoColor=white)](https://play.google.com/store/apps/details?id=it.scognito.scogger)
[![App Store: coming soon](https://img.shields.io/badge/App_Store-coming_soon-0D96F6?style=for-the-badge&logo=appstore&logoColor=white)](#availability)
[![macOS: coming soon](https://img.shields.io/badge/macOS-coming_soon-555555?style=for-the-badge&logo=apple&logoColor=white)](#availability)
[![Play on the web](https://img.shields.io/badge/Web-Play_now-19A0E0?style=for-the-badge&logo=googlechrome&logoColor=white)](https://www.pietrodivita.it/scogger/)

![Title screen](docs/screenshots/title.jpg)

## The story

I first released Scogger in 2008 for the Nintendo DS, and then ported it to almost every device I owned. In 2012 it came to Android in two versions: a free demo with 10 levels and a paid app with all 100. The paid app reached 5th place among the new paid games on the Play Store.

That version was written in Java and, after some years, it stopped receiving updates. I wanted to publish it again with Flutter, which is now my main framework, but I never had the time for a full port. Thanks to AI, I could finally do it.

I am happy to announce that Scogger is now **free to download and open source**. Thanks to Flutter, the same game runs on Android, iOS, macOS and the web.

### All the releases

| Date | Platform |
|---|---|
| January 2008 | [Nintendo DS](https://scognito.wordpress.com/2008/01/09/scogger-01-is-out/), for the Drunken Coders Christmas competition ([version 0.2](https://scognito.wordpress.com/2008/03/02/scogger-02-ds-is-out/) in March) |
| March 2008 | [PlayStation Portable](https://scognito.wordpress.com/2008/03/02/scogger-psp-02-is-out/) |
| June 2008 | [Nintendo Wii and GameCube](https://scognito.wordpress.com/2008/06/08/scogger-02-for-wii-and-gamecube-is-out/) |
| September 2008 | [Java mobile phones (J2ME)](https://scognito.wordpress.com/2008/09/26/scogger-02-for-mobile-phone-is-out/) |
| June 2011 | [PlayStation 3](https://scognito.wordpress.com/2011/06/15/scogger-hd-for-playstation-3-released/), the first version in HD |
| November 2012 | [Android](https://scognito.wordpress.com/2012/11/05/scogger-for-android-released/) |
| Now | Flutter: Android, iOS, macOS and web |

## How to play

Jump on every leaf to clear the pond. Each leaf disappears when the frog leaves it.

- The frog jumps forward, left or right, across any gap, but never backward or diagonally.
- Tap on the side where you want to jump, or use the arrow keys.
- Complete a level without undo to earn 3 stars. Up to 3 undos give 2 stars, more give 1. Retrying is free.

| | |
|---|---|
| ![A level](docs/screenshots/game.jpg) | ![Level complete](docs/screenshots/complete.jpg) |
| ![Level selection](docs/screenshots/levels.jpg) | 100 levels, up to 300 stars, in English, Dutch, French, German, Italian and Spanish. |

## Availability

- **Android:** on [Google Play](https://play.google.com/store/apps/details?id=it.scognito.scogger).
- **Web:** [play it in your browser](https://www.pietrodivita.it/scogger/).
- **iOS and macOS:** coming soon. Until then, you can build them from this repository.

## Development

Scogger is built with [Flutter](https://flutter.dev), [Flame](https://flame-engine.org) and [bloc](https://bloclibrary.dev).

```sh
flutter pub get
flutter run
flutter test
```

In Android Studio, install the Flutter plugin and open this folder (not `android/`). The architecture and the conventions are described in [CLAUDE.md](CLAUDE.md).

<details>
<summary>Android release build</summary>

Create `android/key.properties`, which git ignores:

```properties
storeFile=/absolute/path/to/keystore.jks
storePassword=...
keyAlias=...
keyPassword=...
```

Then run `flutter build appbundle`. The music must be replaced before publishing: see [CLAUDE.md](CLAUDE.md).

</details>

## Credits

- Game: [Scognito](https://pietrodivita.it)
- Graphics: [2D Game Art Guru](https://2dgameartguru.com/)

## License

The source code is released under the [MIT License](LICENSE). The license does not cover the graphics, the font, the music and the sound effects (`assets/`, `art/` and the app icons), which belong to their respective owners.

Scogger does not collect personal data: see the [privacy policy](docs/scogger-privacy.html).
