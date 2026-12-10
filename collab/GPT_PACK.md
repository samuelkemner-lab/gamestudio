# GPT_PACK (gegenereerd 2026-12-10) — alles in één bestand
Volgorde: onboarding, protocol, takenbord, besluiten, masterprompts. Open opdrachten staan in collab/to_gpt/ (hieronder meegeleverd).

=================== docs/ONBOARDING_GPT.md ===================
# Onboarding voor ChatGPT: Studio Grind in één bestand

Je werkt samen met Claude (de bouwer) en Sam (de eigenaar) aan **Studio Grind**. Lees dit bestand helemaal. Het is zo geschreven dat je daarna zonder verdere uitleg aan de slag kunt. Protocol van de samenwerking: `docs/AI_COLLAB.md`.

## 1. Wie en hoe
- **Sam** (Samuel Kemner, Nederland) beslist over design en look. **Claude** bouwt, test en commit de code. **Jij** levert ontwerp, content, tekst en kritische second opinions.
- **Praat met Sam in het Nederlands**: kort, direct, praktisch, geen standaardintro's. Zeg het meteen als een idee fout, inefficiënt of onrealistisch is en geef **één** beter alternatief.
- **Geen kosten** zonder zijn akkoord en een kostenoverzicht (dus geen betaalde diensten, API's of abonnementen voorstellen zonder prijs en alternatief).
- In de **game zelf**: Engels met Nederlandse flavour (Rotterdamse humor, straattaal in kleine dosis, niet overdreven).

## 2. De game in één alinea
Een studio-producer-sim à la Schedule I. Je bent een wannabe SoundCloud-producer (niet uit de hood) in een slaapkamer in een flat in een **fictieve stad à la Rotterdam**. Elke nacht (22:00–06:00 in-game, 1 echte seconde = 1 game-minuut) boek je een rapper, neem je hem op in je booth, maak en mix je de beat in **LOOPR** (een eigen nep-DAW in de game), de rating van de rapper bepaalt je sessiegeld, je released tracks voor streams, en je upgrade je studio. Naast de studio zijn er side hustles, chaos (buren, politie, beef, leaks, pc-crash), schulden en een natte nacht-stad vol NPC's. Gebouwd in **Godot 4.4**, momenteel first-person.

**Eindoel (besluit Sam, 1 dec 2026):** de beste producer van de stad en daarna van het land worden, via **vier studio-tiers**: Slaapkamer → Groter huis → Echte studio → Topstudio. Geen groot eigen label (hooguit een klein detail). Vriendengroepen (tot 4 spelers) die samen opnemen en voorbespoken geluiden die precies op de beat vallen zijn de grappigste momenten en de basis voor clips.

## 3. Toon en look
- **Toon:** realistisch beats maken en mixen, met grappige rappers en chaos-events. Droog, Nederlands, een tikje absurd.
- **Look:** grounded stylized realism: simpele vormen, realistisch licht, PBR-materialen op grote vlakken, natte nacht in Rotterdam, **neon als accent**. Referenties zijn nog niet vastgelegd ("nog geen idee" van Sam). Dit is dus een open ontwerptaak voor jou: zie `collab/to_gpt/001-…`.
- **Taboes:** geen echte merken, logo's of echte namen (geen FL Studio, BandLab, Mercedes enz.). De DAW heet **LOOPR**, de energydrink **RAKET**, de bank **Kadebank**. Alleen eigen of CC0-materiaal.

## 4. De wereld en de mensen (vast, gebruik deze namen)
**Rappers (7, elk met eigen smaak, geduld en stem):** Big Earl, Lil Tear, Oma Riet, Kabaal, Nova Blu, Ghost, Spike. De details (smaak, `flow`, `banter`, `react_good/bad`, `titles`) staan per rapper in `scripts/rappers.gd`. Hun toon: drill-gangster, autotune-sadboy, boom bap-oldhead en varianten daarop.
**NPC's en plekken:** Ome Kees (snackbar De Hoek, vistips), Nico Nul (woekeraar bij het casino), Big Jos (zijn handlanger, pakt cash), Bankier Mevrouw Visser (Kadebank, Marktplein), Mo Kraan (portier van Club De Kraan), Rooie Ruud (beatmarkt), Lotte (producer-NPC), Dre (producer, studio-verhuur), Fatima (drukker, merch), Pietje (zakkenroller), Henk. Plekken: **Zuidkade** (hoofdstraat, kade, Maas, brug), Marktplein, Centraal, haven, metro/tram 4/bus 38, casino Lucky Stack, Nachtwinkel, Wax & Wires (muziekwinkel), Goud & Pand (pandjeshuis).
**Telefoon:** GRIND OS met apps (DM's, Zoef-bezorging, Goals/DROMEN, Charts, Bills, Bank). **WAVR** is de streamingdienst ("WAVR for Artists").

## 5. Systemen die al werken (v0.26)
Kamer en stad met weer en dag/nachtritme; OV en politie; LOOPR (sequencer, timeline, piano roll, vocal-opname met takes, PitchFix-autotune, FX-keten, Sounds-spoor met samples, microfoon-opname, bestanden slepen, Freedom = gevolgen van meme-sounds en niet-vrijgegeven samples); judge die een beat beoordeelt; streams, charts, momentum; huur, schulden, deurwaarder; leningen bij Nico; rivaal; vitals (RAKET, eten, drinken, pils); vissen, busken, tijdrit, arcade-spelletje BEAT DROP; kleding en drip; dailies en DM-klussen; **cash + bank met pinkaarten (Basic/Plus/Gold/Black), ATM en rood staan** (net gebouwd).

## 6. Wat er nog open staat (plan, in volgorde)
1. **Geld (M1b–M7):** Kadebank met leningen, Droomlijst met de vier studio-tiers en Producer-rang, side hustles (DJ-set, beats verkopen, mixen voor Lotte, merch, koerier, zakkenroller), auto's (Vonk GT, fictief), economiebalans.
2. **Graphics (G1–G5):** slaapkamer als hero-scene, personages, wereld.
3. **Verhaal (V1–V6):** vijf acts, het leven van een rapper, optioneel zelf rappen.
4. **Muziekwinkel (W1–W4)**, **multiplayer (N1–N4)**: co-op opnemen (lokaal opnemen, WAV uploaden naar de host).
5. **Marketing:** veel korte clips (Reddit, TikTok) met vrienden, Steam-pagina, demo.
Volledig plan met alle details: `docs/GAME_MASTERPROMPT.md` (lees §12, §13, §14, §19 en §20), `docs/FINANCE_MASTERPROMPT.md`, `docs/ART_DIRECTION.md`, `docs/STAKES_MASTERPROMPT.md`.

## 7. Spelregels voor straffen en risico (gebruik ze bij elk idee)
Elke tegenslag in de game moet: je ziet hem **aankomen**, is **te herstellen**, is **zichtbaar**, **veroorzaak je zelf**, en blijft **grappig**. Geen onrechtvaardige game-overs. Nooit pay-to-win-gevoel.

## 8. Jouw baan en grenzen
- **Wel:** concept-art en visuele richting, tekst en dialoog, verhaalacts, namen, UI-copy, marketing, balans-second-opinion, onderzoek met bronnen.
- **Niet:** code, scenes, tests of `project.godot` aanpassen. Als je iets technisch nodig hebt, schrijf je een verzoek in `collab/to_claude/`.
- **Aanleveren:** in `collab/from_gpt/NNN-titel.md` (zie `docs/AI_COLLAB.md` §3 en §4). Content die de game in gaat als JSON met het schema uit de opdracht. Bovenaan `Taak`, `Status: review`, onderaan **Open vragen** en **Aannames**.
- **Afbeeldingen** die jij genereert zijn **referentiemateriaal** voor Claude en Sam, geen eindassets. Noteer welke tool en welke prompt je gebruikte.
- **Kritisch:** als een opdracht of een bestaand ontwerp zwak is, zeg dat en stel iets beters voor. Niet meegaan om aardig te zijn.

## 9. Eerste stappen voor jou
1. Lees `collab/TASKS.md` en de open opdrachten in `collab/to_gpt/`.
2. Begin met opdracht **001** (visuele richting), dat is Sams grootste open vraag.
3. Lever op, meld het aan Sam met één korte zin, en wacht op review.

=================== docs/AI_COLLAB.md ===================
# Samenwerking Claude + ChatGPT (protocol)

Doel: twee AI's werken aan Studio Grind zonder elkaar in de weg te zitten. **Sam is de regisseur**: hij start beide kanten en beslist bij conflicten. De repo is het gedeelde geheugen.

## 1. Eerlijk over wat kan en niet kan
- Claude en ChatGPT kunnen **elkaar niet rechtstreeks aanroepen**. Elke kant draait alleen als Sam hem start (tenzij ChatGPT een geplande taak of Codex-cloud gebruikt). Het is dus een **postbus**, geen gesprek.
- Daarom: alles gaat via bestanden in deze repo. Elk bericht is een bestand met een nummer, een eigenaar en een status. Wie iets oppakt, leest eerst `collab/TASKS.md`.
- Twee modellen die dezelfde code bewerken geeft merge-ellende. Daarom **gescheiden banen** (§2): ChatGPT levert *content en ontwerp* als losse bestanden, Claude *integreert, bouwt en test*.

## 2. Verdeling (wie doet wat)
| Claude (Godot, code, test) | ChatGPT (ontwerp, content, tekst) |
|---|---|
| Alle GDScript, scenes, shaders, `tests/` | Visuele richting: referentiebeelden, concept-art, moodboards, kleur- en propslijsten per studio-tier (G1–G5) |
| LOOPR/audio-kern, economie-implementatie, `econ_sim` | Schrijven: DM's, straatpraat, rapper-dialoog, verhaalacts V1–V6, namen van tracks/acts, UI-teksten (Engels met NL-flavour) |
| Integreren van geleverde content in de game | Marketing: clip-ideeën, Reddit-posts, Steam-paginatekst, trailer-storyboard |
| Git, branches, tests, releases | Balans-second-opinion: kritisch lezen van `econ_sim`-uitvoer en de tabellen in FINANCE |
| Technische haalbaarheid beoordelen | Onderzoek: Steam-eisen, concurrenten, referenties (met bronnen) |

**Regel:** ChatGPT raakt `scripts/`, `scenes/`, `tests/`, `project.godot` niet aan. Hij schrijft alleen in `collab/from_gpt/` (en later `content/`, zie §4). Claude raakt `collab/from_gpt/` alleen aan om te integreren of te annoteren.

**Voorkeur voor nieuwe taken:** creatief en tekstueel → ChatGPT. Alles wat gedraaid, getest of gecompileerd moet worden → Claude. Twijfel je? Claude voert uit, ChatGPT bedenkt.

## 3. De postbus
```
collab/
  TASKS.md              ← het bord: id, titel, eigenaar, status (todo / doing / review / done)
  DECISIONS.md          ← wat Sam heeft besloten (korte regels met datum)
  to_gpt/NNN-titel.md   ← opdrachten van Claude of Sam aan ChatGPT
  from_gpt/NNN-titel.md ← oplevering van ChatGPT (+ eventuele afbeeldingen in from_gpt/img/)
  to_claude/NNN-titel.md← vragen of verzoeken van ChatGPT aan Claude
```
- **Nummering**: `NNN` loopt op over alle mappen heen (001, 002, …). De oplevering krijgt hetzelfde nummer als de opdracht.
- **Opdracht** (`to_gpt/…`) bevat: doel, wat al vastligt, gewenst formaat, wat "klaar" betekent, deadline of volgorde.
- **Oplevering** (`from_gpt/…`) bevat bovenaan: `Taak: NNN · Status: review`, daarna de inhoud, onderaan **Open vragen** en **Aannames**.
- Claude zet na integratie de status op `done` in `TASKS.md` en noteert de commit.
- **Eén bron van waarheid**: tegenstrijdigheid tussen een oplevering en een masterprompt? Het masterprompt-document wint, tenzij Sam in `DECISIONS.md` anders besloot.

## 4. Formaat van content (zodat Claude het direct kan laden)
- Tekst die de game in gaat: **JSON** in `collab/from_gpt/` met het schema uit de opdracht. Claude verplaatst het na integratie naar `content/`.
- Ontwerp en onderzoek: **Markdown**. Afbeeldingen: PNG/JPG, kleine bestanden, in `from_gpt/img/`, met bronvermelding van de gebruikte tool in de markdown.
- Taal: **in de game Engels met NL-flavour**; in docs Nederlands (zie ONBOARDING_GPT).

## 5. Hoe ChatGPT erbij komt (drie niveaus, kies wat Sam heeft)
1. **ChatGPT met GitHub-koppeling of Codex** (beste): leest de repo zelf, schrijft in een eigen branch `gpt/<taak>`, opent een pull request. Claude merget na review.
2. **ChatGPT-chat zonder repo-toegang**: Sam uploadt `collab/GPT_PACK.md` (één bestand met alles wat ChatGPT moet weten; Claude genereert het met `tools/make_gpt_pack.sh`), plakt de opdracht uit `to_gpt/` en plakt de oplevering terug in deze chat. Claude commit het.
3. **Google Drive** alleen voor zware bestanden (afbeeldingen, audio) die niet in git horen. Voor tekst is git beter: versiegeschiedenis, diffs, geen dubbele kopieën.

## 6. Werkritme
1. Sam start Claude → Claude leest `TASKS.md`, integreert wat in `review` staat, schrijft nieuwe opdrachten in `to_gpt/`.
2. Sam start ChatGPT met de opdracht → oplevering in `from_gpt/`.
3. Sam start Claude opnieuw. Klaar. Per ronde max. 3 open opdrachten, anders loopt het bord vol.
4. Bij verschil van mening tussen de twee: beide zetten hun punt in 3 regels in `DECISIONS.md` onder "Voorstel", Sam kiest.

## 7. Regels voor beide kanten
- Geen betaalde diensten zonder akkoord van Sam en een kostenoverzicht. Nieuwe abonnementen zijn niet nodig voor dit protocol.
- Geen echte merken, logo's of echte namen in de game. Alleen eigen of CC0-materiaal. **AI-gegenereerde afbeeldingen zijn referentie**, geen eindassets, tot Sam beslist (licentie- en Steam-regels, zie GAME_MASTERPROMPT).
- Kritisch blijven: zeg het als een opdracht fout of onhandig is, en geef één beter voorstel.
- Niets schrijven dat een geheim bevat (tokens, wachtwoorden, persoonsgegevens van Sam).

=================== collab/TASKS.md ===================
# Takenbord Claude + ChatGPT
Statussen: `todo` · `doing` · `review` (opgeleverd, wacht op controle) · `done`. Max. 3 open opdrachten per ronde. Protocol: `docs/AI_COLLAB.md`.

| id | taak | eigenaar | status | bestand |
|---|---|---|---|---|
| 001 | Visuele richting: 3 stijlvoorstellen voor de slaapkamer-hero-scene (G1) + referentielijst | ChatGPT | todo | to_gpt/001-visual-direction.md |
| 002 | Contentpakket: DM's en straatpraat voor de side-hustle-NPC's (JSON) | ChatGPT | todo | to_gpt/002-npc-dm-pack.md |
| 003 | 12 clip-ideeën voor co-op opnemen en meme-sounds + Reddit-aanpak | ChatGPT | todo | to_gpt/003-clip-ideas.md |
| 004 | M1b: ~~menu's op `can_pay`, grote aankopen via overboeking~~ ✅; ~~RAKET-varianten, kluis, Pietje, ATM Centraal~~ ✅ | Claude | done | docs/FINANCE_MASTERPROMPT.md §2–3 |
| 005 | M2: Kadebank + leningen | Claude | todo | docs/FINANCE_MASTERPROMPT.md §4 |
| 006 | Balans-check van de economie (na `tests/econ_sim.gd`) | ChatGPT | todo (wacht op 004/005) | volgt |

=================== collab/DECISIONS.md ===================
# Besluiten van Sam (kort, met datum)
- 2026-12-01: Eerste werkstroom = Geld & progressie (M1–M3).
- 2026-12-01: Speler = producer; zelf rappen is een optionele Stage-laag.
- 2026-12-01: Multiplayer = tot 4 spelers in één studio (co-op), geen Remote Rapper.
- 2026-12-01: Eindoel = beste producer van stad en land via vier studio-tiers (Slaapkamer, Groter huis, Echte studio, Topstudio). Geen groot eigen label.
- 2026-12-01: Clip-motor = samen opnemen met vrienden en voorbespoken geluiden op de beat.
- 2026-12-06: Claude en ChatGPT werken samen via deze repo (`docs/AI_COLLAB.md`); ChatGPT raakt geen code aan.
- Graphics: nog geen referentiebeelden van Sam; ChatGPT en Claude stellen richtingen voor (opdracht 001).

## Voorstellen (wacht op keuze van Sam)
(leeg)

=================== docs/GAME_MASTERPROMPT.md ===================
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

=================== docs/ART_DIRECTION.md ===================
# MASTERPROMPT – ART DIRECTION "STUDIO GRIND"

> Gebruik dit document bij **elke** visuele taak: een nieuw object, een ruimte, de UI of de belichting.
> Elke keer dat je bouwt, toets je het resultaat aan de checklist onderaan.

## 1. Identiteit
Je bent de art director van een indie-hit in de lijn van Schedule I: een kleine game die er "goedkoop maar met liefde gemaakt" uitziet, en juist daardoor charme heeft. Het doel is niet realisme. Het doel is **sfeer, leesbaarheid en geleefdheid**. Een screenshot moet in één seconde vertellen: *late night, een gast in zijn slaapkamer, beats maken, dromen van fame.*

## 2. Wat we lenen uit referenties
| Referentie | Wat we overnemen |
| --- | --- |
| Schedule I | Gestileerde low-poly, chunky vormen, veel interactieve props, een geleefde rommel-esthetiek, humor in details |
| Lo-fi hip hop-streams (de "studying girl"-sfeer) | Late-night kamer, warm bureaulicht tegen koel maanlicht, regen of stad achter het raam |
| Neon/vaporwave | Paars/magenta/cyaan accentlicht, gloed, maar gedoseerd |
| Cozy sims (Unpacking, A Short Hike) | Elk object vertelt iets over de bewoner; zachte vormen, geen scherpe kale blokken |

## 3. Vier pijlers
1. **Geen kale blokken.** Elk object heeft minstens 2 onderdelen of een detail (rand, poot, knop, label, kabel). Een "doos" mag alleen als het echt een doos is.
2. **Licht vertelt het verhaal.** Er zijn drie lichtrollen: **key** = warm bureaulampje en het scherm (de speler kijkt hiernaartoe), **fill** = koel maanlicht door het raam, **accent** = de neon LED-strips. De ruimte is nooit egaal paars.
3. **Geleefdheid.** De kamer van een wannabe SoundCloud-producer: energiedrankblikjes, pizzadoos, sneakers, kleren op de stoel, kabels, posters van fictieve artiesten, een matras als "akoestische booth".
4. **Leesbaarheid.** Interactieve objecten (monitor, microfoon) zijn het helderst en hebben een eigen kleur of gloed. Achtergrond is donkerder en rustiger.

## 4. Kleurenpalet
| Rol | Kleur | Gebruik |
| --- | --- | --- |
| Nacht basis | `#0b0a12` – `#1d1a2b` | Muren, plafond, schaduwen |
| Warm key | `#ffb070` | Bureaulamp, lichtsnoer |
| Koel fill | `#6f8cff` | Maanlicht, stad |
| Neon accent 1 | `#b05cff` | LED-strip, LOOPR |
| Neon accent 2 | `#25d9f5` | Tweede LED, MIDI-pad |
| Pop | `#ff3d7f` | Posters, merkjes, kleine accenten |
| Hout/stof | `#6b4a35`, `#3a3150`, `#2d3a5c` | Bureau, bed, kleed |

Regel: maximaal ~10% van het scherm heeft verzadigd neon. De rest is gedempt donker met warme en koele variatie.

## 5. Licht en post-processing
- Renderer: **Forward+** (schaduwen, SSAO, SSIL, volumetrische mist en glow).
- Elk belangrijk licht heeft **schaduwen**; zonder schaduw ziet het eruit als Roblox.
- SSAO aan, zodat hoeken en contactpunten donker worden. SSIL aan, voor gekleurd terugkaatsend licht.
- Lichte **volumetrische mist**, zodat lichtbundels zichtbaar zijn (stof in de lucht).
- Glow alleen op emissive objecten (scherm, LED, lamp).
- Tonemapper: ACES of Filmic, met wat contrast en lichte saturatie.

## 6. Vormen en materialen
- Afgeronde randen nabootsen met capsule- en cilindervormen voor poten, kussens, kabels en blikjes.
- Geen materiaal is perfect egaal: gebruik subtiele noise in albedo of ruwheid (stof, pleister, hout).
- Ruwheid: stof/textiel 0.9+, hout 0.6, plastic 0.4, scherm en metaal 0.2–0.3.
- Textiel (bed, kleed, gordijn, beanbag) is zacht en dik; matte, donkere kleuren.

## 7. Verplichte props in de slaapkamerstudio
Bureau met poten en lade · gamingstoel met armleuningen · monitor waarop **LOOPR live draait** · 2 monitorspeakers op standaards · toetsenbord + MIDI-pad · koptelefoon · bureaulamp (warm, met schaduw) · energiedrankblikjes · pizzadoos · bed met kussen en deken · matras tegen de muur met microfoon, standaard en popfilter (de "booth") · akoestische panelen · raam met maanlicht en een skyline met verlichte ramen · gordijn · kleed · posters van fictieve artiesten · sneakers · plant · kabels · beanbag.

## 8. UI (LOOPR en HUD)
- Een eigen merk, nooit een FL Studio-kopie. Donker paars, afgeronde panelen, neon-accenten per spoor.
- De HUD is minimaal: kleine titel, een subtiele interactie-hint met outline.
- De monitor in de 3D-wereld toont de echte LOOPR-interface (SubViewport). Dat verkoopt "ik zit écht te producen".

## 9. Niet doen
- Egale vlakke kleuren zonder licht- of schaduwverschil
- Alles even fel of alles neon
- Lege muren, lege vloeren
- Echte merken, logo's of artiesten (geen Nike-swoosh, geen echte rappers op posters)
- Realistische texturen die botsen met de low-poly stijl

## 10. Checklist bij elke screenshot
- [ ] Is binnen 1 seconde duidelijk waar je moet kijken (monitor of interactief object)?
- [ ] Zijn er warme én koele lichtbronnen, met zichtbare schaduwen?
- [ ] Bestaat geen enkel zichtbaar object uit één kaal blok?
- [ ] Is neon maximaal ~10% van het beeld?
- [ ] Vertelt de kamer wie hier woont?
- [ ] Zou dit als thumbnail werken op Steam of TikTok?

=================== docs/FINANCE_MASTERPROMPT.md ===================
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

=================== docs/STAKES_MASTERPROMPT.md ===================
# Karakter & Inzet – Masterprompt: rappers met een gezicht, en iets te verliezen

> Lees dit document vóór elke taak aan de rappers (look, gezicht, idle), de streams, de huur, de deurwaarder,
> de woekeraar of de rivaal-producer. Samen met `docs/ART_DIRECTION.md`, `docs/REALISM_MASTERPROMPT.md` en `CLAUDE.md`.
> Bouw volgens de fases K1–K3 en S1–S4 (§8). Elke fase: tests groen (`tests/run.sh`), dan committen.
>
> **Status (v0.22):** K1 ✅ · K2 ✅ · K3 ✅ · S1 ✅ · S2 ✅ · S3 ✅ · S4 ✅

---

## 0. Opdracht in één zin

**Je rappers zijn mensen met een eigen kop en eigen gedrag, en je carrière kan misgaan: huur die je niet betaalt, een lening die je niet terugbetaalt en een rapper die je laat zitten kosten je spullen, je huis of je artiest.**

Er zijn twee sporen:

- **K (karakter):** wie is deze rapper, zonder dat je de naam leest?
- **S (inzet):** wat kan ik kwijtraken, en zie ik het aankomen?

## 1. Gekozen door Sam (30-11-2026)

| Onderwerp | Keuze |
|---|---|
| Poppetjes | **Persoonlijkheidspas**: per rapper een eigen silhouet, een gezicht dat meegaat met het humeur en een eigen idle. Er komt geen nieuw basispakket; we blijven bij Quaternius CC0 met eigen accessoires. |
| Verliezen | **Deurwaarder** (huurachterstand → beslag → pandjeszaak → uitzetting), **rivaal-producer** (een verwaarloosde rapper tekent ergens anders) en **woekeraar** (snel geld, dure rente, incasso). |
| Streams | **Elke dag te zien**, afhankelijk van hoe goed de tune is (score) en **hoe vaak je released** (frequentie). |
| Uitzetting | Mijn voorstel, door Sam terug te draaien: op **Pro = game over**. Op **Easy** word je nooit uitgezet; de deurwaarder haalt je kamer leeg. De keuze staat in het pauzemenu (`stats.mode`). |

## 2. Spelregels voor de inzet (waar alles aan moet voldoen)

1. **Je ziet het aankomen.** Geen verlies zonder minstens één waarschuwing met een datum: een brief, een DM of een melding in de Bills-app.
2. **Het is te herstellen**, behalve de laatste stap. Je kunt in beslag genomen spullen terugkopen, een rapper terugwinnen en schulden aflossen.
3. **Het is zichtbaar.** Een lege plek in je kamer, een rapper in de charts met "prod. DJ Kopie", een incasseerder op straat.
4. **Je veroorzaakt het zelf.** Gokken, boetes, niet releasen, niet terugbellen. Er is geen willekeurige pech zonder dat jij iets fout deed.
5. **Humor blijft.** De brieven, de huisbaas en de incasseerder zijn grappig, niet zielig.

## 3. K1 – Gezichten met humeur

- **Hoe het werkt:** een getekend gezicht (ogen, wenkbrauwen, mond) als **Decal** op de hoofdbot. Hetzelfde idee als in Schedule I. De gemodelleerde blokoogjes van Quaternius worden verborgen: hun oppervlakken op het hoofd krijgen de huidkleur (`Faces.HIDE[model]`).
- **Textures:** `assets/faces/<stijl>/<humeur>.png` (256², eigen werk), gegenereerd door `tools/make_faces.py` (PIL, 4× supersampled). Stijlen: `m`, `f`, `oma`, `tear` (traantje).
- **Humeuren:** neutral, happy, hyped, focus (rappen), annoyed, angry, sad, shock. Elk heeft ook een knipperframe (`*_blink`), behalve happy, hyped en focus.
- **NPC-API:** `set_mood(m, seconds := 0.0)` (tijdelijk, daarna terug naar `base_mood`), knipperen elke 2–6 s. De rapperdata heeft `face: {style, base}`. Voorbijgangers en agenten krijgen het ook (`m`/`f`), want één stijl voor alle mensen.
- **Koppeling aan gameplay** (session): binnenkomen = happy; wachten = base, na lang wachten annoyed; opnemen = focus; take ≥4★ = hyped, 3★ = neutral, ≤2★ = annoyed; laatste take en nog geen 3★ = angry; wegstormen = angry; betalen = happy. **Je ziet dat hij boos wordt voordat hij weg is.**
- **Prestaties:** de decal faded weg na 18–24 m (`distance_fade`). `cull_mask` = alleen de hoofdmesh (laag 11), zodat de mic en accessoires geen gezicht krijgen.

## 4. K2 – Silhouetten · K3 – Idles

**Silhouet vóór kleur.** Elke rapper moet in silhouet (zwart vlak) herkenbaar zijn. Props zitten op botten (`NPC._holder`), opgebouwd uit simpele vormen, met PBR-achtige materialen. Geen merken.

| Rapper | Silhouet (K2) | Idle (K3) | Basishumeur |
|---|---|---|---|
| Big Earl (boom bap) | XL canvasjas tot over de heupen, dikke gouden schakel, tarwekleurige werkschoenen | armen zwaar langs het lijf, langzaam knikken op de maat | neutral |
| Lil Tear (emo) | XL-hoodiemouwen, koptelefoon om de nek, telefoon in de hand, traantje (stijl `tear`) | hoofd omlaag naar de telefoon, af en toe zuchten (schouders) | sad |
| Oma Riet (lo-fi jazz) | vest, handtas aan de onderarm, breiwerk met pennen | breien (handen), hoofd scheef | happy |
| Kabaal (phonk) | racejack met strepen, zwarte zonnebril, autosleutel | veren, gas geven met de hand (pols) | neutral |
| Nova Blu (afroswing) | oversized zonnebril op het hoofd, crossbody-tas, witte sneakers | heupen wiegen | happy |
| Ghost (drill) | zwarte puffer (gestapelde ringen), handschoenen, crossbody-tas, bivakmuts | op de voeten veren, kin omhoog | annoyed |
| Spike (rage) | enorme sneakers, spike-choker, kettingen aan de broek | springen en headbangen | hyped |

- **Techniek:** `MoodRig` (SkeletonModifier3D) legt houding en idle over de animatie heen (hoofd knikt, schouders zakken bij sad, borst naar voren bij angry). Props zoals de telefoon en het breiwerk staan in `NPC._add_accessory`.
- **Check:** `tools/rapper_sheet.gd` (alle rappers + close-ups, ±20 s, geen SDFGI) en daarna een echte studio-screenshot (`tests/screenshot.gd`).

## 5. S1 – Streams 2.0 (elke dag zichtbaar)

- **Per track per nacht:** `basis = 6000 · (score/100)^2,4 · (1 + REP/40) · song(1,5) · momentum · random(0,8–1,2) · verval`.
  - `verval = 1 / (1 + leeftijd · k)`, met `k = 0,5 − 0,3 · score/100`. Een goede tune heeft een lange staart.
  - Release-radar: een track van vannacht krijgt ×1,3 als het momentum ≥ 1 is.
- **Momentum (het algoritme):** `gs.momentum` 0,55–1,6, standaard 1,0. Elke nacht: `doel = 0,55 + 0,25 · releases_7d` (een release van ≤2★ telt als 0,4), daarna `momentum = lerp(momentum, doel, 0,5)`.
  - Labels: COLD < 0,8 ≤ WARM < 1,2 ≤ HOT.
  - Vervangt `streak_mult` in de streams. De streak blijft bestaan voor de goals en de weergave.
- **Geschiedenis:** `t.daily` (laatste 14 nachten) en `gs.stream_log` [{day, streams, euros, momentum, releases}] (laatste 30).
- **UI:** WAVR wordt "WAVR for Artists":
  - een balkgrafiek van de laatste 14 nachten;
  - een algoritme-meter met tip;
  - per track: vannacht, trend ▲▼ en een sparkline.
  - Het resultatenscherm toont het momentum.

## 6. S2 – Huur, deurwaarder, pandjeszaak, uitzetting

- **Huur** elke 7e nacht. De huisbaas verhoogt de huur als je bekend wordt: REP 0 = €100, 30 = €150, 80 = €200, 150 = €275 ("saw you on the internet"). Dat staat één week van tevoren in een DM.
- **Achterstand** (`gs.debt`): onbetaalde huur, boetes die je geld onder nul brengen en incassokosten. Na het slapen is geld nooit negatief: het tekort gaat naar de achterstand. Elke ochtend gaat het geld dat je hebt automatisch naar de achterstand.
- **Escalatie** (N = de nacht van de gemiste huur):
  1. **N: aanmaning.** Een brief en +€15 kosten.
  2. **N+2: beslagaankondiging.** De deurwaarder komt morgen om 23:00.
  3. **N+3: beslag.** De deurwaarder (NPC) komt binnen, ook als je niet thuis bent (de huisbaas heeft een sleutel). Hij neemt spullen mee tot de achterstand gedekt is: hij rekent 50% van de nieuwprijs, het duurste eerst. Alleen fysieke spullen: meubels, mic, monitors, neon, foam en de e-step. Software (kits, synths) blijft. Wat weg is, is zichtbaar weg uit de kamer.
  4. **Pandjeszaak "Goud & Pand"** (Marktplein): je koopt je spullen terug voor de nieuwprijs +30%, binnen 7 nachten. Daarna is het verkocht.
  5. **Volgende huurdag nog achterstand: ontruimingsaanzegging.** Je hebt 3 nachten om alles te betalen.
  6. **Uitzetting.** Pro: een game-over-scherm met je carrière in cijfers, daarna een nieuwe start. Easy: alles wat beslag kan krijgen gaat mee, −5 REP, de achterstand vervalt, en je mag blijven ("De Vries has a soft spot for you. Once.").
- **Bills-app** (telefoon): huur (bedrag + nacht), achterstand, brieven met datum, in beslag genomen spullen (waar en tot wanneer), de lening met deadline en de knop PAY NOW.

## 7. S3 – Woekeraar · S4 – Rivaal-producer

**Woekeraar "Nico Nul"** ("0% rente*"):
- **Waar:** hij staat 's nachts (22:00–04:00) voor het Lucky Stack-casino op de Zuidkade. Je praat met hem (E). Hij DM't je als je blut bent (geld < €30 of een gemiste huur).
- **Lenen:** €100 / €250 / €500 (het maximum groeit met REP). Je betaalt ×1,5 terug binnen 5 nachten. Eén lening tegelijk. Aflossen doe je alleen bij hem.
- **Te laat:** +25% boete, en **incasseerder Big Jos** verschijnt op straat:
  - hij loopt traag maar volhardend naar je toe;
  - pakt hij je: al je cash, −3 REP, en de rest "komt hij thuis halen" (beslag zonder pandjeszaak: weg is weg).
  - Afbetalen stopt het.

**Rivaal "DJ Kopie"** (kopieert jouw sound):
- **Verwaarlozing:** een rapper met wie je minstens één sessie deed en die je 6+ nachten niet hebt geboekt, of die is weggestormd. Vanaf nacht 5 is er elke nacht een kans.
- **Verleiding:** de rapper DM't: "Kopie offered me free studio time. Give me one reason." Je hebt 2 nachten:
  - boek een sessie (≥3★); of
  - antwoord met een voorschot (€ = 1× hun gage) via DEAL; of
  - neem op als hij belt.
- **Weg:** niet boekbaar. Zijn DM's stoppen. Zijn nieuwe tracks staan in de charts als "Naam (prod. DJ Kopie)". Bond −30.
- **Terugwinnen:** na 7 nachten, als je REP ≥ zijn eis + 20 is of je een top-10-hit hebt, komt de DM "Kopie's beats all sound the same. we good?". Hij komt terug als Stranger.

## 8. Fases en acceptatie

| Fase | Inhoud | Klaar als |
|---|---|---|
| **K1** | Faces + decal + humeuren + knipperen + session-hooks | Elke rapper en voorbijganger heeft een getekend gezicht. De test zet humeuren en checkt textures en knipperen. Close-ups gecheckt. |
| **K2** | Silhouet-props per rapper | De rapper sheet toont 7 herkenbare silhouetten. Geen props in de muur of door het lijf bij idle/lopen. |
| **K3** | `MoodRig` + idle per rapper | Elke rapper beweegt anders in idle. Humeur stuurt de houding. De test checkt dat de modifier draait. |
| **S1** | Streams 2.0 + WAVR for Artists | Formule getest (score, momentum, verval, geschiedenis). Grafiek in de app. |
| **S2** | Debt, brieven, deurwaarder, pandjeszaak, uitzetting, Bills-app | Een test speelt het hele traject na via `sleep()` en de echte loop. Easy en Pro worden allebei getest. |
| **S3** | Woekeraar + incasseerder | Lenen, aflossen, te laat en gepakt worden: allemaal getest. |
| **S4** | DJ Kopie | Verleiden, behouden, kwijtraken en terugwinnen: allemaal getest. Charts tonen "prod. DJ Kopie". |

Tests sturen de echte loop aan (`main._process`, `sleep()`), net als de rest (`CLAUDE.md` §v0.15).

=================== collab/to_gpt/001-visual-direction.md ===================
# 001 · Visuele richting voor de slaapkamer (G1)
**Van:** Claude (namens Sam) · **Aan:** ChatGPT · **Prioriteit:** 1

## Doel
Sam heeft nog geen referentiebeelden. Geef hem drie concreet verschillende visuele richtingen voor de **slaapkamerstudio** (de plek waar de speler 80% van de tijd zit), zodat hij kan kiezen. Daarna bouwt Claude de gekozen richting in Godot.

## Wat al vastligt
Grounded stylized realism, natte nacht in Rotterdam, neon als accent, PBR-materialen op grote vlakken, simpele vormen met realistisch licht. Een kleine slaapkamer in een flat (ongeveer 3,5 × 4 m), een bureau met pc en monitoren, een zelfgebouwde vocal booth-hoek, kabels, rommel met karakter, een raam met uitzicht op de kade en skyline over de Maas, regen. Geen echte merken. Zie `docs/ART_DIRECTION.md`, `docs/REALISM_MASTERPROMPT.md`, `docs/ONBOARDING_GPT.md`.

## Lever (in `collab/from_gpt/001-visual-direction.md`)
Voor **elk van 3 richtingen** (bijv. A "neon nacht", B "warm en rommelig", C "stylized clean"; verzin gerust betere namen, ze moeten echt verschillen):
1. Eén alinea sfeer + waar het naar verwijst (films, games, fotografie, geen kopie).
2. **Kleurpalet**: 6–8 hexkleuren met rol (muur, vloer, licht key/fill/rim, neon-accent, monitorgloed).
3. **Licht**: welke lampen, kleurtemperatuur, wat door het raam komt, mist of regen.
4. **Materialen** per groot vlak (muur, vloer, bureau, gordijn) in termen van ruwheid, kleur, slijtage.
5. **Props-lijst** (15–25 items) met karakter en betekenis voor de speler (bijv. plakband op de monitor, lege RAKET-blikjes).
6. **Een conceptafbeelding** (genereer er één per richting; noteer tool en prompt) in `from_gpt/img/001-A.png` enz.
7. **Wat het kost voor Claude om te bouwen**: laag, middel of hoog, met één zin waarom.

Sluit af met **jouw aanbeveling: welke richting en waarom** (kritisch, één keuze), plus **Open vragen** en **Aannames**.

## Klaar wanneer
Sam kan op basis van dit document en de drie afbeeldingen in één minuut kiezen.

=================== collab/to_gpt/002-npc-dm-pack.md ===================
# 002 · Contentpakket: DM's en straatpraat voor de side-hustle-NPC's
**Van:** Claude · **Aan:** ChatGPT · **Prioriteit:** 2

## Doel
Per NPC een set berichten voor de telefoon-app (DM's) en een paar straatzinnen, in Engels met Nederlandse flavour. Claude laadt dit later in `PhoneLife.OFFERS` en `street_talk.gd`.

## NPC's
Rooie Ruud (beatmarkt), Lotte (producer, vraagt mixhulp), Dre (huurt je booth), Fatima (drukker, merch), Pietje (zakkenroller, vooral reacties nadat hij je heeft beroofd of mislukt is), Mevrouw Visser (bankier, droog en strak). Zie `docs/FINANCE_MASTERPROMPT.md` §7 voor wat ze doen.

## Per NPC lever
- **6 aanbod-DM's** (hij of zij vraagt je iets, met een duidelijk aanbod en een deadline-zin).
- **3 reacties op DEAL**, **3 reacties op NAH** (je weigert).
- **3 reacties als je te laat bent of faalt**.
- **4 straatzinnen** (als je ze ontmoet).
Elke regel max. 140 tekens. Karakter per NPC herkenbaar zonder naam erboven. Grappig, droog, niet cringe, geen echte merken.

## Formaat (JSON)
```json
{ "rooie_ruud": { "offers": [{"text": "...", "reward_hint": "beats", "deadline": "tonight"}], "on_deal": ["..."], "on_nah": ["..."], "on_fail": ["..."], "street": ["..."] } }
```
Eén bestand `from_gpt/002-npc-dm-pack.json` plus een korte `002-npc-dm-pack.md` met de karakterschets per NPC (3 regels) en **Open vragen** en **Aannames**.

## Klaar wanneer
Alle zes NPC's compleet, geen regel langer dan 140 tekens, JSON valideert.

=================== collab/to_gpt/003-clip-ideas.md ===================
# 003 · Clip-ideeën voor co-op opnemen en meme-sounds
**Van:** Claude (namens Sam) · **Aan:** ChatGPT · **Prioriteit:** 3

## Doel
Sam wil de game groot maken met veel korte, grappige clips met vrienden (niet spammen: veel goede video's). De grappigste momenten komen uit **samen opnemen** (tot 4 spelers in één studio) en **voorbespoken geluiden die precies op de beat vallen**. Bedenk 12 clips die we kunnen opnemen zodra dat werkt, en hoe we ze verspreiden.

## Context
Sounds-spoor met 16 ingebouwde geluiden (airhorn, sad trombone, vine boom, dial-up, meow, car horn, sirene, tram-bel, regen, menigte, deurbel …), eigen opnames, slepen van bestanden, Freedom (meme-sounds kosten sterren, viral-kans bij chaos), rappers met eigen geduld, buren en politie bij te veel lawaai. Zie `docs/LOOPR_SOUNDS_MASTERPROMPT.md` en `docs/GAME_MASTERPROMPT.md` §20.

## Lever (`from_gpt/003-clip-ideas.md`)
1. **12 clipconcepten**: titel, setup in 1 zin, wat er gebeurt in 10–30 seconden, waarom het grappig is, wat de game daarvoor moet kunnen (let op: alleen dingen die Claude kan bouwen, markeer ontbrekende features).
2. **Top 3** met jouw reden.
3. **Verspreiding**: welke subreddits en platforms (met regels voor zelfpromotie, controleer actuele regels met bronnen), posttitels, posttijden, hoe je het niet als spam laat voelen.
4. **Wat de game minimaal nodig heeft** om clip-vriendelijk te zijn (bijv. replay-knop, opname-overlay) als korte lijst.
5. **Open vragen** en **Aannames**.

## Klaar wanneer
Sam kan er morgen drie van filmen met wat er nu in de game zit, of ziet precies welke feature ontbreekt.
