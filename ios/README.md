# kanjiBar for iOS

A lock-screen widget that shows the same JLPT N5–N3 kanji and kotoba decks as
the macOS app.

## What it does

- **Rectangular Lock Screen widget** with the JLPT badge, card type, headword,
  reading, meaning, and — for kanji — a compact `音 … 訓 …` line.
- **Inline Lock Screen widget** that uses the full widget row for a one-line
  summary: `選 N3  音 セン  訓 えら`.
- **Auto-rotates** on a 15-minute timeline:
  N5 kanji → N5 kotoba → N4 kanji → N4 kotoba → N3 kanji → N3 kotoba → repeat.
- **Next button** (iOS 17+) advances immediately without opening the app.
- **Host app** previews the same decks and can auto-advance every 5 seconds,
  switch level, and toggle kanji/kotoba, matching the macOS menu bar app.
- Rotation state is shared between the app and widget through the App Group
  `group.com.baguskna.kanjibar`.

> **Lock Screen sizing.** iOS gives an `accessoryRectangular` widget half of the
> Lock Screen widget row. The empty half to its right is outside the widget and
> cannot be drawn into. The layout above uses the full width of that slot. For a
> true full-width card, use the bundled `accessoryInline` widget (one line above
> the clock) or a Live Activity (rich card while active).

WidgetKit controls refresh timing. iOS usually grants a widget a handful of
updates per hour at most; 15 minutes is the intended cadence, not a guarantee.
The interactive Next button is the reliable way to change the card instantly.

## Requirements

- Xcode 15 or newer (iOS 17 SDK)
- iOS 17 or newer on the device/simulator
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

## Generate and run

```sh
cd ios
xcodegen generate
open KanjiBar.xcodeproj
```

1. Select the **KanjiBar** scheme and an iOS 17 simulator or device.
2. In **Signing & Capabilities**, choose your team for both targets.
3. If you are not using the `com.baguskna` bundle IDs, change:
   - `PRODUCT_BUNDLE_IDENTIFIER` for both targets in `project.yml`
   - the App Group in `Shared/SharedConfig.swift`
   - the App Group in both `.entitlements` files
   - register the App Group for both bundle IDs in the Apple Developer portal
4. Run the app on the device.
5. Long-press the Lock Screen → **Customize** → **Add Widget** → **KanjiBar**.

> **App Group signing.** The project declares the App Group
> `group.com.baguskna.kanjibar`. On a physical device, App Groups requires a
> paid Apple Developer Program membership and must be enabled for both bundle
> IDs. The iOS Simulator does not require a paid account.
>
> With a free Personal Team, remove `CODE_SIGN_ENTITLEMENTS` from both targets
> in `project.yml`, regenerate the project, and build. `SharedConfig` falls
> back to per-target defaults, so the widget still rotates and its Next button
> works, but the app and widget keep separate positions.

The app can be launched once to preview the cards and confirm the App Group is
working. The widget bundles its own copy of the decks, so it can render before
the app has ever been opened.

## Data

The JSON decks in `Resources/` are copies of the macOS decks in `../data/`.
After changing a deck, refresh the copies and regenerate the project if needed:

```sh
cd ios
./scripts/sync-data.sh
xcodegen generate
```

Both targets bundle the decks so the widget can load them without the host app.

## Files

| Path | Purpose |
| --- | --- |
| `KanjiBar/` | SwiftUI host app |
| `KanjiBarWidget/` | WidgetKit extension and Lock Screen layout |
| `Shared/Deck.swift` | Deck models and loading |
| `Shared/Rotation.swift` | Auto-switch sequence and shared state |
| `Shared/SharedConfig.swift` | App Group ID and widget kind |
| `Resources/` | Bundled JLPT deck JSON |
| `project.yml` | XcodeGen project definition |

## Troubleshooting

- **Widget shows the sample card only**: the App Group is not enabled or the
  deck JSON is missing from the extension bundle. Check Signing & Capabilities
  for both targets.
- **Next button does nothing**: interactive widget buttons require iOS 17+.
- **Widget does not update every 15 minutes**: this is normal. WidgetKit budgets
  refreshes based on device usage and battery state.
- **`xcodebuild: requires Xcode`**: install Xcode from the App Store and run
  `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`.
