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
