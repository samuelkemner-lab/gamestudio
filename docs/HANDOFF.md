# HANDOFF – Studio Grind (laatst bijgewerkt 30-11-2026)

Doel van dit bestand: een nieuwe chat kan hiermee direct verder. Lees dit, dan `CLAUDE.md` (structuur + regels), dan het masterprompt-doc dat bij de taak hoort.

## 1. Wie en hoe
- **Sam** (Samuel Kemner, NL) bouwt **Studio Grind**: studio-producer-sim à la Schedule I, **Godot 4.4 (GDScript, Forward+)**. Repo: `/home/claude/gamestudio` (GitHub `samuelkemner-lab/gamestudio`). Sam beslist over design en look; Claude bouwt, test, commit en pusht.
- **Antwoord in het Nederlands**: kort, direct, kritisch. Zeg het als een idee fout is en geef één beste aanbeveling. Geen standaardintro's.
- **Geen betaalde diensten** (o.a. ElevenLabs) zonder zijn akkoord en een kostenoverzicht. Zuinig bouwen (Supabase, niet Lovable).
- In de game: **Engels met NL-flavour**. Geen echte merken/logo's/namen (geen FL Studio of BandLab; de DAW heet **LOOPR**). Alleen eigen of CC0-audio/assets (Kenney, Quaternius), credits in `CREDITS.md`.
- Kleine stappen: na elke stap tests + commit. Commit-staart: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` en `Claude-Session: https://claude.ai/code/session_01SyTbZL9Xw941CKh5ssLP8M`. Push: `git -c push.negotiate=true push`.

## 2. Tooling en valkuilen
- Godot: `/home/claude/tools/Godot_v4.4.1-stable_linux.x86_64`. Tests: `GODOT=$G tests/run.sh` (moet `RESULT: PASS`, ±5 min; draai in de achtergrond met uitvoer naar een bestand). Syntaxcheck snel: `$G --headless --path . --check-only -s <bestand>`.
- Nieuwe `class_name`-scripts: eerst `--import`. Typed vars waar Variant-inferentie faalt. Meerregelige lambda-condities tussen haakjes. Dubbele variabelenamen in één functie breken het hele klasseparsen (symptoom: "Could not parse global class").
- `_lint_unused` in de tests: elke functie moet ≥2× in scripts voorkomen (uitzonderingen in `TEST_HOOKS`).
- Screenshots: `xvfb-run -a $G --path . --rendering-driver vulkan -s tests/screenshot.gd -- <dir> <views>` (traag, in de achtergrond). Windows-export: `godot --headless --export-release "Windows Desktop" build/windows/StudioGrind.exe` en zippen naar `/mnt/user-data/outputs`.
- Een achtergrondproces dat na je antwoord nog draait wordt gestopt; wacht op `RESULT` voor je antwoordt.

## 3. Wat er staat (versies)
- v0.1–v0.21: kamer, stad (Zuidkade + wijken), OV, politie, LOOPR 1–3 (sequencer, timeline, dock-editors, vocal-opname/takes/comping), telefoon (GRIND OS), rappers (7), progressie, e-step, tutorial, stadsleven. Details in `CLAUDE.md`.
- **v0.22 (gepusht)**: getekende gezichten met humeur, outfits/silhouetten, idles; streams 2.0 (dagelijkse streams, momentum COLD/WARM/HOT); schulden (huur, deurwaarder, pandjeshuis, uitzetting; Pro = game over); woekeraar Nico + Big Jos; rivaal DJ Kopie. Doc: `docs/STAKES_MASTERPROMPT.md`.
- **v0.23 (gepusht, commits fabea3e, 9a6dd3e)**:
  - **PitchFix** = echte autotune (F4a): per lettergreep een gezongen toon met fout in cents; PitchFix trekt hem naar de gekozen toonsoort (sterkte 0–100, retune-snelheid 0 = harde snap … 100 = glijden). Verkeerde toonsoort of te zwak = mis en puntenaftrek. Een autotune-rapper (Lil Tear) wil ≥80. Paneel bovenaan de Takes-tab.
  - **FX-keten** (F4b): 4 insert-slots per spoor (EQ, Compressor, Reverb, Delay op tempo, Saturation, Chorus), 5 presets (Trap Vox, Clean Vox, Boom Bap Drums, Drill 808, Dark Pad), tab **FX**.
  - **Packs met in-game geld** (Gear-app en Wax & Wires): Mix Essentials €60 (EQ+comp), Space €80 (delay+chorus), Grit €70 (sat), **Tune €150 (PitchFix)**. Reverb gratis. Presets gaan open als alle effecten erin ontgrendeld zijn.
  - Doc: `docs/LOOPR_DAW_MASTERPROMPT.md` (F4a/F4b ✅; automation, FX Blend, master/Polish, Vibe Match nog open).
