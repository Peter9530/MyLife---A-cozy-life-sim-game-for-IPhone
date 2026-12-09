# Fremskridt

## Nuværende milepæl: 2 — Slidt hus: rengøring, reparation, oplåsning af rum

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

### Næste skridt (præcist)
1. Opret branch `milestone-2` fra `main`.
2. Start milepæl 2: rengøring + reparation + oplåsning af rum (gør møblerne i stue/køkken til interaktive objekter med "rundown → renovated"-tilstande; `RoomCondition` og asset-navne er allerede forberedt).

## Milepæle
1. [x] Projektopsætning, designsystem, HUD, gemmesystem, tom husscene
2. [ ] Slidt hus: rengøring + reparation + oplåsning af rum, mønter og XP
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
