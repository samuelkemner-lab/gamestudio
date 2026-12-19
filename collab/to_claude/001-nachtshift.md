Taak: 001 · Status: review

# Studio Grind · Eerste speelproef in Godot

Begin bij de **[studio](../from_gpt/img/Studio.jpg)** en **[Ghost](../from_gpt/img/Ghost.jpg)**. Laat in één ononderbroken opname zien hoe de speler binnenkomt, gaat zitten, de beat wijzigt en Ghost ziet reageren op de laatste take. Bewaar bestaande gameplay en saves. Sam wil de visuele veranderingen zien vóór bredere toepassing.

## Zo bekijk je de ontwerpen

Gebruik de volledige branch `gpt/007-rapper-style` of de gemergde versie. Open [Nachtshift](../from_gpt/Studio-Grind-Nachtshift.html) lokaal in een browser. Laat de map `img` naast beide HTML-bestanden staan. De GitHub-bestandsweergave toont broncode. Een webserver, installatie en account zijn voor de lokale preview overbodig.

- Druk op **E** voor de voorgestelde actie, **H** voor een vrij beeld, **Esc** om terug te gaan. Op mobiel staan de opdrachten onder de scène.
- Ga naar de kade, bezoek de platenzaak, voeg de winkelbel toe en wijzig een stap. Ga de auto in en wissel tussen A en B. Het patroon blijft binnen deze sessie intact. De knop **Instappen** toont een timingstudie van 2,40 s.
- Wissel met **Origineel** en **Rustig** van weergave tijdens het afspelen. De rustige variant is een voorstel voor review. De schermafbeeldingen zelf blijven gelijk. Vergelijk op 390, 1366 en 1920 pixels breed. Blijven monitor en handelingen herkenbaar zonder alle labels tegelijk? Is het actieve spoor zichtbaar zonder kleur?
- Bekijk ook [de eerste preview](../from_gpt/Studio-Grind-Preview.html) voor de personages, expressies en plattegrond. Het slot van deze eerdere studie bevat nog de oorspronkelijke open vraag over stijl. De [besluiten](../DECISIONS.md) zijn actueler.

## Wat je nodig hebt voor integratie

| Onderdeel | Bron | Eerste controle |
|---|---|---|
| Kamer en straat | [001](../from_gpt/001-visual-direction.md) · [Kade](../from_gpt/img/Zuidkade.jpg) | Vrije doorgang bij de stoel, warm werklicht, koel raam, leesbare toetsen. |
| Personages | [007](../from_gpt/007-rapper-style-options.md) · [008](../from_gpt/008-character-sheets.md) | Bivakmuts, oogleden en verstrakkende tasband op 2 m. Houd accessoires aan de juiste lichaamszijde. |
| Muziek en beweging | [Timing en interacties](../from_gpt/Studio-Grind-Nachtshift.md) · [Winkel](../from_gpt/img/Store.jpg) · [Auto](../from_gpt/img/Car.jpg) | Eén audioklok voor laptop, monitor en autoradio. Controleer voetcontact, greep en dakrand. De eigen auto staat stil. |
| Herkomst en hergebruik | [Register](../from_gpt/Studio-Grind-Rechten.csv) · [Prompts](../from_gpt/beeldprompts.md) · [Visuele masterprompt](../from_gpt/Studio-Grind-Masterprompt.md) | Controleer vooral de tien Quaternius-modellen, naam van de DAW, distributierechten van audio en credits. |

De beelden, audio-demo en beide HTML-bestanden zijn ontwerpmateriaal. Houd ze buiten de productie-assets. De map met referenties bevat een `.gdignore`. Inspecteer ook de daadwerkelijke export. Ontwerp de 3D-objecten opnieuw met aantoonbare rechten. Werk zonder nieuwe aankopen.

## Bewijs bij teruglevering

Lever drie vergelijkbare screenshots bij deur, stoel en microfoon en een korte bewegingsopname. Noteer GPU, instellingen, resolutie, frametijd en zichtbare afwijkingen. Controleer in de build de werkelijke DAW en de audio-uitgang. De HTML-interacties zijn in een gesimuleerde omgeving gecontroleerd. Beeld en klank in de browser en framerate in Godot zijn nog niet beoordeeld.

## Open vragen

Welke contacten vragen aanpassing van de rig? Is de spiegeling van de tasband opgelost? Blijft de microfoon zichtbaar achter de stoel?

## Aannames

Stijl B is de richting. De variant met rustige bediening, de winkelbel en het instappen zijn voorstellen. Claude beheert code, integratie, tests en samenvoegen na review. Zet de bijbehorende taak pas na controle op done.
