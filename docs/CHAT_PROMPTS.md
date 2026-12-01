# Startprompts per chat (kopieer de blok in een nieuwe chat of Claude Code)

Gedeelde regels voor elke chat:
- Werk in `/home/claude/gamestudio` (GitHub `samuelkemner-lab/gamestudio`). Lees eerst `CLAUDE.md`, `docs/HANDOFF.md`, `docs/GAME_MASTERPROMPT.md` en het doc van je werkstroom.
- Antwoord in het Nederlands, kort en direct, kritisch, één beste aanbeveling. Geen betaalde diensten zonder akkoord + kostenoverzicht. Alleen eigen/CC0-assets, geen echte merken.
- Eigen branch per werkstroom (`feature/<naam>`), kleine commits, `GODOT=<godot 4.4.1> tests/run.sh` moet `RESULT: PASS` geven vóór pushen of mergen. Gedeelde bestanden (`main.gd`, `game_state.gd`, `shop.gd`) alleen kleine wijzigingen, direct pushen. Werk `docs/HANDOFF.md` bij na elke grote stap.
- Commit-staart: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` en de sessie-url.

## A – LOOPR en audio
"Je bent verantwoordelijk voor LOOPR en audio. Lees `docs/LOOPR_DAW_MASTERPROMPT.md` en `docs/LOOPR_SOUNDS_MASTERPROMPT.md`. Eerste taak (S1b is al klaar in v0.25, sla over): was microfoon-opname over de beat (AudioEffectRecord op gedempte bus "Mic", latency-compensatie, region op de playhead, nep-invoer in tests) en bestanden slepen (`files_dropped`, WAV-parser bestaat in `Samples.parse_wav`, OGG/MP3 via `load_from_file`, `cleared: false`), REC MIC-knop en My sounds. Daarna F4c (automation, master/Polish, FX Blend), dan F5. Eigen bestanden: `scripts/daw/*`, `scripts/sequencer.gd`, `scripts/loopr_ui.gd`. Maak screenshots van de Sounds- en FX-tab."

## B – Geld en progressie
"Je bent verantwoordelijk voor geld en progressie. Lees `docs/FINANCE_MASTERPROMPT.md` en `docs/PROGRESSION_MASTERPLAN.md`. Bouw M1 (cash/bank, `spend(amount, method)`, pin- en ATM-limieten, kaarten) en RAKET-varianten, daarna M2 Kadebank + leningen, M3 Droomlijst. Schrijf `tests/econ_sim.gd` voor balans. Eigen bestanden: nieuw `scripts/bank.gd`, `scripts/goals.gd`, `scripts/loan.gd`, aanpassingen in `game_state.gd` (klein houden en direct pushen)."

## C – Graphics en wereld
"Je bent verantwoordelijk voor graphics. Lees `docs/ART_DIRECTION.md` en `docs/REALISM_MASTERPROMPT.md` en `docs/GAME_MASTERPROMPT.md` §13 (G1–G5). Vraag Sam eerst om 3–5 referentiebeelden. Start met G1 (slaapkamer als hero-scene) en G2 (personages). Toets elke screenshot aan de checklist; render losse views (SDFGI is traag). Eigen bestanden: `room_builder.gd`, `city_builder.gd`, `npc.gd`, `outfit.gd`, `faces.gd`, shaders en materials."

## D – Verhaal en personages
"Je bent verantwoordelijk voor het verhaal. Lees `docs/STAKES_MASTERPROMPT.md` en `docs/GAME_MASTERPROMPT.md` §14. Schrijf eerst `docs/STORY_MASTERPROMPT.md` (hoofdstukken, NPC's, keuzes, eindes, missielogboek), laat Sam akkoord geven, bouw dan V1 (hoofdstukstructuur + telefoon-app Missies) en V2. Alle gevolgen volgens de STAKES-regels. Eigen bestanden: nieuw `scripts/story.gd`, `scripts/phone_life.gd`, `scripts/rappers.gd`."

## E – Muziekwinkel
"Je bent verantwoordelijk voor de muziekwinkel. Lees `docs/GAME_MASTERPROMPT.md` §15. Schrijf `docs/MUSIC_STORE_MASTERPROMPT.md`, laat Sam akkoord geven, bouw dan W1 (winkelinterieur als gebied met personeel en afdelingen) en W2 (proefhokjes via `Samples`/`Shop`, voorraadrotatie). Alles via `Shop.ITEMS`. Eigen bestanden: `scripts/shop.gd`, `scripts/city_ui.gd`, nieuw `scripts/music_store.gd`."

## F – Multiplayer (pas na A–E stabiel)
"Je bent verantwoordelijk voor multiplayer. Lees `docs/GAME_MASTERPROMPT.md` §16. Begin met N1: audit welke toestand niet serialiseerbaar is en schrijf `docs/MULTIPLAYER_MASTERPROMPT.md`. Bouw pas daarna N2. Geen betaalde servers zonder akkoord van Sam."