- **v0.24**: Sounds-spoor, sample-bibliotheek, sound-packs, Freedom (zie `docs/LOOPR_SOUNDS_MASTERPROMPT.md`).
- **v0.25 (S1b)**: mic-opname over de beat (REC MIC), bestanden slepen (WAV/OGG/MP3, ongecleard), hergebruik van samples. Tests in `_test_mic_and_import`.
- **Ontworpen, nog niet gebouwd**: `docs/FINANCE_MASTERPROMPT.md` (M1–M7).
- **Zie §5 voor de sounds/vrijheid-taak** (`docs/LOOPR_SOUNDS_MASTERPROMPT.md`): status staat bovenaan dat doc.

## 4. Alles wat Sam in deze chat heeft gevraagd (gecomprimeerd, op volgorde)
1. Mooiere poppetjes (voorbeelden) + iets te verliezen → gekozen: persoonlijkheidspas; deurwaarder, rivaal-producer, woekeraar; dagelijkse streams afhankelijk van tunekwaliteit, score en releasefrequentie. **Klaar (v0.22).**
2. "Welke engine?" → Godot 4.4 (GDScript, Forward+). Exe draait standalone.
3. **Echte autotune** en FL-achtige elementen. Keuze: FX-keten + mixer-inserts, en sampler + eigen sounds. **PitchFix + FX klaar; sampler in uitvoering.**
4. **Energy drink** (Red Bull-achtig) om sneller te bewegen → bestaat al als **RAKET**; wordt zichtbaarder gemaakt (varianten ZERO/DOUBLE, +15% lopen, +35% sprint, FOV-kick) in M1.
5. **Cash én bankgeld met pinlimieten**, **bank/bankier** voor leningen, **doelen** (dure auto ±€100k), **side hustles** naast de main hustle, deels via NPC's → volledig ontworpen in `FINANCE_MASTERPROMPT.md`: cash/bank-split, kaarten Basic/Plus/Gold/Black met pin- en opnamelimieten, Kadebank + Bankier Visser (avondspreekuur 20–01), kredietscore, leningen (start/gear/zakelijk/auto), Droomlijst (€1k → scooter → pro-studio → loft → label → **Vonk GT €98.500**), side hustles (DJ-set, beats verkopen, mixen voor Lotte, Ruilmarkt-flip, merch, studio verhuren, koerier voor Nico, zakkenroller Pietje), balans via een simulatie.
6. **Packs met in-game geld voor "de in-game FL Studio"** → klaar voor FX; sounds/sample-packs volgen met de sampler.
7. **Eigen sounds, zelf opnemen, stukjes erin zetten, features combineren, BandLab-achtig gebruiksvriendelijk, vrijheid voor de speler** (ook onzin doen), waarbij **vrijheid je sessiegeld/street cred kan kosten**; doel: gebruiksvriendelijk + grappige dingen die goede **clips** opleveren. Plus: deze overdracht-MD.

## 5. De sounds/vrijheid-taak (S1a, S1b, S2 klaar; alleen screenshots open)
- Ontwerp: `docs/LOOPR_SOUNDS_MASTERPROMPT.md`. Kern: audiospoor ("Sounds") met regions, sample-bibliotheek (ingebouwde sounds in code, sound-packs te koop, eigen opnames, geïmporteerde bestanden via slepen), opnemen met de microfoon over de beat heen, en een **Freedom-module**: vrijheid mag, maar kost punten/cred, met kans op **viral** (meer streams + cred) of een **takedown** bij ongeclearde samples.
- Status en wat nog openstaat: bovenaan dat doc.

## 6. Open beslissingen voor Sam (met mijn advies)
1. **PitchFix achter het Tune pack (€150)** of gratis? Advies: laat het achter het pack; het is een progressiehaak.
2. **Pro: uitzetting = game over; auto kwijt bij wanbetaling?** Advies: ja, anders is een lening geen risico.
3. **Bankloket 's avonds** (20–01) of de bankier belt je? Advies: het loket.
4. **Rijden met de auto of alleen kopen + snelreizen?** Advies: eerst kopen, rijden later.
5. **Ongeclearde samples**: takedown-kans realistisch laten zijn of alleen grappig houden? Advies: grappig, nooit game over.
6. **Economie strakker** (vaste lasten, minder streams per euro) voordat de auto-doel betekenis heeft. Advies: pas na M1/M2 meten met een simulatie.

## 7. Volgorde van de volgende stappen (mijn advies)
1. Screenshot van LOOPR-tabs FX en Sounds (sounds/vrijheid zelf is klaar).
2. LOOPR F4c: automation-lanes + master/Polish + FX Blend, dan F5 (Crate: loops, Spark) en F6 (polish).
3. Finance M1 (cash/bank/pin/ATM + RAKET), M2 (Kadebank), M3 (Droomlijst), daarna side hustles M4–M5, auto M6, balans M7.
4. Opruimen: `docs/HANDOFF.md` bijwerken na elke grote stap.

