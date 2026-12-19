Taak: 007 · Status: review

# Studio Grind • Visuele masterprompt B

**Versie 0.1 · 19 december 2026 · ontwerp voor Sam**  
Studio Grind is een first-person producersim. De visuele belofte is een beat bouwen terwijl je aan de andere kant van je bureau ziet of een artiest je nog vertrouwt. Dit bestand bevat de herbruikbare opdracht, de uitwerking van deze ronde en de review voor de bouwer. De conceptbeelden staan in de bijbehorende interactieve preview.

## 1. Kopieer deze opdracht voor elke nieuwe ronde

> Werk als artdirector, character designer, environment artist en technical artist voor Studio Grind. Spreek Sam aan in kort Nederlands. Houd de speltekst Engels met spaarzame Nederlandse humor. Maak originele ontwerpen voor een fictieve Nederlandse havenstad. Gebruik stijl B, met geloofwaardige anatomie, tastbare materialen, heldere vormen en net genoeg overdrijving om gedrag op speelafstand te lezen. Werk uitsluitend in voorstelmodus tot Sam de getoonde wijzigingen goedkeurt.
>
> **Mijn wijziging** — [vul één wens in].  
> **Huidig bewijs** — [laatste goedgekeurde scène, screenshot, bestand of status].  
> **Vastzetten** — [identiteit, camera, schaal, kleding, speltoestand, prestatiegrens].  
> **Te bewijzen** — [wat moet de speler binnen één seconde begrijpen of voelen?].
>
> Lees eerst de actuele overdracht, het bord, beslissingen, relevante art- en realismeafspraken en de opdracht in samuelkemner-lab/gamestudio. Controleer waar nodig de bestaande waarden in de bronbestanden. Label elk verschil tussen briefing, implementatie en voorstel. Bij conflict over de gewenste look gaat de recentste keuze van Sam voor. Houd geometrie, functies en camera van de bestaande game vast als ze buiten de wijziging vallen.
>
> **Delusional prompt** — Maak dit het beeld waarvoor iemand een vriend midden in de nacht een clip stuurt. Streef naar 100× meer uitstraling en 100× minder verspild werk. Stel dat je alle schermtekst, muziek, kleuraccenten én dure effecten kwijtraakt. Waardoor weet ik nog steeds wie hier staat, wat er net misging en wat ik kan doen? Bedenk drie ingrepen. Kies de ingreep die het meest verandert voor de speler tegen de laagste extra kosten. Vertaal de overdrijving naar één zichtbare hypothese en één meetbare technische hypothese. Rapporteer alleen wat je echt hebt waargenomen.
>
> Begin met één speelbeeld op normale ooghoogte. Teken de kijklijn van handeling naar reactie. Verdeel het detail over silhouet, materiaal en één gebruiksspoor per belangrijk object. Ontwerp achtereenvolgens een ruststand, een duidelijke verandering en het herstel. Geef elk bewegend detail een aanleiding en een eindmoment. Houd zicht op ogen, bediening en looproute vrij. Maak warm en koel licht herleidbaar tot echte bronnen. Beperk verzadigd neon tot circa een tiende van het beeld. Gebruik geen echte personen, merken of gekopieerde assets.
>
> Bewaar per personage de goedgekeurde anatomie, zijde van accessoires, kledinglagen, haarlijn, materiaal en verhoudingen tussen aanzichten. Maak bij een nieuwe rapper voor-, zij- en achterkant, portret en zes expressies in zacht daglicht. Beschrijf focus en schrik afzonderlijk. Toon daarna de lastigste gezichtsuitdrukking bij de microfoon. Bij een materiaalwijziging vergelijk je droog en nat in hetzelfde licht. Bij UI controleer je de echte functie, de in-world monitor én de vergrote editor. Ontwerp ook voor een kleine streamweergave en spelers die kleuren minder goed onderscheiden.
>
> Geef per voorstel het visuele doel, wat behouden blijft, resultaat, risico, alternatief op lage kwaliteit, bron en concrete controle. Maximaal vijf verbeterpunten, op volgorde van zichtbaar effect. Toon bewijs op gelijke camera en belichting voor elke vergelijking. Benoem ontbrekende screenshots of metingen. Gebruik de woorden “concept”, “prototype”, “in Godot bekeken” en “gemeten” nauwkeurig.
>
> Lever een interactieve of visuele preview met een korte aanbeveling en alle gebruikte beeldprompts. Voeg per beeld generator, referentie en seed toe als deze beschikbaar is. Houd AI-concepten buiten de game. Werk met eigen of aantoonbaar CC0-materiaal en houd de herkomst bij. Installeer niets en maak geen kosten zonder vooraf getoond overzicht en toestemming. Toon eerst de hele wijziging aan Sam. Wacht vervolgens op zijn keuze voordat je een branch, pull request, bordaanpassing of overdracht in de repo maakt. Claude beheert code, scènes, shaders, imports, tests en integratie.

