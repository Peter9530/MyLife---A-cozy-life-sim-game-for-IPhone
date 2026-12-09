# MyLife — instruktioner til AI-assistenter

Når vi lærer noget vigtigt, så tilføj det til `Hukommelse/`-mappen. Læs altid `Hukommelse/` før du starter på en ny opgave.

## Kort om projektet
- Hyggeligt life-sim-spil til iPhone (iOS 17+, portræt), Swift 6, SwiftUI + SpriteKit + SwiftData, ingen tredjepartsafhængigheder.
- Alle spillertekster er på dansk i `MyLife/Resources/Localizable.xcstrings` (dansk tekst bruges som nøgle).
- Alle balancetal ligger i `MyLife/Economy/GameBalance.swift`.
- Byg/test: GitHub Actions (`.github/workflows/ios.yml`) kører `xcodebuild test` på macOS ved hvert push. Udviklingsmaskinen er Windows uden Xcode, så CI er den eneste compile-kontrol.
- Arbejd i milepæle (se `Hukommelse/fremskridt.md`). Commit ofte, beskeder på engelsk.