## 8. Snelle wegwijzer
| Onderwerp | Bestand |
|---|---|
| Regels en structuur | `CLAUDE.md` |
| Art/realisme | `docs/ART_DIRECTION.md`, `docs/REALISM_MASTERPROMPT.md` |
| Karakters en inzet | `docs/STAKES_MASTERPROMPT.md` |
| LOOPR | `docs/LOOPR_DAW_MASTERPROMPT.md`, `docs/LOOPR_SOUNDS_MASTERPROMPT.md` |
| Geld en doelen | `docs/FINANCE_MASTERPROMPT.md`, `docs/PROGRESSION_MASTERPLAN.md` |
| Stadsleven | `docs/CITY_LIFE_MASTERPROMPT.md` |
| Rappers (datablokken) | `scripts/rappers.gd` |
| Takes/vocal/PitchFix | `scripts/daw/takes.gd`, `scripts/voice_synth.gd` |
| Audiokern + FX | `scripts/sequencer.gd`, `scripts/daw/project.gd` |
| Shop/packs | `scripts/shop.gd` |

## 9. Update 1 dec 2026
- Gebouwd: Sounds-spoor, sample-bibliotheek, Freedom-gevolgen (v0.24, commit 2a74508). S1b (mic + slepen) klaar in v0.25.
- Nieuwe wensen (zie `docs/GAME_MASTERPROMPT.md` Deel 2): graphics 2.0 (G1–G5), verhaal + leven als rapper (V1–V6), uitgebreide muziekwinkel (W1–W4), multiplayer (N1–N4, advies: Remote Rapper eerst), werk splitsen over chats (`docs/CHAT_PROMPTS.md`).
- 1 dec avond: kernrichting vastgelegd in `GAME_MASTERPROMPT.md` §20 (vier studio-tiers, doel = beste producer van stad/land, label klein, co-op opnemen als clip-motor, lokaal opnemen + WAV uploaden). Droomlijst in `FINANCE_MASTERPROMPT.md` moet hierop worden aangepast (studio-tiers i.p.v. label).

- 2 dec: M1a klaar. `cash`+`bank` in GameState (`money` = som, setter: inkomen lost eerst rood af, kosten nemen eerst cash), `Bank` (pay/withdraw/deposit/kaarten/morning), streams → bank, casino cash-only, ATM in de Nachtwinkel. Nog open: menu's die `game.money >= prijs` checken moeten naar `game.can_pay()`; grote aankopen (`money -= cost` in game_state) omzeilen nog pinlimieten.

- 6 dec: samenwerking met ChatGPT opgezet (`docs/AI_COLLAB.md`, `docs/ONBOARDING_GPT.md`, `collab/` postbus met opdrachten 001–003, `tools/make_gpt_pack.sh` → `collab/GPT_PACK.md`). ChatGPT raakt geen code aan. Claude integreert wat in `collab/from_gpt/` staat.
- 9 dec: M1b stap 1+2 klaar: menu's op `can_pay`, online aankopen (Gear, Huisraad, Ruilmarkt) via overboeking (`Bank.pay(..., "transfer")`, nooit rood), muziekwinkel cash, `"charge"` voor automatische afschrijvingen (mag rood; nog niet gebruikt, komt in M2). Idee beatmaker inhuren: GAME_MASTERPROMPT §21. Open in M1b: RAKET-varianten, kluis, Pietje, ATM bij Centraal.
- 10 dec: M1b klaar. RAKET ZERO/DOUBLE (`Vitals.RAKET_KINDS`, `slot_id`, `raket_spec`), kluis (€120, `gs.safe`, hoek van de kamer, `_safe_menu`), Big Jos pakt alleen cash, Pietje (`pickpocket.gd`, `_pietje_update`, alleen Centraal/Marktplein, cash > €300, 30% max €300, vangen = terug), ATM bij Centraal (`_atm_menu`). Debt/Loan/Rival betalen nog via `gs.money`: migreren in M2. Volgende: M2 Kadebank.
- 10 dec: agressieve rijders (18% van de auto's na elke ronde: toeteren, stoppen niet, aanrijding = wegvliegen, -25 energy; `CityBuilder._reckless_tick`, `player.knock`), sprint-drain 0.3→0.15 (±10 min rennen), fietsen/bushokje-bankje/dak/palen zijn solid (springen op bankje), tram rijdt door zolang je erin zit (`entry.rider`). Open van Sam: dag/nacht-cyclus (groot, ontwerpbeslissing), mooier/realistischer (R-fases).
