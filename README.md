# Studio Grind (prototype v0.22)

Een studio-producer-sim: je begint als wannabe SoundCloud-producer in je slaapkamer en bouwt beats in **LOOPR**.

## Spelen (Windows)
1. Download **Godot 4.4.1** (standaardversie, niet .NET): https://godotengine.org/download/archive/4.4.1-stable/
2. Download deze repo: groene knop **Code → Download ZIP**, en pak de ZIP uit.
3. Start Godot, klik **Import** en kies `project.godot` uit de uitgepakte map.
4. Druk op **F5** (of de ▶-knop rechtsboven).

## Besturing
| Toets | Actie |
| --- | --- |
| WASD + muis | Lopen en rondkijken |
| Shift | Sprinten |
| Ctrl (vasthouden) / C (aan-uit) | Bukken (langzamer, stiller, vignet aan de randen) |
| Z | Liggen (plat op de grond); SPATIE = stap voor stap weer opstaan |
| SPATIE | Springen / opstaan / van stoel of bed af |
| F | Zaklamp |
| W/S/A/D op de e-step | Gas, remmen, sturen (B = bel, E of SPATIE = afstappen) |
| Y / N | Inkomende oproep opnemen / weigeren |
| E | Interactie: monitor = LOOPR, stoel = zitten, bed = liggen (nog een keer E = slapen), lichtknop, deur, winkels, mensen aanspreken, kat aaien, bankjes. Losse spullen (blikjes, fles, bal, doos) oppakken / neerleggen. Bij een **open deur** van tram, bus of metro: instappen. Bij de taxistandplaats (Centraal): taxi nemen |
| Linkermuis / rechtermuis | Opgepakt voorwerp gooien / neerleggen |
| 1–4 | Keuze in een gesprek |
| 1–8 (in LOOPR) | Clip A–H kiezen |
| Q W E R T (in LOOPR) | Pads van de Beat Pad spelen (tijdens afspelen = opnemen) |
| U (in LOOPR) | Make Unique: het gekozen blok krijgt een eigen kopie |
| R (in LOOPR, rapper in de booth) | Take opnemen (één maat aftellen, dan rapt hij over de cycle of 4 maten vanaf de playhead) |
| ↑ / ↓ (in LOOPR) | Piano roll transponeren (Shift = octaaf) |
| 1–6 | Item uit je hotbar gebruiken (joint, RAKET, pils, water, brood, kraslot), als er geen menu open is |
| U | Paraplu open/dicht |
| E (bij het vissen) | Binnenhalen als de dobber zakt |
| D F J K / pijltjes | Spelen op de BEAT DROP-kast |
| TAB | Telefoon (GRIND OS): Messages, Phone, WAVR, Top 20, Gear, Huisraad, Ruilmarkt, Zoef, Goals, Bills, Settings |
| Ctrl+S | Project opslaan in LOOPR (beschermt tegen een pc-crash) |
| Ctrl+Z | Ongedaan maken in LOOPR |
| F9 | Grafische kwaliteit High/Low (Low = sneller op zwakke pc's) |
| SPATIE | Beat afspelen/stoppen (in LOOPR) |
| ESC | LOOPR, menu of arcade sluiten; in de wereld: pauzemenu (instellingen, besturing, opslaan en stoppen) |

Vereist een videokaart met Vulkan-ondersteuning; dat heeft vrijwel elke pc van na 2016.

**Spelen zonder Godot:** maak een build met `godot --headless --path . --export-release "Windows Desktop" build/windows/StudioGrind.exe` (vereist de export-templates van 4.4.1). Dat geeft één .exe met alles erin.

## Zo speel je een sessie
1. Druk **TAB** en boek een rapper (Big Earl en Lil Tear zijn open; Ghost unlock je met 8 Street Cred, Spike met 12 reputatie. Elke rapper kan één keer per nacht).
2. De rapper loopt binnen en gaat in de booth staan.
3. Ga achter de pc (**E**) en maak in LOOPR een beat die past bij de brief bovenin. Zet hem op de tijdlijn.
4. Klik **● RECORD** (of **R**). Na één maat aftellen rapt de rapper over 4 maten (of over de cycle) en beoordeelt hij elke maat (1–5 sterren). Elke retake kost geduld.
5. Kies in het tabblad **Takes** per maat de beste take, en klik **FINISH** om de comp uit te brengen. Je krijgt geld, reputatie en Street Cred.
6. Pas op met het volume: de geluidsmeter loopt op. Bij 100% belt de buurman de politie (€40 boete).

## In v0.22: rappers met een gezicht, en iets te verliezen
Zie `docs/STAKES_MASTERPROMPT.md` voor het hele ontwerp.
- **Elke rapper ziet er anders uit.**
  - Iedereen heeft nu een getekend gezicht met humeuren: blij, hyped, gefocust, geïrriteerd, boos, verdrietig en geschrokken. Ze knipperen en hun mond beweegt als ze praten of rappen.
  - Tijdens een sessie zie je het humeur van de rapper: lachend binnenkomen, geïrriteerd na een minuut wachten, gefocust achter de mic, en boos voordat hij wegstormt.
  - Elke rapper heeft een eigen silhouet:
    - Big Earl: lange canvasjas en werkschoenen;
    - Lil Tear: XL-hoodie, telefoon in de hand en een traantje;
    - Oma Riet: vest met knopen en een handtas;
    - Kabaal: racejack en zonnebril;
    - Nova Blu: gouden zonnebril, crossbody-tas en witte sneakers;
    - Ghost: puffer, handschoenen en bivakmuts;
    - Spike: enorme sneakers en een spike-choker.
  - Elke rapper heeft ook een eigen idle: Earl knikt op de maat, Lil Tear kijkt op haar telefoon en zucht, Oma breit, Ghost veert, Nova wiegt, Kabaal geeft gas en Spike springt. Het humeur bepaalt de houding: verdrietig = ingezakt, boos = kin vooruit.
- **Streams per dag.**
  - Hoeveel een track streamt hangt af van de **score**, je REP, of het een heel nummer is, de leeftijd (een goede tune blijft lang lopen) en **het algoritme**.
  - Het algoritme volgt hoe vaak je goede tracks uitbrengt in de laatste 7 nachten: COLD, WARM of HOT. Een track van ≤2★ telt maar voor 0,4.
  - WAVR heet nu **WAVR for Artists**: een grafiek van de laatste 14 nachten, de algoritme-meter met een tip, en per track vannacht, de trend en een sparkline.
- **De deurwaarder.**
  - Huur die je niet kunt betalen, en boetes, worden een **achterstand**. Wat je 's ochtends hebt gaat daar automatisch naartoe.
  - Het verloop: een aanmaning (+€15), twee nachten later de aankondiging, en de nacht daarna om **23:00 komt Van Dam**. Hij neemt je duurste spullen mee, ook als je niet thuis bent.
  - Je spullen liggen 7 nachten bij **Goud & Pand** (Marktplein). Daar koop je ze terug voor de prijs +30%. Je kunt daar ook zelf iets belenen voor 40%.
  - Een week later nog achter: een ontruimingsaanzegging met drie nachten de tijd. Daarna word je uitgezet:
    - **Pro:** game over, met je carrière in cijfers.
    - **Easy:** alles gaat mee en −5 REP, maar je mag blijven.
    - Je kiest dit in het pauzemenu bij **Stakes**.
  - De huisbaas verhoogt de huur als je bekender wordt: €100 → €150 → €200 → €275. Hij zegt het een week van tevoren.
  - Nieuwe app **Bills**: wat je schuldig bent en wat er daarna gebeurt, PAY NOW, je brieven en wat er bij de pandjeszaak ligt.
- **De woekeraar.**
  - **Nico Nul** ("0% interest*") staat van 22:00 tot 04:00 voor het Lucky Stack-casino. Hij DM't je als je blut bent.
  - Je leent €100, €250 of €500 (meer met REP) en betaalt ×1,5 terug binnen 5 nachten, alleen bij hem.
  - Te laat: +25%, en **Big Jos** komt je zoeken in de straat waar je bent. Hij is sneller dan lopen en langzamer dan sprinten.
  - Pakt hij je, dan neemt hij al je cash mee (−3 REP). De rest haalt hij de volgende ochtend bij je thuis op, en dat ben je voorgoed kwijt.
- **DJ Kopie**, de rivaal die jouw sound kopieert.
  - Laat je een rapper 6+ nachten links liggen, of stormde hij weg, dan kan Kopie hem verleiden. De rapper DM't je.
  - Je hebt twee nachten om hem te houden: een sessie van 3★+ of een voorschot (**PAY ADVANCE** in zijn chat).
  - Lukt dat niet, dan tekent hij bij Kopie. Je kunt hem niet meer boeken, hij stuurt geen DM's meer, en zijn nieuwe nummers staan tegen jou in de **MAAS TOP 20** ("prod. DJ Kopie").
  - Ben je een week later groot genoeg, dan wil hij terug. Hij begint dan weer als Stranger.

## In v0.21: een stad die zonder jou draait (OV, auto's, politie)
Zie `docs/CITY_LIFE_MASTERPROMPT.md` voor het onderzoek (Schedule I, GTA, Bully, KCD, RDR2, Mafia, Cyberpunk, Shenmue) en het hele ontwerp.
- **Het OV rijdt op een dienstregeling.** Je wacht bij de halte of op het perron tot het voertuig er echt is en de deuren opengaan. Je komt alleen binnen via een **open deur**.
  - Op de borden staat wanneer de volgende rit komt ("4 MARKTPLEIN 23:40 3 min") en wanneer de laatste rit van vannacht gaat.
  - **Metro** tot ongeveer 01:00, elke 30 minuten. Bovenaan de trap staan **poortjes**: inchecken (€2) of eroverheen springen. Ga je weer naar boven zonder te rijden, dan krijg je je €2 terug. Na de laatste trein zijn de poortjes dicht.
  - **Tram 4** tot ongeveer 00:40. Bij elke tramhalte ligt nu een perron.
  - **Bus 38**, en na 01:30 de **nachtbus N38** (€6). Die rijdt een rondje langs alle vier de wijken, dus je strandt nooit.
    - Voorin instappen en inchecken bij de chauffeur. Zwartrijden in de bus lukt niet, en de middendeur is alleen om uit te stappen.
    - Bij de halte gaat de bus naar de stoep.
  - Bij de haltes en op het perron wachten mensen, die instappen. Soms stapt er iemand uit.
  - **Taxi** bij Centraal: vaste prijzen, de enige auto waar je in kunt.
- **Auto's zijn van iemand anders.**
  - Je loopt niet meer door rijdende auto's, trams of bussen heen. Sta je op de weg, dan stoppen ze en gaan ze na een tel toeteren.
  - Geparkeerde auto's zitten op slot. Probeer je het twee keer, dan gaat het **alarm** af: mensen kijken en de politie hoort het.
- **Politie te voet**, in duo's met zaklampen.
  - Vóór middernacht zijn ze rustig, na middernacht strenger. Na 03:00 lopen er meer en zijn ze hard. Centraal en het Havenkwartier zijn dan risicogebied: daar fouilleren ze sneller.
  - Ze reageren alleen op wat ze **zien of horen**. Dat is bijvoorbeeld rennen, een pils of joint op straat, dronken op de step, autodeuren proberen, over het poortje springen, na 01:00 bij ze rondhangen, of achter ze sluipen.
  - Bovenin het scherm zie je wanneer ze je in de gaten houden. Wordt het te veel, dan roepen ze **"Hey, you!"** en lopen ze op je af. Je kunt:
    - je ID laten zien;
    - vragen waarom;
    - weglopen;
    - **rennen**.
  - Rennen = achtervolging.
    - Blijf lang genoeg uit hun zicht, ga naar huis of de metro in, of stap in een tram of bus waarvan de deuren dichtgaan. Dat levert +1 CRED op.
    - Word je gepakt, dan word je gearresteerd: €150, −3 REP, twee uur kwijt, en je wordt vrijgelaten op Centraal.
  - Ze controleren ook andere mensen op straat. Hoe later, hoe harder.
- Bugfix: voetgangers liepen langzaam van de straat af. Hun routes stonden in de verkeerde ruimte.

## In v0.20: ontdekken wat een rapper wil, en rappers die meer van je vragen
- **De brief verklapt het antwoord niet meer.** Bovenin LOOPR staat wat de rapper over de beat zegt (de vibe), met daaronder chips voor alles wat hij checkt: tempo, waar de snare moet, melodie, swing, mix, enzovoort.
  - **???** = nog onbekend, **grijs** = een hint ("slow, head-nod tempo"), **wit** = precies ("84–96 BPM").
  - Na een take zie je per chip **✓** of **✗**. Wat goed was, weet je voortaan precies. Van wat fout was, noemt hij zijn drie grootste klachten precies en mompelt hij over de rest (een hint). Een retake leert je dus de volgende.
  - **Easy:** alles staat er al als hint, plus de twee belangrijkste precies. **Pro:** je begint blind.
  - Wat je leert, onthoud je per rapper (ook in je save). Bij **Regular** ken je al zijn hints, bij **Homie** alles.
- **Rappers groeien mee.** Hoe beter je band, hoe meer ze verwachten van een release. Elke rapper heeft drie eisen (bij Regular, Homie en Day One), bijvoorbeeld een echt nummer (8+ maten), een intro voor de vocal, een hook die terugkomt, een drop of ruimte voor twee verses.
  - Je ziet ze als gouden chips (**EXPECTS …**), live gecheckt op je tijdlijn.
  - Bij FINISH kost elke gemiste eis een ster, en elke gehaalde eis levert 15% extra op. Het resultaatscherm laat zien wat je gehaald hebt.
  - Gaat je band een niveau omhoog, dan appt de rapper wat hij vanaf nu wil.

## In v0.19: intro, eerste nacht en drie nieuwe rappers
- **Intro:** een nieuwe save begint met vier korte kaarten: wie je bent, wat je doet en hoe een nacht werkt. SPATIE = volgende, ESC = overslaan.
- **Eerste nacht met coach:** onderin staat steeds één stap (FIRST NIGHT 1/7 t/m 7/7): naar je bureau, LOOPR afspelen, de beat aanpassen, Big Earl uitnodigen, opnemen, uitbrengen en slapen. De coach volgt wat je doet en springt mee als je vooruitloopt. Klaar = €20 startbonus (één keer per save). **H** verbergt de tips; via het pauzemenu (ESC) speel je de intro en de tips opnieuw af. Het pauzemenu heeft nu ook een blok "HOW IT WORKS".
- **Drie nieuwe rappers (zeven in totaal):**
  - **Oma Riet** (lo-fi jazz, 72, woont in 3B). Unlock bij 3 reputatie. Heel geduldig, betaalt weinig. Na een goede sessie zorgt zij dat de buren rustig blijven.
  - **Kabaal** (phonk, tuner met een Golf). Unlock bij 4 Street Cred. Ongeduldig en wil een vieze 808: zet DRIVE op het 808-spoor op 30% of meer.
  - **Nova Blu** (afroswing). Unlock bij 6 reputatie. Wil bounce: kick op 1, 7 en 11, swing en een pluck-melodie.
  - Ze hebben elk eigen kleren, teksten, appjes, side jobs, groepschat-scènes, tracktitels en een eigen flow in de takes. Op slot? De telefoon zegt wat je nodig hebt.

## In v0.18: LOOPR 3, fase 3 (de rapper opnemen)
- **Opnemen gebeurt nu in LOOPR.** Onderin de Studio View staat een **Vocal**-spoor met een arm-knop (●). Druk op **● RECORD** of **R** (als er een rapper in de booth staat). Je hoort eerst één maat aftellen, daarna speelt je nummer en rapt de rapper live. Op het Vocal-spoor groeit een rode region met de waveform.
- **Welke maten:** staat de cycle aan, dan rapt hij over de cycle (max 8 maten). Anders rapt hij 4 maten vanaf de playhead. Staat daar nog niets op de tijdlijn, dan zet LOOPR je huidige clip eronder.
- **De rapper beoordeelt per maat:** elke maat wordt beoordeeld op de beat die eronder speelt, plus hoe hij die maat rapte (de ene take is "on fire", de andere "tired" of "off-beat"). De feedback wijst naar maten ("Bars 3–4: Needs more Kick"). Klik op een opmerking en de playhead springt erheen.
- **Takes en comping:** een retake over dezelfde maten komt in dezelfde clip. In het nieuwe dock-tabblad **Takes** zie je per take de score per maat. Klik op een maat om die take daar te gebruiken. Op Easy kiest LOOPR automatisch de beste maat van elke take; met **★ BEST OF EACH BAR** doe je dat zelf. **FINISH** brengt de comp uit, dus twee middelmatige takes kunnen samen 5 sterren halen. Neem je in één sessie ook andere maten op (bijvoorbeeld een verse en een hook), dan tellen al die clips samen mee. Verwijder je een vocal-blok, dan telt het niet meer mee.
- **Chaos in de take:** bonkt de buurman op de muur tijdens de opname, dan hoor je de bonk in de take en kost die maat punten (−1 ster).
- **♩ CLICK** zet een metronoom aan tijdens het afspelen. In SONG-modus speelt de comp mee op de tijdlijn.

## In v0.17: LOOPR 3, fase 2 (de editors in het dock)
- **Gekoppelde en losse clips:** staat dezelfde clip vaker op de tijdlijn (⟲ in het blok), dan zie je een wijziging in alle kopieën. Boven het dock staat welke clip je bewerkt en hoeveel kopieën eraan hangen ("linked ×3"). **MAKE UNIQUE** (of **U**, of rechtsklik op het blok) geeft dat ene blok een eigen kopie die je los aanpast. Er zijn nu 8 clipslots (A–H, toetsen 1–8).
- **Beat Pad:** per rij een pad, **M** (mute), volume en pitch ±12, allemaal per clip. Met **Q W E R T** speel je de pads; tijdens het afspelen komt je slag op de dichtstbijzijnde stap. Swing geldt nu per clip. Op Easy is er **RANDOM HATS** voor een eerste hi-hatlijn.
- **Piano Roll:** twee octaven. Klik = noot, naar rechts slepen = langere noot, nog een keer klikken op het begin = weg, rechtsklik = gum. Onder het raster zit een **velocity-lane** (staafjes omlaag slepen = zachter). **CHORD** zet in één klik een akkoord in C mineur neer. **SCALE LOCK** (alleen Easy) laat geen noten buiten de toonsoort toe. **↑/↓** transponeert (Shift = octaaf).
- **808:** monofoon (een nieuwe 808 kapt de vorige af), met een lengte per noot. Met de **↗ GLIDE**-tool (of Shift+klik) glijdt één noot naar binnen; GLIDE ALL laat alles glijden. **DRIVE** zet distortion op het 808-spoor. De drill-rapper telt slides per noot ook mee.
- **Eén kleur per spoor:** Keys is overal cyaan en 808 overal amber, ook in de editors en de mixer. De hi-hat in de Beat Pad is nu roze. De tips staan in de balk boven het dock, en LOOPR is niet meer breder dan het scherm (de PEAK-meter rechtsboven is weer zichtbaar).

## In v0.16: gebouwen buiten
- **Echte daklijnen:** trapgevels en klokgevels op smalle vooroorlogse panden, mansardedaken van lei met dakkapellen, en wederopbouwblokken met een teruggezette bovenverdieping achter een reling.
- **Meer reliëf in de gevels:** erkers, balkonstroken, Franse balkonnetjes, pilasters tussen de panden en consoles onder de kroonlijst.
- **De kade heeft nu echte panden in plaats van Kenney-blokken.** In de plint zitten cafés met warm verlichte ramen en een luifel. Ook de hogere rij achter de hoofdstraat en de straat voorbij de wijkgrenzen bestaan nu uit echte gevels.
- **Bomen:** geen voxelbomen meer, maar straatbomen in de herfst.
- **Skyline aan de overkant:** torens met een verlichte lobby, een borstwering met lichtrand, installaties op het dak en antennes met een rood lampje. Er staan ook ronde, achthoekige en getrapte torens.

## In v0.16: LOOPR 3, fase 1 (de tijdlijn)
- **Studio View:** bovenin LOOPR staan nu drie sporen onder elkaar: **Beat**, **Keys** en **808**. Op elk spoor liggen gekleurde blokken (regions) op een tijdlijn met maatnummers. In elk blok zie je wat erin zit: drums als stipjes, noten als streepjes.
- **De editors staan in een dock eronder:** Beat Pad, Piano Roll en Mixer. Dubbelklik op een blok (of Enter) en het juiste pattern opent in de juiste editor.
- **Blokken bewerken:**
  - Klikken = selecteren (Shift = erbij).
  - Slepen = verplaatsen; met Alt maak je een gekoppelde kopie.
  - De randen slepen = inkorten.
  - De rechterbovenhoek slepen = herhalen (loop).
  - **S** = splitsen op de playhead, **Ctrl+D** = dupliceren, **M** = muten, **Delete** = weg.
  - Dubbelklik op een lege plek = nieuw blok van 1 maat.
  - Rechtsklik geeft een menu: blokken, snap en cycle.
  - Leg je een blok op een ander, dan wordt het onderste ingekort, net als in moderne DAW's.
- **Liniaal:** klik = playhead verplaatsen. Sleep in de bovenste helft = cycle-bereik (de muziek herhaalt dat stuk). Klik op de cycle-balk of **C** = cycle aan/uit. **Z** = inzoomen op het hele nummer; Ctrl+muiswiel = zoomen, muiswiel = scrollen.
- **Track headers:** M (mute), S (solo), volume en pan per spoor, met een meter.
- **Undo en Redo** werken voor alles (blokken én patterns): **Ctrl+Z**, **Ctrl+Shift+Z** / **Ctrl+Y** of de knoppen.
- **SONG** speelt de tijdlijn vanaf de playhead. **LOOP** herhaalt het pattern dat je bewerkt. Bij een opname rapt de rapper nog steeds over je huidige pattern; de rest van de tijdlijn komt in fase 3.
- **Je oude arrangement** (de 8 maten van de oude Arrange-pagina) wordt automatisch omgezet naar blokken op de drie sporen.

## In v0.15: analyse en verbeteringen
- **Fixes (dit werkte in het echte spel nooit, alleen in de tests):**
  - Zoef-bezorgen: ophalen en afleveren werkt nu.
  - De effecten van joint, RAKET en pils werken nu: traag lopen, zwalken, kleurtint en gedempt geluid. De energiebalk en de hotbar lopen mee.
  - De waarschuwing voor een lege step-batterij en de vislijn werken.
  - Bellen gaat nu met **Y/N**. Eerder kon je met de muis vast in het spel niet opnemen.
  - Een nieuwe test vangt dit soort fouten voortaan: elke functie moet door de game zelf worden aangeroepen, niet alleen door een test.
- **Pauzemenu (ESC):**
  - Het spel staat stil terwijl het menu open is.
  - Instellingen: volume, muisgevoeligheid, beeldhoek (FOV), grafische kwaliteit, niet storen en beat-hints. Ze worden apart van je save bewaard.
  - Verder: een overzicht van de besturing, opslaan en terug naar het titelscherm, en opslaan en stoppen.
- **Titelscherm:** 2× **N** = nieuwe game (je save wordt gewist, je instellingen blijven).
- **In LOOPR loopt de klok 4× trager.** Een beat maken kost niet meer de halve nacht.
- **Balans:**
  - De studio is weer de hoofdinkomst. De klussen geven vooral XP en zakgeld: €3–40 per klus, +€25 als je alle drie haalt, en een streak tot +€25. Side jobs betalen ongeveer 30% minder.
  - Nacht 1 en 2 hebben vaste klussen die het spel uitleggen.
- **LOOPR:** eigen namen in plaats van FL Studio-termen: Beat Pad (was Channel Rack), Arrange (was Playlist), LOOP/SONG (was PAT/SONG).
- **Band met rappers (Stranger → Regular → Homie → Day One):**
  - Wat de band laat groeien: goede sessies, opnemen als ze bellen, antwoorden op DM's en side jobs voor ze.
  - Wat punten kost: flops, weglopen uit een sessie en gemiste oproepen.
  - Wat je ervoor terugkrijgt:
    - Regular: +1 take.
    - Homie: +10% gage.
    - Day One: +2 takes en +20% gage.
    - Hoe hechter de band, hoe vaker ze bellen.
  - Je ziet het niveau bovenin de chat.
- **MAAS TOP 20 (nieuwe app "Top 20"):**
  - Elke ochtend een stadshitlijst: jouw tracks tegen 24 fictieve Rotterdamse acts die stijgen en zakken.
  - Elke track heeft nu een titel ("Dusty Fingers", "Sad on the Tram", …).
  - Eenmalige beloningen: de eerste keer in de top 20 (+1 REP), in de top 10 (+2 REP, €25), in de top 3 (+3 REP, €60) en op #1 (+5 REP, €150).
  - Rappers reageren als jullie stijgen.
- **Nachtoverzicht:** de 5 beste tracks, de rest in één regel, plus je hitlijstposities.

## In v0.14: elke nacht wat te doen
- **TONIGHT (linksboven in beeld, en bovenaan in de Goals-app):** elke nacht 3 klussen: één studio, één straat, één hustle. Bijvoorbeeld:
  - een track van 3+ sterren uitbrengen;
  - busken op Centraal;
  - €150 verdienen.
  - Elke klus betaalt apart. Alle drie = +€50 en +1 REP.
  - Elke nacht alles af = jobstreak: +€10 extra per nacht, max +€50.
- **Je telefoon leeft:** ongeveer elke 35–75 seconden gebeurt er iets.
  - Rappers sturen DM's en reageren op je laatste track (of zijn jaloers als je met een ander werkte).
  - De groepschat **KADE 17 CREW** loopt uit de hand.
  - Mama, Henk, de huisbaas en apps sturen berichten.
  - Tot 3 rappers bellen per nacht. Tijdens het opnemen word je niet gestoord.
- **Side jobs in je DM's (DEAL / NAH):**
  - Ome Kees wil vis, Mo daagt je uit voor de KADE RUN onder 30 s, Yasmina wil je op de open mic, Zoef heeft een piekbonus.
  - Spike wil dat je gaat busken, Big Earl zoekt een oude tape, Ghost wil een 3★-track.
  - Henk betaalt in wijn als je het stil houdt, en de kiosk geeft gratis koffie.
  - Elke job heeft een deadline. Zonder antwoord binnen een uur vervalt hij.
- **Snel antwoorden:** onder elk bericht staan drie antwoorden ("say less", "love you ma"…). Soms antwoorden ze terug.
- **Niet storen** (Settings): geen oproepen, geen banners.
- **12 lost tapes:** verstopt in hoeken, achter containers en aan het eind van kades in alle vier de wijken.
  - Elke tape: €10.
  - Alle 12: het Dusty drum kit gratis.

## In v0.13: leven op straat
- **Energie (groene balk onder de geluidsmeter):** loopt leeg door de nacht, sneller bij sprinten en in de regen zonder paraplu. Leeg = moe, trager.
- **Hotbar (toets 1–6), te koop in de nachtwinkel en de coffeeshop:**
  - **Joint:** je loopt trager, beeld warm en dof, geluid gedempt. Volgende rapper +1 take. Later trek (munchies).
  - **RAKET** (energiedrank): sneller sprinten, langer op. Daarna een crash, en bij te veel gaat je hart racen.
  - **Pils:** moed bij de open mic, maar je zwalkt. Dronken op de step bij de politieauto = €80 boete.
  - **Water:** nuchter worden, crash voorbij.
  - **Brood:** duiven voeren, of zelf eten tegen de trek.
  - **Kraslot** "Maas Miljoen" (€2): kansen staan op de achterkant, gemiddeld krijg je ~55% terug.
- **Ook nieuw:**
  - **Koffie** bij de kiosk op Centraal.
  - **Eten** bij de snackbar en de döner.
  - **Keelspray** voor je rapper: +5 op de volgende take.
  - **Paraplu** (U).
- **Vissen** aan de kade en in de haven (hengel €15 in de nachtwinkel):
  - E bij de reling gooit uit. Zakt de dobber, druk dan op tijd E.
  - Je vangt vis (Ome Kees koopt hem voor €4), rommel, fietsen, portemonnees, soms een kluisje of de kwijtgeraakte telefoon van een rapper.
- **Fresh Fades en Drip Depot (Marktplein):**
  - Een fade of line-up en kleding (één stuk per plek: hoofd, top, nek, voeten) geven **DRIP**.
  - Wat drip doet:
    - Bouncer Mo van De Kraan laat je pas binnen bij 4+ drip (of een tientje).
    - Extra punten bij de open mic.
    - Mensen herkennen je eerder.
    - Rappers betalen +1% per punt (max +10%).
  - Een fade groeit na 2 nachten uit.
- **KADE RUN (e-step tijdrit):**
  - Rij met je step door de startpoort op de kade (oost). De klok start als je de lijn passeert.
  - Route: 6 poorten langs het water, de zijstraat in en over de hoofdweg (met verkeer).
  - Versla Mo (36 s), Jesse (28 s) en Bilal (21 s, alleen met een getunede motor) voor €15/€30/€75 + CRED. Elke prijs krijg je één keer.
  - Je beste tijd staat op het bord.
- **BEAT DROP** (snackbar, €1 per potje): ritmespel met 4 banen (D F J K).
  - Perfect = 300 punten, goed = 100. Combo's vermenigvuldigen tot ×4.
  - Versla MO, DJ R en KEES op de kast voor prijzen.
  - Bij 20.000+ krijg je één keer per nacht "warme vingers": +1 take bij je volgende rapper.
- **Fix:** toetsen 1–6, U, E bij het vissen en de cijfers/ESC in gespreksmenu's werkten niet. Nu wel.

## In v0.12.1: zwartrijden en controleurs
- **Kies bij elke rit bij de kaartlezer:** inchecken (€2) of niet.
- **Controle tijdens de rit:** de kans is 30% in de metro en 22% in de tram. Een controleur (marineblauwe pet, kaartlezer in de hand) komt naar je bank en vraagt om je kaart.
  - Ingecheckt: *piep*, groen, je rijdt door.
  - Zwart gereden, je hebt drie keuzes:
    - **Boete betalen:** €50. Je kunt ermee in het rood komen.
    - **Smoesje** ("mijn kaart piepte niet..."): 30% kans dat het werkt, hoger met meer Street Cred. Werkt het niet, dan €50 en −1 REP.
    - **Wegrennen bij de halte:** de deuren gaan open en je sprint weg. 50% kans dat je ontsnapt (+1 Street Cred), anders word je bij de deur gepakt (€75 en −1 REP).
- **Wegklikken (ESC)** = je betaalt de boete.
- **De trein of tram wacht met de deuren open** tot het gesprek klaar is.

Rekensom: zwartrijden kost je gemiddeld meer dan inchecken. Je doet het voor de Street Cred, niet voor het geld.

## In v0.12: metro, tram en drie nieuwe wijken
- **Metro (4 stations):** Zuidkade → Centraal → Marktplein → Havenkwartier.
  - Ga via het glazen paviljoen met de rode M naar beneden (E).
  - Er komt een trein uit de tunnel die afremt en de deuren opent.
  - E bij de deuren → bestemming kiezen → €2 inchecken (*piep*). Je gaat zitten, de deuren sluiten en de trein trekt op; de tunnellampen flitsen voorbij.
  - Je rijdt het volgende station binnen, stapt uit op het perron en neemt de roltrap (EXIT) naar de straat.
  - Een vertrekbord laat zien wanneer de volgende trein komt.
- **Tram 4** rijdt tussen Zuidkade, Centraal en Marktplein.
  - De tram remt af bij de halte (abri) en de deuren gaan open aan de stoepkant.
  - E vanaf de stoeprand → bestemming → zitten → hij rijdt de straat uit en jij komt aan bij de halte van de andere wijk.
- **Centraal (Stationsplein):**
  - stationshal met puntdak en verlichte letters, fietsenrekken, taxistandplaats;
  - kiosk: koffie €3, +30 min wakker;
  - buskingplek: 30 min je beats spelen voor fooi (minder bij regen).
- **Marktplein:**
  - markthal-boog met gloeiende glazen gevel en gesloten marktkramen;
  - **Huisraad-warenhuis** (alle meubels 15% goedkoper in de winkel);
  - **Döner Palace** (wakker blijven).
- **Havenkwartier:**
  - kade met kranen, containers en water;
  - club **De Kraan** (23:00–05:00, rij + uitsmijter): open mic voor €10, één keer per nacht. Het publiek reageert op je beste release en je level (REP, CRED, fooi). Of gewoon dansen voor de chill-buff.
- **Elke wijk** heeft eigen voetgangers met naam en persona (je kunt ze aanspreken), regen, straatlicht en decals.

## In v0.11: doelen, levels, streak en huur
- **Goals-app:** altijd 3 actieve doelen (17 in totaal, van "eerste track" tot "100.000 streams") met geld, REP en XP als beloning. Een melding verschijnt zodra je er een haalt.
- **Producer-level:** XP voor sessies, ritten en doelen. Elk level geeft een bonus (€25 × level).
- **Release-streak:** elke nacht een track = streams +10% per nacht (tot ×1,5). Eén gemiste nacht wordt vergeven.
- **Huur:** €100 per week. Zonder geld sta je rood en kun je niets kopen.
- **Platen aan de muur:** goud bij 25k streams, platina bij 100k, diamant bij 500k (boven je bed).

## In v0.10: telefoon, e-step, inrichten en bijbaantje
Masterplan: docs/PROGRESSION_MASTERPLAN.md (P1–P4 gebouwd, P5–P6 gepland).
- **GRIND OS:** homescreen met app-iconen en badges.
  - Messages: chats per contact; rappers DM'en elke nacht, plus Mama, Buurman Henk, Zoef en Ruilmarkt.
  - Phone: gesprekslog.
  - Andere apps: WAVR (streams), Gear, Huisraad, Ruilmarkt, Zoef, Settings.
  - Meldingen schuiven bovenin beeld.
- **Rappers bellen je.** Opnemen (Y) thuis = direct sessie met +15% ("hot session"). Op straat zegt de rapper "ik ben er over 40 min": wees op tijd thuis, anders vertrekt hij (−1 REP). Uitnodigen via Messages vanaf straat werkt hetzelfde.
- **E-step** (Ruilmarkt, €120):
  - opstappen met E; W/S/A/D, bel op B;
  - snelheid en batterij in de HUD;
  - te hard ergens tegenaan = eraf vallen; een voetganger raken = −1 REP;
  - parkeer hem bij je voordeur als je naar binnen gaat, dan laadt hij 's nachts op;
  - upgrades: Motor tune (31 km/u), Grote accu (2× bereik).
- **Huisraad:** 14 meubels in 6 plekken (zitplek, kleed, tafel, voorwand, wandkunst, lamp). Kamerstats:
  - VIBE = meer sessiegeld (tot +30%), en vanaf 12 een extra take;
  - AKOESTIEK = de geluidsmeter loopt trager op;
  - COMFORT = je blijft langer op.

  De verhuisdozen verdwijnen zodra er iets aan de voorwand staat. Een minikoelkast ontgrendelt "drankje aanbieden".
- **Ruilmarkt:** elke nacht één tweedehands meubel met 30% korting.
- **Zoef (bijbaantje):** eten ophalen bij Snackbar De Hoek en afleveren bij een deur (lichtbaken). Je verdient €6–14 plus fooi voor snelheid (+30% bij regen); te laat = half loon. Met de step haal je meer ritten en fooi per nacht.

## In v0.9.1: Rotterdamse skyline
- Over de Maas: een witte tuibrug met geknikte "zwanenhals"-pyloon, 40 tuien, basculedeel en verlicht dek, een uitkijktoren met kraaiennest en ring in het park, een markthal-boog met gloeiende glazen kopse kanten, gekantelde gele kubuswoningen naast een potloodtoren, een cluster hoge torens (gestapelde verschoven blokken, slanke toren met lichtkroon, toren met overstek), een leunend kantoor met ledgevel en een rood gestreepte toren.
- Verre oever met kade, lantaarns en lichtreflecties op het water; nevel op afstand (dikker bij regen en mist).
- Silhouetten zijn herkenbaar, maar er staan geen echte namen of logo's op.

## In v0.9: details en NPC-interacties
- **Houdingen:** sprinten (FOV wordt breder), bukken (Ctrl/C) en liggen (Z) met een donker vignet, hoofd-ruimtecheck (je kunt niet opstaan onder een tafel), voetstappen per ondergrond (hout, steen, nat), landingsdip en -geluid, zaklamp.
- **Zitten en liggen:** op de bureaustoel achter de pc, op bankjes op straat en aan de kade, op bed liggen (naar het plafond kijken; E = slapen).
- **Physics-props:** blikjes, fles, doos, bal en pionnen oppakken en gooien, met tikgeluid. Raak je iemand, dan wordt die boos en onthoudt dat.
- **Kamer:** lichtknop bij de deur zet de ledstrips uit en aan.
- **Voetgangers hebben een naam en een persona** (student, nachtdienst, zakenvrouw, local, roker, uitsmijter). Gespreksmenu: praten, flyer uitdelen (+REP, max. 5 per nacht, soms DM't er een rapper), je laatste track laten horen (bij 4+ sterren gaan ze dansen), dappen. Ze onthouden of ze je kennen, of je ze al een flyer gaf en of je irritant was.
- **Reacties:** botsen ("Hé, watch where you're going!"), staren (na 2,5 s), achter iemand sluipen, op straat liggen ("Should I call 112?"), geraakt worden door een blikje. Rokers voor de deur praten met elkaar; bij regen rennen voetgangers.
- **Rappers in de studio:** praat ermee voor de brief, hype ze op (+5 punten op de volgende take), geef ze iets te drinken (+1 take, één keer per sessie) of small talk per stijl.
- **Dieren:** een zwerfkat bij de snackbar (vlucht als je rent, komt naar je toe als je bukt; aaien = één keer per nacht +1 take), duiven op de kade die opvliegen als je te dichtbij komt.
- **Straat:** stoom uit de putten, losse blikjes en flessen.

## In v0.8: realisme 2.0
- Nieuwe belichting buiten: filmische kleuren, lichtterugkaatsing, natte straten die neon en lantaarns spiegelen, mist, gemengde natrium- en LED-lantaarns, licht uit etalages op de stoep, koplampen
- Echte materialen (CC0): asfalt, stoeptegels, kasseien, baksteen, beton, stucwerk
- Rotterdamse panden in plaats van speelgoedblokken: diepe kozijnen, kamers achter de ramen, regenpijpen, schoorstenen, dichte winkels met rolluik en graffiti
- Vuil en slijtage: kauwgom, olievlekken, scheuren, putdeksels, roosters
- Openingstijden: muziekwinkel tot 00:00, coffeeshop tot 01:00, snackbar tot 03:00
- Weer per nacht: regen, mist of droog
- Tram met rails en bovenleiding, verkeerslicht, verkeer rijdt rechts, rokers bij de snackbar; met genoeg REP herkennen mensen je
- Stadsgeluid: regen, verkeer, water bij de kade, trambel
- In je kamer zie je koplampen van auto's over het plafond glijden

## In v0.7: de buitenwereld (Zuidkade)
- Loop via je voordeur naar buiten: een nachtelijke straat in een havenstad, met verkeer, voetgangers, fietsen, bushalte, een kade met de rivier, een tuibrug en een skyline
- **Wax & Wires**: muziekwinkel, alle gear/kits/synths 15% goedkoper dan online
- **Lucky Stack**: casino met slots en roulette (de bank wint op de lange termijn)
- **Groene Wolk**: coffeeshop; pre-roll = volgende rapper +1 take geduld
- **Snackbar De Hoek** en **Nachtwinkel**: kapsalon/frikandel/energy = langer wakker; stroopwafels voor de buren = noise reset
- **Maas Sound Studios**: pro-studio (later te huren vanaf 40 REP)
- Je kunt niet weg tijdens een sessie en niet vanaf straat boeken

## In v0.6: LOOPR 2.0
- **Beat Pad**: slepen om te tekenen, rechtsklik wist. Tools: DRAW, VELOCITY (zachte ghost notes) en ROLL (2–4 hits per stap, voor hi-hat-rolls)
- **Swing** (0–60%) voor boom bap-bounce
- **Piano Roll** met twee lanes: MELODY en **808** (eigen toonhoogte per noot, plus GLIDE voor drill- en rage-slides)
- **Patterns A–D** met CLONE om variaties te maken, en een **Arrange** van 8 maten. LOOP speelt het huidige pattern af, SONG het hele arrangement
- **Volledig nummer** (4+ maten, 2+ patterns) = ×1.5 streams na het slapen
- **Mixer**: live meters, PAN, REVERB, LO-CUT, SOLO en een clip-waarschuwing. Clippen kost punten
- Rappers letten nu ook op feel (swing, ghost notes, rolls, bewegende 808, glide) en op de mix (reverb of juist droog, niet clippen)
- UNDO (Ctrl+Z)

## In v0.5
- Nieuwe personages met normale verhoudingen (Quaternius, CC0): geen grote hoofden meer
- LOOPR Piano Roll: melodie op 16 stappen, C-mineur-hulplijnen, instrumenten (keys, pluck, bell, pad)
- Rappers beoordelen nu ook melodie, toonladder, kit en instrument; elke rapper heeft eigen smaak
- Shop op je telefoon: akoestisch schuim (minder geluid), betere mic, studiomonitors, drumkits, instrumenten, neon. Upgrades zijn zichtbaar in de kamer
- Dag/nacht: om 06:00 ga je slapen (of eerder via het bed). 's Nachts gaan je tracks streamen en verdien je geld. Soms lekt een track: meer streams, minder geld
- Chaos: de pc kan crashen en dan ben je niet-opgeslagen werk kwijt. Druk SAVE of Ctrl+S
- 4e rapper: Spike (rage, 150–170 BPM)

## In v0.4
- 3 rappers als echte personages (Kenney Mini Characters, CC0) met eigen accessoires, animaties en brabbelstem
- Telefoon met DM's, sessie-loop, beoordeling (tempo, drums, groove, mix), resultatenscherm
- Geld, reputatie en Street Cred, opgeslagen tussen sessies
- Chaos: geluidsmeter, buren die op de muur bonken, politie met een boete

## In v0.3
- Titelscherm met cinematische camera
- Echte low-poly meubels (Kenney Furniture Kit, CC0), herkleurd naar het neon-nachtpalet
- Nachtelijke skyline met verlichte ramen (Kenney City Kit, CC0, met eigen night-shader)
- Stofdeeltjes, plafondventilator, nachtkastje met lamp, platenkast, kapstok, merchdozen
- Head-bob tijdens lopen en een nieuwe interactie-prompt

## In v0.2
- Uitgewerkte neon-slaapkamerstudio volgens `docs/ART_DIRECTION.md`: echte schaduwen, maanlicht door het raam, skyline, bureaulamp, booth-hoek en veel props
- De monitor toont LOOPR live
- LOOPR Beat Pad: 16-stappen sequencer met kick, snare, hi-hat, clap en 808; BPM 60–200; demo-beat
- LOOPR Mixer: fader en mute per spoor, plus master
- De drumgeluiden zijn tijdelijke placeholders, in code gegenereerd
