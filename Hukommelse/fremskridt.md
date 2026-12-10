# Fremskridt

## Nuværende milepæl: 3 — Kæledyr

## Milepæl 2 — Slidt hus: rengøring, reparation, oplåsning af rum

### Status (2026-12-10)
**Færdig.** CI grøn (run 48576595832): build + 48/48 tests bestået (20 nye) + unsigned Release-arkiv OK. Merget til `main`.
Bemærk: heller ikke denne milepæl er set i simulatoren af et menneske endnu. Placeringer af møbler/bobler og den kodetegnede grafik kan trænge til finpudsning, når Peter har prøvet den.

### Færdigt
- 16 møbler fordelt på 5 rum, hver med trinene snavset → rent → repareret (`House/HouseObject.swift`, `Economy/Renovation.swift`)
- Rengøring: 3 tryk pr. møbel med sæbebobler; snavset falmer for hvert tryk; giver mønter + XP
- Reparation: popup med pris og XP; poof-effekt, og møblet skifter til renoveret grafik
- Rum sat i stand: engangsbonus, fejrings-popup, og rummet cross-fader til renoveret interiør (støvet forsvinder)
- Oplåsning: niveau + åbne rum sat i stand + mønter; låste rum viser "Niveau X" eller "Tryk for at åbne"; brædderne falder af
- Popup-kø (fejring og level-up overskriver ikke hinanden)
- "Næste mål" guider: gør rent i rummet (x/y) → reparér … → tryk på hængelåsen → nå niveau X
- Kodetegnet grafik: alle 16 møbler i slidt + renoveret udgave, bobler med ikon, snavspletter, sæbebobler, havebed slidt/renoveret
- Lyde: `scrub`, `repair` (syntetiserede pladsholdere)
- Tests: regler, GameStore-flow, gem/indlæs af nye felter og en gennemspilning af hele huset (balance uden blindgyder)
- `docs/ART_AND_AUDIO.md` opdateret med nye asset-navne og størrelser

### Næste skridt (præcist)
1. Opret branch `milestone-3` fra `main`.
2. Start milepæl 3: kæledyr. Afklar først med Peter, hvilke dyr og hvad man gør med dem (fodre, kæle, lege?). Ingen energi/timere, jf. beslutningerne.
3. Overvej samtidig, om huset selv (facade/tag) skal have en renoveret udgave, når alle rum er sat i stand. Det er endnu ikke lavet.


## Milepæl 1 — Projektopsætning, designsystem, HUD, gemmesystem, tom husscene

### Status (2026-12-09)
**Færdig.** CI grøn (run 48407768760): build + 28/28 tests bestået + unsigned Release-arkiv OK, ingen Swift 6-advarsler. Merget til `main`.
Bemærk: endnu ikke kørt og set i simulatoren af et menneske — visuel finpudsning kan komme, når Peter har prøvet den på en Mac/iPhone.

### Færdigt
- Xcode-projekt (objectVersion 77, synkroniserede mapper), app-target + test-target, delt scheme
- Info: display name "MyLife", version 0.1.0 (1), bundle ID `com.YOURNAME.mylife`, kun portræt, kun iPhone, iOS 17+
- App-ikon + launch screen (farve + logo), genereret med `tools/generate_icons.py`
- Designsystem: `Palette`/`PaletteUI`, fonte (SF Pro Rounded + Dynamic Type), spacing, radier, skygger, animationer
- Komponenter: CozyButtonStyle, HUDButton, CloseButton, CoinIcon, XPIcon, CurrencyBadge, LevelBadge, CozyProgressBar, GoalChip, CozyCard, PopupCard, RibbonTitle, SunburstView, ToastView, CozyToggle, debug-galleri
- HUD: niveau + XP-bar, mønter, "næste mål"-chip, menulinje (Butik/Opgaver/Kør = "åbner snart", Menu = indstillinger)
- Gemmesystem: SwiftData `SaveSlot` med JSON-payload af `GameState`, autosave efter hver handling + ved baggrund, backup af ulæselige saves
- GameStore: belønninger med flyvende mønter/XP til HUD, level-up-popup, toasts, indstillinger, nulstil spil
- Husscene (SpriteKit): himmel, skyer, sol, bakke, træer, hus med tag/skorsten/røg, 4 rum + have, låste rum med brædder/hængelås/niveau, slidte møbler i stue og køkken, støv i luften, velkomstgave
- Kamera: pan med inerti, pinch-zoom omkring fingrene, tap på gave/rum/låste rum
- Lyd: AudioManager med syntetiserede placeholder-lyde, musik-hook; haptics
- Tests: progression, økonomi, gem/indlæs (Swift Testing)
- CI: `.github/workflows/ios.yml` (test + unsigned Release-arkiv)

## Milepæle
1. [x] Projektopsætning, designsystem, HUD, gemmesystem, tom husscene
2. [x] Slidt hus: rengøring + reparation + oplåsning af rum, mønter og XP
3. [ ] Kæledyr
4. [ ] Madlavning + butik
5. [ ] Gæster med ønsker
6. [ ] Jobs: neglesalon, derefter makeup
7. [ ] Kørsel + bykort
8. [ ] Besøg hos (simulerede) venner
9. [ ] Opgavesystem + balancering
10. [ ] Gård
11. [ ] Zoo
12. [ ] Polering + TestFlight-tjek
