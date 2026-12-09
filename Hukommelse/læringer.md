# Læringer

## 2026-12-09
- **Udviklingsmaskinen er Windows uden Xcode/Swift.** Koden kan ikke kompileres eller køres lokalt. Compile-tjek sker kun via GitHub Actions (`.github/workflows/ios.yml`, macOS-runner). `gh` CLI: se nedenfor.
- **Repoet er privat** — GitHub API kan ikke læses uden login.
- **Swift 6-faldgruber undgået bevidst** (verificér når CI kører):
  - `SKAction.run { }`-closures kan blive `@Sendable` → brug i stedet scenens `update(_:)` til gentagne ting (fx skorstensrøg).
  - `let style = style(for:)` i en closure giver "variable used within its own initial value" → kvalificér med typenavnet.
  - `Binding(get:set:)` undgås; brug `@Bindable` eller simple `(Bool) -> Void`-callbacks.
- **Pillow + RGBA-blur:** transparente pixels skal have samme farve som det, der sløres, ellers kommer der en mørk kant. Tegn ikke halvgennemsigtige former oven i et lag med `ImageDraw` (det erstatter pixels i stedet for at blande).
- **Swift Testing: kald ikke `mutating`-metoder inde i `#expect(...)`** — makroen gør værdien uforanderlig (`'$0' is immutable`). Gem resultatet i en `let` først. (Første CI-kørsel fejlede kun på dette; app-targettet kompilerede.)
- **`gh` er nu installeret og logget ind** (2026-12-09). Ligger i `C:\Program Files\GitHub CLI` — tilføj til PATH i Git Bash: `export PATH="$PATH:/c/Program Files/GitHub CLI"`. Fejllog: `gh run view <id> --log-failed`.
