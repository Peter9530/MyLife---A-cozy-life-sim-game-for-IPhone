# Beslutninger

## 2026-12-09 — Milepæl 1

- **Xcode-projekt med synkroniserede mapper (objectVersion 77, Xcode 16+).** Nye filer under `MyLife/` og `MyLifeTests/` kommer automatisk med i targets, så projektfilen ikke skal redigeres i hånden (vi har ingen Xcode på udviklingsmaskinen). `Info.plist` er undtaget fra target-medlemskab i projektfilen.
- **Gemmeformat: én SwiftData-model (`SaveSlot`) med `GameState` som versioneret JSON.** Undgår SwiftData-skemamigreringer, mens features tilføjes i 12 milepæle. Alle felter dekodes med standardværdier, og ukendte enum-værdier springes over, så gamle saves altid kan indlæses. Ulæselige saves kopieres til en `backup-…`-slot i stedet for at blive overskrevet.
- **`GameState` er en ren værditype; `GameStore` (@Observable, @MainActor) ejer den.** Al spillogik (økonomi, progression) er rene funktioner, der kan unit-testes uden UI.
- **Al balance i `Economy/GameBalance.swift`.**
- **Tekster: dansk tekst som nøgle i String Catalog (sourceLanguage = da).** Engelsk kan tilføjes som oversættelse senere uden kodeændringer.
- **Placeholder-grafik tegnes i kode (UIKit → SKTexture) via `ArtProvider`.** Hver tekstur har et asset-navn; findes et billede med samme navn i asset-kataloget, bruges det i stedet. Se `docs/ART_AND_AUDIO.md`.
- **Placeholder-lyde syntetiseres (AVAudioEngine).** Filer med navnet `sfx_<navn>` / `music_<navn>` erstatter dem automatisk.
- **Husets layout: dukkehus-snit (2×2 rum) set forfra, have til venstre.** Rum: stue + køkken åbne fra start; badeværelse (niv. 6), soveværelse (niv. 8), have (niv. 11). I milepæl 2 skal oplåsning også kræve reparation (spec: "unlock rooms by repairing them").
- **Scene ↔ SwiftUI:** scenen får et `HouseSnapshot` (Equatable) og sender `HouseSceneEvent`s tilbage. Tap-punkter konverteres til vindueskoordinater, så SwiftUI kan lade mønter flyve derfra til HUD'en.
- **HUD viser `displayedCoins/displayedXP`,** som halter efter den rigtige værdi, mens mønterne flyver — tallet tæller op i det øjeblik, mønterne lander.
- **Ingen energi/ventetid.** Følger spec'en: indhold, ikke timere, driver progression.
- **Arbejde på branch `milestone-1` indtil CI er grøn**, fordi koden ikke kan kompileres lokalt (spec: "commit på separat branch hvis ikke færdig").
