# GAME MASTERPROMPT – Studio Grind (alles in één bestand)

Laatst bijgewerkt: 30-11-2026. Dit bestand comprimeert alle spelideeën zodat een nieuwe chat of Claude Code direct kan doorbouwen. Details per onderwerp staan in de losse docs (zie §12). Bij tegenspraak: de losse doc wint, daarna dit bestand.

## 1. Werkafspraken
- Eigenaar **Sam** (NL). Hij beslist over design en look; Claude bouwt, test, commit en pusht. Antwoord in het **Nederlands**: kort, direct, kritisch, één beste aanbeveling, geen standaardintro's. Zeg het als een idee fout is en geef een beter alternatief.
- **Geen betaalde diensten** (ElevenLabs e.d.) zonder akkoord en kostenoverzicht. Zuinig: elke euro uitgeven is een euro gemist (Supabase, niet Lovable).
- Game: Engels met NL-flavour. Geen echte merken/logo's (geen FL Studio of BandLab; de DAW heet **LOOPR**). Alleen eigen of CC0-assets (Kenney, Quaternius), credits in `CREDITS.md`.
- Kleine stappen: na elke stap tests + commit + push. Commit-staart: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` en `Claude-Session: <sessie-url>`.
- Tests: `GODOT=<godot 4.4.1> tests/run.sh` moet `RESULT: PASS` geven (±5 min, in de achtergrond met uitvoer naar bestand). Nieuwe `class_name`-scripts eerst `--import`. `_lint_unused`: elke functie ≥2× gebruikt.

## 2. Kernconcept
Studio-producer-sim à la Schedule I in **Godot 4.4 (GDScript, Forward+)**. Speler = wannabe SoundCloud-producer in een slaapkamer in een flat in een fictief Rotterdam. Loop: rapper boeken → opnemen → beat maken/mixen in **LOOPR** → rating = sessiegeld → release = streams → upgraden. Toon: realistisch beats maken, grappige rappers en chaos. Look: grounded stylized realism, natte nacht, neon als accent. Stats: geld, reputatie (REP), Street Cred. Moeilijkheid Easy/Pro. First-person nu, third-person later.

## 3. Rappers en inzet (klaar, v0.22)
7 rappers (Big Earl, Lil Tear, Ghost, Spike, Nova Blu, Kabaal, Oma Riet), elk met datablok in `scripts/rappers.gd` (smaak, geduld, `tolerance`, teksten, gezicht, outfit, idle). Persoonlijkheden en gezichten met humeur. Streams 2.0: dagelijkse streams uit score, REP, momentum (COLD/WARM/HOT), release-frequentie, verval. Inzet: huur volgt REP, achterstand → deurwaarder → inbeslagname → pandjeshuis → uitzetting (Pro = game over); woekeraar Nico + Big Jos; rivaal DJ Kopie. Straffen moeten zijn: voorzienbaar, herstelbaar, zichtbaar, door jezelf veroorzaakt, grappig.

## 4. LOOPR (de DAW)
BandLab-achtige werking met eigen identiteit: sporen met regions op een tijdlijn, editors in een dock. Sporen: Beat, Keys, 808, Vocal, **Sounds**. Klaar: sequencer + mixer, piano roll, playlist, dock-editors, vocal-opname met takes/comping, **PitchFix** (echte autotune: toonsoort, sterkte, retune-snelheid; autotune-rappers eisen ≥80), **FX-keten** (4 inserts per spoor: EQ, Compressor, Reverb, Delay, Saturation, Chorus; presets Trap Vox, Clean Vox, Boom Bap Drums, Drill 808, Dark Pad), **Sounds** (zie §7). Nog open: automation-lanes, FX Blend, master/Polish, Vibe Match (F4); Crate/loops, Spark, structuurjudge (F5); polish (F6). LOOPR-eigen namen: PitchFix, Polish, Vibe Match, Spark, Crate, Beat Pad, Studio View, Pull Apart.

## 5. Packs voor de in-game DAW (gekocht met in-game geld)
Gear-app en Wax & Wires (−15% cash) lopen over `Shop.ITEMS` met `pack: true`; nieuwe packs verschijnen vanzelf.
| Pack | Prijs | Ontgrendelt |
|---|---|---|
| Mix Essentials (`fx_mix`) | €60 | EQ + Compressor, presets Boom Bap Drums en Clean Vox |
| Space (`fx_space`) | €80 | Delay + Chorus, preset Dark Pad |
| Grit (`fx_grit`) | €70 | Saturation, preset Drill 808 |
| Tune (`fx_tune`) | €150 | PitchFix (autotune) |
| Meme sounds (`sound_meme`) | €40 | airhorn, sad trombone, boom, dial-up, kat, autotoeter |
| Street sounds (`sound_street`) | €40 | sirene, tramtrambel, regen, menigte, deurbel |
Reverb en de Basics-sounds (riser, impact, vinyl, tape stop, reverse cymbal) zijn gratis. Prijzen zijn eerste gok; balanceren in M7. Een pack is een progressiehaak: PitchFix achter €150 is bewust (open beslissing, zie §11).

## 6. Financieel systeem (ontworpen, nog niet gebouwd – `docs/FINANCE_MASTERPROMPT.md`, fases M1–M7)
- **Cash én bankgeld**: `spend(amount, method)`. Kaarten Basic / Plus / Gold / Black met pinlimiet per dag (150 / 400 / 1500 / 5000), tikken per betaling (50 / 100 / 250 / 500) en geldautomaatlimiet (250 / 500 / 1000 / 2500). Rood staan met opslag.
- **Kadebank** (fictief), bankloket 's avonds (20:00–01:00), **Bankier Mevrouw Visser**. Kredietscore 0–100. Leningen: start, gear, zakelijk, auto. Automatisch aflossen per week; na twee gemiste termijnen registratie/gevolgen. Bestaand: Nico de woekeraar blijft het riskante alternatief.
- **Droomlijst** (6 doelen): €1k, scooter €1.8k, pro-studio €6k, loft €15k, label €30k, **Vonk GT** (dure auto) €98.5k. Doelen geven zichtbare progressie en kamer/stad-veranderingen.
- **Energy drink**: bestaat al als **RAKET**; wordt zichtbaarder (varianten ZERO/DOUBLE, +15% lopen, +35% sprint, FOV-kick). Eerst in M1.
- Fases: M1 cash/bank/pin/ATM + RAKET · M2 Kadebank + leningen · M3 Droomlijst · M4–M5 side hustles · M6 auto · M7 balans met `tests/econ_sim.gd`.
- Opmerking: de economie is nu te ruimhartig; vaste lasten en balans pas meten na M1/M2.

## 7. Sounds, opnemen en vrijheid (`docs/LOOPR_SOUNDS_MASTERPROMPT.md`)
**Klaar (v0.24, S1a + S2):**
- Sounds-spoor (5e spoor, regions wijzen naar sample-id), sample-bibliotheek `scripts/daw/samples.gd` (16 sounds in code gegenereerd, WAV-lezer/schrijver, opslag in `user://samples/`), afspelen in de sequencer, Sounds-tab in LOOPR (▶ horen, + op de playhead zetten), packs in de shop.
- **Freedom** `scripts/daw/freedom.gd`, aangeroepen in `Session.finish()`: meme-sounds op de vocal-maten kosten punten (3/maat × rapper-`tolerance`, cap −20; ≥8 punten = −1 ster, ≥16 = −2); ongeclearde import = 40% takedown (boete €50–150, −2 REP); eigen mic over de rapper = −bond en −1 REP; genoeg chaos + geluk = **viral** (streams ×2,5 voor 3 nachten, +2 Cred). Resultaatscherm toont één grappige regel per effect. Nooit game over.
**Klaar (v0.25, S1b):** REC MIC in de Sounds-tab (`Sequencer.start_mic()`/`stop_mic()`: muted bus "Mic" met `AudioEffectRecord`, de beat loopt vanaf de playhead, latency-correctie = output-latency + 40 ms, max 60 s, stilte = melding, `mic_fake` voor tests). Bestanden slepen (`files_dropped` → `LooprUI._on_files_dropped` → `Sequencer.import_file()`): WAV via eigen parser, OGG/MP3 afgespeeld zoals ze zijn (geen waveform, `ext` in de metadata), max 25 MB / 120 s, altijd `cleared: false`. "My sounds" toont opnames en imports; een sample dat al in het project staat wordt hergebruikt (geen kopie). Nog open: eigen sample wissen, screenshot Sounds- en FX-tab (lavapipe).
**Filosofie:** gebruiksvriendelijk (BandLab-gevoel) + vrijheid om onzin te doen, met een prijs. Doel: grappige fouten en chaos leveren clipmateriaal op voor later (clips/marketing). Features moeten te combineren zijn (effecten op elk spoor, sounds naast takes, eigen opnames naast rapper).

