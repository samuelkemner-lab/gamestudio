# Studio Grind – instructies voor Claude

Studio-producer-sim à la Schedule I, gebouwd in **Godot 4.4 (GDScript, Forward+)**.
Eigenaar: Sam. Sam beslist over design en look; Claude bouwt, test en commit.
Volledig design: Claude Doc "Game Design Document – Studio Producer Sim".

## Kernconcept
- Speler = wannabe SoundCloud-producer (niet uit de hood) in een slaapkamer in een flat, fictieve stad à la Rotterdam.
- Loop: rapper boeken → opnemen in booth → beat maken/mixen in **LOOPR** (nep-DAW) → rating van rapper = sessiegeld → release = streams → upgraden.
- Toon: realistisch beats maken en mixen, met grappige rappers en chaos-events.
- Taal in de game: Engels, met NL-flavour.
- Look: grounded stylized realism (simpele vormen, realistisch licht, PBR-materialen op grote vlakken, natte nacht in Rotterdam), neon als accent.

## Vaste keuzes
- First-person nu; third-person (wisselbaar) komt later.
- 3 rappers in v1: drill-gangster, autotune-sadboy, boom bap-oldhead. Elk met eigen geduld (takes maken ze bozer).
- Stats: geld, reputatie, Street Cred.
- LOOPR v1: step sequencer, mixer, piano roll en playlist. Bouwvolgorde: sequencer + mixer → piano roll → playlist.
- Moeilijkheid kiesbaar: Easy/Pro.
- Chaos: buren → politie, beef in de studio, leaks, pc-crash.

## Art direction
Lees **docs/ART_DIRECTION.md** (de masterprompt) vóór elke visuele taak en toets elke screenshot aan de checklist daarin.
Lees ook **docs/REALISM_MASTERPROMPT.md** (realisme 2.0). Bij een conflict wint dat document. Bouw volgens de fases R1–R6 daarin.

## Karakter & inzet
Lees **docs/STAKES_MASTERPROMPT.md** vóór elke taak aan het uiterlijk of gedrag van de rappers (gezicht, silhouet, idle), de streams, de huur of de deurwaarder, de woekeraar of de rivaal. Toets nieuwe straffen aan de spelregels in §2: je ziet het aankomen, het is te herstellen, het is zichtbaar, je veroorzaakt het zelf, en het blijft grappig.

## Geld & progressie
Lees **docs/FINANCE_MASTERPROMPT.md** vóór elke taak aan geld, bank, leningen, pinlimieten, doelen (Droomlijst, auto), side hustles of RAKET. Bouw volgens de fases M1–M7 daarin. Status: M1a + M1b gebouwd (cash/bank, kaarten, ATM, kluis, Pietje, RAKET-varianten); M2 (Kadebank, kredietscore, leningen) is de volgende.

## LOOPR (de DAW)
Lees **docs/LOOPR_DAW_MASTERPROMPT.md** vóór elke taak aan LOOPR. Richting: BandLab-achtige werking (sporen, regions op een tijdlijn, editors in een dock), met eigen LOOPR-identiteit. Geen BandLab-namen, -logo of pixelkopie. Bouw volgens de fases F1–F6 daarin.

## Regels
- Geen FL Studio-naam, -logo of -interface kopiëren. De DAW heet LOOPR en heeft een eigen look.
- Alleen eigen of commercieel gelicenseerde audio. Placeholder-drums worden in code gegenereerd (`scripts/drum_synth.gd`).
- Geen betaalde diensten (zoals AI-stemmen) zonder akkoord van Sam en een kostenoverzicht.
- Gratis assets: Kenney.nl en Quaternius (CC0). Kenney-sites zijn hier geblokkeerd; CC0-kits zijn op te halen uit openbare GitHub-repo's (sparse checkout), altijd met licentiecheck. Credits bijwerken in CREDITS.md.
- Kenney-meubels: schaal ~2.0 (`S`), materialen herkleuren via de `remap`-dictionary (namen: wood, woodDark, metal, metalMedium, metalDark, carpet, carpetDarker, carpetWhite, plant, lamp, glass).
- Kleine stappen: na elke stap tests draaien en committen.


## Samenwerking met ChatGPT
Lees **docs/AI_COLLAB.md** en `collab/TASKS.md` aan het begin van elke sessie. ChatGPT levert ontwerp en content in `collab/from_gpt/` (raakt geen code aan); jij integreert, test en zet de status op `done`. Nieuwe opdrachten voor hem schrijf je in `collab/to_gpt/`. Na wijzigingen in de masterprompts: `tools/make_gpt_pack.sh` opnieuw draaien en `collab/GPT_PACK.md` committen.

