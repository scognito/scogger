# Publishing on the App Store

Texts and screenshots are in `fastlane/`, in six languages. Paste them in App Store Connect, or upload them with `cd ios && fastlane deliver`, which never submits the app.

## Steps

1. Replace the music and confirm the rights for the font, the graphics and the sound effects.
2. Set the right signing team in Xcode (Runner > Signing & Capabilities).
3. Publish the privacy policy at the address in `fastlane/metadata/*/privacy_url.txt`.
4. In App Store Connect, create the app: iOS, name "Scogger", bundle ID `it.scognito.scogger`, primary language English (U.S.).
5. Run `flutter build ipa`, then upload the file in `build/ios/ipa` with the Transporter app.
6. Test it with TestFlight on a real iPhone, then submit it for review.

## Answers for the forms

| Question | Answer |
|---|---|
| Category | Games: Puzzle, Casual |
| App privacy | Data not collected |
| Encryption | None (already declared in `Info.plist`) |
| Advertising, purchases, user content, chat, gambling | No |
| Violence, sexual content, drugs, horror | None |
| Unrestricted web access | No: links open in the browser |
| Sign-in needed for review | No |

## Screenshots

| Files | Size | Needed |
|---|---|---|
| `iphone_medium_*` | 2622 x 1206 | Required |
| `iphone_large_*` | 2868 x 1320 | Optional, sharper on large iPhones |
| `ipad_13_*` | 2752 x 2064 | Required, because the app supports iPad |

From April 2027, apps built with the iOS 27.1 SDK or later also need iPhone Duo screenshots. They are in `../art/app_store/iphone_duo/`, for now only in English: `inner_*` (2853 x 2007) and `outer_*` (2034 x 1398). Upload them by hand, because fastlane 2.237.0 does not support these sizes and would stop at them.
