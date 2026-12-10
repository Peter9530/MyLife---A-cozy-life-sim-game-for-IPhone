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

## 2026-12-10 — Milepæl 2

- **Hvert møbel går igennem tre trin: snavset → rent → repareret** (`ObjectStage`). Rengøring er gratis: 3 tryk (`GameBalance.scrubsToClean`) giver mønter + XP. Reparation koster mønter og giver XP. Skrubbe-fremskridt (antal tryk) gemmes ikke — et halvt skrubbet møbel starter bare forfra.
- **16 møbler, 3–4 pr. rum** (`HouseObjectID` i `House/HouseObject.swift`): stue (sofa, tæppe, lampe, maleri), køkken (køleskab, køkkenbord, komfur), badeværelse (badekar, håndvask, spejl), soveværelse (seng, klædeskab, natbord), have (hegn, havebænk, postkasse). Placeringer i `HouseLayout.placement(for:)`.
- **Et rum er "sat i stand", når alle dets møbler er repareret.** Rummet får sin renoverede grafik, og bonussen udbetales én gang (rummet lægges i `completedRooms`, som gemmes).
- **Oplåsning af rum = niveau + alle åbne rum sat i stand + mønter.** Rummene åbnes derfor ét ad gangen i rækkefølgen badeværelse → soveværelse → have. Låste rum viser "Niveau X" eller "Tryk for at åbne".
- **Gemmeformat:** tre nye sæt i `GameState` (`cleanedObjects`, `repairedObjects`, `completedRooms`), dekodet som strenge med tomme standardværdier. Gamle saves indlæses uden migrering; `version` er stadig 1.
- **Reglerne er rene funktioner** (`Economy/Renovation.swift`: `clean`, `repair`, `unlock`, `unlockStatus`), som returnerer belønningen. `GameStore` giver belønningen (med flyvende mønter fra tryk-punktet).
- **Popup-kø i `GameStore`:** `present(_:)` stiller popups i kø, og `dismissPopup()` viser den næste. "Rum sat i stand" og level-up venter, til de flyvende belønninger er landet (`pendingPopups`).
- **Scenen:** `HouseSnapshot` indeholder nu `RoomVisualState` pr. rum + `ObjectStage` og antal skrub pr. møbel. Hvert møbel er en `ObjectNode`, med en boble med ikon over sig, der viser næste handling. Et snavset møbel bruger den slidte grafik + en brun tone + snavspletter, som falmer for hvert skrub.
- **Havens hegn er nu et selvstændigt møbel;** havens baggrund er kun bedet (ukrudt/sten → blomster).
- **Dansk grammatik i sammensatte tekster:** brug navne i bestemt form (`definiteName`: "sofaen", "køkkenet") og formuleringer uden kønsbøjning af tillægsord ("sat i stand", ikke "som ny/nyt").

## 2026-12-10 — Milepæl 3

