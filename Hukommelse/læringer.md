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

## 2026-12-10
- **Milepæl 2 kompilerede i første CI-forsøg.** De defensive Swift 6-mønstre virker: ingen `SKAction.run`-closures (brug `.setTexture`, `.colorize`, `.sequence` m.m.), @MainActor på alle SpriteKit-klasser, og `if case .x? = optional` skrevet eksplicit.
- **CI-kørslen tager kun ~2 min** for build + test + arkiv (ikke 10). CI-loggen er filtreret af workflowet; tæl tests med `grep -c "Test case '.*' passed"` på `gh run view <id> --log`. Linjen `warning: .*(Sendable…` i loggen er bare grep-kommandoen selv, ikke en advarsel.
- **`PaletteUI` (UIKit) og `Palette` (SwiftUI) har ikke de samme farver** — tjek, at farven findes i `PaletteUI`, før den bruges i SpriteKit-grafik (fx manglede `rose`).
- **`PopupCard(title:)` tager en `LocalizedStringKey`.** Et navn, der allerede er oversat, sendes som `"\(name)"` (nøglen `%@`), så det ikke slås op igen.
- **Dansk:** tekster med et indsat navn må ikke bøje tillægsord eller pronominer efter køn (den/det, ny/nyt). Brug bestemt form og neutrale vendinger.

## 2026-12-10 — Milepæl 4
- **Milepæl 4 kompilerede også i første CI-forsøg** (82 tests). Mønstre der virkede: `.task(id:)` til korte pauser i en SwiftUI-popup (annulleres automatisk, når popuppen lukker — undgå løse `Task { }`), `TimelineView(.animation(paused:))` til en bevægende markør, og `onGeometryChange` + `.global` til at finde knappens punkt, som belønninger flyver fra.
- **Ordbøger med enum-nøgler i gemmefilen:** gør nøgletypen `CodingKeyRepresentable`, så den gemmes som et JSON-objekt, og dekod som `[String: Int]`, så ukendte navne fra nyere builds kan springes over.
- **Python-scriptet til strengkataloget:** `json.dump(..., ensure_ascii=False, indent=2, separators=(",", " : "))` med sorterede nøgler giver præcis Xcodes format (diffen viser kun tilføjelser). Skriv scriptet til scratchpad og kør med `python -I`.

## 2026-12-10 — Milepæl 5
- **Kompilerede i første CI-forsøg** (99 tests).
- **`gh run watch` kan afslutte med fejlkode, selv om kørslen lykkes,** hvis GitHubs API giver 503/504 undervejs. Tjek altid `gh run view <id> --json status,conclusion` bagefter, før en kørsel kaldes fejlet.
- **Tilfældighed i spilregler:** tag en `inout RandomNumberGenerator` som parameter (`inviteGuests(using:)`), så testene kan bruge en seeded generator (`SeededGenerator` i `GuestTests.swift`), og butikken bruger `SystemRandomNumberGenerator`.
- **Memberwise-init og `private`:** `@State private var x = …` *med* startværdi gør ikke init'en privat (fx kaldes `CookingPopup(recipe:)` fra en anden fil). Det er kun private properties *uden* startværdi, der gør. `SunburstView()` bruges stadig uden `color:` — det er aldrig afprøvet.

## 2026-12-10 — Milepæl 6
- **Brug ikke key paths som funktioner inde i `#expect`** (fx `#expect(list.allSatisfy(\.isSticker))`). Makroen pakker kaldet ind, så det bliver et kast-kald uden `try` → "call can throw, but it is not marked with 'try'". Skriv en closure (`{ $0.isSticker }`), eller beregn værdien i en `let` først. `map(\.guest)` *inde i* et andet udtryk gik fint.
- **Makro-fejl i CI-loggen** hedder fx `@__swiftmacro_11MyLifeTests0019JobTestsswift_…163_8_6expect…`. Tallet (163) peger cirka på linjen, men kan være én ved siden af — se på nabolinjerne også.

## 2026-12-10 — Milepæl 7
- **I `init(from:)` må en closure ikke røre `self`, før alle properties er sat** ("variable 'self.x' captured by a closure before being initialized"). Det gælder også `flatMap { ownedCarPaints.contains($0) }`. Læs ind i lokale `let`s først, og tildel properties til sidst.

## 2026-12-10 — Milepæl 8
- **En fejlet `#expect` med en `for`-løkke viser ikke, hvilken værdi der fejlede, i CI-loggen** (kun "Test case … failed"). Giv `#expect` en besked med værdien (`#expect(x, "\(friend) …")`) — eller gennemgå data i hånden. Her fangede testen, at Noras gave (fuglehus) hører til haven, mens hendes hjem viste stuen.
- **Balance-simulation i Python først:** Windows-maskinen kan ikke køre Swift, men en lille Python-kopi af reglerne (`scratchpad/sim/`) gav tal at tune efter på sekunder. Swift-testen (`BalanceTests`) bruger så de rigtige regler med brede grænser. Dens `print("Balance: …")` ses **ikke** i CI-loggen, fordi workflowet kun viser linjer, der matcher et grep (error/passed/failed …). Vil man se tallene, skal grep'et i `.github/workflows/ios.yml` udvides.
- **Første CI-forsøg i milepæl 9** fejlede på to ældre tests, som den nye XP-kurve ramte: startrummene gav 10 XP for lidt til badeværelset (niveau 6), og "Næste mål" for opgaver afbrød introduktionen. Når kurven ændres, så tjek de tests, der går gennem starten af spillet (`PetTests`, `RenovationTests`).
- **`persist()` fylder gæstekøen.** Alt, der gemmer midt i et flow (fx opgavetælling), kan invitere gæster før tid. Tæl efter `fillGuestQueue(excluding:)`.

## 2026-12-10 — Milepæl 10
- **Når alle tests fejler på 0,000 s, er testprocessen gået ned** (en Swift-trap: indeks uden for listen, force-unwrap, overløb …). Én test vælter dem alle, og fejlen tilskrives en tilfældig test. `test.log` viser ikke hvorfor. Workflowet har derfor et trin "Crash details", der ved fejl udskriver xcresult-fejlbeskeder og den fejlende tråd fra crash-rapporten (`~/Library/Logs/DiagnosticReports/*.ips`) med fil og linje. Rapporterne lægges også i artefaktet `build-logs/crashes/`. Kig der først.
- Fejlen her: `plant` stolede på `plotStage(...) == .empty`, men `plotStage` svarer også `.empty` for en mark, der ikke findes → `fields[99]` crashede. Tjek altid indekset selv, før du skriver i en liste.

## 2026-12-10 — Milepæl 11
- **`print` fra testene ses aldrig i CI** (testene kører i klonede simulatorer, og deres stdout kommer ikke i `test.log`). `BalanceTests` bruger derfor `reportBalance(_:)`, der også skriver linjen til en fil `balance-report-*.txt` i projektmappen (simulatoren kan skrive i værtens filsystem via `#filePath`). Workflowet udskriver filerne efter testene. De er i `.gitignore`.
- **"overlapping accesses … requires exclusive access"**: `dict[key]?.x = max(dict[key]?.x ?? a, b)` læser og skriver den samme ordbog i én sætning. Læs værdien ind i en lokal `let` først.
- **Spilregler på `GameState` returnerer belønningen; det er `GameStore`, der udbetaler den** (`grant`, så mønterne flyver til HUD'en). Tests på `GameState` skal altså ikke forvente, at mønterne allerede er lagt til (fx `collectZooCash`, `sellAll`, `buyFarm`).

