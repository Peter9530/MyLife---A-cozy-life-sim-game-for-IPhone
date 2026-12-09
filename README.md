# MyLife

A cozy life-sim game for iPhone: start with a run-down house and slowly turn it into a dream home, then expand to a farm and a zoo.

- iOS 17+, iPhone, portrait
- Swift 6, SwiftUI (menus/HUD), SpriteKit (house, map, mini-games), SwiftData (save games)
- No third-party dependencies, works offline
- All player-facing text is Danish (`MyLife/Resources/Localizable.xcstrings`)

## Building

Open `MyLife.xcodeproj` in Xcode 16 or newer and run the `MyLife` scheme on an iPhone simulator.
Before archiving for TestFlight: set your team under *Signing & Capabilities* and replace the bundle ID placeholder `com.YOURNAME.mylife`.

Every push is built and tested on macOS by GitHub Actions (`.github/workflows/ios.yml`), including an unsigned Release archive.

## Project layout

```
MyLife/
  App/            App entry and root view
  Core/           GameState, GameStore, persistence, audio, haptics, art provider
  DesignSystem/   Colors, fonts, spacing, reusable components
  Economy/        GameBalance (all tunable numbers) and progression math
  HUD/            HUD, popups, flying rewards
  House/          House scene (SpriteKit), rooms, code-drawn art
  Resources/      Assets.xcassets, Localizable.xcstrings
MyLifeTests/      Unit tests (Swift Testing)
Hukommelse/       Project notes: progress, decisions, learnings, balance (Danish)
docs/             How to replace placeholder art and sounds
tools/            Icon generator script
```

The project uses Xcode's synchronized folders: any file added under `MyLife/` or `MyLifeTests/` is part of the target automatically.