## 8. Side hustles (ontwerp, fases M4–M5)
Naast de hoofdhustle, deels via NPC's: DJ-set in de club, beats verkopen (online/Dre), mixen voor Lotte, flippen op de Ruilmarkt (Fatima), merch, studio verhuren, koerier voor Nico, zakkenroller Pietje (riskant, politie). Elke hustle: tijd/energie-kosten, opbrengst met variantie, risico, link naar REP/Cred. Dagelijkse jobs (`Dailies`) en telefoonaanbiedingen (`PhoneLife.OFFERS`) bestaan al en zijn de haak.

## 9. Gameplay-vrijheid (principe)
De speler mag zijn eigen gang gaan: onzin op de beat, praten over de rapper, geleende samples, zwartrijden, gokken, lenen, in de stad rommelen. Elk van die vrijheden heeft **één duidelijk, grappig prijskaartje** (punten, cred, boete, bond, politie) en soms **variantie met upside** (viral, jackpot). Nooit onvoorspelbaar-onrechtvaardig, nooit onherstelbaar behalve bewust Pro-modus. Vrijheid = bron van clips.

## 10. Wereld en systemen (kort, klaar)
Zuidkade + wijken (centraal, markt, haven), OV (metro, tram 4, bus 38 op dienstregeling), politie met patrouilles, vitals/RAKET/koffie/eten, vissen, kleding/drip, tijdrit, arcade BEAT DROP, dagelijkse jobs, telefoon GRIND OS, bond met rappers, charts, ontdekken/meegroeien (Taste/Asks), tutorial, pauzemenu. Zie `CLAUDE.md` voor bestandsmap.

