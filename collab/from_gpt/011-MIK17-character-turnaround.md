# Taak: 011 · Status: review
# MIK17 — main-character turnaround / design V01

**Doel:** Sam krijgt één consistente modelreferentie voor zijn speelbare producer (niet een van de zeven rappers).

**Voorlopige naam:** Mika Vermeer · alias **MIK17**. Naam niet als canon vastleggen zonder Sams keuze.

**Richting:** stijl B / grounded stylized realism, volwassen menselijke proporties, geloofwaardige natte Rotterdamse nacht, ingetogen materialen. Geen fotorealisme of typische Roblox-blokken. Eerst eigen silhouette/rig, dan meer detail.

**Identiteit:** jonge ambitieuze slaapkamerproducer uit fictieve Zuidkade. Geen rapper of gangster. Vermoeid maar scherp, eigen geluid zoeken met betaalbare apparatuur. Hij is een nuchtere underdog; de speler verandert zijn status door muziek te maken.

**Outfit:** charcoal beanie, merkloze koptelefoon om de nek, donkere werkjas met rits en vijf kleine geluidsgolfbalkjes links op de borst, paarsgrijze hoodie, donkergroene cargo-/jeansbroek, gedragen off-white sneakers met donkere zool. Geen echte logo's. Subtiele imperfecties en stiksels.

**Conceptkleuren:** jas #222831, onderlaag #41414D, broek #4E544B, schoen #E3DED2, muts #30323A, geluidsaccent #9468A6. Huid/haar/lichaam zijn artistieke voorstellen, geen canon.

**Afmetingen blockout:** 1.80m zonder muts, ~1.83m inclusief muts; symmetrische horizontale T-pose, armenwijdte ~1.82m. Y omhoog; +Z is voorzijde; meter als eenheid.

**Aanzichten:** front, right side, back, left side, alle vier orthografisch vanaf dezelfde GLB-scène. De bijbehorende technische afbeeldingen en een .glb-blockout zijn afzonderlijk beschikbaar in Sams ChatGPT-oplevering van taak 011. Deze stukken vormen een referentie, geen gerigd productiemodel. Het model heeft 105 losse onderdelen en geen UV's/skelet.

## Sharpen toegepast
1. Een expert zou eerst de rig-/retopologie, herkenbaarheid van het silhouet, referentievalidatie, deformerende broek en camerakaders specificeren.
2. Begin bij ruwe gamecode en captures, originele GLB en bewegingsfouten (vooral knieën/enkels), niet bij de samenvatting van oude AI-voorbeelden.
3. Blender sculpt/retopo, texture baking, humanoid rig, Godot 4.4.1 testscènes, neutrale orthografische camera, pose-/silhouette-/clippingtests.
4. Succes wordt extern bewezen met hetzelfde model in 4 views, wireframes, 12-pose-test, 30/60fps footage, voetcontactmetingen, 1080p performance en rechtenregister.

## Definitieve ontwerpgrenzen
- Grondvorm anatomisch leesbaar, geen los zwevende gewrichtsbollen of cilindermouwen.
- Neutrale T-pose, gespreide vingers, duidelijke hulplijnen voor retopologie.
- Geen enge oogbeweging of uncanny blik; subtiele vermoeidheid is beter dan lege starende ogen.
- Hoodie, jas en broek hebben dikte; knie, kruis en schoenovergang zijn in hurken/springen foutvrij.
- Hoofdtelefoon mag het gezicht of de armrotatie niet hinderen.
- Texturebudget: 2K gezicht, 1K kleding; eigen of bewezen gelicenseerde materialen.
- Voor production export: native Blender-bronbestand + gerigde GLB + maps + rigmap + animation showcase.

## De aangescherpte opdracht
Maak een commercieel bruikbaar, volledig gerigd third-person-personage van MIK17 voor Studio Grind in Godot 4.4.1. Begin bij ruwe assets, huidige cameras en bewegingsopnames. Prototypeer ten minste twee knie-/broekzoomconstructies en kies de variant met minder doorsnijding/foot-sliding onder 12 testposes. Render exact dezelfde mesh front, back, left, right, en test vanuit first- en third-person. Lever bewijs: glb/blend, 4 orthografische renders, 10+ animaties, screenshots van het draadmodel, een expliciete licentieverklaring en een lijst resterende visuele tekortkomingen. Laat naam, huidskleur en definitieve kledingstijl door Sam bepalen.

## Open vragen
- Definitieve naam MIK17 of andere artiest-/producernaam?
- Huid-, haar- en gezichtsspecificaties definitief kiezen.
- Koptelefoon vast om nek of optioneel op hoofd?

## Aannames
Het voorbeeld is een **voorstel**, niet het definitieve spelmodel. Er is geen dure of extern gelicenseerde asset ingekocht. De hoofdrepo laat integratie en technische tests aan Claude.
