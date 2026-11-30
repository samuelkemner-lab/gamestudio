# Studio Grind – instructies voor Claude

Studio-producer-sim à la Schedule I, gebouwd in **Godot 4.4 (GDScript, Forward+)**.
Eigenaar: Sam. Sam beslist over design en look; Claude bouwt, test en commit.
Volledig design: Claude Doc "Game Design Document – Studio Producer Sim".

## Kernconcept
- Speler = wannabe SoundCloud-producer (niet uit de hood) in een slaapkamer in een flat, fictieve stad à la Rotterdam.
- Loop: rapper boeken → opnemen in booth → beat maken/mixen in **LOOPR** (nep-DAW) → rating van rapper = sessiegeld → release = streams → upgraden.
- Toon: realistisch beats maken en mixen, met grappige rappers en chaos-events.
- Taal in de game: Engels, met NL-flavour.
- Look: grounded stylized realism (simpele vormen, realistisch licht, PBR-materialen op grote vlakken, natte nacht in Rotterdam), neon als accent.

## Vaste keuzes
- First-person nu; third-person (wisselbaar) komt later.
- 3 rappers in v1: drill-gangster, autotune-sadboy, boom bap-oldhead. Elk met eigen geduld (takes maken ze bozer).
- Stats: geld, reputatie, Street Cred.
- LOOPR v1: step sequencer, mixer, piano roll en playlist. Bouwvolgorde: sequencer + mixer → piano roll → playlist.
- Moeilijkheid kiesbaar: Easy/Pro.
- Chaos: buren → politie, beef in de studio, leaks, pc-crash.

## Art direction
Lees **docs/ART_DIRECTION.md** (de masterprompt) vóór elke visuele taak en toets elke screenshot aan de checklist daarin.
Lees ook **docs/REALISM_MASTERPROMPT.md** (realisme 2.0). Bij een conflict wint dat document. Bouw volgens de fases R1–R6 daarin.

## LOOPR (de DAW)
Lees **docs/LOOPR_DAW_MASTERPROMPT.md** vóór elke taak aan LOOPR. Richting: BandLab-achtige werking (sporen, regions op een tijdlijn, editors in een dock), met eigen LOOPR-identiteit. Geen BandLab-namen, -logo of pixelkopie. Bouw volgens de fases F1–F6 daarin.

## Regels
- Geen FL Studio-naam, -logo of -interface kopiëren. De DAW heet LOOPR en heeft een eigen look.
- Alleen eigen of commercieel gelicenseerde audio. Placeholder-drums worden in code gegenereerd (`scripts/drum_synth.gd`).
- Geen betaalde diensten (zoals AI-stemmen) zonder akkoord van Sam en een kostenoverzicht.
- Gratis assets: Kenney.nl en Quaternius (CC0). Kenney-sites zijn hier geblokkeerd; CC0-kits zijn op te halen uit openbare GitHub-repo's (sparse checkout), altijd met licentiecheck. Credits bijwerken in CREDITS.md.
- Kenney-meubels: schaal ~2.0 (`S`), materialen herkleuren via de `remap`-dictionary (namen: wood, woodDark, metal, metalMedium, metalDark, carpet, carpetDarker, carpetWhite, plant, lamp, glass).
- Kleine stappen: na elke stap tests draaien en committen.