## 2. Uitvoering • Nog één take

**Kernmoment.** Ghost luistert mee en veert licht op zijn voeten. De slecht beoordeelde take eindigt. Hij stopt met veren, trekt de riem van zijn tas even strak, laat zijn kin zakken en kijkt je recht aan. Je weet dat je nog één kans hebt. De kijker die alleen een stille clip ziet, moet dit ook begrijpen.

| Onderdeel | Wat ik zou uitvoeren | Hoe we beoordelen |
|---|---|---|
| Spanning | Eerst beweegt alleen zijn blik. Binnen circa 0,25 s stopt het veren. De hand volgt iets later. Houd de blik ongeveer een halve seconde vast. | Toon wachtstand en waarschuwing zonder HUD, in willekeurige volgorde. Richtwaarde is vier van vijf proefspelers die de laatste kans herkennen. |
| Herstel | Bij een goede volgende take ontspant zijn hand. De eerste knik valt op de volgende tel. Een korte glimlach zie je aan zijn onderoogleden. | Geen ingebrande frons, geen knip door de riem, geen stilstaand lijf onder een enthousiast gezicht. |
| Herkenning | Smalle muts, opstaande kraag, vier brede jasbanen en een kleine oranje ritstrekker. | Op 320 × 180 moet hij als zwart vlak van Big Earl te onderscheiden zijn. De ritstrekker mag daarbij wegvallen. |
| Rendement | Vergelijk een variant met alleen lamp, raamvulling en lokaal contactlicht met de huidige versie. Cluster kleine vaste objecten per materiaal en zichtbare zone als de meting dat rechtvaardigt. | Vergelijk tijd per frame en herkenbaarheid. Haal een ingreep weg als hij geen aantoonbaar voordeel oplevert. |

**Wat al bestaat.** In `scripts/session.gd` start Ghost volgens de rapperdata met twee kansen vóór bonussen. Een beoordeling vanaf vier sterren geeft vijf seconden enthousiasme. Drie sterren geeft neutraal. Een lagere score geeft irritatie. Bij maximaal één resterende take en een beste samengestelde score van maximaal twee wordt hij boos. Bij nul kansen en diezelfde lage beste score vertrekt hij. Een eerdere goede take verhindert dus dat een latere misser automatisch tot vertrek leidt. De preview speelt geselecteerde situaties na. Score, opnames en mix worden daar niet berekend.

**Wat nieuw is.** De beweging van de hand, de timing van de blik, het verplaatsen van het gewicht en het vereenvoudigen van de verlichting zijn voorstellen. De reeds aanwezige interacties, dialoog en uitbetalingen blijven behouden.

## 3. Beeldtaal op één pagina