- **Kæledyr er dekoration** (Peters ønske): de går frit rundt i huset, men giver ingen mønter eller XP. Når man kæler, kommer der hjerter, et lille hop, en lyd og en toast.
- **Fire husdyr:** kat (Misse), hund (Bølle), kanin (Trampe), marsvin (Pip) — `House/Pets.swift`.
- **Husdyr fra start:** spilleren vælger det første kæledyr lige efter velkomstgaven (popup, kan ikke springes over). Har en gemt fil fået gaven men intet dyr, spørges der ved opstart.
- **Et nyt kæledyr flytter ind, hver gang et rum åbnes** (`GameBalance.petCapacity` = 1 + åbnede rum). Med badeværelse, soveværelse og have bor alle fire der til sidst. Dyrene er gratis, så de rører ikke ved møntbalancen fra milepæl 2.
- **Gemmes:** `GameState.pets` (rækkefølgen de flyttede ind i). Hvor dyrene står, gemmes ikke — de spredes tilfældigt ved opstart.
- **Adfærd** (`PetNode`, styret fra scenens `update`, ingen `SKAction.run`): står stille → går et sted hen → sover (med z'er) → går ud ad siden af rummet og dukker op i kanten af et andet åbent rum (også haven). Hver art har sit eget tempo, hop og søvnighed.
- **Dyrene går på en linje foran møblerne** (`RoomNode.petWalkway`), så de aldrig gemmer sig bag dem. Tryk på et dyr har forrang over møbler.

## 2026-12-10 — Milepæl 4

- **Peters valg:** madlavning = kort minispil, butik = ingredienser + pynt, retter sælges for mønter + XP.
- **Køkkenet åbner, når komfuret er repareret** (`GameState.kitchenIsOpen`). Først da virker butikken (HUD-knappen viser ellers en toast). Det repareret komfur får en stegepande-boble, og tryk på det åbner opskrifterne.
- **7 opskrifter** (`Kitchen/Cooking.swift`): havregrød, pandekager, tomatsuppe, pizza, æbletærte, bagt kartoffel, lagkage. De låses op med niveau og vises under "Nyt:" i level-up-popuppen.
- **Minispillet** (`CookingPopup`) har 1–3 trin: *hak* (tryk N gange, altid perfekt), *rør* og *bag* (stop en markør midt i feltet; bag er hurtigere). Hvert trin giver perfekt/godt/misset → 1–3 stjerner → 0,75×/1×/1,3× betaling. Logikken er rene funktioner (`CookingTiming`, `GameBalance.stars`), så den kan testes.
- **Ingredienserne bruges først, når retten sælges.** Annullerer man minispillet, mistes intet. "Køb og lav" køber præcis det, der mangler (alt eller intet).
- **Havregrød er gratis** (ingen ingredienser), så spilleren aldrig sidder fast uden indtægt, når komfuret virker.
- **Retter sælges med det samme** (ingen lagerbeholdning af retter endnu). Milepæl 5 (gæster) kan give retterne et ekstra formål.
- **8 pynteting** (`Kitchen/Decor.swift`), 1–2 pr. rum. Hver kan købes én gang, giver engangs-XP og vises i rummet med et glimt. Kræver rummet åbent + et niveau.
- **Gemmeformat:** `ingredients` (objekt navn → antal; ukendte navne og 0 springes over) og `ownedDecor` (sæt af strenge). Flaget `cookedFirstDish` styrer "næste mål" ("Lav mad på komfuret" kommer lige efter kæledyret, når komfuret virker).
- **Ikoner:** ingredienser og retter bruger emoji som pladsholdere. Pynt er kodetegnet (`HouseArt+Decor.swift`).
- **Toasts ligger nu over popups** (`RootView`), så "Du har ikke mønter nok" ses i butikken.

## 2026-12-10 — Milepæl 5

- **Peters valg:** gæster ønsker sig retter, de kommer som en "dørklokke-kø" uden timere, og de giver mønter + XP + venskabshjerter med gaver.
- **Seks faste gæster** (`Guests/Guests.swift`): Anna, Mads, Freja, Oskar, Ida, Karl. Hver har en livret (ønskes i 50 % af besøgene, når spilleren kan lave den). Kodetegnet forfra (`HouseArt+Guests.swift`).
- **Gæsterne står på græsplænen foran huset** (`HouseLayout.guestSpot`), ikke inde i rummene — dér er de synlige i startkameraet og dækker ikke møblerne. De går ind fra højre, har en taleboble med retten og går glade ud til højre, når de er serveret.
- **Køen:** 1 plads, 2 fra niveau 4, 3 fra niveau 7 (`GameBalance.guestSlots`). Gæster kommer, så snart komfuret virker, og en ny gæst kommer straks, når en er serveret (den, der lige gik, kommer ikke igen med det samme). Ingen ventetid. Køen fyldes op i `GameStore.persist()` og ved opstart.
- **Ønsker:** kun retter, spilleren kan lave på sit niveau, og aldrig den gratis havregrød.
- **Servering:** tryk på gæsten → popup med ønsket → "Lav retten" / "Køb og lav" → minispil → popuppen med den færdige ret tilbyder "Servér for Anna" (1,5× markedspris) eller "Sælg i stedet". Laver man en ret fra køkkenet, som en gæst ønsker sig, tilbydes servering også.
- **Venskab:** antal serveringer pr. gæst gemmes (`friendship`). Niveauer ved 2, 5 og 10 serveringer: Bekendt → Ven → Bedste ven. Hvert nyt niveau giver en gave (mønter + XP + to portioner ingredienser til gæstens livret) og en fejrings-popup.
- **Gemmeformat:** `guests` (liste af `{guest, wish}`; læses lempeligt — fejler listen, starter køen bare tom igen) og `friendship` (objekt navn → antal).

## 2026-12-10 — Milepæl 6

- **Peters valg:** jobs nås fra en "Arbejde"-knap i HUD'en (indtil bykortet i milepæl 7), kunderne viser et design, som spilleren kopierer, og en vagt er 3 kunder med vagtbonus.
- **"Arbejde" har midlertidigt erstattet "Kør"-knappen** i HUD'en. Milepæl 7 skal bringe "Kør" tilbage (bykortet), og jobbene nås så ved at køre derhen.
- **To jobs** (`Jobs/Jobs.swift`): neglesalon (fra spillerniveau 2 — vises i level-up-popuppen efter velkomstgaven) og makeup-studie (kræver neglesalon jobniveau 3).
- **Kunderne er byens gæster** (de samme 6 personer som i milepæl 5), så verden føles sammenhængende.
- **Neglesalon:** kunden ønsker én lakfarve på alle negle og evt. pynt (prikker, hjerte, stribe, fransk spids, stjerne) på alle / ringfingeren / hver anden negl. Point: 1 pr. rigtig farve + 1 pr. rigtig pynt (10 i alt).
- **Makeup:** øjenskygge + læbestift (2 point hver), rouge og evt. klistermærke (hjerte/stjerne) på kinden (1 point hver).
- **Stjerner:** 3 for perfekt, 2 fra 60 %, ellers 1. Løn pr. kunde ganges med 0,75 / 1 / 1,3.
- **Jobniveau** stiger med antal vagter (2/5/9/14 vagter → niveau 2–5). Det lærer nye farver og mønstre og hæver lønnen.
- **Værktøjer:** farver, pynt/rouge/klistermærker og et viskelæder (fjerner pynt først, så lak). Samme pynt-værktøj trykket igen fjerner pynten. Logikken er rene funktioner (`NailDesign.applying`, `MakeupLook.applying`).
- **En vagt gemmes ikke.** Lukker man appen eller trykker ✕, er vagten tabt (intet tjent). Kun antal vagter pr. job gemmes (`jobShifts`).
- **Tegningerne (hånd, ansigt, negle) er SwiftUI-figurer** (`Jobs/BeautyViews.swift`), ikke SpriteKit — de skal ikke erstattes af assets.

## 2026-12-10 — Milepæl 7

- **Peters valg:** tryk på et sted, og bilen kører selv derhen (ingen styring). Byen har neglesalon + makeup, marked, garage og låste fremtidige steder. "Kør" erstatter "Arbejde" i HUD'en.
- **Bykortet er en SwiftUI-skærm** (`Town/TownMapView.swift`) over huset, tegnet i et fast 390 × 680-koordinatsystem (`TownLayout`), som skaleres til skærmen. En hovedvej op gennem midten og fire gader på tværs. Hvert sted har sin dør på en gade.
- **Steder** (`TownPlace`), nedefra: hjem + marked, neglesalon + garage, makeup-studie + venner, gården + zoo. Venner/gård/zoo er låst ("kommer senere") til milepæl 8, 10 og 11.
- **Kørsel:** ruten følger gaden til hovedvejen, op/ned ad den og ind ad den anden gade (`TownLayout.route`). Bilens position beregnes ud fra tiden (`TownLayout.pose`). Når bilen er fremme, går man ind (`GameStore.enterPlace`). Hver tur til byen starter hjemme, og bilens plads gemmes ikke.
- **Ind ad døren:** jobstederne viser jobkortet ("Start vagt"), markedet åbner butikken (HUD'ens Butik-knap virker stadig), garagen sælger billakker, og "Hjem" lukker kortet.
- **Garage:** 7 billakker (rød gratis fra start, så blå → guld). Kosmetiske, giver lidt engangs-XP. Gemmes som `carPaint` + `ownedCarPaints` (lakken skal være ejet, ellers bliver bilen rød igen).
- **"Arbejde"-menuen (milepæl 6) er fjernet** — jobs nås kun via kortet.

## 2026-12-10 — Milepæl 8

- **Peters valg:** vennerne er nye, simulerede spillere (ikke byens gæster). Hos dem kan man se sig omkring, give en gave, få inspiration/ting og hjælpe med en opgave. Besøg nulstilles én gang pr. rigtig dag.
- **Fem venner** (`Friends/Friends.swift`): Sofie (niv. 5), Viktor (7), Maja (9), Elias (12), Nora (15). Hver har et brugernavn (fx `@sofie.hygger`), sit eget "spillerniveau", et kæledyr, et rum de viser frem, en yndlingsingrediens og en unik pynt.
- **"Venner" på bykortet** åbner fra niveau 5 (den første vens niveau) og viser vennelisten. En rød prik på "Besøg" betyder, at der er noget at lave i dag.
- **Hjemme hos en ven** (`Friends/FriendHouseView.swift`, fuld skærm over bykortet): vennens rum (det rum, deres gave-pynt hører til; Nora viser sin have) i renoveret stand med møbler, butikspynt for rummet og vennens egen gave-pynt, deres kæledyr og vennen selv.
  - **Hjælp:** saml 5 ting rod op (tryk) → mønter + XP + 1 hjerte. Én gang om dagen.
  - **Gave:** giv én af vennens yndlingsingrediens fra spisekammeret, eller "Køb og giv" (købes direkte, også selv om køkkenet ikke er åbent) → lidt XP + 1 hjerte. Én gang om dagen.
  - **Inspiration:** tryk på pynten i vennens rum → toast: "fås på markedet" / "du har også" / "en gave til en bedste ven".
- **Venskabsniveauer** (hjerter): Ny ven → God ven → Nær ven → Bedste ven. Hvert niveau giver en tak-gave (mønter + XP) og en popup. **Bedste ven** giver vennens unikke pynt (grammofon, kobberpander, badeand, lyskæde, fuglehus), som sættes op i spillerens hus. Den kan ikke købes (`DecorStatus.giftOnly`; butikken viser "Kun som gave").
- **"Dag"** = kalenderdag i telefonens tidszone (`GameDay.number`). Gemmes som tal (`lastChoreDay`, `lastGiftDay`). Butikkens ur kan skiftes i tests (`GameStore.now`).
- **Gemmeformat:** `friends` (objekt navn → `{hearts, lastChoreDay, lastGiftDay}`), læses lempeligt. Besøget selv gemmes ikke.

## 2026-12-10 — Milepæl 9

- **Peters valg:** daglige opgaver + langsigtede mål; hver opgave giver mønter + XP, og alle dagens opgaver åbner en bonuskiste; belønninger hentes med "Hent" i listen (rød prik på "Opgaver" i HUD'en); balancering: simulér først, justér derefter.
- **Daglige opgaver** (`Tasks/Tasks.swift`): 3 pr. kalenderdag, trukket tilfældigt blandt det, spilleren *kan* lige nu (gør rent, reparér, kør en tur, klap kæledyr, lav mad, 3-stjernet ret, servér for gæster, tag en vagt, hjælp en ven, giv en ven en gave). Et nyt spil får altid gør rent + reparér + kør. Trækkes ved opstart, når appen kommer i forgrunden, når listen åbnes, og når noget tælles. Gårsdagens uhentede belønninger forsvinder.
- **Dagens kiste:** åbnes, når alle dagens opgaver er hentet: mønter + XP (vokser med niveau) + 2 mel, 2 æg og 2 mælk, når køkkenet virker.
- **Langsigtede mål (`Achievement`):** 9 mål i 3 trin (rum sat i stand, retter lavet, gæster serveret, bedste ven med gæster, vagter, bedste ven med venner, pynt, kæledyr, billakker). Fremskridtet læses fra gemmefilen selv (så gamle saves tæller med); kun antal hentede trin gemmes (`achievementSteps`). Retter tælles fra nu i `dishesCooked`.
- **Tælling:** `GameStore.track(_:)` kaldes, hvor tingen sker (rengøring, reparation, ankomst i byen, klap, salg/servering, vagt, venner). Ved servering tælles først efter, at den nye gæst er inviteret (ellers fylder `persist()` køen uden at udelukke den, der gik).
- **"Næste mål"** viser "Hent din belønning under Opgaver", når noget venter — men først når stue og køkken er sat i stand, så introduktionen ikke afbrydes.
- **"Åbner snart"-toasten er fjernet** — alle HUD-knapper virker nu.
- **Balance-ændringer** (se `balance.md`): XP-kurvens eksponent 1,35 → 1,5; jobløn op; gården 250.000 → 40.000; zoo 1.500.000 → 150.000 (foreløbigt).

## 2026-12-10 — Milepæl 10

- **Peters valg:** afgrøder + dyr, rigtig ventetid (vokser mens man er væk), høsten kommer i spisekammeret og kan sælges, gården er en egen skærm, der kan udvides.
- **Købes** for 40.000 mønter fra niveau 25: kør til "Gården" på bykortet → popup "Gården er til salg". Stedet er åbent på kortet fra niveau 25, også før den er købt.
- **Gården** (`Farm/Farm.swift`, `Farm/FarmView.swift`, fuld skærm over bykortet): 3 marker + høns fra start; op til 8 marker (1.500 → 9.000 mønter) og ko (3.000) og bier (6.000) kan købes.
  - **Marker:** vælg frø (hvede 3 min, tomater 15 min, kartofler 1 t, æbletræ 4 t) → vokser i rigtig tid → "Høst" lægger mel/tomater/kartofler/æbler i spisekammeret + XP.
  - **Dyr:** "Fodr" (lidt mønter) → venter (høns 20 min, ko 1 t, bier 3 t) → "Saml ind" giver æg/mælk/honning + XP.
  - **Spisekammer:** alle ingredienser vises med "Sælg" — markedet køber til samme pris, som det sælger (så det giver intet at købe for at sælge).
- **Tid:** plantet/fodret-tidspunkt gemmes som `Date`; resten beregnes ud fra `GameStore.now()`. Et ur stillet tilbage giver bare 0 % vækst, ikke fejl. Skærmen opdateres hvert sekund (`TimelineView`).
- **Opgaver:** ny daglig opgave "Høst 3 gange på gården" (når gården er købt) og nyt mål "Høst 10/100/400 gange". Høst og indsamling tæller begge.
- **"Næste mål":** "Kør til gården og køb den", når man har råd og niveauet.
- **Gemmeformat:** `farm` (nil = ikke købt) med `fields` (liste af `{crop, plantedAt}`), `animals` (objekt dyr → `{fedAt}`) og `harvests`. Læses lempeligt: ukendte afgrøder giver en tom mark, ukendte dyr springes over, og der er altid mindst 3 marker og høns — en købt gård må aldrig gå tabt.

## 2026-12-10 — Milepæl 11

- **Peters valg:** indhegninger + gæster (dyr lokker gæster, billetpenge samler sig i rigtig tid), en beskeden indtægt (zoo'en er mest et mål og en samling), egen skærm som gården.
- **Købes** fra niveau 40 (pris: se `balance.md`): kør til "Zoo" på bykortet → popup "Zoo'en er til salg". Stedet er åbent fra niveau 40, også før det er købt. `PlaceStatus.comingLater` bruges ikke længere, men er beholdt.
- **Zoo'en** (`Zoo/Zoo.swift`, `Zoo/ZooView.swift`, fuld skærm over bykortet): pingviner fra start; aber, zebraer, giraffer, løver og elefanter kommer på niveau 41/43/45/48/50 og købes.
  - **Billetkassen:** hvert dyr giver mønter i timen. Pengene samler sig i kassen (højst 8 timers billetter — så skal den tømmes) og hentes med "Tøm".
  - **Glad/sulten:** "Fodr" (lidt mønter, giver XP) gør dyret glad i 6 timer: fuld billetpris. Et sultent dyr giver det halve. Man kan kun fodre et sultent dyr.
  - Et tryk på et dyr får det til at hoppe (kun for hyggens skyld).
- **Udregning:** hvert dyr gemmer `collectedAt` (sidst tømt / ankomst) og `fedAt`. Kassen = for hvert dyr: timer i vinduet [max(collectedAt, nu − 8 t), nu], glade timer fuldt og resten halvt. Tømning sætter `collectedAt = max(collectedAt, nu)`, så et ur stillet tilbage aldrig betaler de samme gæster to gange.
- **Opgaver:** ny daglig opgave "Fodr 2 dyr i zoo" (når zoo'en er købt) og nyt mål "Hav 2/4/6 dyr i zoo".
- **"Næste mål":** "Kør til zoo og køb den", når man har råd og niveauet.
- **`FarmStatus` hedder nu `ExpansionStatus`** og bruges af både gården og zoo'en.
- **Gemmeformat:** `zoo` (nil = ikke købt) med `enclosures` (objekt dyr → `{collectedAt, fedAt}`) og `ticketCoins` (mønter taget fra kassen i alt). Læses lempeligt: ukendte dyr springes over, mangler `collectedAt`, bruges `.distantPast` (kassen er alligevel højst 8 timer), og pingvinerne er der altid.

## 2026-12-10 — Milepæl 12

- **Peters valg:** polering = en tilgængelighedsrunde. TestFlight = "klar til upload" (Peter uploader selv; guide i `docs/TESTFLIGHT.md`). Bundle-id'et forbliver `com.YOURNAME.mylife`, indtil Peter opretter appen — det er første punkt i guiden.
- **Reduce Motion** (`accessibilityReduceMotion` i SwiftUI, `UIAccessibility.isReduceMotionEnabled` i SpriteKit):
  - Popups og fuldskærmsvisninger toner ind i stedet for at zoome/glide (`AnyTransition.pop(reduceMotion:)` / `.slide(from:reduceMotion:)` i `Theme.swift`).
  - Mønter og stjerner dukker op ved HUD'en i stedet for at flyve.
  - Solstrålerne drejer ikke.
  - `SceneEffects.bob/pulse/shake` venter lige så længe i stedet for at bevæge sig, så `repeatForever` omkring dem aldrig kører med nul varighed.
  - Zoo-dyrene hopper ikke.
- **VoiceOver:**
  - SpriteKit-huset får syntetiske knapper via `.accessibilityChildren` (`House/HouseAccessibility.swift`): ting at gøre rent/reparere, låste rum, gæster, kæledyr og velkomstgaven. De kalder de samme store-metoder som et tryk i scenen (uden flyve-oprindelse).
  - Toasts læses op (`AccessibilityNotification.Announcement`).
  - Gårdens marker har labels.
  - Dekorative emoji er skjult.
  - Indstillingernes kontakt har toggle-egenskaben.
- **Større tekst:** fuldskærmsvisninger stopper ved `accessibility1` (som popups), bykortet ved `xxLarge` (fast layout).
- **Udgivelse:**
  - Version 1.0 (build 1).
  - `PrivacyInfo.xcprivacy`: ingen sporing, ingen data indsamlet; én "required reason"-API: `systemUptime` (35F9.1) til at sprede lydeffekter.
  - Ikonet er 1024×1024 RGB uden alfa.
  - `ReleaseTests` tjekker manifest, version, krypteringssvar og launch screen.

