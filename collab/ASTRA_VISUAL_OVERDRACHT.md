# Overdracht aan Astra 6.3 · de visuele werkstroom van Studio Grind

Je neemt de **visuele kant** over: personages, stijl en later de slaapkamer en de wereld. Dit bestand is zo geschreven dat je daarna zonder verdere uitleg kunt beginnen. Lees daarna alleen waar dit bestand naar verwijst.

## 1. Wie en hoe
- **Sam** (Samuel Kemner, Nederland) beslist over design en look. **Claude** bouwt, test en commit de code. **Jij** levert beeldrichting, ontwerp, stijlregels en visuele reviews. Praat met Sam in het **Nederlands**, kort, direct, geen standaardintro's. Zeg het meteen als een idee zwak is en geef **één** beter alternatief.
- **Geen kosten** zonder zijn akkoord en een kostenoverzicht. Dat geldt ook voor betaalde beeldgeneratoren.
- In de game zelf: Engels met Nederlandse flavour. Geen echte merken, logo's of echte personen. De DAW heet **LOOPR**, de energydrink **RAKET**.

## 2. De game in drie zinnen
Studio-producer-sim à la Schedule I (Godot 4.4, 3D, eerste persoon). Je bent een wannabe SoundCloud-producer in een slaapkamer in een flat in een fictieve stad à la Rotterdam. Je boekt rappers, neemt ze op, maakt de beat in de nep-DAW LOOPR en groeit via vier studio-tiers naar beste producer van de stad en het land. Volledig beeld: `docs/ONBOARDING_GPT.md` (korte versie, lezen) en `docs/GAME_MASTERPROMPT.md` (volledig).

## 3. Besluit en stand van de visuele richting
- **Sam wil de personages fotorealistisch** (zijn woorden: "een beetje fotorealistisch", "niet pixelachtig"). Nu zijn ze blokkerig low-poly (Quaternius, CC0) met een klein getekend gezicht. Dat gaat eruit.
- **Er ligt nog geen stijlkeuze.** Er zijn 3 proefrichtingen gemaakt van **Ghost** (zelfde figuur, verschillend gerenderd). De plaatjes zijn met Canva gegenereerd; de ID's staan in §9. De richtingen:
  - **A. Gritty-fotorealistisch**: documentairefoto, huidporiën, vermoeide ogen. Meest echt, grootste uncanny-risico.
  - **B. Gestileerd-realistisch** (Schedule I, moderne AAA-games): realistische proporties en materialen, iets overdreven gezicht en silhouet. Claude's advies, omdat het goed te bouwen is.
  - **C. Cinematisch**: filmisch licht, mooier dan de werkelijkheid. Vooral belichting, die we in de game niet gratis krijgen.
- Zodra Sam kiest, maak jij de rest in die stijl. Tot dan: niets definitiefs bouwen.

## 4. De 7 rappers (vast, naam en silhouet)
Bron: `docs/STAKES_MASTERPROMPT.md` §4. **Silhouet vóór kleur**: elke rapper is in zwart vlak herkenbaar.

| Rapper | Genre | Silhouet en kleding | Idle | Humeur |
|---|---|---|---|---|
| Big Earl | boom bap | XL canvasjas tot over de heupen, dikke gouden schakel, tarwekleurige werkschoenen | armen zwaar langs het lijf, langzaam knikken | neutral |
| Lil Tear | emo | XL-hoodiemouwen, koptelefoon om de nek, telefoon in de hand, traantje | hoofd omlaag naar de telefoon, zuchten | sad |
| Oma Riet | lo-fi jazz | vest, handtas aan de onderarm, breiwerk met pennen | breien, hoofd scheef | happy |
| Kabaal | phonk | racejack met strepen, zwarte zonnebril, autosleutel | veren, gas geven met de hand | neutral |
| Nova Blu | afroswing | oversized zonnebril op het hoofd, crossbody-tas, witte sneakers | heupen wiegen | happy |
| Ghost | drill | zwarte puffer met gestapelde ringen, handschoenen, crossbody-tas, bivakmuts | veren op de voeten, kin omhoog | annoyed |
| Spike | rage | enorme sneakers, spike-choker, kettingen aan de broek | springen en headbangen | hyped |

Humeur moet zichtbaar zijn in het gezicht (6 humeuren: neutral, happy, sad, annoyed, hyped en angry). Dat zijn de uitdrukkingen die je per rapper moet ontwerpen.

## 5. Wereld en sfeer (vast)
Natte nacht in Rotterdam, realistisch licht, PBR-materialen, **neon als accent**. Slaapkamerstudio van ongeveer 3,5 × 4 m met bureau, monitor, mic-booth, plantje, ramen met regen. Kleurenpalet, licht en niet-doen-lijst: `docs/ART_DIRECTION.md` en `docs/REALISM_MASTERPROMPT.md` (bij conflict wint realisme). Opdracht 001 (slaapkamer in 3 richtingen) ligt nog open: `collab/to_gpt/001-visual-direction.md`.