- **Vorm.** Geef elke artiest een herkenbare buitencontour en een ander zwaartepunt. Ogen en handen krijgen voorrang op knopen en naden. Gebruik middelgrote plooien in plaats van ruis op alle stoffen.
- **Gezicht.** Behoud verschillen in ondertoon, leeftijd en asymmetrie. Laat licht op voorhoofd, neusbrug en jukbeen subtiel breder zijn dan een pupilreflectie. Houd donkere huid leesbaar met een brede lichtbron en zachte reflecties. Vermijd een uniforme huidkleur, wit uitgeslagen highlights en zwarte oogkassen.
- **Haar.** Bouw eerst herkenbare massa’s. Gebruik enkele haarvlakken voor de buitenrand, gegroepeerde twists voor Nova en een compacte knot voor Riet. Controleer flikkering tegen het raam tijdens draaien. Bewaar losse grijze haren en vezels voor de texture.
- **Stof.** Richtwaarden voor ruwheid van 0 tot 1 zijn 0,85–0,95 voor breiwerk, 0,75–0,9 voor canvas, 0,38–0,55 voor nylon, 0,55–0,7 voor geweven riemen. Test onder één lamp. De stof van Ghosts bivakmuts blijft matter dan zijn puffer.
- **Regen.** Donkerdere schouders, smalle glans op een naad en sporen aan zolen. Laat nattigheid vanaf de randen langzaam afnemen na binnenkomst. Geen permanente regenlaag op het hele lichaam. Houd ruwheidsverandering lokaal.
- **Licht.** Lamp #FFB070, raam #6F8CFF, muur #221F2E, vloer #4A3428, schuim #26222F, LED #B05CFF en kleine cyaanmarkering #25D9F5. Een kleurcode is een ontwerpreferentie. Controleer na tonemapping. Laat aan de oogzijde van de artiest genoeg licht binnen.
- **Uitsluiten.** Geen zichtbare merken, bekende artiesten, blokhanden, plastic huid, egaal glimmend asfalt, permanent clippende meters, onbeweeglijk publiek, decoratieve bewegingsonscherpte op de DAW of vullende paarse mist.

### Zeven eigen ritmes

| Artiest | Houvast uit de game | Voorstel voor gedrag en materiaal | Let op in 3D |
|---|---|---|---|
| Ghost | Drill · 138–146 bpm · #131318 / #0F0F12 / #25D9F5 | Kin hoog, korte veer. Riem van eigen rechterschouder naar linkerheup. Oranje trekker als persoonlijk detail. | De proefbeelden spiegelen de tas soms. Houd altijd de anatomische linkerheup aan. Laat beide wenkbrauwen vrij. |
| Big Earl | Boom bap · 84–96 · #8A6B3C / #C9994F / #34466B | Zware canvasjas, lichtere ellebogen, ketting over crèmekleurig shirt. Eén trage knik per twee tellen. | De ketting mag de kraag bij het knikken niet doorsnijden. Maak huiddetail rustiger dan in de close-up. |
| Lil Tear | Emo · 125–145 · #23202E / #8B4DFF / #E8E4EE | Duim stopt op zijn telefoon bij een goede take. Reparatietape op de koptelefoon en één verbleekte lok. | Rechterhand voor telefoon, traan onder eigen linkeroog. Herstel de donkere schoen met lichte zool uit de data. |
| Oma Riet | Lo-fi jazz · 70–86 · #9A83B8 / #5A3B2E / #CFCCC6 | Breipennen tikken door tot de take misgaat. Dan kijkt ze over de bril. Een groen-paarse sjaal als herkenningspunt. | Handtas aan rechteronderarm. Bij opname pennen laten zakken. Bril houdt oogcontact vrij. |
| Kabaal | Phonk · 125–140 · #15151B / #D91E36 / #EF4444 | Rechterpols geeft gas op basaccent. Droge mondhoek, sleutel beweegt iets na. | Zonnebril verduistert de ogen, dus kaak, wenkbrauwen en hoofdhoek dragen de reactie. |
| Nova Blu | Afroswing · 98–112 · #1F6F5C / #E8A33A / #F4F2EE | Gewicht wisselt tussen de heupen. De tas volgt vertraagd. Bij irritatie valt de beweging stil. | Bril bovenop, tas op eigen rechterheup. Groepeer haar en houd gezicht en oorbellen vrij. |
| Spike | Rage · 150–170 · #F3F1EC / #D91E36 / #FF3D7F | Lage voorbereiding, korte sprong, zware landing. Grote zolen en twee kettingbogen. | Kettingen aan eigen rechterzijde. Houd de microfoon buiten het bereik van hoofd en choker. |

