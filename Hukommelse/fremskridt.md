# Fremskridt

## Nuværende milepæl: ingen — alle 12 milepæle er færdige

## Milepæl 12 — Polering + TestFlight-tjek

### Status (2026-12-10)
**Færdig.** CI grøn (run 48623521387): build + 198/198 tests bestået (2 nye) + unsigned Release-arkiv OK. Merget til `main`.
Bemærk: tilgængeligheden er kun bygget og compile-tjekket. VoiceOver, større tekst og Reduce Motion er ikke prøvet på en rigtig iPhone (se tjeklisten i `docs/TESTFLIGHT.md`).

### Færdigt
- Reduce Motion respekteres (fade i stedet for zoom/glid, ingen flyvende mønter, ingen hop/rysten i huset)
- VoiceOver: huset kan bruges via knapper, toasts læses op, marker og emoji gennemgået
- Større tekst: fuldskærmsvisninger og toasts har et loft
- Version 1.0, privatlivsmanifest, `ReleaseTests`, `docs/TESTFLIGHT.md`

### Næste skridt (præcist)
1. Peter: følg `docs/TESTFLIGHT.md` — skift bundle-id, opret appen i App Store Connect, arkivér og upload fra en Mac.
2. Spil det igennem på en rigtig iPhone (tjeklisten i guiden), og ret det, der dukker op. Nyt arbejde: ny branch pr. emne, samme CI-proces.

## Milepæl 11 — Zoo

### Status (2026-12-10)
**Færdig.** CI grøn (run 48621006144): build + 196/196 tests bestået (15 nye) + unsigned Release-arkiv OK. Merget til `main`.
Første CI-forsøg: en compile-fejl (overlappende adgang) og to fejlede forventninger (zoo-prisen var for høj, og en test forventede udbetaling i `GameState`). Se `læringer.md`.
Bemærk: ikke set i simulatoren endnu. Zoo-skærmen, billetkassen og dyrenes hop bør tjekkes.

### Færdigt
- "Zoo" på bykortet åbner på niveau 40 → popup "Zoo'en er til salg" (90.000) → zoo'en (fuld skærm)
- Billetkassen: dyrenes gæster betaler i rigtig tid (højst 8 timer ad gangen) → "Tøm"
- Dyr: pingviner fra start, 5 flere på niveau 41–50; "Fodr" gør dem glade i 6 timer (fuld pris), sultne giver det halve
- Opgaver: daglig "Fodr 2 dyr i zoo" og målet "Hav 2/4/6 dyr i zoo"; "Næste mål": køb zoo'en
- Balance: zoo-prisen sat efter simulationen med gården; `BalanceTests` spiller til niveau 46 med zoo'en, og tallene ses nu i CI-loggen
- Tests: `ZooTests` (køb, billetter glad/sulten, kassens loft, ur stillet tilbage, dyr pr. niveau, opgaver, GameStore-flows), gem/indlæs af `zoo` (også beskadiget), bykortets zoo-status

### Næste skridt (præcist)
1. Opret branch `milestone-12` fra `main`.
2. Afklar med Peter, hvad polering skal dække (fx lyd/musik, animationer, tilgængelighed, app-ikon/launch screen, privatlivsmanifest, versionsnummer, bundle-id — det er stadig `com.YOURNAME.mylife`).
3. TestFlight-tjek: arkivet bygger allerede unsigned i CI; signering og upload kræver Peters Apple-konto.

## Milepæl 10 — Gård

### Status (2026-12-10)
**Færdig.** CI grøn (run 48608429713): build + 181/181 tests bestået (17 nye) + unsigned Release-arkiv OK. Merget til `main`.
De første CI-forsøg crashede testprocessen (alle tests fejlede på 0,000 s): `plant` skrev i en mark uden for listen. CI udskriver nu crash-rapporter (se `læringer.md`).
Bemærk: ikke set i simulatoren endnu. Gårdens layout, frø-vælgeren og nedtællingerne bør tjekkes.

### Færdigt
- "Gården" på bykortet åbner på niveau 25 → popup "Gården er til salg" (40.000) → gården (fuld skærm)
- Marker: så (4 afgrøder) → vokser i rigtig tid → høst i spisekammeret; køb op til 8 marker
- Dyr: høns fra start, ko og bier kan købes; fodr → vent → saml ind
- Spisekammer med "Sælg" på gården
- Opgaver: daglig høst-opgave og høst-mål; "Næste mål": køb gården
- Tests: `FarmTests` (køb, vækst i tid, dyr, udvidelser, salg, balance, ur stillet tilbage, GameStore-flows), gem/indlæs af `farm` (også beskadiget), `BalanceTests` til niveau 40 med gården