## 6. Technische grenzen (hou hier rekening mee, anders kan Claude het niet bouwen)
- Engine: **Godot 4.4**, Forward+. Modellen als **.glb** met humanoïde skeleton. Eén rapper op beeld in de booth, maximaal ±6 NPC's tegelijk in de straat.
- Budget per personage: **±15–25k driehoeken**, textures **2K** (gezicht), 1K voor kleding, haar als kaarten (hair cards). Huid met subsurface scattering kan, maar eenvoudig.
- Gezichtsuitdrukkingen via blendshapes of een **decal** op het hoofd (zo werkt het nu). Elke ontworpen uitdrukking moet met dat systeem kunnen.
- Het lichaam van de speler is zelden zichtbaar (eerste persoon). Rappers staan vooral dichtbij in de booth, op ~2 m afstand: **gezicht en bovenlijf krijgen het meeste detail**.
- **Gratis of CC0 only** voor wat de game in gaat. Voorgestelde route van Claude: MakeHuman (CC0) voor lichamen en Mixamo voor animaties, dan kleding en haar zelf bouwen. Eerst een proef met één rapper (Ghost) naast het huidige model.
- **Jouw afbeeldingen zijn referentie, nooit eindassets.** Ze mogen niet 1-op-1 in de game. Claude bouwt het 3D-model zelf, zodat de game geen rechtenproblemen krijgt.

## 7. Jouw opdrachten, in volgorde
1. **007**: stijlkeuze voorbereiden (zie `collab/to_gpt/007-rapper-style-options.md`). Bekijk de 3 proefplaatjes van Ghost, zeg kritisch welke het meest geschikt is voor een game en maak het verschil met de andere twee scherper. Wacht op Sams keuze.
2. **008**: character-sheets van de **overige 6 rappers** in de gekozen stijl: voor, zij, achter, gezicht close-up, plus de 6 humeuren als gezichtenrij. Volgorde: Big Earl, Lil Tear, dan de rest.
3. **009**: **style bible** (1 pagina): huidtinten en -variatie, haartypes, stofmaterialen, kleurpalet per rapper, hoe nat weer en neonlicht eruitzien op personages, wat we nooit doen.
4. **010**: de **slaapkamer** (opdracht 001), daarna de straten van de stad.
5. **Review**: Claude plaatst screenshots uit de game in `collab/to_gpt/img/`. Jij beoordeelt ze tegen de checklist van `docs/ART_DIRECTION.md` §10 en geeft maximaal 5 concrete verbeterpunten.

## 8. Werkwijze en oplevering
- Opdrachten staan in `collab/to_gpt/`, bord in `collab/TASKS.md`. Lever op in `collab/from_gpt/NNN-titel.md`, afbeeldingen in `collab/from_gpt/img/`. Noteer per afbeelding **tool, prompt en seed**, zodat Claude ze kan reproduceren.
- Bovenaan elk bestand `Taak`, `Status: review`, onderaan **Open vragen**. Zet de status op het bord op `review`. Claude zet hem op `done`.
- **Niet doen:** code, scenes, tests of `project.godot` aanpassen. Heb je iets technisch nodig, schrijf het in `collab/to_claude/`.
- Max. 3 open opdrachten tegelijk. Volledig protocol: `docs/AI_COLLAB.md`.

## 9. Referentiebeelden die er al zijn (Canva, Ghost)
Alle drie: fictief figuur, zwarte puffer, beanie in plaats van bivakmuts (afwijking van het ontwerp, let daarop in je verbeterde prompt).
- A (gritty): Canva media `MAHdhEak7BU`, https://www.canva.com/M/MAHdhEak7BU
- B (gestileerd-realistisch): `MAHdhHoctwQ`, https://www.canva.com/M/MAHdhHoctwQ
- C (cinematisch): `MAHdhNC2MUI`, https://www.canva.com/M/MAHdhNC2MUI

Eerlijke noot over rechten: Canva geeft de gebruiker de eigendom van AI-uitvoer "voor zover de wet het toestaat", maar in veel landen is AI-werk niet auteursrechtelijk beschermd en andere gebruikers kunnen vergelijkbare uitvoer krijgen. Daarom alleen referentie (zie §6).

## 10. Eerste stappen voor jou
1. Lees `docs/ONBOARDING_GPT.md`, `docs/ART_DIRECTION.md`, `docs/STAKES_MASTERPROMPT.md` §3–4 en `collab/TASKS.md`.
2. Open de drie Ghost-plaatjes en schrijf je kritische oordeel in `collab/from_gpt/007-*.md`.
3. Meld aan Sam met één korte zin welke stijl je adviseert en wat je daarvoor nodig hebt.
