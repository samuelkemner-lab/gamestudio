# Stadsleven – Masterprompt: OV waar je op wacht, auto's die op slot zitten, politie op straat

> Lees dit document vóór elke taak aan het OV (metro, tram, bus, taxi), het verkeer of de politie op straat.
> Samen met `docs/REALISM_MASTERPROMPT.md` (de look van de stad) en `CLAUDE.md` (regels en structuur).
> Bouw volgens de fases C1–C4 (§9). Elke fase: tests groen (`tests/run.sh`), dan committen.

---

## 0. Opdracht in één zin

**De stad werkt zonder jou: de tram komt als hij komt, de auto's zijn van iemand anders, en de politie loopt rond. Hoe later het wordt, hoe minder OV en hoe strenger de politie.**

Realistisch, maar niet straffend. Wachten moet spanning geven ("haal ik de laatste metro?"), geen verveling. Politie is een risico dat je kunt lezen en ontwijken, geen willekeur.

---

## 1. Onderzoek: wat andere games doen

| Game | Wat ze doen | Wat wij overnemen | Wat we bewust niet doen |
|---|---|---|---|
| **Schedule I** | Avondklok vanaf 21:00 met meer politie. Agenten lopen in duo's. Ze fouilleren op straat (body search). Er zijn vijf wanted-niveaus met een zoekradius. Je ontsnapt door de zichtlijn te breken. Thuis zoeken ze niet. Een rood vraagteken laat zien dat een agent je verdenkt. Spelers klagen dat de avondklok alleen voor de speler geldt en dat de patrouilles vaste rondjes zijn. | Duo's te voet, 's nachts meer en strenger, fouilleren, zichtlijn breken, "verdacht"-indicator, thuis = veilig. | Geen avondklok alleen voor de speler: de politie controleert ook NPC's. Patrouilles hebben een rooster en variatie, geen vast eindpunt. |
| **Bully** | Avondklok om 23:00. Politie en prefects patrouilleren met zaklampen. Er is een trouble-meter. Je verstopt je in prullenbakken. | Zaklampen in het donker, een zichtbare meter, wegduiken. | Geen harde "naar je kamer". |
| **Kingdom Come: Deliverance 1/2** | 's Nachts zonder fakkel lopen is verdacht. Wachters waarschuwen eerst één keer en arresteren daarna. Willekeurige fouilleringen. | Eerst waarschuwen, dan pas optreden. Gedrag 's nachts telt zwaarder. | |
| **GTA IV / V / VI** | Geparkeerde auto's zitten op slot (ruit inslaan, alarm). Een alarm trekt politie aan. Getuigen bellen. In IV wacht je op het perron tot de metro de deuren opent, en je betaalt per rit. | Auto's op slot, alarm, politie hoort het. Wachten op het perron, deuren gaan open. | Geen autodiefstal: Sam wil "blokken". Je komt een vreemde auto niet in. |
| **Red Dead Redemption 2** | Een getuige moet de misdaad eerst gaan melden. Daar zit tijd tussen, en je kunt de getuige stoppen. | De politie moet het zelf zien of horen. Geen alwetende politie. | |
| **Mafia (Definitive Edition)** | Kiesbare strengheid. Op "Simulation" krijg je een boete voor door rood rijden en te hard rijden. Een agent houdt je aan en je betaalt ter plekke. | Kleine overtredingen = aanhouding + boete ter plekke. | |
| **Cyberpunk 2077 (2.1)** | NCART: 19 stations, je kunt meerijden of overslaan. Mods voegden echt wachten op het perron toe, en spelers vonden dat beter. | Echt wachten en zien binnenrijden. | Geen "skip": de rit zelf is de beleving (wel een fade tussen gebieden). |
| **Shenmue** | Een echte bushalte met dienstregeling. Mis je de bus, dan wacht je op de volgende. | Dienstregeling op het bord, de laatste rit, de volgende bus. | |
| **Drug Dealer Simulator** | Avondklok en patrouilles in een verlopen wijk. | Nachtsfeer met risico. | |

**Conclusie:** geen enkele game combineert *echte dienstregeling + laatste metro + nachtbus + strengere nachtpolitie die ook burgers controleert*. Dat wordt onze eigen hoek: **Rotterdam bij nacht, gezien door een jongen die thuis beats maakt.**