**Gezichtenrij van links naar rechts** — neutral, happy, sad, annoyed, hyped, angry. Bij focus richt de blik zich op de microfoon en neemt de beweging af. Bij shock trekken de wenkbrauwen plots op en valt de romp even stil. De vijfde kop op sommige vellen oogt verrast. Geef hyped een duidelijke knik en geheven wangen. Voor Ghost zijn de oogleden en de romp doorslaggevend. Voor de overige artiesten zijn focus en shock alleen regieaanwijzingen in deze versie.

## 4. De kamer, van voordeur tot laatste take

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

## 5. Technische overdracht na goedkeuring

1. **Nulmeting.** Zelfde save, camera bij deur, camera bij bureau, Ghost op circa twee meter, regen aan en uit, vaste tijd. Start bij de huidige viewport van 1600 × 900. Controleer daarnaast 1920 × 1080. Noteer GPU, CPU, renderinstellingen, framerate-limiet en engineversie. Bewaar onbewerkte beelden.
2. **Eén proefmodel.** Ghost naast de huidige versie. Zelfgemaakt of gecontroleerd CC0-basismodel, eigen kleding, humanoïde rig, GLB. Streef naar 15–25 duizend driehoeken na export, 2K gezicht, 1K kleding. Voorbeeldverdeling bij 22k is 6k hoofd en masker, 7k jas, 4k broek, 3k schoenen en handen, 2k tas en riem. Kijk eerst of de bestaande gezichtsmethode volstaat. Geef zo nodig oogleden en wenkbrauwen eigen blendshapes. Controleer knipperen, focus en gezichtsdoorbraak door de muts.
3. **Licht.** Hergebruik bestaande lampen, verminder de paarse vulling waar huid wegvalt. Vergelijk met en zonder schaduwen per lamp. Gebruik een lokale reflectieprobe voor wat bij draaien uit beeld verdwijnt. SSR, mist en extra GI afzonderlijk testen. De eenvoudige stand moet ogen en microfoon even duidelijk houden. Vermijd transparante lagen op elkaar.
4. **LOOPR.** Behoud de echte SubViewport en de bestaande kleurrollen uit `scripts/loopr_ui.gd`. Houd de afspeelkop contrastrijk, markeer opname met vorm én woord. Richtwaarde 4,5 op 1 voor kleine belangrijke tekst en 3 op 1 voor grote indicatoren. Meet ook bij regen en gloed. Verwijder gloed achter kleine tekst bij verlies van contrast.
5. **Snelheid.** Drie gelijke runs van 60 s per variant na opwarming. Noteer CPU- en GPU-tijd, mediaan en p95 frametijd, piekgeheugen en tijd tot eerste bestuurbare frame. Meet koude en warme start apart. Doel 60 fps, circa 16,7 ms per frame, op Medium op de beoogde GTX 1660 of RX 580. Het aanvullende doel is High in de kamer op middenklassehardware. Vergelijk ook zes straatfiguren. Verminder eerst onzichtbare details, verre materialen, transparantie en extra dynamische schaduwen. Controleer daarna pas de resolutie van het gezicht. Rapporteer snelheidsfactor als oude tijd gedeeld door nieuwe tijd voor dezelfde taak. Momenteel zijn geen tijden gemeten.
6. **Goedkeuring.** Geef maximaal vijf zichtbare verbeterpunten en toon wat de goedkopere variant kost aan beeldkwaliteit. Eerst Ghost en één hoek. Daarna de andere zes, de straat en de rest van de studio’s. Voorstellen in de repo pas na Sams oordeel. Houd de actieve opdrachten gescheiden van latere ideeën.

## 6. Vervolgprompts voor Sam