## Waar vind je wat (korte kaart)
Details per systeem (functies, constanten, valkuilen): **docs/ARCHITECTURE.md**. Lees daar alleen het stuk dat bij je taak hoort.
- **Hoofdscène:** `scenes/main.tscn` → `scripts/main.gd` (titel, HUD, interactie, LOOPR op de monitor, reizen, menu's). `scripts/game_state.gd`: alle voortgang + save (`user://`). `scripts/player.gd`: first-person, [E] via de `interact`-meta.
- **Kamer en stad:** `room_builder.gd` (slaapkamer, `kit()`), `city_builder.gd` (Zuidkade, gevels, verkeer), `district_builder.gd` (wijken), `rotterdam_skyline.gd`, `transit.gd` + `timetable.gd` (OV), `police*.gd`. Assets: `assets/models/*` (Kenney/Quaternius CC0), `assets/materials/*` (ambientCG), `assets/shaders/*`.
- **Mensen:** `rappers.gd` (één datablok per rapper; hier hoort alles over een rapper), `npc.gd`, `faces.gd`, `outfit.gd`, `mood_rig.gd`, `bond.gd`, `taste.gd`, `asks.gd`, `judge.gd`, `session.gd`.
- **LOOPR (DAW):** `sequencer.gd` (audiokern), `scripts/daw/*` (project, studio_view, takes, samples, freedom), `loopr_ui.gd`, `loopr_grid.gd`. Fases F1–F4b + S1/S2 klaar; zie docs/LOOPR_DAW_MASTERPROMPT.md en docs/LOOPR_SOUNDS_MASTERPROMPT.md.
- **Geld en inzet:** `bank.gd` (cash/bank, kaarten, ATM; M1 klaar), `pickpocket.gd` (Pietje), `debt.gd` (huur, deurwaarder), `loan.gd` (Nico, Big Jos), `rival.gd`, `goals.gd`, `shop.gd`, `casino.gd`, `charts.gd`.
- **Leven in de nacht:** `dailies.gd`, `phone_life.gd`, `phone_ui.gd` (GRIND OS), `vitals.gd`, `style.gd`, `fishing.gd`, `time_trial.gd`, `arcade_ui.gd`, `lost_tapes.gd`, `tutorial.gd`, `pause_menu.gd`.
- **Tests en tools:** `tests/run_tests.gd` (headless), `tests/screenshot.gd`, `tools/*` (scene-inspectie, rapper_sheet, audit).

## Testen
```
GODOT=<pad naar godot> tests/run.sh      # moet RESULT: PASS geven (faalt ook op SCRIPT ERROR); duurt ±5 min
xvfb-run -a godot --path . --rendering-driver vulkan -s tests/screenshot.gd -- /tmp   # vereist mesa-vulkan-drivers (lavapipe)
```
Valkuilen die je anders opnieuw ontdekt:
- Tests sturen de echte loop aan (`main._process`, `main._input`), niet alleen interne functies. `_lint_unused()` faalt als een functie alleen door tests wordt aangeroepen (uitzonderingen in `TEST_HOOKS`).
- Nieuwe `class_name`-scripts: eerst `godot --headless --path . --import`. Echte parsefouten zie je met `--check-only -s <bestand>`.
- Tests zetten `Dailies.enabled`, `PhoneLife.enabled`, `Rival.enabled` en `Tutorial.enabled` uit (voorspelbare bedragen) en testen die apart. `GameState.persist = false` in losse tests.
- Screenshots met SDFGI zijn traag op lavapipe (±3 min per shot): render losse views (`tests/screenshot.gd -- <dir> city_street ...`).
- Godot-pad in deze omgeving: `/home/claude/tools/Godot_v4.4.1-stable_linux.x86_64`.

## Totaaloverzicht en status
- **docs/GAME_MASTERPROMPT.md**: alle spelideeën in één bestand (geld, packs, side hustles, vrijheid, graphics, verhaal, multiplayer). §20 = kernrichting: vier studio-tiers, doel = beste producer van stad en land.
- **docs/HANDOFF.md**: sessiestatus en wat open staat. **docs/CHAT_PROMPTS.md**: startprompts per werkstroom.
- Sounds/Freedom (v0.24): `scripts/daw/samples.gd`, `scripts/daw/freedom.gd`, Sounds-spoor (`DawProject.AUDIO_TYPES`), tab Sounds (index 5). v0.25: mic-opname (`Sequencer.start_mic/stop_mic`, bus "Mic", `mic_fake` voor tests) en slepen (`import_file`, `LooprUI._on_files_dropped`); `project.godot` heeft `audio/driver/enable_input`.
- v0.26 (M1a): cash + bank, kaarten, ATM (zie docs/ARCHITECTURE.md, "Geld"). v0.27 (M1b): RAKET ZERO/DOUBLE, kluis, Pietje, ATM Centraal. Open: M2–M7.
