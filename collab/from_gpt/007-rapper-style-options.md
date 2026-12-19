Taak: 007 · Status: review

# Ghost en de keuze voor stijl B

**Sam heeft stijl B bevestigd voor de visuele uitwerking.** Gebruik herkenbare menselijke proporties, materiaalverschillen en leesbare ogen. Begin met Ghost op twee meter van de speler. Laat de richting eerst werken in het bestaande studiolicht, ook bij draaien en knipperen.

![Ghost in stijl B](img/Ghost.jpg)

[Eerste zes vervolgsheets](008-character-sheets.md) · [Nachtshift](001-visual-direction.md) · [Bronnen en prompts](beeldprompts.md)

## Beoordeling van de drie oorspronkelijke proeven

De eerste beoordeling berustte op beschrijvingen. In de vervolgronde waren de drie Canva-miniaturen van 200 × 133 te beoordelen. A oogt het meest alledaags, B heeft de krachtigste jascontour en wenkbrauwen, C leunt sterk op de cyaanrand. Op dit formaat blijven huiddetail en beweging onbeoordeeld. De oorspronkelijke beanie wijkt af van het ontwerp. Gebruik in 3D de bivakmuts met vrije oogzone.

| Richting | Rendering in de game | Laadtijd / budget | Risico in beweging |
|---|---|---|---|
| A · [Gritty-fotorealistisch](https://www.canva.com/M/MAHdhEak7BU) | Haal het documentaire gevoel uit matte stof, subtiele huidvariatie en draagsporen; laat poreusdetail geen vereiste zijn. | Niet inherent trager bij hetzelfde budget; zwaardere textures of extra materialen pas toevoegen als het verschil op booth-afstand zichtbaar is. | Hoogste uncanny-risico: een fotografisch gezicht verraadt stijve ogen, blik en knipperen sneller. |
| B · [Gestileerd-realistisch](https://www.canva.com/M/MAHdhHoctwQ) | Houd menselijke proporties en geloofwaardige materialen; vergroot alleen de kenmerken die het karakter en humeur beter leesbaar maken. Geen blokhoofd of stripogen. | Richt op ±15–25k driehoeken, 2K gezicht en 1K kleding; meet laadtijd en frametime pas in de proef. | Beste marge: oogzone, lichte kinhoek en schouderhouding dragen de emotie zonder poriën of grote vervorming. |
| C · [Cinematisch](https://www.canva.com/M/MAHdhNC2MUI) | Bruikbaar voor een trailer; mooi tegenlicht maakt een zwak model nog niet overtuigend onder gewoon studiolicht. | Dezelfde assets hoeven niet trager te laden; extra dynamische lampen of post-effects kunnen wel frametime kosten. | Een zorgvuldig belicht stilstaand beeld verbergt makkelijker een vlakke blik of stijve idle; dit valt op zodra de speler beweegt. |

De keuze is gemaakt vóór de volledige reeks van negen varianten uit de eerste briefing. Big Earl en Lil Tear zijn daardoor direct in B uitgewerkt. Hun A- en C-varianten zijn niet gemaakt.

## Bewijs in de booth

**Kernmoment.** Ghost luistert mee en veert licht op zijn voeten. De slecht beoordeelde take eindigt. Hij stopt met veren, trekt de riem van zijn tas even strak, laat zijn kin zakken en kijkt je recht aan. Je weet dat je nog één kans hebt. De kijker die alleen een stille clip ziet, moet dit ook begrijpen.

| Onderdeel | Wat ik zou uitvoeren | Hoe we beoordelen |
|---|---|---|
| Spanning | Eerst beweegt alleen zijn blik. Binnen circa 0,25 s stopt het veren. De hand volgt iets later. Houd de blik ongeveer een halve seconde vast. | Toon wachtstand en waarschuwing zonder HUD, in willekeurige volgorde. Richtwaarde is vier van vijf proefspelers die de laatste kans herkennen. |
| Herstel | Bij een goede volgende take ontspant zijn hand. De eerste knik valt op de volgende tel. Een korte glimlach zie je aan zijn onderoogleden. | Geen ingebrande frons, geen knip door de riem, geen stilstaand lijf onder een enthousiast gezicht. |
| Herkenning | Smalle muts, opstaande kraag, vier brede jasbanen en een kleine oranje ritstrekker. | Op 320 × 180 moet hij als zwart vlak van Big Earl te onderscheiden zijn. De ritstrekker mag daarbij wegvallen. |
| Rendement | Vergelijk een variant met alleen lamp, raamvulling en lokaal contactlicht met de huidige versie. Cluster kleine vaste objecten per materiaal en zichtbare zone als de meting dat rechtvaardigt. | Vergelijk tijd per frame en herkenbaarheid. Haal een ingreep weg als hij geen aantoonbaar voordeel oplevert. |

**Wat al bestaat.** In `scripts/session.gd` start Ghost volgens de rapperdata met twee kansen vóór bonussen. Een beoordeling vanaf vier sterren geeft vijf seconden enthousiasme. Drie sterren geeft neutraal. Een lagere score geeft irritatie. Bij maximaal één resterende take en een beste samengestelde score van maximaal twee wordt hij boos. Bij nul kansen en diezelfde lage beste score vertrekt hij. Een eerdere goede take verhindert dus dat een latere misser automatisch tot vertrek leidt. De preview speelt geselecteerde situaties na. Score, opnames en mix worden daar niet berekend.

**Wat nieuw is.** De beweging van de hand, de timing van de blik, het verplaatsen van het gewicht en het vereenvoudigen van de verlichting zijn voorstellen. De reeds aanwezige interacties, dialoog en uitbetalingen blijven behouden.

![Regie voor de laatste take](img/LastTake.jpg)

## Open vragen

Blijven neutral, annoyed en angry leesbaar tijdens een draai in het koele raamlicht? Aan welke kant moet de gesp zichtbaar blijven als Ghost zijn tas aantrekt?

## Aannames

De zwarte puffer en de diagonale band blijven. Gebruik de anatomische rechterschouder als anker, ook als een afbeelding gespiegeld is. Alle prestatiegetallen zijn streefwaarden. De definitieve beoordeling volgt op een Godot-opname.
