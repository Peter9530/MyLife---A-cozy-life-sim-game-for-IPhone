# Balance

Alle tal ligger i `MyLife/Economy/GameBalance.swift`.

## 2026-12-09 — Startværdier (milepæl 1)
- Startmønter: 150
- XP til næste niveau: `30 + 25 × (niveau − 1)^1.35`, afrundet til nærmeste 5 → 30, 55, 95, 140, 190 … (blid start, stigende). Maks niveau 60.
- Velkomstgave: 100 mønter + 30 XP (= præcis niveau 2, så første minut slutter med en level-up).
- Rum: stue + køkken fra start, badeværelse niv. 6, soveværelse niv. 8, have niv. 11.
- Gård: niv. 25, 250.000 mønter. Zoo: niv. 40, 1.500.000 mønter. (Langsigtede mål — skal justeres i milepæl 9.)
- Maks mønter: 99.999.999.
- Endnu ingen måder at tjene XP på efter gaven — kommer i milepæl 2 (rengøring/reparation).

## 2026-12-10 — Rengøring, reparation og rum (milepæl 2)
Indtil der kommer jobs (milepæl 6), er rengøring den eneste indtægt. Derfor skal hvert rum kunne betale sig selv: mønterne fra rengøring + det, man har med fra forrige rum, skal dække alle reparationer — også hvis spilleren reparerer i den dårligst mulige rækkefølge (ingen bonus, før alt er betalt). Og XP fra et færdigt rum skal række til niveauet for det næste. `RenovationTests.fullHousePlaythroughNeverGetsStuck` tjekker begge dele.

| Fase | Åbning (mønter / XP) | Rengøring i alt | Reparationer i alt | Bonus | Mønter efter | XP efter → niveau |
|---|---|---|---|---|---|---|
| Stue + køkken | start 150 + gave 100 | 90 mønter / 90 XP | 310 mønter / 325 XP | 2 × (120 + 60 XP) | 270 | 565 → niv. 6 (kræver 510) |
| Badeværelse (niv. 6) | 150 / +30 XP | 85 / 75 | 195 / 310 | 250 + 100 XP | 260 | 1.080 → niv. 8 (kræver 1.070) |
| Soveværelse (niv. 8) | 180 / +50 XP | 150 / 150 | 220 / 840 | 350 + 300 XP | 360 | 2.420 → niv. 11 (kræver 2.405) |
| Have (niv. 11) | 250 / +80 XP | 190 / 190 | 290 / 760 | 400 + 300 XP | 410 | 3.750 → niv. 13 |

- Margenerne er små med vilje (10–30 mønter, 10–55 XP), så spilleren hele tiden bruger det, der tjenes. Når jobs, gæster og madlavning kommer, kan tallene løsnes (milepæl 9).
- Hvis XP-kurven eller oplåsningsniveauerne ændres, så kør testen. Ellers kan et rum blive uopnåeligt.

## 2026-12-10 — Kæledyr (milepæl 3)
- Kæledyr koster intet og giver intet (ren dekoration). Antal = 1 + antal åbnede rum ud over stue/køkken (maks 4).

## 2026-12-10 — Madlavning og butik (milepæl 4)
Madlavning er den første indtægt, der kan gentages. Alle tal ligger i `GameBalance` (afsnit "Kitchen").

| Ret | Niveau | Ingredienser (pris) | Salg ved 2★ (mønter / XP) | Overskud 2★ |
|---|---|---|---|---|
| Havregrød | 1 | ingen (0) | 8 / 3 | 8 |
| Pandekager | 1 | mel, æg, mælk (13) | 30 / 12 | 17 |
| Tomatsuppe | 2 | 2 tomat, mælk (14) | 34 / 15 | 20 |
| Pizza | 3 | mel, tomat, ost (19) | 45 / 20 | 26 |
| Æbletærte | 4 | mel, 2 æble, honning (24) | 58 / 26 | 34 |
| Bagt kartoffel | 5 | 2 kartoffel, ost, mælk (22) | 50 / 30 | 28 |
| Lagkage | 7 | mel, 2 æg, honning, mælk (26) | 80 / 45 | 54 |

- Ingredienspriser: mel 4, æg 5, mælk 4, honning 8, tomat 5, ost 10, æble 6, kartoffel 4.
- Stjerner: 1★ = 0,75×, 2★ = 1×, 3★ = 1,3× (både mønter og XP). Selv 1★ giver overskud på alle retter (`CookingTests.cookingIsAlwaysWorthIt`).
- Timing: perfekt = højst 0,09 fra midten, godt = højst 0,22. Markøren tager 1,8 s (rør) / 1,3 s (bag) frem og tilbage.
- Pynt (pris / XP / niveau): stueplante 60/15/2, vægur 90/20/3, krydderurter 50/12/2, kagefad 80/18/4, håndklæder 120/25/1, bamse 150/30/1, fuglebad 220/40/1, havenisse 260/50/1 (de sidste fire kræver deres rum åbent).
- Rummenes balance fra milepæl 2 er uændret: madlavning og pynt er frivillige. Madlavning gør dog de stramme margener mindre stramme.

