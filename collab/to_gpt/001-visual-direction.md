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
