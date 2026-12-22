# Taak 011 · MIK17 character integration
**Status: review** · Eigenaar technische integratie: Claude

Lees eerst `CLAUDE.md`, `docs/AI_COLLAB.md`, `docs/ART_DIRECTION.md`, `docs/REALISM_MASTERPROMPT.md`, `collab/from_gpt/011-MIK17-character-turnaround.md` en dit document.

## Doel
Vervang uitsluitend in een aparte integratietak de tijdelijke hoofdpersonage-proxy door een origineel, retopologie- en rig-klaar MIK17-model, zodra Sam naam en look accordeert. Respecteer first- en third-personcameras, bestaande savegames en gameplay. Begin met een geïsoleerde animatie-/camera-scène; pas `main` niet aan vóór regressietests.

## Sharpen
- Professionele verdieping: rig-/meshtopologie, gewrichtstests, identiteit vanuit verschillende hoeken, silhouette-test, source license audit.
- Ruwe bron: de echte `scripts/player.gd`, bestaande proef-GLB en 30/60fps jump/crouch captures; niet alleen de character-description.
- Tools: Blender, humanoid rig, Godot 4.4.1, automatische clips en screenshotdiff, performance-profiler.
- Meetbaar bewijs: 12 posecombinaties, knieën/jeans/schoenen zonder intersectie, voetcontact binnen 2cm, front/zij/achter/same mesh, 1080p aanvaardbare frametimes.

## Technische checklist
1. Import blockout alleen als maat-/silhouetreferentie, NOOIT rechtstreeks als animatiegereed model. Het prototype heeft 105 losse kleuronderdelen, geen UV, skeleton of skinning.
2. Bouw eigen clean quad-mesh en kleding met anatomisch gerichte loops (schouder, elleboog, heup, knie, enkel).
3. Een humanoïde rig met complete arm/hand/been/voet/teengroepen; correct retargeting in Godot.
4. Idle, walk/run/start/stop/turn, crouch in/out/walk, jump-takeoff/air/land, studio-work, interact, sit/stand, phone.
5. Tijdens third-person test camera vrij, collision tegen muren, head occlusion, schaal en shirts/hoodie onder stress.
6. Renders/captures vanuit zelfde 4 orthografische camera's, plus 3/4 gameplay view; vergelijk met laatste Playtest.
7. Geen echte merken of ongecheckte assets; documenteer Blender-bestand, maps, sculptbronnen en licenties.
8. Test vóór merge in aparte branch, schrijf reproduceerbaar rapport, laat Sam designbeslissingen nemen.

**Opmerking:** ChatGPT heeft de skill `.claude/skills/sharpen/SKILL.md` in dezelfde PR geplaatst. De originele skill is van backnotprop/pstack (MIT, zie LICENSE). Gebruik `/sharpen` bewust bij taken die te oppervlakkig zijn; `disable-model-invocation: true` betekent geen automatische toepassing.

## Definitie 'klaar'
Een nieuwe controleerbare PR met clean GLB, gerigd werkend model, Blender-source, 4-view turnaround, 12-pose-bewijs, FPS/voetcontact, licenties en regressietests; géén onbewezen 'production ready'.
