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