## Structuur
- `scenes/main.tscn` → `scripts/main.gd`: titelscherm, HUD met interactie-prompt, monitor-SubViewport (LOOPR live op scherm), openen en sluiten van LOOPR
- `scripts/room_builder.gd`: de slaapkamerstudio. Kenney-modellen via `kit()` (gecentreerd, geschaald, herkleurd met het nachtpalet), eigen props, licht, stofdeeltjes en skyline
- `assets/models/kenney_furniture`, `kenney_city`, `kenney_roads`, `kenney_cars`, `kenney_retro_urban`: CC0-modellen (zie CREDITS.md). Bron voor extra Kenney-kits: github.com/Tiddybub/3d-assets (sparse checkout, `Models/GLB format`)
- `assets/shaders/night_building.gdshader`: Kenney-gebouwen 's nachts (achtergrondrijen; `per_building` = raamraster per gebouw)
- Realisme (docs/REALISM_MASTERPROMPT.md):
  - R1: buiten heeft een eigen `city.city_env` (AgX, SDFGI, SSR, auto-exposure, LUT, fog) die `main._set_city_active()` wisselt met `room.room_env`; F9 = kwaliteit Low/High; TAA aan
  - R2: `assets/materials/<set>` (ambientCG 1K: Color/NormalGL/Roughness) via `city.pbr()` en `assets/shaders/wet_surface.gdshader` (world-space, `wetness`, plassen, `rain`-rimpels); `scripts/decal_kit.gd` = procedurele decals; `assets/shaders/kenney_tint.gdshader` = Kenney desatureren
  - R3: gevels in `city_builder._facades()` (`NORTH_ROW`/`SOUTH_ROW`/`QUAY_ROW` + een hogere achterrij, stijlen `FACADE_STYLES`), ramen + kozijnen in MultiMeshes, `assets/shaders/interior_window.gdshader` (nep-kamers via interior mapping, INSTANCE_CUSTOM = seed)
  - Gevels 2.0 (v0.16): `_pick_roof()` → trapgevel/klokgevel (`_gable_roof`), mansarde met dakkapellen (`_mansard_roof`), teruggezette bovenverdieping (`_setback_floor`) of plat met borstwering (`_flat_roof`); erkers, balkonstroken, Franse balkons (`_railing`), pilasters en consoles. Kleine delen gaan in MultiMesh-batches: `_sbox` (steen), `_mbox` (metaal), `_roofbox`/`_prism` (leien, `_slate_mat()`), geflusht in `_flush_facade_batches()` → alles wat een gevel bouwt moet vóór de flush. `_facade(..., front_z)` = gevel op een eigen rooilijn (kade, achterrij). Café-plint `_cafe_plinth`. Bomen: `_street_tree()` (geen Kenney-voxelbomen). Wijk-uiteinden (`DistrictBuilder._fill_ends`) zijn ook gevels. Kenney-gebouwen worden buiten niet meer gebruikt.
  - Skyline: `RotterdamSkyline.tower()` voegt lobby, borstwering met lichtrand, installatiekast en (>90 m) antenne toe (`_tower_details`); `tower_varied()` = schijf, getrapt, achtkant of rond.
  - R4/R5: `HOURS` + rolluiken (`update_hours`), weer per nacht (`game_state.weather`, `city.apply_weather`), tram/rails/bovenleiding, verkeerslicht, rokers, herkenning bij ≥10 REP, `scripts/ambience_synth.gd` (regen, stad, water, trambel)
  - Screenshots met SDFGI zijn traag op lavapipe (±3 min per shot): render losse views met `tests/screenshot.gd -- <dir> city_street city_shops ...`
- Skyline over de Maas: `scripts/rotterdam_skyline.gd` (`RotterdamSkyline.build()` vanuit `city_builder._quay_and_river()`): zwanenbrug (`BRIDGE_X`, `PYLON_Z`), uitkijktoren in het park, markthal-boog, kubuswoningen + potlood, "Manhattan aan de Maas"-cluster, ledgevel-toren, rood gestreepte toren, verre oever met lampen en reflecties. Gevels via `assets/shaders/skyline_tower.gdshader` (object-space ramenraster, `bands`, `led_grid`). Herkenbare silhouetten, maar geen echte namen of logo's in de game. Depth-fog in `city_env` voor waas op afstand
- OV (v0.12):
  - `scripts/transit.gd` (Transit extends RoomBuilder, op `main.METRO_ORIGIN`): één perron dat per station wordt aangekleed (`dress()`). Trein-cyclus `state` away/arriving (cruise + rem)/dwell/departing. Ritten via `board_metro()`/`board_tram()`, `_ride_update()` (speler zit vast met `player.pose_lock`, positie volgt de stoel), wissel onder `main.fade_through()`; `skip_ride()` voor tests.
  - Zwartrijden: `main._checkin_menu()` → `_board(kind, dest, checked_in)`; `Transit.INSPECT_CHANCE`, `_roll_inspection()` (bij de wissel), `_maybe_inspect()` zet een controleur-NPC (`Rappers.INSPECTOR`, accessoire "inspector") in het voertuig en `ride.hold` (deuren blijven open); `main.inspection()`/`_resolve_inspection()` (pay/excuse/run), `run_from_inspector()` bij uitstappen; `force_inspection` voor tests.
  - Tram 4: `CityBuilder._tram(stop_x, ...)` + `_tram_stop()` (remmen, deuren, `board`-body alleen actief tijdens de stop). Holle wagons via `RoomBuilder.carriage()`/`set_doors()`.
  - Wijken: `scripts/district_builder.gd` (DistrictBuilder extends CityBuilder; centraal/markt/haven op `main.DISTRICT_ORIGINS`), hergebruikt `_facade`, `_storefront`, `_tram`, `_metro_entrance`, `_tram_shelter`. Interactables in `features`; deuren met meta `builder`.
  - main: `area` (room/zuidkade/centraal/markt/haven/metro), `_activate_area()` (zichtbaarheid, processing, env, weer, audio), `enter_metro()`/`exit_metro()`, `_ride_menu()`, `_board()`, `_district_shop()`, `busk()`, `_club()`.