- “Maak Ghost tien keer dreigender zonder hem te laten schreeuwen. Verander alleen kin, oogleden en hand. Laat me de verschillen zien met exact hetzelfde licht.”
- “Maak de kamer herkenbaar met alle neon uit. Toon drie concrete sporen van de laatste sessie en houd het middenpad vrij.”
- “Laat de straat een minuut leven zonder een extra NPC. Gebruik alleen de tram, het weer, een rolluik en licht. Toon een storyboard en beschrijf de goedkoopste uitvoering.”
- “Maak de studio twee kwaliteitsstanden goedkoper zonder dat ik op afstand verschil zie in Ghosts ogen. Leg de beelden naast elkaar en vermeld wat daadwerkelijk gemeten is.”
- “Laat me binnen een seconde aan Oma Riet zien dat mijn beat slecht is, zonder tekst. Houd de bril, tas en twee breipennen op hun plek.”
- “Review deze screenshot tegen stijl B. Geef de vijf grootste problemen in volgorde, met per probleem één zichtbare correctie en een controle.”

## 7. Bronnen

De ingebouwde projectgegevens komen uit de overdracht, het bord, ONBOARDING_GPT, ART_DIRECTION, REALISM_MASTERPROMPT, STAKES_MASTERPROMPT §3–4, GAME_MASTERPROMPT §13 en §20, project.godot en de scripts voor kamer, rapperdata, sessies en LOOPR. De drie oorspronkelijke Canva-proeven zijn beoordeeld als miniaturen van 200 × 133. Het verschil in silhouet en licht is zichtbaar. Fijne huiddetails en animatie zijn daaruit niet betrouwbaar te beoordelen. A oogt het meest alledaags, B heeft de krachtigste jascontour en wenkbrauwen, C is het meest afhankelijk van zijn cyaanrand. Extra texturen kunnen de laadtijd van A verhogen. Bij dezelfde assets is er geen reden om B of C op laadtijd te rangschikken. C vraagt vooral aandacht voor licht tijdens bewegen. B laat meer marge voor eenvoudige gezichtsanimatie dan A.

| Onderzoek | Toepassing |
|---|---|
| [Create Game Assets](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/disciplines/create-game-assets/SKILL.md) | Eerst één representatieve proef, dan controle op speelschaal en registratie van bron en rechten. |
| [Godot Skill Quality](https://github.com/laurentvv/godot-skill-quality) | Inspiratie voor lichtvergelijkingen. De voorbeelden richten zich op Godot 4.7. Gebruik voor dit project de documentatie van 4.4. |
| [Godot 4.4 • Environment](https://docs.godotengine.org/en/4.4/tutorials/3d/environment_and_post_processing.html) en [3D-prestaties](https://docs.godotengine.org/en/4.4/tutorials/performance/optimizing_3d_performance.html) | Zichtbaarheid, reflecties, vereenvoudiging op afstand en kosten van transparantie. |
| [Godot 4.4 • 3D-formaten](https://docs.godotengine.org/en/4.4/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html) | Export en controle van de overdracht vanuit Blender. |
| [Xbox Accessibility Guideline 102](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/102) | Contrast en leesbaarheid van functionele elementen. |
| [Poly Haven](https://polyhaven.com/nl/license) en [MakeHuman](https://static.makehumancommunity.org/makehuman/faq/can_i_sell_models_created_with_makehuman.html) | Mogelijke bronnen. Controleer de licentie van elk extern onderdeel, ook haar, kleding en beweging. Neem Mixamo niet automatisch als CC0 op. |
| [OrcDev • Stop Asking AI Nicely](https://www.youtube.com/watch?v=9dtDHgIfNVQ) | Gebruik een extreem ambitieuze opdracht om een concrete verbetering te vinden, gevolgd door een controle. |

## Aannames

 Nieuwe kleuren, gezichten, kapsels, slijtage en bewegingen zijn ontwerpvoorstellen. De projectgegevens zijn gelezen, de game is niet aangepast. De beeldprompts zijn in het interactieve bestand bij elk beeld te openen. De generator gaf geen seed terug. De preview draait lokaal zonder account, microfoon of verbinding met de game.

## Open vragen

Hoe leesbaar blijft de spanning in Ghosts blik in de bestaande game? Welke details kosten op de doelhardware meer dan ze op speelafstand opleveren?
