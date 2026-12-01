# LOOPR Sounds, opnemen en vrijheid (masterprompt)

Status: ontwerp ✅ · S1a (bibliotheek, Sounds-spoor, tab, packs) ✅ · S1b (mic-opname + slepen) ✅ (v0.25) · S2 (Freedom) ✅

## Doel
1. **Gebruiksvriendelijk** (BandLab-gevoel): een Sounds-tab waar je alles hoort, aanklikt en op de tijdlijn zet. Geen handleiding nodig.
2. **Eigen geluid**: opnemen met je microfoon, bestanden slepen, ingebouwde packs kopen met in-game geld.
3. **Vrijheid met prijskaartje**: alles mag, ook onzin. Onzin kost sessiepunten of cred, maar kan **viral** gaan. Grappige fouten = clipmateriaal. Nooit game over.

## Onderdelen
- **Audiospoor "Sounds"** (5e spoor, naast Beat/Keys/808/Vocal): regions verwijzen naar een sample-id. Zelfde region-bewerkingen als andere sporen (slepen, trimmen, splitsen, loopen, dupliceren, mute).
- **Sample-bibliotheek**: `scripts/daw/samples.gd` (Samples, statisch). Bronnen: `builtin` (in code gegenereerd), `mic` (eigen opname), `import` (bestand). Opslag opnames/imports: `user://samples/<id>.wav`; project houdt metadata (`samples`: id, naam, bron, duur, cleared).
- **Ingebouwde sounds** (code, geen licentieproblemen): categorieën Basis (riser, impact, vinyl-crackle, tape-stop, reverse-cymbal), Meme (airhorn, "wow"-sweep, sad-trombone, vine-boom, dial-up-ruis, kat-miauw-synth, auto-toeter), Straat (sirene, tramtrambel, regen, menigte, deurbel). Basis gratis; Meme en Straat zijn packs (`sound_meme` €40, `sound_street` €40).
- **Opnemen**: knop REC MIC in de Sounds-tab. `AudioEffectRecord` op een gedempte bus "Mic". Overdub over de beat heen; opname landt als region op de playhead (met latency-compensatie). Zonder microfoon (headless/tests): nep-invoer.
- **Slepen**: `files_dropped` → WAV (eigen parser, mono 22050), OGG/MP3 afspelen via `load_from_file` zonder peaks. Geïmporteerd = `cleared: false`.
- **Sounds-tab** (dock): lijst per categorie, ▶ preview, "+ Add at playhead", REC MIC, import-hint, wis eigen sample.

## Freedom-module (S2) – `scripts/daw/freedom.gd` (puur statisch)
Wordt aangeroepen in `Session.finish()` voordat sterren/beloning vastliggen.
- **Meme/chaos-sounds op de vocal-maten** kosten punten per rapper-tolerantie (`tolerance` in rapperdata, standaard 1.0). Cap −20 punten.
- **Eigen microfoon boven de rapper** (jouw lead over zijn vocal): bond/REP-straf tenzij de rapper het toestaat.
- **Ongeclearde import**: kans op takedown (boete €50–150, REP-verlies, WAVR-mail). Nooit game over.
- **Viral** (±20% bij chaos): streams ×2,5 drie nachten, +Street Cred, WAVR-melding "Your track is trending for the wrong reasons". Dus grappig loont met variantie.
- Samenvatting `freedom` in het resultaatscherm met één grappige regel per effect.

## Bouwvolgorde
- S1a: Samples + ingebouwde sounds + Audio-spoor + afspelen + Sounds-tab + packs. Tests.
- S1b: opnemen (mic) + slepen/importeren.
- S2: Freedom + tests + resultaatregels.
- Daarna: screenshot van Sounds-tab en FX-tab.