### Næste skridt (præcist)
1. Opret branch `milestone-11` fra `main`.
2. Afklar med Peter, hvad zoo'en skal være (købes for `GameBalance.zooPrice` fra `zooUnlockLevel`; "Zoo" er `.comingLater` på bykortet).
3. Balancér zoo-prisen efter gårdens indtægt, og udvid `BalanceTests`.

## Milepæl 9 — Opgavesystem + balancering

### Status (2026-12-10)
**Færdig.** CI grøn (run 48597343303): build + 164/164 tests bestået (20 nye) + unsigned Release-arkiv OK. Merget til `main`.
Første CI-forsøg fejlede på to ældre tests (startrummenes XP og "Næste mål"-rækkefølgen, se `læringer.md`).
Bemærk: ikke set i simulatoren endnu. Opgavelistens layout og den røde prik bør tjekkes. Den nye balance er kun simuleret — Peters egen spilletid er den rigtige test.

### Færdigt
- "Opgaver" i HUD'en (med rød prik) åbner opgavelisten: fanerne "I dag" (3 daglige opgaver + dagens kiste) og "Mål" (9 langsigtede mål i 3 trin)
- Opgaverne trækkes blandt det, spilleren kan lige nu, og tælles, hvor tingen sker; belønninger hentes med "Hent" og flyver til HUD'en
- Balancering: Python-simulation → ny XP-kurve, højere jobløn, billigere gård/zoo; `BalanceTests` spiller op til niveau 25 med de rigtige regler
- "Næste mål": "Hent din belønning under Opgaver"
- Tests: `TaskTests`, `BalanceTests`, gem/indlæs af `dailyTasks`, `achievementSteps`, `dishesCooked`; husets gennemspilning giver nu XP udefra til de sidste rum

### Næste skridt (præcist)
1. Opret branch `milestone-10` fra `main`.
2. Afklar med Peter, hvad gården skal være: købes for 40.000 mønter fra niveau 25 (`GameBalance.farmUnlockLevel`/`farmPrice`) — hvad laver man der (dyrke afgrøder med ventetid? dyr? høst til køkkenet?), og hvordan vises den (eget område på bykortet, "Gården" er låst som `.comingLater`)?
3. Gården bør give en indtægt, som zoo-prisen (150.000, foreløbig) så kan balanceres efter i milepæl 11. Udvid `BalanceTests` med gården.

## Milepæl 8 — Besøg hos (simulerede) venner

### Status (2026-12-10)
**Færdig.** CI grøn (run 48593605457): build + 144/144 tests bestået (15 nye) + unsigned Release-arkiv OK. Merget til `main`.
Første CI-forsøg fejlede på én test: Noras gave-pynt (fuglehus) hører til haven, men hendes hjem viste stuen — nu viser hun sin have.
Bemærk: ikke set i simulatoren endnu. Vennens rum (skalering, hvor rodet og figurerne står, især i haven) bør tjekkes.

### Færdigt
- 5 simulerede venner (brugernavn, spillerniveau, kæledyr, rum, yndlingsingrediens, unik pynt), åbner på niveau 5–15
- "Venner" på bykortet åbner fra niveau 5 → venneliste → besøg
- Vennens hjem (fuld skærm): renoveret rum med møbler og pynt, kæledyr, hilsen; ryd op (5 ting) og giv en gave, hver én gang om dagen; tryk på pynt for inspiration
- Hjerter og venskabsniveauer med tak-gaver og popup; bedste ven giver en unik pynt (5 nye, kodetegnede), som butikken ikke sælger
- "Næste mål": "Kør til Venner og besøg en ven"
- Tests: `FriendTests` (regler, én gang om dagen, niveauer, unik pynt, døgnskifte, GameStore-flows), gem/indlæs af `friends`