## 2. Rotterdamse werkelijkheid (als inspiratie, zonder echte merken)

- **Nacht-OV:** de echte nachtbussen rijden ongeveer van 00:30–01:00 tot na 06:00, minstens één keer per uur vanaf Centraal, met een vast nachttarief van rond de €6,30. In de game heet het vervoer gewoon "Metro", "Tram 4" en "Bus 38 / N38". Er komen geen RET-namen of -logo's in de game.
- **Metro:** de stations hebben **poortjes**. Je checkt in bij de poort, niet in de trein. Controleurs lopen ook in de trein.
- **Bus:** je stapt voorin in en checkt in bij de chauffeur. De middendeur is alleen om uit te stappen. Zwartrijden in de bus lukt dus niet.
- **Identificatieplicht:** iedereen vanaf 14 jaar moet een ID kunnen tonen als de politie erom vraagt. Je moet hem kunnen tonen, maar je bent niet verplicht hem altijd bij je te dragen. Kun je niets laten zien, dan krijg je een boete van rond de €100.
- **Preventief fouilleren:** de burgemeester kan een **veiligheidsrisicogebied** aanwijzen. Daar mag de politie mensen fouilleren zonder concrete verdenking. In Rotterdam gebeurt dat regelmatig, en het is omstreden. In de game: na 03:00 zijn Centraal en Havenkwartier "risicogebied" en fouilleert de politie vaker.
- **Lokale verboden:** in delen van de stad geldt een alcohol- of blowverbod op straat. Een open pils of een joint in het zicht van een agent levert een boete op.

## 3. Tijdmodel (belangrijk!)

- Buiten geldt **1 echte seconde = 1 game-minuut** (`main.clock_rate()`).
- Voertuigen bewegen in **echte seconden** (m/s). De dienstregeling staat in **game-minuten**. Een bord met "in 12 min" betekent dus 12 echte seconden wachten. Dat klopt met de HUD-klok.
- Per halte rijdt **één voertuig** heen en weer. De interval moet daarom langer zijn dan de fysieke cyclus (aanrijden + halteren + wegrijden). Controle:

| Lijn | Aanrijden | Halteren | Wegrijden (uit beeld) | Cyclus | Interval |
|---|---|---|---|---|---|
| Metro | ~10 s | 12 s | 7 s (tunnel) | ~29 s | **30** |
| Tram 4 | ~14 s | 12 s | ~14 s | ~40 s | **45** |
| Bus 38 | ~15 s | 12 s | ~13 s | ~40 s | **45** (N38: **60**) |

- `GameState.now()` = `minutes + frac` (frac = de fractie die main bijhoudt) en is de klok voor alle dienstregelingen.

## 4. OV-ontwerp (fase C1)

### 4.1 Dienstregeling (`scripts/timetable.gd`, statisch, puur)

```
LINES := {
  "metro": {name "Metro", stops [zuidkade, centraal, markt, haven], loop false,
            periods [{from 22:00, to 01:00, every 30, fare 2, label "M"}],
            offset {zuidkade 7, centraal 13, markt 19, haven 25}},
  "tram4": {name "Tram 4", stops [zuidkade, centraal, markt], loop true,
            periods [{from 22:00, to 00:30, every 45, fare 2, label "4"}],
            offset {zuidkade 10, centraal 18, markt 26}},
  "bus38": {name "Bus 38", stops [centraal, markt, zuidkade, haven], loop true,
            periods [{from 22:00, to 01:00, every 45, fare 2, label "38"},
                     {from 01:30, to 05:30, every 60, fare 6, label "N38"}],
            offset {centraal 0, markt 8, zuidkade 16, haven 24}},
}
```
- Aankomst bij halte s = `periode.from + k·every + offset[s]`, zolang `from + k·every ≤ to`.
- API: `slots(line, stop)`, `next_arrival(line, stop, now)`, `last_arrival(line, stop)`, `period_at(line, minute)`, `fare(line, minute)`, `label(line, minute)`, `stops_ahead(line, from)`, `stops_between(line, a, b)`, `board_line(line, stop, now)` (de tekst voor het bord), `serves(line, stop)`.
- Laatste metro rond 01:07–01:25, laatste tram rond 00:25–00:41. Daarna rijdt **alleen de nachtbus N38** (elk uur, €6). Zo strand je nooit: van elke wijk rijdt de N38 naar elke andere wijk.