- Straatleven (v0.13):
  - `scripts/vitals.gd` (Vitals, puur statisch): `ITEMS`, `HOTBAR` (toetsen 1–6), `use()`, `eat()`, `coffee()`, `tick()` (elke game-minuut vanuit `main._vitals_tick`), `mods()` → snelheid, zwalken, tint, lowpass (toegepast in `main._apply_vitals`). State in `game_state.energy`/`effects`/`items`/`night`. `main.use_item()`, `scratch_card()`, `toggle_umbrella()` (U).
  - `scripts/fishing.gd` (Fishing): dobber, `cast()`/`strike()` (E in houding "fish"), `roll()` = buittabel; plekken via `CityBuilder._fishing_spots()` (meta `interact = "fish"`). Vis verkopen in de snackbar (`CityUI.sell_fish`).
  - `scripts/style.gd` (Style): `CLOTHES` (slot head/top/neck/feet), `CUTS`, `drip()`, `buy_or_wear()`, `haircut()`, `pay_mult()`; state `game_state.clothes`/`outfit`. Winkels `barber`/`drip` op de Marktplein (`main._district_shop`, `_drip_menu`); bouncer-check `CLUB_MIN` in `_district_shop("club")`.
  - `scripts/time_trial.gd` (TimeTrial, kind van city): `START`, `GATES`, `RIVALS`; rollende start, signalen started/gate_passed/finished/aborted; `result()` betaalt rivalen één keer, `game_state.records.trial_best`.
  - `scripts/arcade_ui.gd` (ArcadeUI): BEAT DROP, `chart(seed)`, `grade()`, `hit(lane)`, `TABLE`, `result()` → `records.arcade_high`. Geopend via de snackbar (`CityUI.arcade_requested` → `main.play_arcade()`).
  - Toetsen worden in `main._input` afgehandeld (1–6 item/menukeuze/pattern, U, E bij het vissen, ESC sluit menu's).
- Elke nacht wat te doen (v0.14):
  - Tellers per nacht: `game_state.track(key, n)` → `night[key]`, signaal `tracked` → `main._on_tracked()`. `add()` telt `earned`, `record_track()` telt release/release3/release4/release_song; overige tellers op de plek waar het gebeurt (busk, catch, delivery, kade_run, ride, talk, cat, coffee, haircut, scratch, fish_sold, arcade10k, spray, tape, reply, offer_done).
  - `scripts/dailies.gd` (Dailies): `POOL` (cat studio/street/hustle, `key`, `target`, `needs`), `tonight()` (3 per nacht, geseed op de dag, in `night.jobs`), `check()` (uitbetalen + nachtbonus + jobstreak in `stats`). HUD-lijst `main._jobs_label` via `_update_jobs()`; Goals-app `_tonight()`.
  - `scripts/phone_life.gd` (PhoneLife): regisseur per game-minuut (`main._phone_tick` → `tick()`): `BANTER`/reacties, groepschat `SCENES` (`CREW`), `OFFERS` (side jobs; `answer()` via DEAL/NAH in `phone_ui._reply_row`, `on_track()`, deadlines in `_expire()`, `hold`-jobs zoals Henk), `LIFE`, `{"kind": "call"}` → `main._maybe_call(true)`. Snelle antwoorden `quick_replies()`/`reply()` met wachtrij `night.queue`. Niet storen = `stats.dnd`.
  - `scripts/lost_tapes.gd` (LostTapes): 12 `SPOTS` per gebied, `build()` vanuit main, `collect()` (meta `interact = "tape"`), alle 12 = `kit_dusty`.
  - Tests zetten `Dailies.enabled` en `PhoneLife.enabled` uit (voorspelbare bedragen) en testen ze apart.
- v0.15:
  - Per-frame systemen in `main._process`: `_apply_vitals`, `_zoef_update`, `_step_update`, `_update_fish_line`. **Regel:** tests sturen de echte loop aan (`main._process`, `main._input`), niet alleen interne functies; `_lint_unused()` in de tests faalt als een functie alleen door tests wordt aangeroepen (uitzonderingen in `TEST_HOOKS`).
  - `scripts/pause_menu.gd` (PauseMenu, eigen CanvasLayer, `PROCESS_MODE_ALWAYS`, `get_tree().paused`): instellingen in `user://settings.cfg` (`load_settings()`, `apply()`); `player.sens_mult`/`base_fov`. Titel: `main.new_game()` (2× N). `main.clock_rate()`: 0.25 in LOOPR.
  - `scripts/bond.gd` (Bond): `game_state.bonds`, `LEVELS` (takes/pay), `add()`/`on_release()`/`on_reply()`; hooks in `session.book/finish/_storm_out`, `main._on_call_*`, `PhoneLife.reply/_pay`; `_maybe_call` weegt op band.
  - `scripts/charts.gd` (Charts): `NPC` (fictieve acts, fase per act), `update()` vanuit `game_state.sleep()` (→ `night.chart`), `TIERS` eenmalig (`records.chart_tiers`), `title_for()` (titels in `record_track`, migratie in `load_game`). Phone-app `charts` (`_charts()`), resultaten in `results_ui.show_night`.
- `tools/inspect_scene.gd`, `tools/contact_sheet.gd`: maten en materialen van modellen bekijken; `tools/audit_scene.gd`: nodes, meshes en lampen per gebied tellen (prestaties)
- `scripts/player.gd`: first-person controller, [E] interactie via de `interact`-meta. Houdingen `Posture` STAND/CROUCH/PRONE (Ctrl/C, Z), sprint, `surface`-voetstappen, zaklamp (F), `enter_pose("seat"|"bed")`/`leave_pose()`, oppakken/gooien van RigidBodies met meta `interact = "grab"`; signaal `interact_empty` (E op niets, bv. in bed = slapen)
- v0.9 details: `scripts/props.gd` (physics-props), `scripts/street_talk.gd` (alle straatteksten per persona + geheugen), `scripts/talk_ui.gd` (gespreksmenu, toetsen 1–4), `scripts/street_cat.gd`, `scripts/pigeon_flock.gd`. NPC's hebben `display_name`, `memory`, een StaticBody `body` met meta `interact = "npc"` en `npc = self`; reacties in `city_builder._reactions()`. Backlog met onderzochte ideeën: docs/DETAILS_BACKLOG.md
- `scripts/rappers.gd`: **één datablok per rapper** (smaak, feel, mix, geduld, brief, teksten én alles wat andere systemen over hen zeggen: `flow`, `again`, `banter`, `react_good/bad`, `answers`, `bond_lines`, `titles`, `chart_line`, `unlock_hint`, `reward_buff`). Bond, Charts, PhoneLife, GameState en Takes lezen uit dat blok; een nieuwe rapper = één blok + `all()`. Test `_test_roster` bouwt per rapper de beat uit zijn eigen data en eist ≥4 sterren (zo blijft elke brief haalbaar). v0.19: 7 rappers (Big Earl, Lil Tear, Oma Riet, Kabaal, Nova Blu, Ghost, Spike); mix-wens `dirty` = 808-DRIVE ≥ 30%. `scripts/judge.gd`: score 0–100 (BPM 20, drums 25, melodie 15, signature 15, feel 10, mix 15, clipping −6) → sterren + beloning
- `scripts/session.gd`: sessie-state machine (ARRIVING → WAITING → RECORDING → REVIEW → LEAVING); opnemen via LOOPR (zie F3)
- v0.20 ontdekken + meegroeien:
  - `scripts/taste.gd` (Taste, statisch): `facets(r)` = alles wat de judge checkt als facet {id, hint, exact, weight}; de ids zijn dezelfde als `Judge.evaluate().facets` (test bewaakt dat). Kennis in `game_state.known[rid][fid]` (1 = hint, 2 = exact). `on_book()` (Easy: alles hint + top 2 exact; Regular: alles hint; Homie: alles exact), `on_take()` (goed = exact, fout = top 3 exact, rest hint), `brief()` = chips, `known_count()`. Rapperdata heeft `vibe` (de brief) i.p.v. `brief_easy/pro`.
  - `scripts/asks.gd` (Asks, statisch): `KINDS` song/hook/intro/drop/verses, `active()` per bandniveau uit rapperdata `asks`, `check(kind, seq)` op de tijdlijn, `evaluate()`, `unlocked_at()` (level-up-app via `Bond.add`). `Session.finish`: gemist = −1 ster, gehaald = +15% (`PAY_PER_ASK`); summary `asks` → `results_ui`.
  - Takes slaan `facets` op (per facet: gehaald in elke maat met beat). `session.facets_last` → ✓/✗ in de chips (`loopr_ui._update_chips`, `_chip`).
- `scripts/npc.gd`: Kenney Mini Character + accessoires, lopen, animaties, tekstballon, brabbelstem (`voice_synth.gd`)
- `scripts/chaos.gd`: geluidsmeter → buren → politie; `scripts/game_state.gd`: geld/rep/cred + save (user://)
- `scripts/phone_ui.gd` (GRIND OS: `APPS`, `open_app()`, `open_thread()`, app-iconen via de inner class `AppIcon`), `scripts/call_ui.gd` (inkomende oproep, Y/N, gemist na 15 s), `scripts/results_ui.gd`, `scripts/ui_kit.gd`: telefoon, resultaten, gedeelde UI-stijl
- Progressie (docs/PROGRESSION_MASTERPLAN.md, fases P1–P6):
  - `game_state`: `inbox`/`message()`/`nightly_messages()`, `call_log`, `pending` (rapper onderweg, deadline), `furniture`/`placed`, `estep`, `deliveries`.
  - main: `_maybe_call()`, `_set_pending()`/`_check_pending()`, Zoef (`_on_zoef`, `_zoef_update`, `complete_delivery`), step (`_spawn_step`, `_leave_city`).
  - `scripts/furniture.gd`: catalogus, slots en stats (VIBE/AKOESTIEK/COMFORT) met effecten in session, chaos en `dawn_minutes`; `room_builder.apply_furniture()`.
  - `scripts/estep.gd`: e-step; rijden in `player._ride()`, `mount()`/`dismount()`, signaal `crashed`.
  - P5: `scripts/goals.gd` (`LIST`, `progress()`, `active()`), `game_state.check_goals()` (elke game-minuut vanuit main), `xp`/`level()`/`add_xp()` (signaal `leveled`), `streak`/`streak_mult()`, `RENT` in `sleep()`, `plaques()` → `room_builder.apply_plaques()`.
- `assets/models/quaternius_characters`: CC0-personages met normale verhoudingen (Quaternius Ultimate Modular). Armature heeft schaal 100: props in een 0.01-holder onder een BoneAttachment3D. Animaties heten `CharacterArmature|Idle_Neutral`, `|Walk`, `|Wave`, enz. Bron-GLB's staan in Git LFS: ophalen via media.githubusercontent.com
- `scripts/city_builder.gd` (extends RoomBuilder): de buitenwereld **Zuidkade**, ver weg geplaatst (`main.CITY_ORIGIN`). Hoofdstraat langs X, zijstraat naar de kade (Maas, brug, skyline). Winkels via `SHOPS` + `_storefront()`; de deur is een StaticBody met meta `interact = "shop"` en `shop_id`. Verkeer (`_drive`, remt voor de speler), voetgangers (NPC-loops), onzichtbare grenswanden. Let op: `look_at_from_position` werkt met globale coördinaten; gebruik lokale transforms
- `scripts/city_ui.gd`: winkelpanelen (Wax & Wires = shopitems tegen cashprijs −15%, Groene Wolk, Snackbar De Hoek, Nachtwinkel, Lucky Stack-casino, Maas Sound = toekomstige progressie); `scripts/casino.gd`: slots (~87,5% terug) en roulette, pure logica
- Reizen: kamerdeur (`door_out`) ↔ deur Kade 17 (`shop_id = home`) via `main.travel()`; alleen het huidige gebied is zichtbaar/actief (`_activate_area`). Niet weg tijdens een sessie; uitnodigen vanaf straat = rapper komt over 40 min (`pending`)
- Buffs in `game_state.buffs`: `chill` (+1 take bij volgende rapper), `awake` (minuten langer op, `dawn_minutes()`), `gift` (buren: noise reset, 30% trager)
- `scripts/shop.gd`: shop-items (upgrades, kits, instrumenten); `room_builder.apply_upgrades()` maakt ze zichtbaar in de kamer
- Dagcyclus: 1 echte seconde = 1 game-minuut, om 06:00 val je in slaap; `game_state.sleep()` berekent streams, inkomsten en leaks
- `scripts/sequencer.gd`: audiokern. 8 clipslots (A–H) met drums + velocity + rolls + melodie + 808-toonhoogte, swing, glide, scheduler voor rolls/swing. SONG speelt de tijdlijn (`project`, `play_step`, `seek()`, cycle), LOOP het pattern dat je bewerkt. Eén undo/redo-geschiedenis voor patterns én tijdlijn (`edit(fn)`, `checkpoint()`, `undo()`, `redo()`; snapshots met `project`, versie 3). Bussen: Kick/Snare/Hi-hat/Clap sturen naar "Beat"; per bus lo-cut, reverb, pan; mute/solo (mixer + track headers, `apply_mix()`). Deterministisch levelmodel (`step_peak`, `layer_peak`, `peak_db`) voor meters, clip-waarschuwing en judge
- LOOPR 3 (docs/LOOPR_DAW_MASTERPROMPT.md), F1 ✅:
  - `scripts/daw/project.gd` (DawProject): ticks (`TPS` 12, `TPB` 192), tracks Beat/Keys/808 (`TRACK_DEFS`), regions {start, length, src_len, offset, pattern, muted}; bewerkingen `add_region`, `move_region`, `copy_region`, `trim_left/right`, `loop_to`, `split_region`, `duplicate_region`, `delete_region`, `set_region_muted`; overlap = onderliggende region inkorten/splitsen (`_resolve`); `source_at()`, `arrangement()`; `from_v06()` = migratie van patterns + oude playlist. Clip = pattern-index (zelfde pattern = gelinkt).
  - `scripts/daw/studio_view.gd` (StudioView): track headers (M/S/volume/pan + meter), liniaal met cycle-balk en playhead, regions met titel, mini-preview, loopnaden, selectie, mute-strepen; slepen/trimmen/loopen met schaduw (één gebaar = één undo), dubbelklik/Enter opent de editor in het dock, contextmenu, `handle_key()` (Del, Ctrl+D, S, M, Shift+M, Enter, C, Z) vanuit `main._input`.
- LOOPR 3 F2 ✅ (v0.17, dock-editors):
  - Clipvelden per pattern (`Sequencer._upgrade_clip`, oude saves krijgen defaults; oude globale swing → swing per clip): `swing`, `row_mute`/`row_vol`/`row_pitch` [5], `note_len`/`note_vel` {"stap:semi"}, `bass_len` (0 = doorklinken tot de volgende) en `bass_glide` [16]. API: `set_row()`/`row()`, `set_note_len()`/`note_at()`, `set_note_vel()`, `set_bass_len()`/`set_bass_glide()`/`bass_at()` (mono), `slide_count()` (judge), `transpose()`, `random_hats()`, `live_step()` (pads). Melodie = 2 octaven (`ROLL_ROWS` 25), 808 = `NOTE_RANGE` 13.
  - Gekoppeld = meerdere regions op hetzelfde spoor met dezelfde clipslot (`linked_count(layer, p)`). `make_unique(rid)` = laag kopiëren (`_copy_layer`) naar `free_slot(layer)` + region ompointen, één undo-stap. StudioView: `open_region`, menu "Make Unique", toets U.
  - 808-spoor: `drive` in de trackdata → `AudioEffectDistortion` op `FX_DRIVE` (`_set_drive` in `apply_mix`).
  - `loopr_ui.gd`: dock-header (`_update_edit_bar`, `editing_layer()`, `_unique_target()`), rijknoppen (`_build_row_controls`, `play_pad`), piano roll per lane (`set_lane` herconfigureert het raster), `vel_lane`, CHORD (`_chord_notes`), SCALE LOCK (`_easy()`), `handle_key()` (Q W E R T, ↑/↓) vóór `studio.handle_key` in `main._input`. `LooprGrid`: signaal `stroke_ended`, cel-veld `join` (lange noten).
- LOOPR 3 F3 ✅ (v0.18, vocal-opname):
  - Vocal-spoor (4e `TRACK_DEFS`, `arm`); regions wijzen naar een take-clip in `project.clips` ({id, bars, start_bar, takes, comp}). `new_clip()`, `clip()`, `new_take_id()`; oude saves krijgen het spoor in `load_dict`. `arrangement()` slaat Vocal over.
  - `scripts/daw/takes.gd` (Takes, statisch): `make()` = judge per maat (`seq.bar_pattern(bar)` + `seq.evaluate_with(pat, fn)`) + performance per maat (geseed, σ 7, mic_pro σ 4) → bars [{score, beat, delta, notes}], label (on fire/solid/tired/off-beat); `refresh()`, `bar_score()` (bonk −15), `best_comp()`, `commit()` (retake over dezelfde maten = zelfde clip; Easy = best per maat, Pro = nieuwe take), `composite()` (score, sterren, notities per maat "Bars 3–4: …"), `combine()` (meerdere clips samen, gewogen per maat), `render()`/`comp_render()` (VoiceSynth-lettergrepen op `FLOWS`, gecachet, peaks per `PEAK_HOP`).
  - Sequencer: `take_range()` (cycle of 4 maten vanaf playhead), `start_take()` (1 maat count-in via `count_in`, klik `_tick_click`), `rec` {start_bar, bars, take, render, pos}, signalen `take_done`/`take_aborted` (stop = afbreken), `_vocal_step()` speelt de take of de comp (`_vocal`, bus "Vocal"), `metronome`.
  - Session: `can_record()`, `record_take()` (+ `_fill_empty_range`), `_on_take_done` (commit, `last`, `best` = composite), `_on_take_aborted`, `refresh_best()` (= `Takes.combine` van alle `clips` van deze sessie die nog op het Vocal-spoor staan), `on_bang()` (← `Chaos.banged`), `active_clip`. LOOPR blijft open tijdens de opname.
  - UI: StudioView tekent waveforms (`_draw_wave`), de live opname (`_draw_recording`) en de arm-knop; dock-tab **Takes** (index 2, Mixer = 3): `takes_grid` (rij = take, kolom = maat, klik = comp), `_set_comp()`, `takes_clip()`, notities als knoppen (playhead naar de maat). R = opnemen als `session.can_record()`, anders clap-pad. ♩ CLICK in de topbalk.
- `scripts/loopr_ui.gd`: LOOPR-interface: Studio View bovenin, dock-header, dock eronder (Beat Pad met tools, Piano Roll met Melody/808-lane, Takes, Mixer; pagina's in ScrollContainers), UNDO/REDO, SAVE, crash-scherm; modus SONG/LOOP
- `scripts/loopr_grid.gd`: zelfgetekend grid met sleep-tekenen (Beat Pad, piano roll); `scripts/loopr_meter.gd`: level meter
- `scripts/tutorial.gd` (Tutorial, CanvasLayer 25): introkaarten (`CARDS`, `start_intro()`, `intro_input()` vanuit `main._input`) en de eerste-nacht-coach (`STEPS`, `tick(ctx)` 4× per seconde vanuit `main._tutorial_tick`, vooruitspringen, `hide_tips()` = H, `restart()` vanuit het pauzemenu, telt vanaf `stats.tut_base`, bonus één keer via `stats.tut_paid`). Voortgang in `game_state.stats.tutorial` (-1 = klaar/verborgen). Tests zetten `Tutorial.enabled` uit en testen het apart.
- `tests/run_tests.gd`: headless smoke tests (`tests/run.sh` = streng: faalt ook op een SCRIPT ERROR)
- `tests/screenshot.gd`: screenshots voor visuele checks

## Testen
```
GODOT=<pad naar godot> tests/run.sh                     # moet RESULT: PASS geven en faalt ook op SCRIPT ERROR
xvfb-run -a godot --path . --rendering-driver vulkan -s tests/screenshot.gd -- /tmp   # vereist mesa-vulkan-drivers (lavapipe)
```
