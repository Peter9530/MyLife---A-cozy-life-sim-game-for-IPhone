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