### 4.2 Een halte en zijn voertuig (`CityBuilder._service`)

Toestanden per voertuig: `away` (verborgen) → `approach` (rijdt aan, remt voor de speler, auto's en rood licht, en remt af naar de halte) → `dwell` (deuren open, gong, `pssht`) → `depart` (deuren dicht, optrekken) → `away`.
- `away` → `approach` zodra `next_arrival − now ≤ APPROACH`. Ben je te laat, dan rijdt het voertuig met vertraging. Het bord toont dan "+2".
- **Gebied in- en uitschakelen:** inactieve gebieden staan stil. Bij binnenkomst zet `sync_services(now)` elk voertuig op de plek waar het volgens de klok zou zijn. Er komt geen extra voertuig voor de speler. **De oude `player_arrived()`-truc (trein binnen 6 s) verdwijnt.**
- **De bus gaat naar de stoep:** binnen 30 m van de halte schuift hij van rijstrook −1,7 naar −4,4 (de parkeerstrook bij de halte) en daarna weer terug.
- **Tramhalte = perronstrook:** de parkeerstrook bij de tramhalte wordt een verhoogd perron met een gele lijn. Daar parkeren geen auto's.
- Een voertuig heeft **botsing**: een romp-box die meebeweegt. Je loopt er niet doorheen. Instappen kan alleen via een deur.

### 4.3 Instappen = naar een open deur lopen
- Per deur een dunne interactie-body net buiten de romp. Die is **alleen actief als die deur open is**. Het prompt-label is bijvoorbeeld "Step in (tram 4)". Zo verdwijnt de oude 26–38 m lange "board"-plaat.
- **Metro:** je checkt in bij de **poortjes** bovenaan de trap. Kies "Check in (€2)" of "Jump the gate". Ga je weer naar boven zonder te rijden, dan check je uit voor €0 en krijg je je geld terug. Op het perron kies je bij een open deur waar je naartoe wilt. Na de laatste metro zijn de poortjes dicht: "Metro closed. Night bus N38 stops on the street."
- **Tram 4:** bij een open deur kies je eerst waar je uitstapt, daarna "Check in (€2)" of "Don't check in". Controleurs blijven zoals ze zijn.
- **Bus 38/N38:** je stapt **alleen voorin** in. Daar kies je waar je uitstapt en check je in bij de chauffeur (€2, na 01:00 €6). Loop je langs de chauffeur, dan zegt hij "Inchecken, of eruit." en kom je er niet in. De middendeur zegt "Exit only. Board at the front."
- Tijdens de rit zit je (`pose_lock`). Bij de bestemming ga je naar buiten via de dichtstbijzijnde deur.

### 4.4 Borden
- **Perron:** "→ HAVENKWARTIER   23:37   4 min", in de laatste dienst "LAST METRO". Na de laatste trein: "NO MORE TRAINS TONIGHT".
- **Metrohokje (straat):** "M  23:37 · 4 min" of "CLOSED · N38".
- **Tramabri en bushalte:** "4  MARKTPLEIN  23:40  3 min" of "38  HAVENKWARTIER …" of "N38 … (night fare €6)". Daaronder staat de laatste rit van vannacht.
- De borden worden elke game-minuut bijgewerkt via `update_hours` (het actieve gebied).

### 4.5 Leven bij de halte
Per halte wachten 1–2 reizigers (NPC's). Als de deuren opengaan, lopen ze naar binnen en verdwijnen ze. Soms stapt er iemand uit die wegloopt. Een paar minuten later wachten er nieuwe mensen. Bij aankomst klinkt een gong met de toast "Next stop: Centraal".

### 4.6 Taxi (vangnet)
Bij Centraal staat een taxistandplaats. Met E op de eerste taxi open je een menu met vaste prijzen: €12 plus €4 per halte, en €4 extra na 01:00. Je stapt in, er volgt een fade, en je bent er ongeveer 10 game-minuten later. Dit is de enige auto waar je in kunt.

## 5. Auto's (fase C2): blokken, niet stelen

- **Rijdende auto's en taxi's** krijgen een botsings-box die meebeweegt. Je loopt er niet meer doorheen.
- Auto's remmen als jij **voor of naast** ze op hun rijstrook staat. Sta je er langer dan 1,5 s, dan toeteren ze (`AmbienceSynth.horn()`).
- Auto's remmen alleen voor voertuigen op **hun eigen rijstrook**. Een bus die aan de stoep staat, houdt geen verkeer op.
- **E op een geparkeerde auto:** "Locked." met een rammel-geluid aan de hendel. Probeer je het binnen 20 s nog eens, dan gaat het **alarm** af: 10 s toeteren en knipperende lichten. Mensen in de buurt reageren ("Ey! Not your car!"). Politie die het hoort (≤ 30 m) of ziet, krijgt verdenking ("car") en komt kijken.
- **E op een auto die stilstaat in het verkeer:** de bestuurder toetert en roept "Ey, wat doe je?!". Dat geeft verdenking als de politie het ziet.
- **E op de politieauto:** "That's a police car." Dat geeft veel verdenking als er agenten in de buurt zijn.
- Met de e-step kun je nu ook tegen rijdende auto's crashen. Dat gebeurt via de bestaande crash-logica.

## 6. Politie te voet (fase C3)

### 6.1 Rooster (`scripts/police.gd`, statisch, 24 uur, datagedreven)

| Tijd | Duo's per gebied (Z/C/M/H) | Stemming |
|---|---|---|
| 06–18 | 1/1/1/0 | calm |
| 18–22 | 1/1/1/1 | calm |
| 22–00 | 1/1/1/1 | calm |
| 00–03 | 1/2/1/2 | strict |
| 03–06 | 2/2/1/2 | hard (Centraal en Havenkwartier = risicogebied: vaker fouilleren) |

De game speelt nu van 22:00 tot 06:00, maar het rooster dekt 24 uur. Zo werkt het ook als er later dag komt.

**Stemmingen:**

| | calm | strict | hard |
|---|---|---|---|
| verdenking × | 1.0 | 1.4 | 1.8 |
| aanhouden vanaf | 60 | 45 | 30 |
| fouilleerkans | 0.10 | 0.35 | 0.70 |
| zicht (m) | 14 | 16 | 18 |
| rennen (m/s) | 4.9 | 5.1 | 5.3 (speler sprint 5.6) |
| kwijt na geen zicht (s) | 5 | 7 | 10 |
| NPC-controles | zelden | soms | vaak |

Street Cred maakt je bekender bij de politie: verdenking × (1 + cred/100). Met REP ≥ 25 eindigt je eerste aanhouding per nacht met een waarschuwing in plaats van een boete ("Hey, the Kade 17 guy. Keep it clean tonight."). **Uiterlijk speelt nooit mee:** geen huidskleur, kleding of afkomst. Alleen gedrag, tijd, plek en je bekendheid.

### 6.2 Agenten
- Twee NPC's per duo, naast elkaar (0,9 m). Uniform: donkerblauw met een lichtblauw shirt, pet, vest met reflecterende banden, "POLITIE" op de rug en een portofoon. Na 22:00 hebben ze een **zaklamp** (SpotLight zonder schaduw). Namen: Dekker, Yilmaz, De Vries, Bakker, Pinas, Jansen, El Idrissi, Visser.
- Ze lopen een route over de stoepen, oversteken inbegrepen, en pauzeren 4–8 s op hotspots: tramhalte, metro, snackbar, de rij bij de club, het kiosk.
- **NPC-controles:** het duo loopt naar een voetganger toe en beide blijven 8–10 s staan. Calm: "Evening. Everything alright?". Hard: "ID. Hands where I can see them." De voetganger protesteert of werkt mee. Ook de rokers bij de snackbar krijgen een "Move along" te horen.

### 6.3 Waarneming
- Elke 0,2 s: speler binnen zicht-afstand, binnen een kegel van 120° en een vrije zichtlijn (raycast van oog naar oog) betekent **ziet je**. Horen gaat 360°: 8 m voor rennen, 30 m voor een autoalarm.
- Verdenking per gebied (0–100). Die daalt met 3/s als ze je niet zien en met 2 per game-minuut als je weg bent.

| Gedrag (gezien) | Verdenking |
|---|---|
| Sprinten | +6/s |
| Zichtbaar dronken (drunk > 0.3) | +4/s |
| Stoned ("high") | +2/s |
| Na 01:00 rondhangen (stilstaan ≤ 6 m bij agenten, > 5 s) | +3/s |
| Plat op straat liggen | +5/s |
| Achter een agent sluipen (≤ 3 m) | +10/s |
| Dronken op de e-step | direct aanhouden (oude "Officer Dekker"-check) |
| Joint opsteken / pils drinken in het zicht | +35 / +25 |
| Iets naar iemand gooien, tegen een agent aan botsen | +30 / +25 |
| Autodeur proberen / autoalarm | +30 / +45 (alarm hoorbaar) |
| Politieauto aanraken | +50 |
| Over de metropoortjes springen in het zicht | +45 |

### 6.4 Escalatie
1. **Opletten** (verdenking > 0 en ze zien je): de HUD toont "◉ POLITIE" met een balkje.
2. **Aanspreken** (≥ drempel): de dichtstbijzijnde agent zegt "Hey, you. Stay where you are." en loopt naar je toe. Loop je meer dan 9 m weg of ga je sprinten, dan volgt een **achtervolging**.
3. **Aanhouding** (agent ≤ 1,7 m): er opent een gespreksmenu.
   1. "Show your ID": dit is meewerken.
   2. "\"What's this about, officer?\"": je vraagt waarom. Bij calm en strict leggen ze het uit en laten ze je soms gaan. Bij hard maakt het ze geïrriteerd.
   3. "Walk away": bij calm zeggen ze "Fine. I've got my eye on you." en blijft de verdenking hoog. Bij strict en hard pakken ze je arm en volgt alsnog de controle.
   4. "Run": je rent weg en de achtervolging begint.
4. **Afloop van de controle:** eerst je ID. Daarna, afhankelijk van wat ze zagen:

| Wat ze zagen | Gevolg |
|---|---|
| Dronken op de step / openbare dronkenschap | €100 |
| Joint gebruikt | €100 en joints in beslag |
| Open pils | €100 en pils weg |
| Autodeur geprobeerd | €140 en −2 REP ("we noteren je naam") |
| Over de poortjes gesprongen | €50 |
| Alleen rennen of rondhangen | waarschuwing |

   Ze fouilleren je met de kans uit de stemming, en altijd als er contraband in het spel is. Bij meer dan 2 joints wordt alles in beslag genomen en betaal je €150. Heb je meer dan €500 contant bij je, dan vragen ze "Where's this from?". Dat is alleen een vraag, er volgt geen straf. Na de controle gaat de verdenking naar 0. `night.police_stops` telt mee: hoe vaker ze je stoppen, hoe strenger.
5. **Achtervolging:** de agenten rennen ("Stop! Politie!") en de andere duo in het gebied komt erbij. Ze sturen om obstakels heen met `cast_motion` en proberen ±45° en ±90°.
   - **Ontsnappen:** buiten zicht zijn gedurende de "kwijt"-tijd en meer dan 10 m afstand. Of een deur in en weg: Kade 17, de metro, of een voertuig waarvan de deuren dichtgaan. Dat levert +1 CRED op. Daarna zoeken ze 20 s rond de laatst geziene plek en lopen ze hun route weer.
   - **Gepakt** (≤ 1,2 m): je wordt gearresteerd. Je ziet een fade en "2 hours at the station". Je betaalt €150 en ze nemen contraband in beslag. Je verliest 3 REP en de klok gaat 120 minuten vooruit. Je wordt vrijgelaten bij Centraal, of je gaat naar huis en slaapt als het al ochtend is.

### 6.5 Wat niet
- Geen geweld van of tegen de politie: geen wapens, geen slaan. Alleen woorden, fouilleren, boetes en arrestatie.
- Geen alwetende politie. Ze moeten het zelf zien of horen.
- Thuis (Kade 17) is veilig. De bestaande geluidsklacht van Officer Dekker blijft zoals hij is.

## 7. Datamodel en code

- `GameState`:
  - `frac` en `now()`.
  - `night.police = {area: heat}`, `night.police_stops`, `night.metro_card = {in, paid, rode}`.
  - `stats.arrests`, `stats.escapes` (bestaat al), `stats.fines` (bestaat al).
- `Timetable` (statisch), `Police` (statisch: rooster, stemmingen, overtredingen, `fine_for()`, `frisk()`).
- `PolicePatrol` (Node3D, kind van elke CityBuilder):
  - Agenten-pool, routes en hotspots per gebied.
  - Waarneming, toestanden (`patrol`, `check_npc`, `approach`, `stop`, `chase`, `search`).
  - Signalen: `stop_reached(officer)`, `caught`, `escaped`, `alert(text)`.
- `main`:
  - `_police_stop_menu()`, `_police_choice()`, `_arrest()`, de HUD-indicator, `report(offense)`. Die laatste wordt aangeroepen door items, gooien, auto's en poortjes.
  - `sync_services()` en `police.on_enter()` bij `_activate_area`.

## 8. Tests (stuur de echte loop aan)

- **Timetable:** slots per lijn, laatste rit, nachttarief, en `next_arrival` op een bekende tijd.
- **Metro:**
  - Er komt geen trein meer bij binnenkomst, alleen volgens de dienstregeling.
  - Het bord toont de juiste tijd.
  - Na 01:30 zijn de poortjes dicht.
  - Bij de poort betaal je en krijg je je geld terug als je zonder te rijden weer naar boven gaat.
  - Een deur-body werkt alleen als die deur open is.
- **Tram:**
  - Hij verschijnt pas rond de geplande tijd.
  - De deuren gaan open, je stapt in en stapt uit.
  - Hij botst: een raycast op de romp raakt.
  - Er staan geen geparkeerde auto's bij het perron.
- **Bus:**
  - Hij rijdt naar de stoep.
  - Instappen kan alleen voorin.
  - Zonder inchecken kom je er niet in.
  - Het nachttarief na 01:00 is €6.
  - De N38 rijdt van de Haven naar Zuidkade.
- **Auto's:**
  - Er zit een collider op elke rijdende auto.
  - Een geparkeerde auto zit op slot, en bij de tweede poging gaat het alarm af.
  - Het alarm geeft politieverdenking als er een agent in de buurt is.
- **Politie:**
  - Het rooster klopt (aantal duo's om 23:00 en om 04:00).
  - Ze zien je wel binnen de kegel met vrij zicht, en niet achter een muur.
  - Sprinten verhoogt de verdenking en leidt tot aanspreken en een aanhouding met een menu.
  - De boetes kloppen.
  - Ontsnappen door uit zicht te blijven werkt.
  - Gepakt worden leidt tot arrestatie, Centraal en +120 min.
  - Er vinden NPC-controles plaats.
- **Bugfix:** voetgangers lopen in de lokale ruimte van hun gebied en lopen niet weg van de straat.
- **Screenshots:**
  - `city_busstop` (bus aan de stoep, bord leesbaar).
  - `police_duo` (zaklampen, uniform).
  - `metro_board`.

## 9. Fases

Status (v0.21): C1 ✅, C2 ✅, C3 ✅, C4 ✅.

- **C1 – OV:**
  - Timetable, borden en scheduled voertuigen (metro, tram).
  - Bus 38/N38 met haltes in alle vier de gebieden.
  - Deur-instappen, poortjes, botsing op voertuigen, perronstrook.
  - Reizigers bij de halte, taxi bij Centraal.
- **C2 – Auto's:** colliders, toeteren, op slot, alarm, reacties.
- **C3 – Politie:** rooster, duo's, waarneming, escalatie, achtervolging, arrestatie en NPC-controles. De oude DUI-check gaat erin op.
- **C4 – Afwerking:**
  - Screenshots tegen ART_DIRECTION.
  - README en CLAUDE.md bijwerken, versie v0.21.
  - Windows-build.

## 10. QA-checklist

- [ ] Bij binnenkomst op het perron staat er niet "toevallig" net een trein, tenzij de dienstregeling dat zegt.
- [ ] Je kunt een tram, bus of trein nergens anders binnenkomen dan door een open deur.
- [ ] Na de laatste metro en tram kom je met de N38 overal.
- [ ] Je loopt nergens door een rijdend voertuig heen.
- [ ] Je komt geen vreemde auto in.
- [ ] Om 23:00 zijn er minder agenten dan om 04:00, en om 04:00 zijn ze merkbaar strenger.
- [ ] De politie ziet je niet door muren heen.
- [ ] De politie controleert ook NPC's.
- [ ] Elke boete is te verklaren met iets wat je deed en wat zij zagen.
- [ ] Je kunt altijd ontsnappen door uit zicht te blijven. De agenten zijn net iets trager dan jouw sprint.
- [ ] Geen SCRIPT ERROR, `tests/run.sh` = PASS.