## 2026-12-10 — Gæster (milepæl 5)
- Gæster betaler 1,5× markedsprisen for den ønskede ret (både mønter og XP) (`GameBalance.guestBonus`). Fx pandekager 2★: 45 mønter / 18 XP i stedet for 30 / 12.
- Pladser i køen: 1 / 2 fra niv. 4 / 3 fra niv. 7.
- Venskab: niveau 1/2/3 ved 2/5/10 serveringer. Gaver: 40 mønter + 20 XP, 90 + 45, 200 + 100, plus 2 × ingredienserne til gæstens livret hver gang.
- Seks gæster × 10 serveringer = 60 serveringer til alle er bedste venner — et langsigtet mål.

## 2026-12-10 — Jobs (milepæl 6)
| Job | Kunde (2★) på jobniveau 1 | + pr. jobniveau | Vagtbonus niv. 1 | + pr. niveau |
|---|---|---|---|---|
| Neglesalon | 20 mønter / 9 XP | +4 / +2 | 25 / 10 | +5 / +2 |
| Makeup | 32 / 14 | +5 / +3 | 40 / 16 | +6 / +3 |

- En typisk neglevagt på niveau 1 (3 × 2★) giver 85 mønter / 37 XP. Det svarer omtrent til at lave pandekager 5 gange (overskud 17 pr. ret), men kræver ingen ingredienser.
- Jobniveau: 2 / 5 / 9 / 14 vagter → niveau 2 / 3 / 4 / 5 (maks).
- Farver: koral, rosa, himmelblå og mint fra start; lavendel niv. 2, citron niv. 3, guld niv. 4, kakao niv. 5. Pynt: prikker og hjerte fra start, stribe niv. 2, fransk spids niv. 3, stjerne niv. 4.

## 2026-12-10 — Bil og garage (milepæl 7)
- Billakker (pris / niveau / XP): rød 0 / 1 / 0, blå 120 / 1 / 15, grøn 160 / 3 / 20, gul 220 / 5 / 25, lilla 300 / 7 / 30, brun 380 / 9 / 35, guld 600 / 12 / 60. Rent kosmetisk — et sted at bruge mønter.
- Bilen kører 260 kortpunkter i sekundet (`GameBalance.carSpeed`), så den længste tur tager ca. 2,5 s.

## 2026-12-10 — Venner (milepæl 8)
- Venner åbner på niveau 5 / 7 / 9 / 12 / 15 (Sofie, Viktor, Maja, Elias, Nora).
- Hjælp (1×/dag): 30 + 5 × venskabsniveau mønter, 15 + 3 × niveau XP, + 1 hjerte.
- Gave (1×/dag): 1 yndlingsingrediens (honning/mel/æble/ost/mælk, 4–10 mønter) → 10 XP + 1 hjerte.
- Venskabsniveau 1/2/3 ved 3/7/12 hjerter. Tak-gaver: 50 + 25 XP, 100 + 50, 150 + 80. Med både hjælp og gave hver dag er man bedste ven efter 6 dage.
- Gave-pynt: pris 0, 60 XP (gives når man bliver bedste ven).
- Med alle fem venner giver de daglige besøg ca. 5 × 30–45 mønter — et lille, fast dagligt tilskud, ikke en hovedindtægt.

## 2026-12-10 — Balancering (milepæl 9)
Simuleret med en "typisk spiller" (Python-model under udviklingen, nu `BalanceTests` med de rigtige regler): renoverer når muligt, ellers 60 % gæster / 40 % vagter med 2★ i snit, besøger alle venner dagligt og henter opgaver. Tidsgæt: 8 s pr. ting i huset, 40 s pr. ret, 150 s pr. vagt (med kørsel), 30 s pr. vennebesøg, 25 min spil om dagen.

**Før:** huset alene gav niveau 13, niveau 25 efter ca. 4–6 timer, men gården (250.000) først efter ca. 40–55 timer — ti gange senere end niveauet.

**Mål (spilletid / dag ved 25 min om dagen):** venner (niv. 5) første dag · hele huset ca. ½ time · niveau 15 ca. 1–1½ time (dag 3–4) · niveau 25 ca. 6–8 timer (dag 14–19) med ca. 35–45.000 mønter · niveau 40 ca. 22–27 timer (dag 50–60) med ca. 130–150.000 mønter.

