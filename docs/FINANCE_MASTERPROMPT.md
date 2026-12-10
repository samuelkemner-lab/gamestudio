# FINANCE & PROGRESSION MASTERPROMPT – cash, bank, doelen en side hustles

Status: **M1a ✅ (cash/bank, `scripts/bank.gd`, kaarten, ATM bij de Nachtwinkel, savemigratie)**; **M1b ✅** (menu's op `can_pay`, overboekingen, RAKET ZERO/DOUBLE, kluis €120, Pietje `scripts/pickpocket.gd`, ATM bij Centraal; Big Jos pakt alleen cash); M2–M7 open. Eigenaar: Sam. Bouwvolgorde: fases M1–M7 (§9), na elke fase tests + commit.
Lees ook: `docs/PROGRESSION_MASTERPLAN.md` (P1–P6, de basis), `docs/STAKES_MASTERPROMPT.md` (Debt, Loan, Rival; de spelregels voor straffen gelden hier ook).

## 0. Wat Sam vroeg
1. Energy-drink-item waarmee je sneller beweegt.
2. Cash én bankgeld, met pinlimieten.
3. Een bank/bankier waar je leningen afsluit.
4. Duidelijke doelen, tot een dure auto van ±€100k.
5. Naast de main hustle (studio) side hustles, deels via NPC's.
6. Eén samenhangend systeem.

## 1. Wat er al ligt (niet dubbel bouwen)
| Bestaat | Waar | Wat we ermee doen |
|---|---|---|
| **RAKET** (energy drink: sprint, wakker blijven, crash, hartkloppingen bij blik 3) | `vitals.gd` | Niet opnieuw bouwen. Alleen zichtbaarder en breder maken (§2). |
| Eén geldstand `game_state.money` | `game_state.gd` | Splitsen in `cash` + `bank` (§3). |
| Woekeraar Nico + Big Jos (snel geld, slechte voorwaarden, Jos pakt cash) | `loan.gd` | Blijft de *slechte* lening. De bank wordt de *goede*, maar met toegangseisen (§5). |
| Huur, achterstand, deurwaarder, Goud & Pand | `debt.gd` | Huur en afbetalingen lopen via de bank. Achterstand voedt Debt. |
| Dailies, side jobs via DM's (DEAL/NAH), Zoef, vissen, busken, casino | `dailies.gd`, `phone_life.gd` | Side hustles (§7) breiden de DM-jobs uit en krijgen NPC's in de wereld. |
| Streams 2.0, Charts, REP-niveaus, Bond | `game_state.gd`, `charts.gd`, `bond.gd` | Bepalen de hoofdinkomsten en de kredietwaardigheid. |

**Eerlijk punt:** de economie is nu te ruim (een goede speler verdient honderden per nacht, en de straffen raken vooral gokkers). Dit ontwerp werkt alleen als vaste lasten en prijzen mee-schalen (§8). Zonder dat is €100k een lege mijlpaal.

## 2. RAKET: de energy drink (kleine ronde, M1)
- Bestaat: +sprint, +wakker (`awake`-buff), daarna crash, bij het 3e blik hartkloppingen.
- Toevoegen:
  - **Merk blijft fictief** (RAKET). Varianten: RAKET (€2,50), RAKET ZERO (€2,50, minder crash, korter), RAKET DOUBLE (€4,50, +45% sprint, langer, zwaardere crash).
  - **Duidelijk voelbaar:** looptempo +15% en sprint +35% gedurende het effect, FOV-kick, blikje in de hand, "pssht"-geluid, HUD-icoon met resterende minuten.
  - Te koop in nachtwinkel en snackbar (alleen cash of pin, geen vals gemak) en 4-pack bij de supermarkt (−20%).
  - Winst: het maakt Zoef, Kade Run en de metro-sprint lonender. De crash is de prijs (je ziet hem aankomen, je kan water drinken).
- Geen nieuwe code-architectuur nodig: nieuwe ITEMS-entries + `mods()`.

## 3. Cash en bank (M1)
**Twee potjes** in `GameState`: `cash` en `bank`. `money` blijft als afgeleide waarde (`cash + bank`) tot alle aanroepen zijn omgezet; **één ingang** voor uitgaven: `spend(amount, method)` met `method` = `"auto"` (pin als het mag, anders cash), `"cash"`, `"transfer"`.

**Waar komt welk geld binnen?**
| Bron | Potje | Waarom |
|---|---|---|
| Sessiegeld rapper | **cash** (Easy: bank) | Rapper stopt bankbiljetten in je hand. Tastbaar, en dus riskant. |
| Streams / WAVR-uitbetaling | **bank** | Uitbetaling per week via de app. |
| Busken, Zoef-fooi, vis, casino, pandjeshuis, side hustles via NPC | **cash** | Straatgeld. |
| Lening van de bank | **bank** | |
| Lening van Nico | **cash** | Snel en zonder papieren, dat is het verkoopargument. |

**Waar mag je wat mee?**
- Winkels accepteren pin tot de **dagelijkse pinlimiet**. Over de limiet: de terminal weigert ("LIMIET BEREIKT, nog €87 vandaag"), je betaalt cash of morgen.
- **Cash-only:** Ome Kees, nachtwinkel-kleingeld, pandjeshuis, casino-fiches, straatverkoop, taxi-chauffeur zonder pinautomaat.
- **Grote aankopen** (meubels, upgrades, auto) gaan via **overboeking** in de Bank-app of aan de balie: geen pinlimiet, wel genoeg bankgeld.
- **Geldautomaat** (Centraal en Zuidkade): opnemen tot de dag-opnamelimiet. Een privé-automaat bij het casino rekent €2,50 per opname.

**Kaarten** (pasjes met zichtbare tier):
| Kaart | Pin/dag | Tik (contactloos) | Opname/dag | Eis |
|---|---|---|---|---|
| Basic | €150 | €50 | €250 | start |
| Plus | €400 | €100 | €500 | REP ≥ 30 en 3 nachten ≥ €1.000 op de bank |
| Gold | €1.500 | €250 | €1.000 | REP ≥ 80 en kredietscore ≥ 60 |
| Black | €5.000 | €500 | €2.500 | Echte studio (tier 3) of Producer-rang Nederland |
Reset om 06:00 bij het slapen.

**Rood staan:** de bank staat je tot een limiet toe (Basic −€250, Plus −€750), tegen 1% per nacht. Voorbij de limiet gaat het door naar `Debt` (achterstand, brief, deurwaarder). Dit vervangt "negatief geld" in `Debt.morning`.

**Risico op cash (de reden dat het potje bestaat):**
- Big Jos pakt alleen cash (bestaat al, wordt nu spannender: wie alles op zak heeft, verliest alles).
- **Zakkenroller Pietje** op drukke plekken ('s nachts Centraal, Marktplein) als je > €300 cash op zak hebt. Je ziet hem aankomen (loopt te dicht, NPC-animatie, geluidje), kan hem achterna (grappige achtervolging), en pakt max 30% terug bij succes. Voldoet aan de spelregels: zichtbaar, te herstellen, je veroorzaakt het zelf, grappig.
- Thuis: **kluis** (upgrade, €120) beschermt cash bij een deurwaarder-bezoek niet, maar wel tegen Pietje en Jos.

**Opslag/migratie:** save-versie +1: bestaande `money` wordt `bank`, `cash` = min(money, 50) van de bank af. Test dat een oude save laadt.

## 4. De Kadebank (M2)
Fictieve bank (geen echte merknaam), vestiging op het Marktplein, **avondspreekuur 20:00–01:00** (constante `BANK_OPEN`; het spel loopt 's nachts, dus de balie is het enige loket dat dan open is). De **Bank-app** werkt altijd (overboeken, saldo, kaart, afbetalingen); alleen **leningen aanvragen** gaat aan de balie bij **Bankier Mevrouw Visser** (NPC met gesprek, accessoire "bankier"; strak, droog, spaart niets voor jou).

**Kredietscore (0–100)**, zichtbaar in de Bank-app:
- + op tijd betalen (huur, afbetalingen), + stabiel saldo, + REP-niveau, + releases per week.
- − te laat betalen, − rood staan, − achterstand bij Debt, − wanbetaling bij de bank (lang zichtbaar).
- Nico-leningen tellen niet mee (dat zie je niet op papier: dat is de pointe).
- Start op 40.

**Producten** (alle bedragen zijn tuning, zie §8):
| Product | Bedrag | Kosten | Looptijd | Eis | Zekerheid |
|---|---|---|---|---|---|
| Startlening | €500–€2.000 | 12% totaal | 14 nachten | score ≥ 40, inkomen ≥ €100 per nacht gemiddeld | geen |
| Gear-krediet (in Gear-app, "nu kopen, later betalen") | tot €5.000 | 0% eerste 10 nachten, daarna 20% | 10 nachten | score ≥ 50 | de gear zelf (kan in beslag, zie Debt) |
| Zakelijk krediet (verhuizing naar een nieuwe studio-tier) | €10.000–€40.000 | 8% | 8 weken | score ≥ 65, REP ≥ 80 | studio-spullen |
| Autofinanciering | tot 80% van de prijs | 6% per jaar → in-game 14% totaal | 24 weken | score ≥ 70, aanbetaling 20% | de auto |

**Regels:**
- Maximale totale lening = 8 × gemiddeld weekinkomen (laatste 4 weken). Dat voorkomt een auto op nacht 5.
- Aflossing gaat automatisch **wekelijks van de bank** af (zelfde ritme als huur).
- Te weinig saldo: eerst rood (met kosten), daarna **betalingsachterstand**: score −15, aanmaning, daarna door naar `Debt`/Incasso Kramer. Twee gemiste termijnen = **registratie**: 4 weken geen nieuwe lening.
- Aflossen mag altijd eerder, zonder boete (belonen, geen val).
- **Pro, auto:** niet kunnen betalen betekent de auto weg (beslag door de bank, met een dramatische scène op de kade). Easy: de bank herstructureert één keer. (Open punt voor Sam, §10.)

**Wat de Kadebank de speler leert:** Nico is snel en duur; de bank is goedkoop en traag en vraagt bewijs. Wie netjes speelt, komt van Nico af. Wie niet netjes speelt, komt er niet in.

## 5. Doelen: de Droomlijst (M3)
> **Aangepast 1 dec 2026 (GAME_MASTERPROMPT §20):** de hoofdladder zijn de vier studio-tiers en de *Producer-rang* (Rotterdam → Nederland). Een eigen label is geen doel meer (hooguit een klein detail). Prijzen zijn eerste gok; balans in M7.
Eén duidelijke ladder, altijd zichtbaar in de Goals-app ("DROMEN") met een voortgangsbalk en wat je ervoor krijgt. Het doel is niet "geld", maar iets dat je ziet.
| # | Droom | Prijs (richting) | Zichtbare beloning |
|---|---|---|---|
| 1 | **Eerste €1.000 op de bank** | €1.000 | Plus-kaart, kluis te koop |
| 2 | **Scooter** (fictief merk) | €1.800 | Sneller reizen, status; parkeren voor de deur |
| 3 | **Studio 2: Groter huis** (verhuizen) | €6.000 | Meer ruimte, minder buren-chaos, tot 3 spelers |
| 4 | **Studio 3: Echte studio** (booth + controlekamer) | €15.000 | Betere akoestiek, vocals klinken beter, tot 4 spelers, Black-kaart |
| 5 | **Studio 4: Topstudio** (live room, console) | €30.000 | Eindstudio, producer-rang Nederland binnen bereik |
| 6 | **Vonk GT** (fictieve sportwagen) | **€98.500** | De auto voor de deur, rappers komen onder de indruk binnen, eindscène + Platinum-plaque |
- Auto's als ladder binnen de droom: tweedehands hatchback (€4.500) → sedan (€22.000) → **Vonk GT**. Elke stap is zichtbaar op de kade.
- **Geen echte merken of logo's** (Mercedes, BMW enz. vallen af); de Vonk GT is een eigen ontwerp op basis van simpele vormen (zie ART_DIRECTION).
- **De auto doet iets:** vervangt taxi en metro, rappers die je ophaalt (nieuw gesprek), status (Street Cred), maar ook kosten (verzekering per week, parkeerboete bij politie, krasjes op nachtelijke straten). Eerst als *stilstaande status + snelreizen*, rijden volgt in M6.
- **Vermogen:** netto vermogen (cash + bank + spullen − schulden) als lijn in de Bank-app, met mijlpalen.
- Na droom 6: einde van hoofdstuk 1 en de optie door te spelen ("Sandbox") met een volgende lijst (cosmetisch, plaques, rivaal verslaan).

## 6. Hoofdinkomsten versus side hustles
**Main hustle = de studio** (sessies, releases, streams): 65–75% van het inkomen. Side hustles zijn **bijverdiensten**, niet de snelste weg, anders word je een Zoef-bezorger met een mic.

**Schaarste:** een nacht is 22:00–06:00. Elke hustle kost tijd. Dat is de echte keuze.

## 7. Side hustles (M4–M5)
Allemaal **cash**, daardoor met risico. Elke NPC heeft een **band** (zoals Bond) die betere klussen ontgrendelt. Daggrens per hustle zodat het geen farm wordt.

**Via NPC's in de wereld**
| Hustle | NPC / plek | Wat je doet | Orde van grootte |
|---|---|---|---|
| **DJ-set** | Clubmanager op het Marktplein (club) | Draai een set met je opgeslagen beats (BEAT DROP-achtige ritmeminigame), beloning naar score | €80–€250 |
| **Beats verkopen** | Beatmarkt-NPC "Rooie Ruud" | Verkoop beats die je niet gebruikt (kwaliteit = prijs); uitbetaling de volgende ochtend | €30–€150 |
| **Mixen voor een ander** | Producer-NPC "Lotte" (nieuwe in de buurt) | Open haar project in LOOPR en verbeter de mix tot een doel; judge beoordeelt | €60–€180 |
| **Ruilmarkt flippen** | Ruilmarkt-app + Goud & Pand | Koop onder waarde, verkoop met winst; sommige koopjes zijn nep (zie je aan de beschrijving) | variabel |
| **Merch** | Drukker "Fatima" | Koop blanco hoodies, verkoop op straat en op optredens | €20–€90 |
| **Studio verhuren** | NPC-producer "Dre" | Verhuur je booth als je niet opneemt (passief; lawaai telt mee voor buren) | €40–€120 per nacht |
| **Koerier voor Nico** | Nico Nul (casino) | Pakketjes wegbrengen; veel geld, politie kijkt mee, Big Jos als je faalt | €100–€300, risico |
Bestaand blijft: Zoef, vissen (Ome Kees), busken, open mic, casino.

**Via DM's** (bestaand `PhoneLife.OFFERS`): nieuwe klussen koppelen aan deze NPC's, met DEAL/NAH en deadlines.

**Dailies:** een vierde categorie "side hustle" ("verdien €100 met side hustles").

**Spelregels voor hun risico** (uit STAKES): je ziet het aankomen, het is te herstellen, het is zichtbaar, je veroorzaakt het zelf, het blijft grappig.

## 8. Balans (M7: eerst meten, dan tunen)
Alle bedragen hierboven zijn **richting**. Voordat iets definitief wordt: `tests/econ_sim.gd`, een bot die N nachten speelt (sessie, release, rente, huur, lening) en de vermogenscurve print.
Doelcurve (netto gespaard per nacht, gemiddelde speler):
| Nachten | Doel per nacht | Cumulatief |
|---|---|---|
| 1–14 | €150–€250 | ≈ €3k |
| 15–40 | €400–€900 | ≈ €20k |
| 41–80 | €1.500–€3.000 | ≈ €100k |
- **Vonk GT na ±70–90 nachten** (≈ 10–12 uur spelen, want 1 nacht ≈ 8 minuten) voor een goede speler; ≥ 120 nachten voor een slordige. Dit is richting, meet het.
- **Vaste lasten schalen mee** (≈ 25–30% van het inkomen): huur (uitbreiden `RENT_STEPS` naar loft-niveau), energie en internet per week, telefoon, verzekering auto, kaartkosten, afbetalingen.
- Prijzen in shops en meubels krijgen een tweede prijsbereik voor latere fases (nu is alles rond €10–€600).
- **Rood staan, pandjeshuis en Nico** blijven zo duur dat niemand er graag blijft, maar nooit zo dat het onrecht voelt.

## 9. Bouwfases (kleine stappen: tests + screenshots + commit)
**M1. Cash/bank, pin, ATM + RAKET** — `cash`/`bank`, `spend(method)`, kaarten en limieten, Geldautomaten, HUD toont beide, Big Jos en Pietje pakken cash, RAKET-varianten en effect, savemigratie.
*Klaar wanneer:* een oude save laadt; een aankoop boven de pinlimiet wordt geweigerd en kan cash; een overboeking kan wel; RAKET geeft meetbaar hogere snelheid in de test.

**M2. Kadebank** — vestiging, Bank-app (saldo, kaart, kredietscore, afbetalingen, vermogenslijn), balie met bankier, lening-producten, autoaflossing, achterstand → Debt, registratie.
*Klaar wanneer:* een lening opnemen, een termijn missen en daarvan de gevolgen in de test kloppen, en aflossen de score verhoogt.

**M3. Droomlijst en doelen** — Goals-app "DROMEN", beloningen, scooter, kluis, mijlpaal-popups, netto vermogen.
*Klaar wanneer:* alle 6 dromen halen in een versnelde test geeft elk de juiste beloning en ontgrendeling.

**M4. Side hustles I** — DJ-set, beats verkopen, mixen voor Lotte; NPC's, bands, dailies-categorie.
**M5. Side hustles II** — Ruilmarkt-flip, merch, studio verhuren, koerier voor Nico, zakkenroller Pietje.
**M6. De auto's** — hatchback, sedan, Vonk GT (model, kade-plek, verzekering, parkeerboete, snelreizen), later rijden; eindscène hoofdstuk 1.
**M7. Balans** — `econ_sim.gd`, curve tegen de doelen, vaste lasten, prijzen, RAKET-pols, README/CLAUDE.md bijwerken.

## 10. Open punten voor Sam
1. **Auto kwijt op Pro** bij wanbetaling (beslag) ja/nee? Mijn advies: ja, anders is de lening geen risico.
2. **Rijden of alleen kopen?** Mijn advies: eerst kopen + snelreizen (M6), rijden pas als de rest staat; een rijmodel is een eigen groot project.
3. **Bankloket 's avonds** (20:00–01:00) klopt met het nachtritme. Alternatief: een bankier die jou op je kamer belt. Mijn advies: het loket, want fysiek erheen gaan geeft de wereld waarde.
4. **Naamgeving:** Kadebank, Bankier Visser, Vonk GT, Rooie Ruud, Lotte, Dre, Fatima, Pietje. Allemaal fictief; zeg wat je anders wilt.
