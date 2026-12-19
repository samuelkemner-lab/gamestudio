Taak: 001 · Status: review

# Nachtshift · Slaapkamer boven de kade

**Kies de indeling van Kade met het werklicht van Eerste sessie.** Dit samengestelde beeld is de basis voor de eerste 3D-proef. De monitor, de hand bij de toetsen en de blik van de artiest hebben voorrang boven neon en reflecties.

![Voorkeursbeeld voor de studio](img/Studio.jpg)

[Interactieve proef](Studio-Grind-Nachtshift.html) · [Beeldprompts en bronnen](beeldprompts.md) · [Uitwerking en rechten](Studio-Grind-Nachtshift.md) · [Overdracht aan Claude](../to_claude/001-nachtshift.md)

## De drie eerdere richtingen

| [Eerste sessie](img/Booth.jpg) | [Kade](img/Kade.jpg) | [Laatste tram](img/Ochtend.jpg) |
|---|---|---|
| ![Eerste sessie](img/Booth.jpg) | ![Kade](img/Kade.jpg) | ![Laatste tram](img/Ochtend.jpg) |
| Intieme interieurfotografie. De lamp volgt de aantekeningen van een producer die nog lang doorwerkt. Een koel raam scheidt de hoek van het bed. | Natte havenfotografie. Volg vanaf de deur de afdrukken van werkschoenen naar het scherm. Koude kadeverlichting valt rechts op het hout. | Ochtendlicht na een nacht doorhalen. Dozen en verbleekte posters vangen het bleke licht. Laat de laatste regendruppels op het glas staan. |

**Kies Kade als ruimtelijke basis met het warme werklicht van de eerste sessie.** De heldere kijklijn vanaf de deur en het raam rechts passen bij de game. Bij de eerste sessie zie je beter wie er woont. Gebruik daarvoor de tape, de aantekeningen en de oude lamp. De ochtendvariant geeft een mogelijk einde van de nacht. De lichte wand en de andere meubels zijn een alternatieve inrichting, geen plotselinge verandering tijdens het spelen.

De briefing noemt 3,5 × 4 m. In `scripts/room_builder.gd` staan de binnenzijden van de wanden rond x ±2,1 en z ±2,6 m. Behoud die circa 4,2 × 5,2 m met 2,6 m plafond. Bureau op (−0,70 / −2,20), werkblad 77 cm hoog, microfoonzone (1,45 / −1,85), artiest (1,40 / −2,20), bed (1,56 / 1,60), raam rechts bij z −1,30 tot 0,10. Houd de route vanaf de deur bij (−1,20 / 2,20) via het midden vrij. De matras staat tegen de achterwand. De halfgesloten booth uit de sfeerbeelden vraagt een aparte controle op botsingen. Het eerste beeld met het raam achter de monitor dient alleen als sfeerreferentie.

| Proef | Licht en kleuren | Vlakken en slijtage | Bouwlast |
|---|---|---|---|
| Eerste sessie | Bureau 2900 K #FFB070, raam #6F8CFF, scherm #A78BFA, rand #B05CFF | Muur #443947 ruwheid 0,92, vloer #4A3428 0,65, bureau #704931 0,53, gordijn #49445A 0,92. Lichte kringen en schuifsporen. | Middel. Beperk de hoeveelheid unieke kleine voorwerpen. |
| Kade | Lamp 3000 K #FFBB82, raam #7898BC, scherm #B2A4E8, straat #FFA04A | Muur #222D40 0,9, vloer #42332C 0,62, bureau #5E4232 0,6, gordijn #2B3D55 0,94. Voetafdrukken alleen na regen. | Middel tot hoog als regenschaduwen echt meebewegen. Begin met één zwak masker. |
| Laatste tram | Lamp 2700 K #FFB45F, ochtend #CFDCEA, scherm #BAAAF2, lucht #E9AA91 | Muur #BBA384 0,9, vloer #81644A 0,72, bureau #BA8C5D 0,63, gordijn #777476 0,95. Gaatjes van oude posters. | Laag als kleurproef. Andere meubels en wanden maken dit een aparte variant. |

**Vijftien gedeelde objecten** — monitor met live LOOPR, twee luidsprekers als set, MIDI-klavier, audio-interface, hoofdtelefoon, lamp, RAKET, geschreven lijst, stoel, microfoon met popfilter, matras, schuimpanelen, kleed, plant en bed. Persoonlijke details per proef staan hieronder. Voeg ze alleen toe op plekken waar ze een verhaal vertellen.

| Plek of moment | Details met een functie |
|---|---|
| Eerste sessie | De zilveren slijtrand rond de volumeknop verklapt waar de hand grijpt. Potlood en doorgehaalde regels tonen mislukte takes. Het blik staat in een oude kring. Een kabel verdwijnt onder een strook tape. Het papier toont secties van een nummer en mag de echte resterende pogingen niet tegenspreken. |
| Kade | Natte jas bij de deur, reflectievest erachter, miniatuurschip, polaroid van een havenkraan, voetafdrukken tot het kleed. Laat een afdruk wegvallen zodra de volgende droog is. De vensterbank blijft donkerder dan LOOPR. |
| Laatste tram | Stekjes in jampotten, verhuisdoos met kabels, vierkant van een verdwenen poster, koffiebeker, platenkrat en pizzadoos. Het eerste ochtendlicht laat zien hoe lang de sessie duurde. |
| Opname | Koppel ON AIR aan de echte opname. Bij wachtstand uit, bij aftellen een cijfer in LOOPR, bij opname een vast punt plus REC en bij beoordeling terug naar uit. Laat het bord uit in de twee lege-kamerproeven zodra er gebouwd wordt. |
| Geen geld of beslag | Laat een afdruk in het stof, lege kabelklem of lichtere plek op de muur achter als een gekocht voorwerp verdwijnt. Verwijder bijbehorende gloed, schaduw en interactie. |
| Zuidkade | Warme snackbar De Hoek, fietsen met krat, tram 4, kapotgeplakte flyer en onderbroken glans op klinkers. Onder de luifel is het droger. De fictieve brug krijgt bij uitwerking een eigen profiel. Houd de voordeur vrij. |

**Groei.** Verhuis één herkenbaar voorwerp mee. In de slaapkamer houdt tape de lamp bij elkaar. In het grotere huis krijgt hij een eigen hoek naast een tweede stoel. In de echte studio staat hij achter het glas bij de talkbackknop. In de topstudio verlicht hij de eerste handgeschreven tracklijst naast de grote console. Bewaak de vier bestaande tiers. Het object blijft klein genoeg om te ontdekken.

## Open vragen

Hoeveel van de vloer blijft zichtbaar vanaf de deur? Kan de lamp bij een draaiende stoel buiten de kijklijn naar de microfoon blijven?

## Aannames

Behoud de werkelijke kamerafmetingen uit de huidige bron. De drie beelden onderzoeken kleur, contrast en gebruikssporen. De vaste geometrie van de game is leidend.