## 11. Open beslissingen (met advies)
1. PitchFix achter Tune pack (€150) of gratis? → achter het pack houden.
2. Auto kwijt bij wanbetaling op Pro? → ja.
3. Bankloket 's avonds of de bankier belt? → loket.
4. Auto echt rijden of alleen kopen + snelreizen? → eerst kopen.
5. Takedown realistisch of alleen grappig? → grappig, nooit game over (zo gebouwd).
6. Economie strakker maken vóór het autodoel betekenis heeft → na M1/M2 meten.

## 12. Volgorde en wegwijzer
Volgende stappen: screenshots LOOPR-tabs → F4c (automation, master) → Finance M1–M7 → F5/F6.
| Onderwerp | Bestand |
|---|---|
| Regels, structuur | `CLAUDE.md` |
| Overdracht per sessie | `docs/HANDOFF.md` |
| Art/realisme | `docs/ART_DIRECTION.md`, `docs/REALISM_MASTERPROMPT.md` |
| Karakter en inzet | `docs/STAKES_MASTERPROMPT.md` |
| LOOPR | `docs/LOOPR_DAW_MASTERPROMPT.md`, `docs/LOOPR_SOUNDS_MASTERPROMPT.md` |
| Geld, doelen, hustles | `docs/FINANCE_MASTERPROMPT.md`, `docs/PROGRESSION_MASTERPLAN.md` |
| Stadsleven | `docs/CITY_LIFE_MASTERPROMPT.md` |
| Code: sounds/vrijheid | `scripts/daw/samples.gd`, `scripts/daw/freedom.gd`, `scripts/session.gd` |

---

# DEEL 2 – Uitbreidingen (1 dec 2026)

Nieuwe wensen van Sam: betere graphics, verhaallijn met het leven van een rapper, multiplayer, een uitgebreide muziekwinkel, en het werk splitsen over meerdere chats. Per onderdeel: doel, ontwerp, fases, risico's. Fases hebben eigen letters zodat chats ze los kunnen oppakken.

