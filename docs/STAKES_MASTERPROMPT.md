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