### Næste skridt (præcist)
1. Opret branch `milestone-9` fra `main`.
2. Afklar med Peter, hvordan opgavesystemet skal være (daglige opgaver? en lang opgaveliste/historie? belønninger?), og hvor det vises (HUD'ens "Opgaver"-knap er "åbner snart").
3. Balancering: gennemgå `balance.md` som helhed — indtægter fra madlavning, gæster, jobs og venner mod udgifterne til rum, pynt og billakker. Skriv evt. en simulationstest af de første ~15 niveauer.

## Milepæl 7 — Kørsel + bykort

### Status (2026-12-10)
**Færdig.** CI grøn (run 48590159059): build + 129/129 tests bestået (12 nye) + unsigned Release-arkiv OK. Merget til `main`.
Første CI-forsøg fejlede på én compile-fejl (closure fangede `self` i `init(from:)`, se `læringer.md`).
Bemærk: ikke set i simulatoren endnu. Kortets skalering på små/store iPhones, bilens fart og bygningernes tegning bør tjekkes.

### Færdigt
- "Kør" i HUD'en åbner bykortet (SwiftUI); "Arbejde"-menuen er fjernet
- Tryk på et sted → bilen kører ad vejene → man går ind: jobsteder (jobkort + vagt), marked (butik), garage (billakker), hjem (luk kortet)
- Venner, gården og zoo vises låst ("kommer senere"); låste steder forklarer hvorfor med en toast
- Garage med 7 billakker (gemmes); "Næste mål" siger nu "Kør til neglesalonen og tag en vagt"
- Tests: ruter, bilens position, stedernes status, garage, GameStore-flows, gem/indlæs

### Næste skridt (præcist)
1. Opret branch `milestone-8` fra `main`.
2. Afklar med Peter, hvad "besøg hos simulerede venner" skal være: venner = byens 6 gæster? Hvad laver man hos dem (se deres hus, give gaver, få inspiration/ting)? Hvordan bruges venskabshjerterne fra milepæl 5?
3. "Venner"-stedet på bykortet (`TownPlace.friends`) er allerede der, låst som `.comingLater` — lås det op i `GameState.placeStatus`.

## Milepæl 6 — Jobs: neglesalon, derefter makeup

### Status (2026-12-10)
**Færdig.** CI grøn (run 48588110214): build + 117/117 tests bestået (18 nye) + unsigned Release-arkiv OK. Merget til `main`.
Første CI-forsøg fejlede kun på en test (key path i `#expect`, se `læringer.md`).
Bemærk: ikke set i simulatoren endnu. Hånd/ansigt-tegningerne, trykflader og skærmens højde på små iPhones bør tjekkes.

### Færdigt
- "Arbejde"-knap i HUD'en (erstatter "Kør" indtil bykortet) → jobmenu med jobniveau, typisk løn og "Start vagt"
- Neglesalon (fra niveau 2) og makeup-studie (neglesalon jobniveau 3)
- Fuldskærms-vagt: 3 kunder (byens gæster) viser det ønskede design; kopiér med farver, pynt/rouge/klistermærker og viskelæder; 1–3 stjerner
- Løn pr. kunde + vagtbonus; jobniveauer lærer nye farver/mønstre; popups for nyt jobniveau og nyt job
- "Næste mål": første neglevagt, når stuen er sat i stand
- Gemmes: `jobShifts`. Tests: oplåsning, vagter, point, værktøjer, løn, GameStore-flow, gem/indlæs

### Næste skridt (præcist)
1. Opret branch `milestone-7` fra `main`.
2. Afklar med Peter, hvordan kørsel og bykort skal fungere (et kort med steder at trykke på? en lille køre-animation? et minispil?), og hvilke steder byen har (neglesalon, makeup-studie, butik, venner …).
3. Bring "Kør"-knappen tilbage i HUD'en. Så skal jobbene nås via kortet — overvej at beholde "Arbejde" som genvej, hvis HUD'en kan rumme det.

## Milepæl 5 — Gæster med ønsker

### Status (2026-12-10)
**Færdig.** CI grøn (run 48584638383): build + 99/99 tests bestået (17 nye) + unsigned Release-arkiv OK. Merget til `main`.
Bemærk: ikke set i simulatoren endnu. Gæsternes placering på plænen, gåtempo og de kodetegnede figurer kan trænge til justering.

### Færdigt
- 6 faste gæster (Anna, Mads, Freja, Oskar, Ida, Karl) med livretter; kodetegnet forfra
- Kø på plænen foran huset (1–3 pladser efter niveau), uden timere: en ny gæst går ind, når en er serveret
- Tryk på gæst → ønske-popup → lav/køb og lav → minispil → "Servér for …" (1,5× pris) eller "Sælg i stedet"
- Venskabshjerter (2/5/10 serveringer) med gave-popup: mønter, XP og ingredienser til livretten
- "Næste mål": "Tryk på en gæst foran huset" indtil første servering; level-up viser "Plads til en gæst mere"
- Gemmes: `guests`, `friendship`; gamle saves med virkende komfur får gæster ved opstart
- Tests: ankomst, ønsker, servering, venskab, GameStore-flows, gem/indlæs

### Næste skridt (præcist)
1. Opret branch `milestone-6` fra `main`.
2. Afklar med Peter, hvordan jobs skal fungere (neglesalon først, så makeup): hvor ligger salonen (bygning i byen? rum i huset?), hvilket minispil, og hvad tjener man.
3. Kørsel/bykort kommer først i milepæl 7, så jobbet skal kunne nås uden kort indtil da (fx en knap i HUD'en).

## Milepæl 4 — Madlavning + butik

### Status (2026-12-10)
**Færdig.** CI grøn (run 48582254681): build + 82/82 tests bestået (24 nye) + unsigned Release-arkiv OK, ingen advarsler. Merget til `main`.
Bemærk: ikke set i simulatoren endnu. Minispillets tempo (markørens fart, zonernes bredde), pyntens placering og de kodetegnede pynteting kan trænge til justering.

### Færdigt
- Køkkenet åbner, når komfuret er repareret: stegepande-boble på komfuret, tryk åbner 7 opskrifter (låses op med niveau, vises i level-up-popuppen)
- Madlavnings-minispil: hak (tryk), rør og bag (stop markøren i midten) → 1–3 stjerner → salg for mønter + XP
- Butik (HUD-knappen): ingredienser og 8 pynteting (1–2 pr. rum), som vises i huset med et glimt og giver XP
- "Næste mål": "Lav mad på komfuret" indtil første ret er solgt
- Gemmes: `ingredients`, `ownedDecor`, flaget `cookedFirstDish`
- Kodetegnet pynt (`HouseArt+Decor.swift`); emoji som pladsholdere for ingredienser og retter
- Tests: timing/stjerner, opskrifter, indkøb, pynt, GameStore-flows, gem/indlæs
- `docs/ART_AND_AUDIO.md` opdateret med `decor_<id>` og planlagte ikon-navne

### Næste skridt (præcist)
1. Opret branch `milestone-5` fra `main`.
2. Afklar med Peter, hvordan gæster skal fungere (hvor de dukker op, hvad de ønsker sig — fx retter fra køkkenet — og hvad de betaler).
3. Retter sælges i dag med det samme. Gæster kan give dem et ekstra formål (fx bonus for den ønskede ret).

## Milepæl 3 — Kæledyr

### Status (2026-12-10)
**Færdig.** CI grøn (run 48579154626): build + 58/58 tests bestået (10 nye) + unsigned Release-arkiv OK. Merget til `main`.
Bemærk: ikke set i simulatoren endnu. Dyrenes tempo, størrelse og tegninger kan trænge til justering.

### Færdigt
- 4 husdyr (kat Misse, hund Bølle, kanin Trampe, marsvin Pip), ren dekoration (Peters ønske: "fri roaming i huset som pynt")
- Første dyr vælges lige efter velkomstgaven; et nyt flytter ind, hver gang et rum åbnes (alle 4, når haven er åben)
- Dyrene går frit rundt i de åbne rum og haven: står, går, sover med z'er, går ud ad rummet og ind i et andet
- Tryk på et dyr: hjerter, hop, lyd og en toast ("Misse er glad for dig"); ingen belønning
- Kodetegnet grafik (stående + sovende) for hvert dyr, hjerte-partikler, `sfx_pet`, popups til at vælge dyr og byde nye velkommen
- Tests: regler for adoption/indflytning, GameStore-flow, gem/indlæs af `pets`

### Næste skridt (præcist)
1. Opret branch `milestone-4` fra `main`.
2. Afklar med Peter, hvordan madlavning og butik skal fungere (hvad sælger butikken, hvordan laver man mad, hvad bruges retterne til). Retter skal senere bruges til gæster (milepæl 5).
3. Madlavning bliver nok den første gentagelige indtægt. Så kan de stramme marginer fra milepæl 2 løsnes (se `balance.md`).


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

### Åbent punkt
- Huset selv (facade/tag) har endnu ingen renoveret udgave, når alle rum er sat i stand.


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
3. [x] Kæledyr
4. [x] Madlavning + butik
5. [x] Gæster med ønsker
6. [x] Jobs: neglesalon, derefter makeup
7. [x] Kørsel + bykort
8. [x] Besøg hos (simulerede) venner
9. [x] Opgavesystem + balancering
10. [x] Gård
11. [x] Zoo
12. [x] Polering + TestFlight-tjek