## 13. Graphics 2.0 (fases G1–G5)
**Doel:** de game moet er in een screenshot uitzien als een echte indie, niet als een prototype. Richting blijft *grounded stylized realism, natte nacht in Rotterdam, neon als accent* (`docs/ART_DIRECTION.md` + `REALISM_MASTERPROMPT.md` blijven leidend).
- **G1 Slaapkamer als hero-scene.** Dit is waar de speler 80% van de tijd zit. Fotografie-niveau licht (key/fill/rim per lamp, monitorgloed, volumetrische mist door het raam), PBR op alle grote vlakken, decals (vlekken, kabels, stickers), rommel-props met karakter, dieptescherpte en subtiele bewegingsonscherpte in LOOPR-focus.
- **G2 Personages.** Rappers van "Kenney-blokjes" naar Quaternius-proporties met eigen gezicht, kleding en animaties (zie STAKES: gezichten, outfits, idles). Lip-sync, oogcontact, kleine reacties op je beat.
- **G3 Stad.** Gevels 2.0 en skyline zijn er; nu straatniveau: natte straatstenen met reflecties, rook, stoom uit putdeksels, neonreflecties, drukte per tijdstip, verlichte etalages. Performance-budget per gebied bewaken (`tools/audit_scene.gd`).
- **G4 UI en LOOPR-look.** Eigen LOOPR-identiteit (geen BandLab/FL-kopie): consistente iconen, animaties op knoppen, meters met glow, duidelijke typografie. Zelfde stijl voor telefoon (GRIND OS) en winkelpanelen.
- **G5 Post-processing en kwaliteit.** Kwaliteitsniveaus Low/High (F9), AgX-tonemapping, SSAO/SSR/SDFGI waar het kan, filmkorrel en vignet subtiel; instelbaar. Doel: 60 fps op middenklasse-pc op High in de kamer.
- **Werkwijze:** vóór elke visuele taak ART_DIRECTION lezen; elke wijziging met screenshot toetsen aan de checklist (SDFGI-screenshots duren ±3 min op lavapipe: losse views renderen). **Ik vraag Sam om 3–5 referentiebeelden** (games/films/foto's) zodat "beter" concreet is. Zonder referentie gokt Claude op smaak.
- **Risico:** grafische ambitie kost snel tijd zonder gameplay-winst. Advies: G1 en G2 eerst (grootste effect), G3–G5 daarna.

## 14. Verhaallijn en het leven van een rapper (fases V1–V6, doc: `docs/STORY_MASTERPROMPT.md` te schrijven)
**Doel:** een rode draad die de systemen (rappers, geld, schulden, stad) verbindt, zonder de vrijheid af te nemen. Verhaal = **hoofdstukken met doelen en keuzes**, geen lineaire cutscene-game. Toon: grappig, rauw, Rotterdams.
**Structuur (5 bedrijven):**
1. **Slaapkamer.** SoundCloud-nobody, eerste rapper (Big Earl), huur betalen, eerste release. Doel: eerste 1.000 streams.
2. **De Buurt.** Eerste track die aanslaat, Nico en schulden, rivaal DJ Kopie verschijnt, eerste feature. Doel: REP 10, eerste hit in de WAVR-charts.
3. **De Scene.** Clubs, optredens, labelscouts, beef, leaks. Je moet kiezen: meebewegen met de rappers of je eigen sound bouwen.
4. **De Industrie.** Labeldeal (geld + controle kwijt) of onafhankelijk (arm + vrij). Eigen label oprichten (Droomlijst: label €30k). Rivaal wordt vijand of partner.
5. **Legacy.** Platina, Vonk GT, studio-pand, eigen artiesten ontdekken. Meerdere eindes volgens keuzes (cred vs. geld vs. loyaliteit).
**Het leven van een rapper (de speler wordt zelf artiest):** na bedrijf 2 ontgrendelt "Studio → Stage": je neemt je eigen stem op (de mic-opname uit S1b is hier de basis), speelt optredens (korte ritme-/timingspelletjes zoals BEAT DROP), doet interviews, social media, merch, beef en comebacks. **Advies:** maak dit een *tweede laag* naast de producerscarrière, geen tweede volledige game. Eerst de producerloop verhaalsmatig sluiten (V1–V3), dan Stage (V4–V5).
**Fases:** V1 hoofdstukkenstructuur + missielogboek (telefoon-app) + het vaste personeel van NPC's met eigen lijnen · V2 bedrijf 1–2 uitgeschreven met keuzes · V3 rivaal, labels, scouts · V4 Stage: eigen opnames + optredens · V5 merch, interviews, social · V6 eindes en New Game+.
**Regels:** elke keuze heeft een zichtbaar gevolg (zelfde STAKES-regels: voorzienbaar, herstelbaar, zichtbaar, zelf veroorzaakt, grappig). Geen echte artiesten of merken; fictieve namen.

## 15. Uitgebreide muziekwinkel (fases W1–W4)
**Doel:** de plek waar je geld heen brengt en waar progressie voelbaar wordt. Maas Sound (nu een stub) wordt een **winkel met meerdere afdelingen** en eigen personeel.
- **Afdelingen:** Keys & synths · Drums & pads · Microfoons & interfaces (beïnvloedt `mic_pro`, take-kwaliteit) · Monitors & akoestiek · Sound-packs en sample-cd's (de LOOPR-packs: meme, street, later drill, boom bap, lofi, vocal chops) · Vinyl-bak / Crate (loops en samples, deels *ongecleared* = risico) · Tweedehands-hoek (flippen, onderhandelen) · Reparatie (kapotte apparatuur) · Lessen (XP, bond).
- **Proefhokjes:** je kunt een pack of instrument eerst beluisteren (preview in de winkel, zelfde `Samples`/`Shop`-API) voordat je koopt.
- **Personeel:** een vaste verkoper met persoonlijkheid die je leert kennen (korting bij bond, tips over rappers), plus een rivaliserende klant.
- **Voorraad en prijzen:** wekelijkse rotatie, aanbiedingen, uitverkocht, tweedehands met slijtage. Alles via `Shop.ITEMS` zodat Gear-app en Wax & Wires automatisch meedoen. Geld via het financiële systeem (cash/pin; afbetalen via Kadebank).
- **Effect op gameplay:** hardware = stats (mic, monitors = +score, akoestiek), packs = LOOPR-functies, instrumenten = nieuwe geluiden. Alles heeft een concreet voordeel of grappig nadeel.
- **Fases:** W1 winkelinterieur als gebied (gebouw, personeel, kassa) + afdelingen met huidige items · W2 proefhokjes en voorraadrotatie · W3 tweedehands, flippen, reparatie · W4 lessen, uitverkopen, seizoensacties. Ontwerp-doc te schrijven: `docs/MUSIC_STORE_MASTERPROMPT.md`.

## 16. Multiplayer (fases N1–N4) – **eerst eerlijk advies**
Multiplayer is het grootste risico in dit project: de hele simulatie (GameState, rappers, Takes, sequencer) is single-player en save-gebaseerd. Een wereld die voor meerdere spelers klopt is een herbouw, geen feature.
**Advies:** niet nu bouwen. Eerst het enkelspeler-deel af (financiën, verhaal, winkel). Daarna een **kleine, goedkope coöp-variant** in plaats van een online wereld:
- **N1 Voorbereiding (kan nu al goedkoop).** State serialiseerbaar houden (is bijna zo: `DawProject` is pure dictionaries/JSON, `GameState` heeft save), geen globale toestand in nieuwe code, besluiten via één plek (autoriteit). Alles wat nieuw wordt gebouwd blijft deterministisch of geseed.
- **N2 Studio Duo (lokaal/direct).** Twee spelers in dezelfde kamer: één producer (LOOPR), één rapper (mic, takes). Godot high-level multiplayer (ENet), host + gast, directe verbinding via IP. Kosten: €0. Beperking: poort doorsturen of VPN.
- **N3 Gedeelde LOOPR-sessie.** Project-snapshots/diffs repliceren (project is JSON; edit() is al één undo-stap = één bericht). De sequencer speelt lokaal, host is autoriteit voor klok en bewerkingen.
- **N4 Online zonder eigen server.** Alleen met een gratis relay of signalling (bijv. Supabase Realtime binnen het gratis plan) of WebRTC; **betaalde relay/server pas na akkoord en kostenoverzicht van Sam**. Alternatief: asynchroon "Remote Rapper": stuur je beat, vriend neemt op, stuurt de WAV terug (bestand/Supabase Storage), past in de Sounds-laag.
- **Niet doen:** persistente online wereld, matchmaking, ranglijsten met anti-cheat, in-game aankopen met echt geld. Dat is een live-service en past niet bij dit budget.
- **Beslissing voor Sam:** coöp-duo (N2/N3) of liever asynchroon Remote Rapper? Mijn voorkeur: Remote Rapper eerst (goedkoop, werkt over het internet), coöp later.

## 17. Werk splitsen over meerdere chats
Ja, dat kan, en het is verstandig: één chat met zoveel geschiedenis wordt traag en vergeet details. Een chat begint altijd koud; de voortzetting zit in de repo. Daarom:
- **Eén bron van waarheid:** `CLAUDE.md` (regels/structuur), `docs/GAME_MASTERPROMPT.md` (visie), `docs/HANDOFF.md` (status), plus één doc per werkstroom.
- **Werkstromen (elk eigen chat):** A LOOPR en audio · B Geld en progressie · C Graphics en wereld · D Verhaal en personages · E Winkel · F Multiplayer (later). Eigen bestanden en branch per stroom, zodat ze elkaar niet breken. Kant-en-klare startprompts staan in `docs/CHAT_PROMPTS.md`.
- **Integratie:** één chat (of Sam) voegt branches samen; altijd `tests/run.sh` → `RESULT: PASS` vóór mergen. Gedeelde bestanden (`main.gd`, `game_state.gd`, `shop.gd`) alleen in kleine, snelle commits wijzigen en direct pushen om conflicten te voorkomen.
- **Gelijktijdig werken:** drie chats tegelijk is prima als ze andere bestanden raken. Hoe meer ze `game_state.gd` en `main.gd` delen, hoe groter het conflictrisico.

## 18. Aangepaste volgorde (advies)
1. ~~S1b (mic-opname + slepen)~~ ✅ klaar in v0.25; basis voor Stage, Remote Rapper en co-op upload.
2. M1–M3 (cash/bank, Kadebank, Droomlijst): geeft het spel een doel.
3. G1–G2 (slaapkamer en personages): grootste visuele winst.
4. W1–W2 (winkelinterieur) en V1–V2 (hoofdstukken 1–2): verhaal en winkel samen, ze voeden elkaar.
5. M4–M7 (side hustles, auto, balans), V3–V6, G3–G5.
6. N1 doorlopend; N2+ pas na het enkelspeler-geheel.
**Open vragen aan Sam:** referentiebeelden voor graphics · coöp of Remote Rapper · wil je de speler zelf laten rappen of blijft hij producer met een optreden-laag · welke werkstroom start als eerste in een eigen chat.

## 19. Besluiten van Sam (1 dec 2026)
- Eerste werkstroom in eigen chat: **Geld & progressie (M1–M3)**.
- Speler = producer, **mag zelf rappen als optie** (Stage-laag, geen verplichting).
- Multiplayer = **tot 4 spelers in één studio** (co-op), niet Remote Rapper. Gevolg: N2/N3 zijn het doel; host-client via ENet, host is autoriteit, rollen producer/rapper/gast. N1 (state serialiseerbaar, één autoriteit) wordt dus een harde eis voor alle nieuwe code.
- Graphics: nog geen referenties; Claude stelt 3 richtingen voor.

## 20. Kernrichting (Sam, 1 dec 2026): één doel, vier studio's
**Doel van het hele spel:** je wordt de beste producer van de stad en daarna van het land. Alles dient dat. Geen groot eigen label (hooguit een klein "tag"/imprint-detail); verhaal en doelen draaien om producer-rang, niet om een bedrijf.
**Vier studio-tiers (de hoofdprogressie, vervangt het label-doel in de Droomlijst):**
| Tier | Plek | Wat verandert | Spelers |
|---|---|---|---|
| 1 | Slaapkamer (nu) | Alles in één kamer, buren-gedoe | 1–2 |
| 2 | Groter huis | Woonkamer/zolder, meer ruimte, minder buren-chaos | tot 3 |
| 3 | Echte studio | Booth + controlekamer, betere akoestiek, rappers komen vaker | tot 4 |
| 4 | Topstudio | Live room, console, reputatie-stad/land | tot 4 |
Elke upgrade = een verhuizing met eigen gebied, meubels, akoestiek-stats en een sprong in kosten (huur/koop via Kadebank). Prijzen zijn te balanceren in M7 (eerste gok: €6k, €15k, €30k).
**Progressie-as:** *Producer-rang* (Rotterdam → Nederland) met een ranglijst van fictieve producers; vervangt "label oprichten" als eindpunt. Verhaal-hoofdstukken (§14) volgen de tiers.
**Clip-motor van het spel:** de grappigste momenten komen uit (a) **samen opnemen met vrienden** in dezelfde studio (tot 4) en (b) **voorbespoken/pre-recorded geluiden** (Sounds-spoor) die precies op de beat vallen. Ontwerp daarom de co-op en de Sounds-laag eerst voor *grappig*, niet voor realisme: lage drempel, snelle opname, duidelijke reacties van de rapper-NPC's, een "bewaar die clip"-knop later.
**Technisch inzicht voor co-op (goedkoop):** geen live spraak over het netwerk. Elke speler **neemt lokaal op tegen de beat** (host stuurt project + startmoment), en stuurt na de take de WAV (klein, 22 kHz mono) naar de host, die hem op het Vocal/Sounds-spoor zet. Geen latency-probleem, geen voice-server, €0. Zelfde pad als slepen/Remote Rapper, dus één mechaniek voor beide.
**Gevolg voor volgorde:** N1 (serialiseerbare state) en het upload-pad van opnames komen eerder; co-op-duo (2 spelers) is de eerste multiplayer-stap, uitbreiden naar 4 pas bij tier 3.

## 21. Beatmaker inhuren (idee Sam, 9 dec 2026)
**Idee:** geluids- en beatkwaliteit groeien mee met je studio. Op een gegeven moment kun je een producer inhuren die volledige beats voor je maakt, die al klaarstaan ("catalogus"), zodat jij niet elke sessie zelf een beat hoeft te bouwen.
**Mijn oordeel:** goed als late-game delegeren (zoals werknemers in Schedule I), maar het raakt de kern van het spel. Als een ingehuurde producer een beat levert die even goed is als die van jou, is LOOPR overbodig en stopt het leukste deel. Ontwerp daarom met een plafond en een reden om zelf te blijven bouwen:
- **Kwaliteitsplafond:** een ingehuurde beat haalt maximaal ±70% van wat jij zelf kunt (score-cap per huurder). Jouw eigen beats blijven de beste, vooral voor veeleisende rappers (Kabaal, Nova Blu).
- **Je kunt hem altijd openen in LOOPR** en verbeteren (tweak, remix, mix). Dat is de leukste versie: de huurder levert 80% en jij maakt het af.
- **Kosten:** prijs per beat of weekloon (bijv. €40–€150 per beat, schaalt met niveau), dus delegeren kost marge.
- **Passen bij de brief:** de catalogus heeft genres (drill, boom bap, autotune) en tempo's. Een rapper met een specifieke wens (`vibe`, `asks`) heeft niet altijd een passende klaarstaande beat. Dan moet je zelf bouwen of bijsturen.
- **Gekoppeld aan de studio-tiers:** aantal huurders en kwaliteit hangen aan de tier (Slaapkamer 0, Groter huis 1, Echte studio 2, Topstudio 3). Huurders hebben een naam, smaak en groeien met je REP.
- **Technisch haalbaar en goedkoop:** de beats worden niet door een AI gecomponeerd, maar procedureel gegenereerd uit recepten per genre met een seed. `_test_roster` bouwt al per rapper een beat uit zijn eigen data; die bouwer is de basis. Resultaat = een gewone `DawProject` in LOOPR, dus openen en aanpassen werkt vanzelf.
**Past in de volgorde:** na M2 (Kadebank) en de studio-tiers. Eerst de economie, anders is het te vroeg te goedkoop of te duur.