**Ændringer:**
- XP-kurve: `30 + 25 · (niveau − 1)^1,5` (før ^1,35). XP til næste niveau: 30, 55, 100, 160, 230, 310, 395, 495, 595, 705 … Samlet til niveau 15: 7.105, niveau 25: 27.475, niveau 40: 93.120. Huset alene (før haven) giver nu niveau 10, så haven (niv. 11) kræver lidt madlavning/arbejde/venner.
- Jobs (kunde på jobniveau 1 / + pr. niveau): negle 22 mønter / 12 XP (+5 / +3), makeup 36 / 18 (+6 / +4). Vagtbonus: negle 30 / 14 (+6 / +3), makeup 45 / 22 (+7 / +4). Nu tjener vagter omtrent som gæster pr. minut (før ca. 30 % mindre XP).
- Gården 40.000 (før 250.000), zoo 150.000 (før 1.500.000; justeres i milepæl 11, når gården tjener penge).
- Daglige opgaver: hver `10 + 3·niveau` mønter / `8 + 2·niveau` XP; kisten `40 + 6·niveau` / `20 + 4·niveau` + 2 mel/æg/mælk. Ca. 10 % oven i en dags indtægt.
- Langsigtede mål: trin 1/2/3 giver 100/200/300 mønter + 50/100/150 XP.
- Stue og køkken giver nu 65 XP i bonus (før 60), så de to startrum lander præcis på niveau 6 — badeværelset kan åbnes lige bagefter, som før.

## 2026-12-10 — Gården (milepæl 10)
| Afgrøde | Frø | Tid | Høst | Overskud pr. høst | XP |
|---|---|---|---|---|---|
| Hvede | 2 | 3 min | 3 mel | 10 | 3 |
| Tomater | 5 | 15 min | 6 tomater | 25 | 8 |
| Kartofler | 6 | 1 t | 10 kartofler | 34 | 15 |
| Æbletræ | 10 | 4 t | 15 æbler | 80 | 40 |

| Dyr | Pris | Foder | Tid | Giver | Overskud | XP |
|---|---|---|---|---|---|---|
| Høns | gratis | 5 | 20 min | 6 æg | 25 | 8 |
| Ko | 3.000 | 10 | 1 t | 10 mælk | 30 | 15 |
| Bier | 6.000 | 10 | 3 t | 10 honning | 70 | 30 |

- Gården 40.000 (+250 XP). Marker 4–8: 1.500 / 2.500 / 4.000 / 6.000 / 9.000. Alt i alt 32.000 i udvidelser — et mål mellem niveau 25 og 40.
- Salg: samme pris som markedet sælger for.
- En fuld gård med æbler og alle dyr, set 3 gange om dagen, giver ca. 2.300 mønter om dagen — knap så meget som 25 minutters makeup-vagter på jobniveau 5 (`BalanceTests.aDayOnTheFarmIsABonusNextToPlaying`). Startgården (3 marker + høns) giver ca. 800 om dagen.
- `BalanceTests` spiller nu også til niveau 40 med gården: den købes kort efter niveau 25, udvides undervejs, og der er mindst en fjerdedel af zoo-prisen ved niveau 40.

## 2026-12-10 — Zoo'en (milepæl 11)
Simuleret i `BalanceTests` (tallene ses nu i CI-loggen, se `læringer.md`): gården købes på niveau 25 og har 8 marker inden niveau 40. **Niveau 40 nås efter ca. 16½ times spil (dag 38) med ca. 85.000 mønter.** Gårdens XP gør det hurtigere end målet fra milepæl 9 (22–27 timer) — det er ok, for der er nu zoo'en efter niveau 40.

- **Zoo'en: 150.000 → 90.000** (+400 XP), samme princip som gården: omtrent det, man har ved niveauet. Simulationen køber den på niveau 40, dag 40.

| Dyr | Niveau | Pris | Mønter/t (glad) | Foder | XP pr. fodring |
|---|---|---|---|---|---|
| Pingviner | 40 | med zoo'en | 20 | 10 | 20 |
| Aber | 41 | 2.500 | 30 | 15 | 25 |
| Zebraer | 43 | 4.000 | 35 | 20 | 30 |
| Giraffer | 45 | 6.000 | 40 | 25 | 35 |
| Løver | 48 | 8.000 | 45 | 30 | 40 |
| Elefanter | 50 | 12.000 | 50 | 35 | 50 |

- Glad i 6 timer efter fodring; sulten giver 50 %. Kassen holder højst 8 timers billetter.
- Med 3 besøg om dagen (kl. 0, 6, 12) er et dyr glad svarende til ca. 17 fulde timer om dagen. En fuld zoo giver ca. 3.300 mønter om dagen (en fuld gård ca. 2.300). Hvert dyr har tjent sig selv hjem på 5–16 dage. Zoo'en selv tager ca. 27 dage — den er et mål, ikke en investering (`BalanceTests.aDayAtTheZooIsAModestBonus`).
- Simulationen: niveau 46 på dag 51 (ca. 22 timer) med 4 dyr og 14.000 billetmønter i alt.

