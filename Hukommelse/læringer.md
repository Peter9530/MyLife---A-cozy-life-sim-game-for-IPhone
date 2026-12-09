# Læringer

## 2026-12-09
- **Udviklingsmaskinen er Windows uden Xcode/Swift.** Koden kan ikke kompileres eller køres lokalt. Compile-tjek sker kun via GitHub Actions (`.github/workflows/ios.yml`, macOS-runner). `gh` CLI er ikke installeret, så CI-resultater skal ses på GitHub (eller installer `gh` og log ind).
- **Repoet er privat** — GitHub API kan ikke læses uden login.
- **Swift 6-faldgruber undgået bevidst** (verificér når CI kører):
  - `SKAction.run { }`-closures kan blive `@Sendable` → brug i stedet scenens `update(_:)` til gentagne ting (fx skorstensrøg).
  - `let style = style(for:)` i en closure giver "variable used within its own initial value" → kvalificér med typenavnet.
  - `Binding(get:set:)` undgås; brug `@Bindable` eller simple `(Bool) -> Void`-callbacks.
- **Pillow + RGBA-blur:** transparente pixels skal have samme farve som det, der sløres, ellers kommer der en mørk kant. Tegn ikke halvgennemsigtige former oven i et lag med `ImageDraw` (det erstatter pixels i stedet for at blande).
