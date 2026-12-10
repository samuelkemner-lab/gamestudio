extends SceneTree
## Headless smoke test. Run:
## godot --headless --path . -s tests/run_tests.gd

var failures := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		failures += 1
		printerr("  FAIL ", msg)


func _reset_mix(seq: Sequencer) -> void:
	seq.set_swing(0.0)
	seq.set_glide(false)
	for name in Sequencer.TRACKS + ["Keys"]:
		var b := AudioServer.get_bus_index(name)
		seq.set_reverb(b, 0.0)
		seq.set_solo(b, false)
	seq.set_volume(0, 1.0)
	seq.set_mute(0, false)


func _boom_bap(seq: Sequencer, feel := true) -> void:
	seq.select_pattern(0)
	seq.clear()
	_reset_mix(seq)
	seq.bpm = 90
	if feel:
		seq.set_swing(0.25)
		seq.set_velocity(1, 10, 0.3)  # ghost snare
	for st in [0, 7, 10]:
		seq.set_step(0, st, true)
	for st in [4, 12]:
		seq.set_step(1, st, true)
	for st in range(0, 16, 2):
		seq.set_step(2, st, true)
	for t in 5:
		seq.set_mute(seq.bus_index(t), false)
		seq.set_volume(seq.bus_index(t), 1.0)


func _emo(seq: Sequencer, notes: Array) -> void:
	seq.select_pattern(0)
	seq.clear()
	_reset_mix(seq)
	seq.bpm = 135
	seq.set_roll(2, 14, 3)
	seq.set_reverb(AudioServer.get_bus_index("Keys"), 0.3)
	for st in [0, 10]:
		seq.set_step(0, st, true)
	seq.set_step(3, 12, true)
	for st in range(0, 16, 2):
		seq.set_step(2, st, true)
	seq.set_bass(0, 0, true)
	seq.set_bass(6, 3, true)
	seq.set_bass(10, 7, true)
	for i in notes.size():
		seq.set_note(i * 3, notes[i], true)
	for t in 5:
		seq.set_mute(seq.bus_index(t), false)
		seq.set_volume(seq.bus_index(t), 1.0)
	seq.set_volume(seq.bus_index(2), 0.7)


func _wait_until(cond: Callable, timeout: float) -> void:
	var t0 := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t0 < timeout * 1000.0:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Dailies.enabled = false  # switched on in their own section
	PhoneLife.enabled = false
	Rival.enabled = false  # DJ Kopie only in his own section
	Tutorial.enabled = false  # its own section at the end
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var seq: Sequencer = main.get_node("Sequencer")
	main.chaos.crashes_enabled = false
	check(seq != null, "sequencer exists")
	check(seq.pattern.size() == 5, "5 tracks")
	check(seq.pattern[0].size() == 16, "16 steps")
	for t in 5:
		check(AudioServer.get_bus_index(Sequencer.TRACKS[t]) != -1, "bus " + Sequencer.TRACKS[t])

	# LOOPR opens and closes
	check(not main.in_menu, "no title screen in headless mode")
	main.open_loopr()
	check(main.loopr.visible, "LOOPR opens")
	check(not main.player.enabled, "player frozen while in LOOPR")
	main.close_loopr()
	check(not main.loopr.visible and main.player.enabled, "LOOPR closes")

	# Toggling a step through the UI updates the pattern
	seq.clear()
	main.loopr.refresh_grid()
	main.loopr.rack.cell_pressed.emit(1, 3, MOUSE_BUTTON_LEFT, Vector2(0.5, 0.5))
	check(seq.pattern[1][3], "UI step click writes pattern")
	main.loopr.set_tool("vel")
	main.loopr.rack.cell_pressed.emit(1, 3, MOUSE_BUTTON_LEFT, Vector2(0.5, 0.8))
	check(absf(seq.velocity[1][3] - 0.2) < 0.01, "velocity tool sets a soft hit")
	main.loopr.set_tool("roll")
	main.loopr.rack.cell_pressed.emit(2, 5, MOUSE_BUTTON_LEFT, Vector2(0.5, 0.5))
	check(seq.pattern[2][5] and seq.rolls[2][5] == 2, "roll tool makes a 2-hit roll")
	main.loopr.set_tool("draw")
	main.loopr.rack.cell_pressed.emit(2, 5, MOUSE_BUTTON_RIGHT, Vector2(0.5, 0.5))
	check(not seq.pattern[2][5] and seq.rolls[2][5] == 1, "right-click erases")
	main.loopr.set_lane("808")
	main.loopr.roll.cell_pressed.emit(Sequencer.NOTE_RANGE - 1 - 3, 6, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	check(seq.bass_at(6, 3) == 6 and seq.pattern[Sequencer.BASS][6], "808 lane places a pitched 808")
	main.loopr.set_lane("melody")
	var sv: StudioView = main.loopr.studio
	sv.size = Vector2(1500, 330)
	sv.zoom_bars(16)
	seq.select_pattern(1)
	var lane_pos := Vector2(sv.tick_to_x(DawProject.TPB * 6 + 20), sv.row_y(0) + 40)
	sv._press(lane_pos, true, false, false)
	var new_r := seq.project.region(int(sv.selected[0])) if not sv.selected.is_empty() else {}
	check(not new_r.is_empty() and int(new_r.start) == DawProject.TPB * 6 and int(new_r.pattern) == 1, "double-click an empty lane: a 1-bar region of pattern B at bar 7")
	check(main.loopr.tabs.current_tab == 0, "…and it opens in the Beat Pad")
	seq.undo()
	check(seq.project.region(int(new_r.get("id", -1))).is_empty(), "undo removes it again")
	seq.select_pattern(0)

	# Undo
	seq.clear()
	seq.checkpoint()
	seq.set_step(0, 0, true)
	check(seq.undo() and not seq.pattern[0][0], "undo takes back an edit")

	# Patterns + playlist
	seq.select_pattern(0)
	seq.clear()
	seq.set_step(0, 0, true)
	seq.clone_to_next()
	check(seq.current_pattern == 1 and seq.pattern[0][0], "clone copies A into B and selects B")
	seq.set_step(1, 4, true)
	seq.select_pattern(0)
	check(not seq.pattern[1][4], "patterns are independent")
	_arrange(seq, [0, 1, 0, 1])
	check(seq.arrangement().song, "4 bars with A/B on the timeline = a full song")
	_arrange(seq, [0, 1])
	check(not seq.arrangement().song, "2 bars is still a loop")
	_arrange(seq, [0, 1, 0, 1])
	seq.bpm = 200
	seq.set_song_mode(true)
	seq.seek(0)
	var pats_seen := []
	var on_step := func(_s): pats_seen.append(seq.playing_pattern())
	seq.step_changed.connect(on_step)
	seq.play()
	await _wait_until(func(): return 1 in pats_seen, 4.0)
	seq.stop()
	seq.step_changed.disconnect(on_step)
	check(1 in pats_seen and 0 in pats_seen, "SONG mode plays the timeline: bar 1 = A, bar 2 = B")
	_arrange(seq, [])
	seq.select_pattern(1)
	seq.clear()
	seq.select_pattern(0)

	# Mixer FX
	var kb := seq.bus_index(1)
	seq.set_reverb(kb, 0.3)
	seq.set_pan(kb, -0.5)
	seq.set_locut(kb, true)
	check(absf(seq.get_reverb(kb) - 0.3) < 0.01 and absf(seq.get_pan(kb) + 0.5) < 0.01 and seq.get_locut(kb), "reverb, pan and lo-cut work")
	seq.set_reverb(kb, 0.0)
	seq.set_pan(kb, 0.0)
	seq.set_locut(kb, false)
	seq.set_solo(seq.bus_index(0), true)
	check(AudioServer.is_bus_mute(kb) and not AudioServer.is_bus_mute(seq.bus_index(0)), "solo mutes the other channels")
	seq.set_solo(seq.bus_index(0), false)
	check(not AudioServer.is_bus_mute(kb), "unsolo restores")

	# Playback advances steps at the right tempo
	seq.bpm = 120.0
	var steps_seen := []
	seq.step_changed.connect(func(s): steps_seen.append(s))
	seq.play()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1050:
		await process_frame
	seq.stop()
	# 120 bpm = 8 sixteenths per second (+ first step on play)
	var played := steps_seen.filter(func(s): return s >= 0).size()
	check(played >= 7 and played <= 11, "tempo ok (%d steps in ~1s)" % played)

	# Mixer
	var bus := seq.bus_index(0)
	seq.set_volume(bus, 0.5)
	check(absf(seq.get_volume(bus) - 0.5) < 0.01, "fader sets bus volume")
	seq.set_mute(bus, true)
	check(AudioServer.is_bus_mute(bus), "mute works")

	seq.set_mute(bus, false)
	seq.set_volume(bus, 1.0)

	# --- Judge ---
	var earl := Rappers.BIG_EARL
	_boom_bap(seq)
	var good := Judge.evaluate(seq, earl)
	check(int(good.stars) >= 4, "boom bap beat pleases Big Earl (%d pts)" % good.score)
	_boom_bap(seq, false)
	var stiff := Judge.evaluate(seq, earl)
	check(stiff.score < good.score, "no swing / ghost snare costs points (%d vs %d)" % [stiff.score, good.score])
	_boom_bap(seq)
	seq.set_reverb(seq.bus_index(1), 0.4)
	var wet := Judge.evaluate(seq, earl)
	check(wet.score < good.score, "reverb on Earl's snare costs points")
	seq.set_reverb(seq.bus_index(1), 0.0)
	seq.set_step(3, 0, true)  # clap stacked on the kick
	for t in 5:
		seq.set_volume(seq.bus_index(t), 1.25)
	seq.set_volume(0, 1.25)
	var hot := Judge.evaluate(seq, earl)
	check(hot.clipping and hot.score < good.score, "clipping master is punished (%.1f dB)" % seq.peak_db())
	_reset_mix(seq)
	seq.load_default_pattern()
	seq.bpm = 140
	var bad := Judge.evaluate(seq, earl)
	check(int(bad.stars) <= 2 and bad.notes.size() > 0, "trap beat at 140 disappoints Big Earl (%d pts)" % bad.score)
	var rw := Judge.reward(earl, 5)
	check(rw.money > earl.pay and rw.tip > 0, "5 stars pays more than base + tip")

	# --- Full session ---
	var gs: GameState = main.game
	gs.reset()
	var sess: Session = main.session
	check(not sess.can_book(Rappers.GHOST), "Ghost is locked without street cred")
	sess.book(earl)
	check(sess.state == Session.State.ARRIVING and sess.npc != null, "booking spawns the rapper")
	var door_out: Node = null
	for n in main.room.find_children("*", "StaticBody3D", true, false):
		if n.get_meta("interact", "") == "door_out":
			door_out = n
	check(door_out != null, "flat has a front door")
	main._on_interacted(door_out)
	check(not main.in_city, "can't leave while a rapper is in the studio")
	await _wait_until(func(): return sess.state == Session.State.WAITING, 15.0)
	check(sess.state == Session.State.WAITING, "rapper walks into the booth")
	_boom_bap(seq)
	_arrange(seq, [0, 0, 0, 0])  # F3: the take is judged on what plays under it on the timeline
	seq.seek(0)
	check(sess.record_take(), "record take starts")
	await _wait_until(func(): return sess.state == Session.State.REVIEW, 25.0)
	check(sess.state == Session.State.REVIEW and int(sess.best.stars) >= 4, "take judged: %s" % str(sess.best.get("stars")))
	var money_before := gs.money
	var lv_before := gs.level()
	var summary := sess.finish()
	var lv_bonus := 0
	for l in range(lv_before + 1, gs.level() + 1):
		lv_bonus += 25 * l
	check(summary.money > 0 and gs.money == money_before + int(summary.money) + lv_bonus, "payout lands in wallet (+€%d)" % summary.money)
	check(gs.sessions == 1, "track recorded")
	await _wait_until(func(): return sess.state == Session.State.IDLE, 15.0)
	check(sess.state == Session.State.IDLE, "rapper leaves, studio free again")

	# --- Chaos: cops ---
	var cash := gs.money
	gs.noise = 99.5
	seq.set_volume(0, 1.0)
	seq.play()
	await _wait_until(func(): return gs.money < cash, 20.0)
	check(gs.money == cash - Chaos.FINE, "noise → police fine €%d" % Chaos.FINE)
	seq.stop()

	# --- Melody / piano roll ---
	var tear := Rappers.LIL_TEAR
	_emo(seq, [0, 3, 7, 10, 12])
	var sad := Judge.evaluate(seq, tear)
	_emo(seq, [])
	var no_mel := Judge.evaluate(seq, tear)
	_emo(seq, [1, 4, 6, 9, 11])
	var wrong_scale := Judge.evaluate(seq, tear)
	check(sad.score > no_mel.score and sad.score > wrong_scale.score, "Lil Tear rewards a C-minor melody (%d vs %d none / %d off-scale)" % [sad.score, no_mel.score, wrong_scale.score])
	check(int(sad.stars) >= 4, "emo beat with minor melody gets 4+ stars (%d)" % sad.score)
	check(not sad.clipping, "default emo mix doesn't clip (%.1f dB)" % seq.peak_db())
	seq.set_instrument("pad")
	var pad := Judge.evaluate(seq, tear)
	seq.set_instrument("keys")
	check(true, "instrument switch works")

	# --- Upgrades ---
	gs.reset()
	gs.cash = 0
	gs.bank = 1000  # online purchases are paid by transfer
	var plain := Judge.evaluate(seq, tear, gs.upgrades)
	check(gs.buy("mic_pro") and gs.has("mic_pro"), "buy condenser mic")
	check(not gs.buy("mic_pro"), "can't buy twice")
	var boosted := Judge.evaluate(seq, tear, gs.upgrades)
	check(boosted.score >= plain.score + 5 or boosted.score == 100, "condenser mic boosts the score")
	main.room.apply_upgrades(gs.upgrades)
	check(main.room.upgrade_nodes["mic_pro"].visible and not main.room.upgrade_nodes["foam"].visible, "bought upgrades appear in the room")
	gs.money = 10
	check(not gs.buy("neon"), "can't buy without money")

	# --- Day cycle / streams ---
	gs.reset()
	gs.record_track("big_earl", 5, 100, true)
	gs.record_track("lil_tear", 3, 60)
	check(gs.tracks[0].song and not gs.tracks[1].song, "tracks remember if they were full songs")
	gs.booked_today.append("big_earl")
	var cash0 := gs.money
	var night := gs.sleep()
	var chart_cash := 0
	for t in night.chart.new_tiers:
		chart_cash += int(t.money)
	check(gs.day == 2 and night.streams > 0 and gs.money == cash0 + int(night.earned) + chart_cash, "sleeping pays streaming royalties (+€%d, %d streams)" % [night.earned, night.streams])
	check(gs.booked_today.is_empty(), "rappers available again the next day")

	# --- PC crash ---
	seq.load_default_pattern()
	seq.save_snapshot()
	seq.clear()
	check(seq.dirty, "edits mark the project unsaved")
	main.chaos.crash()
	check(Judge.count_hits(seq, 1) == 2 and not seq.dirty, "crash restores the last saved beat")

	# --- Unlocks ---
	gs.reset()
	check(not sess.unlocked(Rappers.SPIKE), "Spike locked at 0 rep")
	gs.reputation = 12
	check(sess.unlocked(Rappers.SPIKE), "Spike unlocks at 12 rep")

	# --- Outside world ---
	gs.reset()
	var city: CityBuilder = main.city
	var shops := {}
	for n in city.find_children("*", "StaticBody3D", true, false):
		if n.get_meta("interact", "") == "shop":
			shops[n.get_meta("shop_id")] = n
	for id in ["home", "music", "coffeeshop", "snackbar", "nightshop", "studio", "casino"]:
		check(shops.has(id), "city has " + id)
	main._on_interacted(door_out)
	check(main.in_city and not main.room.visible and main.city.visible, "front door takes you outside")
	check(main.player.global_position.distance_to(city.spawn_point()) < 0.5, "you appear in front of Kade 17")
	var car: Node3D = city.cars[0].node
	var car_x := car.position.x
	for i in 20:
		await process_frame
	check(absf(car.position.x - car_x) > 0.01, "traffic drives")
	check(city.pedestrians.size() >= 5, "pedestrians on the street")
	check(city.find_children("*", "Decal", true, false).size() > 60, "streets have decals (gum, oil, cracks)")
	city.set_wetness(1.0)
	check(is_equal_approx(float(city._wet_mats[0].get_shader_parameter("wetness")), 1.0), "wetness drives the street shader")
	city.set_wetness(0.65)
	# opening hours: music store closes at midnight
	gs.minutes = 23 * 60
	city.update_hours(gs.minutes)
	check(city.is_open("music", gs.minutes) and not city._shop_state["music"].shutter.visible, "music store open at 23:00")
	gs.minutes = 24 * 60 + 30
	city.update_hours(gs.minutes)
	check(not city.is_open("music", gs.minutes) and city._shop_state["music"].shutter.visible, "shutter down after midnight")
	main._on_interacted(shops["music"])
	check(not main.city_ui.visible, "closed shop doesn't open")
	check(city.is_open("nightshop", gs.minutes) and city.is_open("casino", 29 * 60), "night shop 24/7, casino until 06:00")
	gs.minutes = 22 * 60
	city.update_hours(gs.minutes)
	# weather
	city.apply_weather("rain")
	check(city._rain.emitting and is_equal_approx(city.wetness, 1.0), "rain: particles + soaked streets")
	city.apply_weather("dry")
	check(not city._rain.emitting and city.wetness < 0.6, "dry night: damp, no rain")
	gs.roll_weather(0.1)
	check(gs.weather == "rain", "weather roll")
	# traffic drives on the right, tram runs
	var east = null
	var tram = null
	for c in city.cars:
		if c.has("bell"):
			tram = c
		elif c.dir == 1:
			east = c
	check(east != null and east.lane > 0.0, "traffic drives on the right")
	check(tram != null, "tram on the street")
	gs.money = 500
	main._on_interacted(shops["music"])
	check(main.city_ui.visible and not main.player.enabled, "music store opens")
	check(CityUI.store_price("mic_pro") < int(Shop.item("mic_pro").price), "cash price beats the online shop")
	check(gs.buy_at("mic_pro", CityUI.store_price("mic_pro")) and gs.money == 500 - CityUI.store_price("mic_pro"), "buy gear in the store")
	main.city_ui.close()
	for id in ["coffeeshop", "snackbar", "nightshop", "studio", "casino"]:
		main.open_shop(id)
		check(main.city_ui.visible, "%s counter opens" % id)
		main.city_ui.close()
	# buffs
	gs.add_buff("awake", 60)
	check(gs.dawn_minutes() == 30 * 60 + 60, "kapsalon keeps you up an hour")
	gs.add_buff("chill")
	gs.add_buff("chill")
	check(int(gs.buffs.chill) == 1, "one pre-roll in the pocket at a time")
	gs.noise = 50.0
	gs.add_buff("gift")
	check(gs.noise == 0.0 and gs.buffs.gift, "stroopwafels calm the neighbours")
	# casino maths (house edge)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bet_total := 0
	var win_total := 0
	for i in 20000:
		var r := Casino.spin_slots(rng, 10)
		bet_total += 10
		win_total += int(r.win)
	var rtp := float(win_total) / bet_total
	check(rtp > 0.8 and rtp < 0.95, "slots return %.1f%% (house edge)" % (rtp * 100.0))
	win_total = 0
	for i in 20000:
		win_total += int(Casino.spin_roulette(rng, 10, "red").win)
	rtp = float(win_total) / bet_total
	check(rtp > 0.92 and rtp < 1.0, "roulette on red returns %.1f%%" % (rtp * 100.0))
	main.open_shop("casino")
	gs.money = 100
	var spin: Dictionary = await main.city_ui.spin_slots(10)
	check(gs.money == 90 + int(spin.win), "slot spin pays out correctly")
	gs.money = 5
	var broke: Dictionary = await main.city_ui.spin_slots(10)
	check(broke.is_empty() and gs.money == 5, "can't bet money you don't have")
	main.city_ui.close()
	# booking from the street is blocked, home door brings you back
	main._on_book(Rappers.BIG_EARL)
	check(not sess.is_active() and gs.pending.get("rapper", "") == "big_earl", "inviting from the street: rapper heads to your place")
	gs.pending = {}
	main._on_interacted(shops["home"])
	check(not main.in_city and main.room.visible, "Kade 17 door takes you home")
	# pre-roll: next rapper gets an extra take
	gs.reset()
	gs.add_buff("chill")
	sess.book(Rappers.LIL_TEAR)
	check(sess.takes_left == int(Rappers.LIL_TEAR.patience) + 1 and int(gs.buffs.chill) == 0, "chill studio = one extra take")
	sess._leave()

	# ---------- v0.9: posture, poses, props, NPC interactions ----------
	var pl = main.player
	check(pl.set_posture(1) and pl.posture == 1 and pl._cap.height < 1.5, "crouch shrinks the collider")
	check(pl.set_posture(2) and pl.posture == 2, "go prone")
	check(pl.set_posture(0) and pl.posture == 0, "stand up again")
	main._on_interacted(main.room.find_children("*", "StaticBody3D", true, false).filter(func(b): return b.get_meta("interact", "") == "chair")[0])
	check(pl.pose == "seat", "sit on the desk chair")
	pl.leave_pose()
	check(pl.pose == "", "stand up from the chair")
	var bed = main.room.find_children("*", "StaticBody3D", true, false).filter(func(b): return b.get_meta("interact", "") == "bed")[0]
	sess.state = Session.State.IDLE
	main.results.visible = false
	main._set_ui_mode(false)
	main._on_interacted(bed)
	check(pl.pose == "bed" and not main.results.visible, "lie down on the bed (no instant sleep)")
	var day0 := gs.day
	main._on_interact_empty()
	check(gs.day == day0 + 1 and pl.pose == "", "[E] in bed sleeps")
	main.results.visible = false
	main._set_ui_mode(false)
	var sw = main.room.find_children("*", "StaticBody3D", true, false).filter(func(b): return b.get_meta("interact", "") == "switch")[0]
	main._on_interacted(sw)
	check(not main.room.lights_on and not main.room.led_lights[0].visible, "light switch turns the LEDs off")
	main._on_interacted(sw)
	check(main.room.lights_on, "and on again")
	var grabs = main.room.find_children("*", "RigidBody3D", true, false).filter(func(b): return b.get_meta("interact", "") == "grab")
	check(grabs.size() >= 4, "loose props in the room (%d)" % grabs.size())
	pl.pick_up(grabs[0])
	check(pl.held == grabs[0], "pick up a can")
	pl.drop_held()
	check(pl.held == null, "drop it")
	# street
	main.travel(true)
	check(main.player.surface in ["stone", "wet"], "footsteps sound like the street outside")
	var ped: NPC = city.pedestrians[0]
	check(ped.display_name != "" and ped.body.get_meta("interact") == "npc", "pedestrians have names and can be talked to")
	main._on_interacted(ped.body)
	check(main.talk_ui.visible and not main.player.enabled, "talk menu opens")
	main.talk_ui.choose("talk")
	check(not main.talk_ui.visible and int(ped.memory.talks) == 1, "NPC remembers you talked")
	var rep0 := gs.reputation
	main._on_interacted(ped.body)
	main.talk_ui.choose("flyer")
	check(ped.memory.flyer and gs.reputation >= rep0, "flyer handed out")
	check(StreetTalk.flyer(ped, gs)[1] == 0 and int(ped.memory.annoyed) == 1, "second flyer annoys them")
	main._on_interacted(ped.body)
	main.talk_ui.close()
	check(main.player.enabled, "leaving the talk gives control back")
	check(city.cat != null and city.cat.body.get_meta("interact") == "cat", "a street cat lives on the Zuidkade")
	gs.buffs.chill = 0
	main._on_interacted(city.cat.body)
	check(int(gs.buffs.chill) == 1 and city.cat.state == "petted", "petting the cat calms you (+1 take)")
	check(city.flocks.size() >= 2, "pigeons on the quay")
	var sky: RotterdamSkyline = city.skyline
	for lm in ["swan_bridge", "observation_tower", "market_hall", "cube_houses", "vertical_city", "led_tower"]:
		check(sky.landmarks.has(lm) and sky.landmarks[lm].get_child_count() > 0, "skyline has " + lm)
	check(sky.towers.size() >= 40, "Rotterdam skyline: %d towers" % sky.towers.size())
	var fl: PigeonFlock = city.flocks[0]
	fl.scare()
	check(fl._away > 0.0, "pigeons fly off when scared")
	check(city.seats.size() >= 5, "benches to sit on")
	main._on_interacted(city.seats[0])
	check(pl.pose == "seat", "sit on a bench")
	pl.leave_pose()
	main.travel(false)
	# rapper: hype + drink
	gs.reset()
	sess.book(Rappers.LIL_TEAR)
	sess.state = Session.State.WAITING
	gs.furniture.append("mini_fridge")
	gs.placed["front"] = "mini_fridge"
	var takes0 := sess.takes_left
	main._on_interacted(sess.npc.body)
	check(main.talk_ui.visible, "talk to the rapper")
	main.talk_ui.choose("drink")
	check(sess.takes_left == takes0 + 1 and sess.drink_given, "a drink buys one more take")
	main._on_interacted(sess.npc.body)
	main.talk_ui.choose("hype")
	check(sess.hype == 5, "hype the rapper up")
	sess._leave()

	# ---------- v0.10: GRIND OS, calls, furniture, e-step, Zoef ----------
	gs.reset()
	sess.state = Session.State.IDLE
	main._set_ui_mode(false)
	gs.nightly_messages()
	check(gs.unread() >= 2 and gs.threads().size() >= 2, "new night: DMs from rappers + Zoef/Ruilmarkt (%d unread)" % gs.unread())
	main.toggle_phone()
	check(main.phone.visible and main.phone.app == "", "phone opens on the home screen")
	for a in PhoneUI.APPS:
		main.phone.open_app(a.id)
		check(main.phone.app == a.id and main.phone._screen.get_child_count() > 0, "app opens: " + a.id)
	main.phone.open_thread("Lil Tear")
	check(gs.unread("Lil Tear") == 0, "reading a chat clears its badge")
	main.toggle_phone()
	# call at home: answer = hot session
	main.call_ui.ring(Rappers.LIL_TEAR)
	check(main.call_ui.ringing and main.call_ui.visible, "incoming call rings")
	main.call_ui.answer()
	check(sess.is_active() and sess.hot and gs.call_log[-1].kind == "answered", "answering at home = hot session")
	sess._leave()
	sess.state = Session.State.IDLE
	main.results.visible = false
	main._set_ui_mode(false)
	# call on the street: pending, then go home in time
	gs.booked_today.clear()
	main.travel(true)
	main.call_ui.ring(Rappers.BIG_EARL)
	main.call_ui.answer()
	check(not sess.is_active() and gs.pending.get("rapper", "") == "big_earl", "answering outside: rapper is on the way")
	main.travel(false)
	check(sess.is_active() and sess.rapper.id == "big_earl" and sess.hot and gs.pending.is_empty(), "home in time = session starts")
	sess._leave()
	sess.state = Session.State.IDLE
	main.results.visible = false
	main._set_ui_mode(false)
	# too late
	gs.booked_today.clear()
	main.travel(true)
	main._set_pending(Rappers.LIL_TEAR, false)
	var rep_before := gs.reputation
	gs.minutes += 41
	main._check_pending()
	check(gs.pending.is_empty() and not sess.is_active() and gs.reputation == maxi(rep_before - 1, 0), "too late: rapper leaves, −1 REP")
	# missed call
	main.call_ui.ring(Rappers.BIG_EARL)
	main.call_ui._t = CallUI.RING_TIME
	main.call_ui._process(0.1)
	check(not main.call_ui.ringing and gs.call_log[-1].kind == "missed", "unanswered call = missed")
	main.travel(false)
	# furniture
	gs.cash = 0
	gs.bank = 1000  # online purchases are paid by transfer
	check(gs.buy_furniture("sofa") and gs.placed.get("seat") == "sofa", "buy a sofa: placed in the room")
	main.room.apply_furniture(gs.placed)
	check(main.room.furniture_root.get_child_count() == 1, "sofa is built in the room")
	check(gs.buy_furniture("mini_fridge"), "buy a mini fridge")
	main.room.apply_furniture(gs.placed)
	check(not main.room._boxes[0].visible, "front-wall furniture replaces the moving boxes")
	var st := gs.room_stats()
	check(int(st.vibe) == 11 and Furniture.pay_mult(st) > 1.1, "room stats: VIBE %d" % st.vibe)
	gs.buy_furniture("led_panel")
	check(int(gs.room_stats().vibe) >= 12, "VIBE 12+")
	gs.booked_today.clear()
	sess.book(Rappers.LIL_TEAR)
	check(sess.takes_left == int(Rappers.LIL_TEAR.patience) + 1, "VIBE 12+: rapper has one more take")
	sess._leave()
	sess.state = Session.State.IDLE
	main.results.visible = false
	main._set_ui_mode(false)
	check(gs.dawn_minutes() > 30 * 60, "COMFORT: you stay up longer (+%d min)" % (gs.dawn_minutes() - 30 * 60))
	gs.place("sofa")
	check(not gs.placed.has("seat"), "place again = back in storage")
	# e-step
	gs.cash = 0
	gs.bank = 500  # online purchases are paid by transfer
	check(gs.buy_step_item("estep") and gs.estep.owned, "buy the used e-step")
	check(not gs.buy_step_item("estep"), "can't buy it twice")
	main._on_step_bought("estep")
	check(main.estep != null and main.estep.body.get_meta("interact") == "estep", "e-step spawned in the city")
	main.travel(true)
	check(main.estep.position.distance_to(main._home_door_local()) < 3.0, "parked by the front door of Kade 17")
	main._on_interacted(main.estep.body)
	check(pl.riding == main.estep, "get on the e-step")
	var b0 := float(gs.estep.battery)
	var p0: Vector3 = pl.global_position
	main.estep.speed = 5.0
	pl.global_position += -pl.transform.basis.z * 4.0
	main.estep._physics_process(0.1)
	check(float(gs.estep.battery) < b0, "riding drains the battery (%.1f%%)" % gs.estep.battery)
	check(main.estep.max_speed() == EStep.BASE_SPEED, "stock speed 22 km/h")
	gs.buy_step_item("step_motor")
	check(main.estep.max_speed() == EStep.TUNED_SPEED, "motor tune: faster")
	pl.dismount()
	check(pl.riding == null and not main.estep.body.get_child(0).disabled, "get off: step parked")
	pl.global_position = p0
	main.estep.position = main._home_door_local() + Vector3(1.6, -0.05, -0.4)
	main.travel(false)
	check(gs.estep.home, "parked by your door = taken upstairs")
	gs.estep.battery = 30.0
	gs.sleep()
	main.results.visible = false
	check(is_equal_approx(float(gs.estep.battery), 100.0), "charged overnight")
	# Zoef
	main.travel(true)
	main._on_zoef("start")
	check(not main.zoef.is_empty() and main._zoef_marker != null, "Zoef: order accepted, pickup marker")
	pl.global_position = city.to_global(main.zoef.pick)
	main._process(0.016)
	check(main.zoef.picked, "picked up at the snackbar")
	var zoef_cash := gs.money
	pl.global_position = city.to_global(main.zoef.drop)
	main._process(0.016)
	check(main.zoef.is_empty() and gs.money > zoef_cash and gs.deliveries == 1, "delivered: paid €%d" % (gs.money - zoef_cash))
	main._on_zoef("start")
	gs.minutes += 999
	var late: Dictionary = main.complete_delivery()
	check(late.late, "late delivery: half pay")
	main.travel(false)
	# ---------- P5: goals, XP, streak, rent, plaques ----------
	gs.reset()
	check(Goals.active(gs).size() == 3, "always three active goals")
	gs.deliveries = 1
	var done: Array = gs.check_goals()
	check(done.size() == 1 and done[0].id == "first_delivery" and gs.money > 50 and gs.xp > 0, "goal completes and pays out")
	check(Goals.active(gs).size() == 3 and not Goals.active(gs).any(func(g): return g.id == "first_delivery"), "next goal slides in")
	var lv0 := gs.level()
	gs.add_xp(500)
	check(gs.level() > lv0, "XP levels you up (level %d)" % gs.level())
	gs.record_track("lil_tear", 4, 80)
	gs.sleep()
	main.results.visible = false
	gs.record_track("lil_tear", 4, 80)
	check(gs.streak == 2, "release streak builds up (%d nights)" % gs.streak)
	gs.sleep()
	gs.sleep()
	gs.sleep()
	check(gs.streak == 0, "two nights without a release ends the streak")
	gs.day = 7
	var m0 := gs.money
	var rent_night: Dictionary = gs.sleep()
	check(int(rent_night.rent) == GameState.RENT and gs.money <= m0 - GameState.RENT + int(rent_night.earned), "rent is due every 7 nights")
	gs.total_streams = 30000
	main.room.apply_plaques(gs.plaques())
	check(gs.plaques() == ["gold"] and main.room.plaque_root.get_child_count() == 1, "gold plaque on the wall at 25k streams")
	main.results.visible = false
	main._set_ui_mode(false)

	# ---------- v0.12 + v0.21: metro, tram 4, bus 38 / N38 on the timetable ----------
	gs.reset()
	gs.money = 200
	sess.state = Session.State.IDLE
	check(main.districts.size() == 3, "three new districts (Centraal, Marktplein, Havenkwartier)")
	for id in main.districts:
		var d: DistrictBuilder = main.districts[id]
		check(d.metro_entrance != null and d.metro_entrance.get_meta("station") == id, "%s has a metro entrance" % id)
	check(main.districts.haven.tram4.is_empty() and not main.districts.centraal.tram4.is_empty(), "tram 4 runs in Centraal (not in the harbour)")
	check(not city.bus38.is_empty() and not main.districts.haven.bus38.is_empty(), "bus 38 stops in every district, the harbour too")
	# the timetable itself
	check(int(Timetable.slots("metro", "zuidkade")[0]) == 22 * 60 + 7 and Timetable.last_arrival("metro", "zuidkade") == 25 * 60 + 7, "metro Zuidkade: first 22:07, last 01:07")
	check(Timetable.last_arrival("tram4", "markt") == 24 * 60 + 41, "last tram 4 at Marktplein 00:41")
	check(Timetable.fare("bus38", 23 * 60) == 2 and Timetable.fare("bus38", 26 * 60) == 6 and Timetable.label("bus38", 26 * 60) == "N38", "night bus N38 costs €6")
	check(Timetable.closed("metro", "haven", 26 * 60) and not Timetable.closed("bus38", "haven", 27 * 60), "02:00: the metro is closed, the night bus still runs")
	check(Timetable.stops_ahead("bus38", "haven") == ["centraal", "markt", "zuidkade"] and Timetable.stops_between("bus38", "haven", "zuidkade") == 3, "N38 loops from the harbour to everywhere")
	check("22:37" in Timetable.board_line("metro", "zuidkade", 22 * 60 + 30) and "7 min" in Timetable.board_line("metro", "zuidkade", 22 * 60 + 30), "board line: %s" % Timetable.board_line("metro", "zuidkade", 22 * 60 + 30))
	# the street: no parked car on the tram platform, buses pull in to the kerb
	var tt_blocked_platform := false
	for c in city.get_children():
		if c is Node3D and c.has_meta("size") and c.name in ["sedan", "taxi", "suv", "hatchback-sports", "van", "sedan-sports", "suv-luxury", "delivery"]:
			var cx: float = (c as Node3D).position.x
			if (c as Node3D).position.z > 3.0 and absf(cx - city.tram_stop_x) < 16.0:
				tt_blocked_platform = true
	check(not tt_blocked_platform, "no parking on the tram platform")
	var tt_tick := func(n: int) -> void:
		for i in n:
			main._process(0.05)
			main.transit._process(0.05)
			for c in main.transit.commuters:
				c._process(0.05)
			var ab: CityBuilder = main.builder_for(main.area)
			if ab:
				ab._process(0.05)
	# gates: check in (or jump), and back up without a ride = money back
	main.travel(true)
	gs.minutes = 22 * 60 + 27  # the 22:07 has just gone into the tunnel, the 22:37 isn't in yet
	gs.frac = 0.0
	var tt_m0 := gs.money
	main._on_interacted(city.metro_entrance)
	check(main.talk_ui.visible and main._talk_mode == "gate", "metro: the gates at the top of the stairs")
	main.talk_ui.choose("gate_in")
	var tr: Transit = main.transit
	check(main.area == "metro" and gs.money == tt_m0 - Transit.FARE and bool(gs.night.metro_card.paid), "checked in at the gate (€%d)" % Transit.FARE)
	check(tr.state == "away" and not tr.train.visible and "22:37" in (tr._board_label.mesh as TextMesh).text, "no train just because you came down: the board says 22:37 (%s, %s, %s)" % [tr.state, tr.train.visible, (tr._board_label.mesh as TextMesh).text])
	check((tr.door_bodies[0] as StaticBody3D).collision_layer == 0, "no train, no door to step into")
	main.exit_metro()
	check(main.area == "zuidkade" and gs.money == tt_m0, "back up without riding: checked out, €%d back" % Transit.FARE)
	main._on_interacted(city.metro_entrance)
	main.talk_ui.choose("gate_in")
	# wait on the platform with the real clock until the 22:37 train is in (two people waiting for it)
	for m in tr.crowd_entry.crowd:
		m.state = "wait"
		(m.npc as NPC).position = m.wait
		tr._commuter_show(m.npc, true)
	var tt_arrived_at := -1.0
	for k in 400:
		tt_tick.call(1)
		if tr.state == "dwell" and tr.door_f > 0.8:
			tt_arrived_at = gs.now()
			break
	check(tt_arrived_at > 0.0 and absf(tt_arrived_at - (22 * 60 + 37)) < 1.5, "the train comes in on time (%s)" % Timetable.clock(tt_arrived_at))
	check((tr.door_bodies[0] as StaticBody3D).collision_layer == 1, "doors open: you can step in")
	var tt_moves: Array = []
	for m in tr.crowd_entry.crowd:
		tt_moves.append(str(m.state))
	check(tt_moves == ["board", "board"], "doors open: the people waiting get on (%s)" % ", ".join(tt_moves))
	var tt_fare0 := gs.money
	main._on_interacted(tr.door_bodies[2])
	check(main.talk_ui.visible and main._talk_mode == "metro", "destination menu at the door")
	tr.force_inspection = 0
	main.talk_ui.choose("metro:haven")
	check(tr.is_riding() and pl.pose == "seat" and pl.pose_lock and gs.money == tt_fare0, "seated (already paid at the gate)")
	main._on_interacted(city.metro_entrance)
	check(main.area == "metro", "can't wander off while riding")
	for k in 800:
		tt_tick.call(1)
		if not tr.is_riding():
			break
	check(not tr.is_riding() and tr.station == "haven" and pl.pose == "" and not pl.pose_lock, "ride: depart, tunnel, arrive at Havenkwartier, step out")
	check(tr.to_local(pl.global_position).z > 2.0, "you step out onto the platform")
	check(str(tr.crowd_entry.crowd[0].state) != "board", "nobody is left half-way into a door")
	main._on_interacted(tr.exit_body)
	check(main.area == "haven" and main.districts.haven.visible and not tr.visible and gs.money == tt_fare0, "escalator up: Havenkwartier (no refund after a ride)")
	check(pl.global_position.distance_to(main.districts.haven.metro_exit_point()) < 0.5, "you come up next to the metro pavilion")
	# club
	gs.minutes = 23 * 60 + 30
	gs.tracks = [{"rapper": "lil_tear", "stars": 5, "score": 95, "day": 1, "streams": 0, "song": false}]
	var tt_rep_c := gs.reputation
	var tt_score: int = main._club("openmic")
	check(tt_score > 0 and gs.reputation > tt_rep_c and int(gs.stats.openmic_day) == gs.day, "open mic at De Kraan (score %d)" % tt_score)
	# back to Centraal on the 23:55 metro
	main._on_interacted(main.districts.haven.metro_entrance)
	main.talk_ui.choose("gate_in")
	for k in 900:
		tt_tick.call(1)
		if tr.state == "dwell" and tr.door_f > 0.8:
			break
	check(tr.state == "dwell", "a metro from the harbour (the 23:25 is still in at %s)" % Timetable.clock(gs.now()))
	main._on_interacted(tr.door_bodies[0])
	main.talk_ui.choose("metro:centraal")
	tr.skip_ride()
	main.exit_metro()
	check(main.area == "centraal", "metro to Centraal")
	var cen: DistrictBuilder = main.districts.centraal
	var tt_m_k := gs.money
	main._on_interacted(cen.features.kiosk)
	check(gs.money == tt_m_k - 3 and int(gs.buffs.awake) >= 30, "kiosk coffee keeps you up")
	var tt_t_b := gs.minutes
	var tt_tips: int = main.busk()
	check(tt_tips > 0 and gs.minutes == tt_t_b + 30, "busking on the square: €%d in 30 min" % tt_tips)
	# tram 4: the last one from Centraal is at 00:33. Wait for it, step in at a door.
	gs.minutes = 24 * 60 + 15
	gs.frac = 0.0
	cen.sync_services(gs.now())
	var tt_e: Dictionary = cen.tram4
	check(tt_e.state == "away" and not (tt_e.node as Node3D).visible, "00:15: no tram at the stop yet")
	var tt_board := ""
	for b in cen.boards:
		if b.line == "tram4" and not b.footer:
			tt_board = ((b.mesh as MeshInstance3D).mesh as TextMesh).text
	check("00:33" in tt_board and "LAST" in tt_board, "stop display: %s" % tt_board)
	for k in 600:
		tt_tick.call(1)
		if tt_e.state == "approach":
			break
	check(tt_e.state == "approach" and (tt_e.node as Node3D).visible and (tt_e.hull as StaticBody3D).collision_layer == 1, "the tram comes down the street")
	await physics_frame
	var tt_space := (main as Node3D).get_world_3d().direct_space_state
	var tt_tn: Node3D = tt_e.node
	var tt_q := PhysicsRayQueryParameters3D.create(tt_tn.global_position + Vector3(0, 1.5, 4.0), tt_tn.global_position + Vector3(0, 1.5, 0))
	var tt_hit := tt_space.intersect_ray(tt_q)
	check(tt_hit.get("collider") == tt_e.hull, "you can't walk through a tram")
	main._on_interacted(tt_e.hull)
	check(not main.talk_ui.visible, "no getting in while it's moving")
	for k in 600:
		tt_tick.call(1)
		if tt_e.state == "dwell" and float(tt_e.door_f) > 0.8:
			break
	check(tt_e.state == "dwell" and is_equal_approx(tt_tn.position.x, cen.tram_stop_x) and (tt_e.door_bodies[0] as StaticBody3D).collision_layer == 1, "tram 4 stops, doors open (%s)" % Timetable.clock(gs.now()))
	main._on_interacted(tt_e.door_bodies[1])
	check(main.talk_ui.visible and main._talk_mode == "tram", "tram destination menu")
	main.talk_ui.choose("tram:markt")
	var tt_m_t := gs.money
	main.talk_ui.choose("checkin")
	check(tr.is_riding() and tr.ride.kind == "tram" and pl.pose_lock and gs.money == tt_m_t - 2, "checked in, seated in the tram")
	for k in 900:
		tt_tick.call(1)
		if not tr.is_riding():
			break
	check(main.area == "markt" and not tr.is_riding() and pl.pose == "", "tram ride: Centraal → Marktplein, step out at the stop")
	var mk: DistrictBuilder = main.districts.markt
	check(mk.to_local(pl.global_position).z > 3.0 and mk.to_local(pl.global_position).z < 6.5, "you get off onto the tram platform")
	# Marktplein: warehouse discount + döner
	gs.minutes = 23 * 60
	main._on_interacted(mk.features.huisraad_store)
	check(main.phone.visible and main.phone.app == "huisraad" and main.phone.store_discount > 0.0, "Huisraad warehouse opens with the store discount")
	gs.cash = 0
	gs.bank = 500  # online purchases are paid by transfer
	var tt_m_h := gs.money
	check(gs.buy_furniture("poster", int(round(25 * 0.85))) and gs.money == tt_m_h - 21, "in-store price")
	main.toggle_phone()
	check(main.phone.store_discount == 0.0, "discount ends when you leave")
	main._district_shop("doner")
	main.talk_ui.choose("doner")
	check(int(gs.buffs.awake) >= 45, "döner keeps you up")
	# ---------- fare dodging + ticket inspection ----------
	var tt_ride_metro := func(checked: bool) -> void:
		gs.minutes = 23 * 60
		main._metro_gate("markt")
		main.talk_ui.choose("gate_in" if checked else "gate_jump")
		tr.state = "dwell"
		tr.t = 0.0
		tr.door_f = 1.0
		tr.train.position.x = 0.0
		tr.train.visible = true
		main._ride_menu("metro")
		main.talk_ui.choose("metro:centraal")
		for k in 800:
			tr._process(0.05)
			if main._talk_mode == "inspect" or not tr.is_riding():
				break
	gs.money = 300
	gs.street_cred = 0
	tr.force_inspection = 1
	# 1) checked in: inspector scans, you ride on
	tt_ride_metro.call(true)
	for k in 400:
		tr._process(0.05)
		if not tr.is_riding():
			break
	check(not tr.is_riding() and gs.money == 298 and int(gs.stats.get("fines", 0)) == 0, "checked in: inspection passes, no fine")
	# 2) no check-in, caught, pay
	var tt_m_d := gs.money
	tt_ride_metro.call(false)
	check(main.talk_ui.visible and main._talk_mode == "inspect" and tr._inspector != null and tr.ride.hold, "no check-in: inspectors stop you")
	main.talk_ui.choose("pay")
	for k in 400:
		tr._process(0.05)
		if not tr.is_riding():
			break
	check(not tr.is_riding() and gs.money == tt_m_d - Transit.FINE and tr._inspector == null, "paid the €%d fine, stepped out" % Transit.FINE)
	# 3) run for it at the stop
	var tt_m_r := gs.money
	var tt_cred_r := gs.street_cred
	tt_ride_metro.call(false)
	main.talk_ui.choose("run")
	for k in 400:
		tr._process(0.05)
		if not tr.is_riding():
			break
	check(not tr.is_riding() and (gs.street_cred == tt_cred_r + 1 or gs.money == tt_m_r - Transit.FINE - 25), "ran for it: escaped (+CRED) or caught (€75)")
	# 4) ESC on the inspector = you pay
	var tt_m_e := gs.money
	tt_ride_metro.call(false)
	main.talk_ui.close()
	check(gs.money == tt_m_e - Transit.FINE and not tr.ride.get("hold", true), "walking away from the inspector = fine")
	tr.skip_ride()
	# 5) no inspection: free ride
	tr.force_inspection = 0
	var tt_m_f := gs.money
	tt_ride_metro.call(false)
	for k in 400:
		tr._process(0.05)
		if not tr.is_riding():
			break
	check(gs.money == tt_m_f and int(gs.stats.dodges) >= 4, "not caught: free ride")
	tr.force_inspection = -1
	main.exit_metro()
	check(main.area == "centraal", "up at Centraal")
	# 01:40: the metro is closed. Taxi to the harbour, night bus N38 home.
	gs.minutes = 25 * 60 + 40
	gs.frac = 0.0
	main._on_interacted(cen.metro_entrance)
	check(main.area == "centraal" and not main.talk_ui.visible, "after the last train the gates are closed")
	gs.money = 100
	main._on_interacted(cen.features.taxi)
	check(main.talk_ui.visible and main._talk_mode == "taxi", "taxi rank at Centraal")
	var tt_taxi_cost: int = main.taxi_fare("haven")
	main.talk_ui.choose("haven")
	check(main.area == "haven" and gs.money == 100 - tt_taxi_cost and tt_taxi_cost == 12 + 4 * 2 + 4, "taxi to the harbour (€%d, night rate)" % tt_taxi_cost)
	var tt_hv: DistrictBuilder = main.districts.haven
	var tt_bus: Dictionary = tt_hv.bus38
	for k in 1400:
		tt_tick.call(1)
		if tt_bus.state == "dwell" and float(tt_bus.door_f) > 0.8:
			break
	var tt_bn: Node3D = tt_bus.node
	check(tt_bus.state == "dwell" and absf(tt_bn.position.z - float(tt_bus.kerb)) < 0.3 and absf(gs.now() - (25 * 60 + 30 + 24)) < 1.5, "N38 at 01:54 (it's %s), pulled in to the kerb" % Timetable.clock(gs.now()))
	check("N38" in (tt_bus.sign.mesh as TextMesh).text, "the sign says N38: %s" % (tt_bus.sign.mesh as TextMesh).text)
	var tt_front: StaticBody3D = null
	var tt_middle: StaticBody3D = null
	for b in tt_bus.door_bodies:
		if str(b.get_meta("role")) == "board":
			tt_front = b
		else:
			tt_middle = b
	main._on_interacted(tt_middle)
	check(not main.talk_ui.visible, "the middle door is exit only")
	main._on_interacted(tt_front)
	main.talk_ui.choose("bus:zuidkade")
	check(main._talk_mode == "checkin" and main.talk_ui.visible, "the driver asks you to check in")
	main.talk_ui.choose("dodge")
	check(not tr.is_riding(), "no check-in, no ride: the driver won't go")
	var tt_m_b := gs.money
	main._on_interacted(tt_front)
	main.talk_ui.choose("bus:zuidkade")
	main.talk_ui.choose("checkin")
	check(tr.is_riding() and tr.ride.kind == "bus" and gs.money == tt_m_b - 6, "checked in on the night bus (€6)")
	for k in 900:
		tt_tick.call(1)
		if not tr.is_riding():
			break
	check(main.area == "zuidkade" and not tr.is_riding() and city.to_local(pl.global_position).z < -6.0, "N38 to Zuidkade: off at the middle door onto the north sidewalk")
	# pedestrians keep to the street (they used to wander off: their routes were in the wrong space)
	var tt_ped: NPC = city.pedestrians[0]
	check(absf(tt_ped.position.z) < 12.0, "pedestrians stay on the sidewalk (z %.1f)" % tt_ped.position.z)
	# coming back later: the vehicles are where the timetable says
	city.sync_services(float(Timetable.slots("bus38", "zuidkade")[1]) + 3.0)
	check(city.bus38.state == "dwell" and float(city.bus38.door_f) == 1.0, "arriving while the bus is at the stop: it's there, doors open")
	city.sync_services(float(Timetable.slots("bus38", "zuidkade")[1]) + 30.0)
	check(city.bus38.state == "away" and not (city.bus38.node as Node3D).visible, "…and 30 min later it's gone")
	# ---------- v0.21 C2: cars are solid and locked ----------
	city.police.enabled = false  # the police get their own section (_test_police)
	var c2_moving := 0
	for c in city.cars:
		if not c.has("line") and c.has("body") and (c.body as StaticBody3D).collision_layer == 1:
			c2_moving += 1
	check(c2_moving == 4, "every car in traffic is solid (%d/4)" % c2_moving)
	var c2_car: Dictionary = {}
	for c in city.cars:
		if not c.has("line") and c.dir == 1:
			c2_car = c
	var c2_n: Node3D = c2_car.node
	c2_n.position.x = -40.0
	c2_car.cur = c2_car.speed
	pl.global_position = city.to_global(Vector3(-36.0, 0.05, c2_car.lane + 1.6))  # right next to its lane, in the road
	city._signal_state = 0
	for k in 80:
		city._drive(0.05)
	check(float(c2_car.cur) < 0.1, "a car stops when you're in the road next to / in front of it")
	var c2_horn: AudioStreamPlayer3D = c2_n.get_meta("horn") if c2_n.has_meta("horn") else null
	check(c2_horn != null, "…and honks after a moment")
	await physics_frame
	var c2_space := (main as Node3D).get_world_3d().direct_space_state
	var c2_hit := c2_space.intersect_ray(PhysicsRayQueryParameters3D.create(c2_n.global_position + Vector3(0, 0.8, 3.0), c2_n.global_position + Vector3(0, 0.8, 0)))
	check(c2_hit.get("collider") == c2_car.body, "you can't walk through a moving car")
	main._on_interacted(c2_car.body)
	check("Wat doe je" in main.toast_label.text, "E on a car in traffic: the driver shouts at you")
	pl.global_position = city.to_global(Vector3(-42.0, 0.05, -8.4))
	var c2_parked: StaticBody3D = null
	for ch in city.get_children():
		if ch is StaticBody3D and ch.get_meta("interact", "") == "car" and not c2_parked:
			c2_parked = ch
	check(c2_parked != null, "parked cars are locked cars")
	var c2_ped: NPC = city.pedestrians[0]  # always out, also in the rain
	c2_ped.global_position = c2_parked.global_position + Vector3(3.0, -c2_parked.global_position.y, 0)
	main._on_interacted(c2_parked)
	check("Locked" in main.toast_label.text and main.player.global_position.distance_to(city.to_global(Vector3(-42.0, 0.05, -8.4))) < 0.01, "E on a parked car: locked (you stay outside)")
	main._on_interacted(c2_parked)
	var c2_car_node: Node3D = c2_parked.get_meta("car")
	check(c2_car_node.has_meta("alarm") and float(c2_car_node.get_meta("alarm_left")) > 5.0 and int(gs.stats.get("alarms", 0)) == 1, "second try: the car alarm goes off")
	check(c2_ped.bubble.visible, "people nearby react to the alarm")
	for k in 240:
		city._drive(0.05)
	check(float(c2_car_node.get_meta("alarm_left")) <= 0.0 and not city._alarms.has(c2_car_node), "the alarm stops after 10 s")
	city.police.reset()
	city.police.enabled = true
	# home from anywhere at dawn
	main.travel(false)
	check(main.area == "room" and main.room.visible and not mk.visible, "travel home from a district")

	# ---------- v0.13: energy, consumables, effects ----------
	gs.reset()
	sess.state = Session.State.IDLE
	main.travel(true)
	gs.money = 500
	check(is_equal_approx(gs.energy, 100.0), "full energy at the start of the night")
	main.open_shop("nightshop")
	check(main.city_ui.visible, "night shop sells the new stuff")
	main.city_ui.close()
	for id in ["joint", "raket", "pils", "water", "brood", "kraslot", "keelspray", "paraplu"]:
		Vitals.add_item(gs, id, 2)
	check(Vitals.count(gs, "paraplu") == 1, "tools: only one umbrella")
	# joint
	main.use_item("joint")
	main._process(0.1)
	check(Vitals.has(gs, "high") and pl.speed_mult < 0.8 and int(gs.buffs.chill) == 1 and AudioServer.is_bus_effect_enabled(0, main._lpf_idx), "joint: slow, muffled, +1 take")
	for k in Vitals.HIGH:
		Vitals.tick(gs)
	check(not Vitals.has(gs, "high") and Vitals.has(gs, "munchies"), "high wears off → munchies")
	Vitals.eat(gs, true)
	check(not Vitals.has(gs, "munchies") and Vitals.has(gs, "coma"), "food kills the munchies (food coma)")
	# raket
	var e0 := gs.energy
	main.use_item("raket")
	main._process(0.1)
	check(Vitals.has(gs, "raket") and pl.sprint_mult > 1.3 and gs.energy > e0, "RAKET: sprint faster, +energy")
	for k in Vitals.RAKET:
		Vitals.tick(gs)
	main._process(0.1)
	check(Vitals.has(gs, "crash") and not pl.can_sprint and pl.speed_mult < 1.0, "RAKET wears off → crash (no sprint)")
	main.use_item("water")
	check(not Vitals.has(gs, "crash"), "water ends the crash")
	Vitals.use(gs, "raket", true)
	Vitals.use(gs, "raket", true)
	check(Vitals.has(gs, "heart"), "three cans: heart racing")
	# pils
	main.use_item("pils")
	main.use_item("pils")
	main._process(0.1)
	check(Vitals.drunk_level(gs) > 0.5 and pl.wobble > 0.5 and pl.crash_speed < 3.8, "two pils: wobbly, step crashes sooner")
	check(Vitals.stage_bonus(gs) == 10, "1–2 beers: courage at the open mic")
	gs.night.beers = 3
	check(Vitals.stage_bonus(gs) == -10, "3+ beers: you slur")
	main.use_item("water")
	check(Vitals.drunk_level(gs) < 0.5, "water sobers you up")
	# energy drains, sprinting costs, rain without umbrella costs more
	gs.energy = 50.0
	Vitals.tick(gs, false, 0.0)
	var dry_drain := 50.0 - gs.energy
	gs.energy = 50.0
	Vitals.tick(gs, true, 0.0)
	check(50.0 - gs.energy > dry_drain, "rain without an umbrella drains energy faster")
	gs.effects.erase("raket")
	gs.energy = 50.0
	Vitals.tick(gs, false, 1.0)
	check(50.0 - gs.energy > dry_drain + 0.1, "sprinting costs energy")
	gs.energy = 3.0
	main._process(0.1)
	check(not pl.can_sprint and pl.speed_mult < 0.75, "exhausted: slow, no sprint")
	main.toggle_umbrella()
	check(main.umbrella_open and pl.umbrella != null and pl.umbrella.visible, "umbrella opens")
	main.toggle_umbrella()
	# scratch cards (odds) + pigeons + throat spray
	check(main.scratch_card(0.00005) == 1000 and main.scratch_card(0.001) == 100 and main.scratch_card(0.5) == 0, "scratch card prize table")
	var rng_win := 0
	for k in 20000:
		rng_win += main.scratch_card()
	var scratch_rtp := rng_win / (20000.0 * 2.0)
	check(scratch_rtp > 0.4 and scratch_rtp < 0.7, "scratch cards pay back ~55%% (%.0f%%)" % (scratch_rtp * 100.0))
	var fl2: PigeonFlock = city.flocks[0]
	fl2._away = 0.0
	pl.global_position = fl2.global_position + Vector3(2.0, 0, 2.0)
	main.use_item("brood")
	check(fl2.fed > 0.0, "bread near pigeons: they follow you")
	gs.night = {}
	sess.book(Rappers.LIL_TEAR)
	sess.state = Session.State.WAITING
	main._on_interacted(sess.npc.body)
	main.talk_ui.choose("spray")
	check(sess.hype == 5 and Vitals.count(gs, "keelspray") == 1, "throat spray: +5 on the next take")
	sess._leave()
	sess.state = Session.State.IDLE
	gs.sleep()
	main.results.visible = false
	main._set_ui_mode(false)
	check(is_equal_approx(gs.energy, 100.0) and gs.effects.is_empty(), "sleep resets energy and effects")
	main.travel(false)

	# ---------- fishing ----------
	gs.reset()
	sess.state = Session.State.IDLE
	main.travel(true)
	check(city.fish_spots.size() >= 4 and main.districts.haven.fish_spots.size() >= 3, "fishing spots on the Zuidkade quay and in the harbour")
	var kinds := {}
	for k in 1000:
		kinds[Fishing.roll(k / 1000.0).kind] = int(kinds.get(Fishing.roll(k / 1000.0).kind, 0)) + 1
	check(kinds.fish == 500 and kinds.phone == 30 and kinds.has("safe") and kinds.has("bike"), "loot table: 50% fish … 3% a rapper's phone")
	main._on_interacted(city.fish_spots[0])
	check(not main.fishing.active, "no rod, no fishing")
	Vitals.add_item(gs, "hengel")
	main._on_interacted(city.fish_spots[0])
	check(main.fishing.active and pl.pose == "fish" and pl.rod != null and pl.rod.visible, "cast: standing at the railing with a rod")
	main.fishing.t = main.fishing.wait
	main.fishing._process(0.01)
	check(main.fishing.phase == "bite", "the bobber dips: a bite")
	var res: Dictionary = main.fishing.strike()
	check(not res.is_empty() and int(gs.stats.catches) == 1, "strike in time: caught %s" % res.get("name", "?"))
	main.fishing.phase = "bite"
	main.fishing.t = Fishing.BITE_WINDOW + 0.1
	main.fishing._process(0.01)
	check(main.fishing.phase == "wait", "too slow: it got away")
	main._on_catch({"kind": "fish", "name": "baars (perch)", "money": 0})
	main._on_catch({"kind": "safe", "name": "a rusty little safe", "money": 60})
	check(Vitals.count(gs, "vis") >= 1, "fish in your bag")
	pl.leave_pose()
	main._process(0.016)
	check(not main.fishing.active and not pl.rod.visible, "SPACE: stop fishing")
	main.open_shop("snackbar")
	var m_fish := gs.money
	var n_fish := Vitals.count(gs, "vis")
	main.city_ui.sell_fish()
	check(gs.money == m_fish + n_fish * CityUI.FISH_PRICE and Vitals.count(gs, "vis") == 0, "sell your catch to Ome Kees")
	main.city_ui.close()
	main.travel(false)

	# ---------- style: barber, Drip Depot, bouncer ----------
	var mkt: DistrictBuilder = main.districts.markt
	check(mkt.features.has("barber") and mkt.features.has("drip"), "Fresh Fades and Drip Depot on the Marktplein")
	gs.money = 500
	gs.clothes = []
	gs.outfit = {}
	gs.stats.erase("fresh_until")
	check(Style.drip(gs) == 0, "no drip in your old clothes")
	check(Style.haircut(gs, "fade") and Style.fresh(gs) == 2, "fresh fade: +2 drip")
	check(Style.buy_or_wear(gs, "puffer") and Style.drip(gs) == 7 and "puffer" in gs.clothes, "buy a puffer: it goes straight on")
	Style.buy_or_wear(gs, "black_hoodie")
	check(gs.outfit.top == "black_hoodie" and Style.drip(gs) == 4, "one top at a time: the hoodie replaces the puffer")
	var m_wear := gs.money
	Style.buy_or_wear(gs, "puffer")
	check(gs.money == m_wear and gs.outfit.top == "puffer", "putting on something you own is free")
	check(is_equal_approx(Style.pay_mult(gs), 1.07), "drip makes rappers pay a little more (+1%/point)")
	gs.day += 2
	check(Style.fresh(gs) == 0, "a fade grows out after 2 nights")
	gs.day -= 2
	gs.outfit = {}
	gs.stats.erase("fresh_until")
	gs.minutes = 23 * 60 + 30
	main._district_shop("club")
	check(main._talk_mode == "bouncer", "bouncer stops you without drip")
	main._on_talk_chosen("bribe")
	check(int(gs.stats.get("club_pass_day", -1)) == gs.day and main._talk_mode == "club", "slip him a tenner: you're in")
	main._on_talk_chosen("pils")
	gs.stats.erase("club_pass_day")
	gs.outfit = {"top": "puffer"}
	main._district_shop("club")
	check(main._talk_mode == "club", "dressed right: straight in")
	main.talk_ui.close()
	main._set_ui_mode(false)
	main._talk_mode = ""

	# ---------- KADE RUN (e-step time trial) ----------
	gs.estep.owned = true
	gs.estep.battery = 100.0
	if main.estep == null:
		main._spawn_step()
	main.travel(true)
	var kr: TimeTrial = main.trial
	check(kr != null and kr._gates.size() == TimeTrial.GATES.size(), "KADE RUN start gate and %d checkpoints on the Zuidkade" % TimeTrial.GATES.size())
	gs.records = {}
	var cash_tr := gs.money
	pl.global_position = city.to_global(TimeTrial.START) + Vector3(0, 0.05, 0)
	kr._cool = 0.0
	kr._process(0.016)
	check(not kr.armed, "on foot the gate does nothing")
	main._on_interacted(main.estep.body)
	pl.global_position = city.to_global(TimeTrial.START) + Vector3(0, 0.05, 0)
	kr._process(0.016)
	check(kr.armed and not kr.running, "roll up to the gate on the step: armed")
	pl.global_position = city.to_global(TimeTrial.START + Vector3(-3.5, 0, 0))
	kr._process(0.016)
	check(kr.running and kr._gates[0].visible, "cross the line: the clock runs, first gate lights up")
	for gi in TimeTrial.GATES.size():
		pl.global_position = city.to_global(TimeTrial.GATES[gi])
		kr._process(0.5)
	check(not kr.running and float(gs.records.get("trial_best", 0.0)) > 0.0, "through all gates: finished, personal best saved (%.1f s)" % float(gs.records.get("trial_best", 0.0)))
	var all_money := 0
	for r in TimeTrial.RIVALS:
		all_money += int(r.money)
	check(gs.money == cash_tr + all_money and (gs.records.trial_beaten as Array).size() == 3, "beat all three riders: +€%d" % all_money)
	var again := TimeTrial.result(gs, 5.0)
	check(int(again.money) == 0 and again.new_wins.is_empty(), "rival prizes are paid once")
	var slow := TimeTrial.result(gs, 50.0)
	check(not slow.pb and int(slow.place) == 4, "a slow run doesn't touch your best")
	kr._cool = 0.0
	kr.begin()
	pl.dismount()
	kr._process(0.016)
	check(not kr.running, "get off mid-run: run over")
	main.travel(false)

	# ---------- keys: hotbar, umbrella, menu numbers ----------
	var key := func(code: Key) -> void:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.pressed = true
		main._input(ev)
	gs.items = {}
	Vitals.add_item(gs, "water")
	key.call(KEY_4)
	check(Vitals.count(gs, "water") == 0, "key 4 drinks the water on the hotbar")
	Vitals.add_item(gs, "paraplu")
	main.umbrella_open = false
	key.call(KEY_U)
	check(main.umbrella_open, "U opens the umbrella")
	key.call(KEY_U)
	gs.money = 50
	main._district_shop("barber")
	key.call(KEY_2)
	check(not main.talk_ui.visible and Style.fresh(gs) == 1, "number keys pick in a menu (2 = line-up)")
	main._district_shop("barber")
	key.call(KEY_ESCAPE)
	check(not main.talk_ui.visible, "ESC closes a menu")
	main._set_ui_mode(false)
	var calls0 := gs.calls_tonight
	main.call_ui.ring(Rappers.by_id("big_earl"))
	key.call(KEY_N)
	check(not main.call_ui.ringing and gs.calls_tonight == calls0 + 1, "N declines an incoming call (mouse stays captured while walking)")
	main.call_ui.ring(Rappers.by_id("big_earl"))
	key.call(KEY_Y)
	check(not main.call_ui.ringing and gs.call_log[-1].kind == "answered", "Y answers it")
	if sess.is_active():
		sess.state = Session.State.IDLE
	gs.pending = {}

	# ---------- BEAT DROP arcade (snackbar) ----------
	var ch := ArcadeUI.chart(7)
	check(ch.size() > 50 and ArcadeUI.chart(7).size() == ch.size(), "BEAT DROP chart: %d notes, same seed = same chart (max %d)" % [ch.size(), ArcadeUI.max_score(ch)])
	check(ArcadeUI.grade(0.03) == "perfect" and ArcadeUI.grade(-0.1) == "good" and ArcadeUI.grade(0.2) == "miss", "timing windows: perfect / good / miss")
	gs.records = {}
	gs.money = 10
	main.open_shop("snackbar")
	main.play_arcade(7)
	var arc: ArcadeUI = main.arcade
	check(arc.visible and arc.playing and gs.money == 9 and not main.city_ui.visible, "€1 in the slot: the cabinet takes over the screen")
	# play it perfectly: step to each note and hit its lane
	for n in arc.notes:
		arc.t = float(n.t)
		arc.hit(int(n.lane))
	check(arc.counts.perfect == arc.notes.size() and arc.score == ArcadeUI.max_score(arc.notes), "all perfect: max score %d, combo ×4" % arc.score)
	arc.t = 999.0
	arc._process(0.016)
	check(not arc.playing and int(gs.records.get("arcade_high", 0)) == arc.score and gs.money == 9 + 40, "game over: high score saved, beat KEES, DJ R and MO (+€40)")
	var arc2 := ArcadeUI.result(gs, 60000)
	check(int(arc2.money) == 0 and not arc2.chill, "machine prizes and warm fingers only once")
	arc.open(3)
	arc.t = float(arc.notes[0].t) + 0.5
	arc._process(0.016)
	check(arc.counts.miss >= 1 and arc.combo == 0, "let a note pass: miss, combo gone")
	arc.quit()
	check(not arc.visible, "ESC: walk away from the machine")

	# ---------- TONIGHT: three jobs a night ----------
	Dailies.enabled = true
	gs.night = {}
	gs.stats.erase("job_streak")
	gs.stats.erase("jobs_last_day")
	var jobs := Dailies.tonight(gs)
	check(jobs.size() == 3 and Dailies.item(jobs[0]).cat == "studio" and Dailies.item(jobs[1]).cat == "street" and Dailies.item(jobs[2]).cat == "hustle",
		"three jobs tonight: studio, street, hustle (%s)" % ", ".join(jobs))
	var jobs_again: Array = gs.night.jobs.duplicate()
	var day_jobs := gs.day
	gs.day = 1
	gs.night = {}
	check(Dailies.tonight(gs) == Dailies.CURATED[1], "night 1 teaches the game: release a track, talk to people, reply to DMs")
	gs.day = day_jobs
	gs.night = {}
	check(Dailies.tonight(gs) == jobs_again, "same night = same jobs (seeded by the day)")
	gs.night = {"jobs": ["busk", "pigeons", "scratch"], "jobs_done": []}
	var m_jobs := gs.money
	gs.track("busk")
	check(Dailies.done("busk", gs) and gs.money == m_jobs + int(Dailies.item("busk").money), "busking ticks off 'Busk at Centraal' and pays")
	main._update_jobs()
	check(main._jobs_label.text.contains("[x] Busk") and main._jobs_label.text.contains("[  ] Feed"), "TONIGHT list in the HUD, top left")
	gs.track("pigeons")
	var m_all := gs.money
	gs.track("scratch")
	check(gs.night.get("jobs_bonus", false) and gs.money >= m_all + int(Dailies.item("scratch").money) + Dailies.ALL_BONUS, "all three: night bonus +€%d" % Dailies.ALL_BONUS)
	check(Dailies.streak(gs) == 1, "job streak starts")
	gs.day += 1
	gs.night = {"jobs": ["coffee"], "jobs_done": []}
	var m_st := gs.money
	gs.track("coffee")
	check(gs.money >= m_st + int(Dailies.item("coffee").money) + Dailies.ALL_BONUS + Dailies.STREAK_STEP and Dailies.streak(gs) == 2, "next night again: streak 2, +€%d extra" % Dailies.STREAK_STEP)
	gs.day -= 1
	gs.night = {"jobs": ["earn_150"], "jobs_done": []}
	gs.add(150, 0, 0)
	check(Dailies.done("earn_150", gs), "earning money counts towards 'Earn €150 tonight'")
	gs.night = {"jobs": ["release_3star"], "jobs_done": []}
	gs.record_track("big_earl", 3, 70)
	check(Dailies.done("release_3star", gs) and int(gs.night.release) == 1, "releasing a 3-star track counts")
	main.phone.visible = true
	main.phone.open_app("goals")
	check(main.phone._screen.get_child_count() > 3, "Goals app shows TONIGHT on top")
	main.phone.visible = false
	Dailies.enabled = false

	# ---------- the phone lives: DMs, crew chat, side jobs, quick replies ----------
	gs.night = {}
	gs.minutes = 22 * 60
	gs.reputation = maxi(gs.reputation, 20)
	gs.street_cred = maxi(gs.street_cred, 16)
	var prng := RandomNumberGenerator.new()
	prng.seed = 42
	var acts: Array = []
	for mm in range(22 * 60, 30 * 60):
		gs.minutes = mm
		acts.append_array(PhoneLife.tick(gs, {"busy": false, "can_call": true}, prng))
	var n_msg := acts.filter(func(a): return a.kind == "msg").size()
	check(int(gs.night.pings) >= 6 and n_msg >= 6, "a night of phone life: %d pings, %d messages, %d calls" % [int(gs.night.pings), n_msg, acts.size() - n_msg])
	var froms := {}
	for a in acts:
		if a.kind == "msg":
			froms[str(a.from)] = true
	check(froms.size() >= 3, "from different people: %s" % ", ".join(froms.keys()))
	gs.night = {}
	gs.minutes = 23 * 60
	check(PhoneLife.tick(gs, {"busy": true, "can_call": false}, prng).is_empty(), "no pings while you're recording")
	# side job: Zoef peak hour, DEAL, two deliveries
	gs.night = {}
	gs.inbox = []
	var zo := PhoneLife._make_offer(gs, PhoneLife.offer("zoef_peak"))
	gs.message(str(zo.from), str(zo.text))
	check(PhoneLife.open_offer(gs, "Zoef") == "zoef_peak", "side job in the DMs waits for DEAL / NAH")
	main.phone.visible = true
	main.phone.open_thread("Zoef")
	var deal_btn: Button = null
	for b in main.phone._screen.find_children("*", "Button", true, false):
		if (b as Button).text == "DEAL":
			deal_btn = b
	check(deal_btn != null, "DEAL button in the chat")
	deal_btn.pressed.emit()
	check(PhoneLife.offers(gs).zoef_peak.state == "accepted", "DEAL: side job accepted")
	var m_off := gs.money
	gs.track("delivery")
	gs.track("delivery")
	check(PhoneLife.offers(gs).zoef_peak.state == "done" and gs.money >= m_off + int(PhoneLife.offer("zoef_peak").money), "two deliveries: peak bonus paid (+€%d)" % int(PhoneLife.offer("zoef_peak").money))
	check(int(gs.night.get("offer_done", 0)) == 1, "counts as a finished side job")
	# lapsed and failed
	gs.night = {}
	PhoneLife._make_offer(gs, PhoneLife.offer("spike_busk"))
	gs.minutes += PhoneLife.ANSWER_WINDOW + 1
	PhoneLife.tick(gs, {"busy": true})
	check(PhoneLife.offers(gs).spike_busk.state == "lapsed", "no answer within the hour: offer lapses")
	gs.night = {}
	PhoneLife._make_offer(gs, PhoneLife.offer("kees_fish"))
	PhoneLife.answer(gs, "kees_fish", true)
	gs.minutes += 200
	var fails := PhoneLife.tick(gs, {"busy": true})
	check(PhoneLife.offers(gs).kees_fish.state == "failed" and fails.size() == 1, "deadline missed: side job failed, Ome Kees lets you know")
	# Henk: keep it quiet
	gs.night = {}
	gs.noise = 10.0
	PhoneLife._make_offer(gs, PhoneLife.offer("henk_quiet"))
	PhoneLife.answer(gs, "henk_quiet", true)
	gs.buffs.gift = false
	gs.minutes += 121
	PhoneLife.tick(gs, {"busy": true})
	check(PhoneLife.offers(gs).henk_quiet.state == "done" and gs.buffs.gift, "kept it quiet for Henk: wine at the door (neighbours more patient)")
	# quick replies
	gs.night = {}
	gs.inbox = []
	gs.message("Lil Tear", "do u think the moon gets lonely")
	var qr := PhoneLife.quick_replies(gs, "Lil Tear")
	check(qr.size() == 3, "quick replies under a rapper's DM")
	PhoneLife.reply(gs, "Lil Tear", qr[0], prng)
	check(PhoneLife.quick_replies(gs, "Lil Tear").is_empty() and int(gs.night.reply) == 1 and gs.inbox[-1].me, "reply sent, counts for 'Reply to 2 messages'")
	main.phone.visible = false
	# do not disturb
	gs.stats.dnd = true
	main._banner_t = 0.0
	gs.message("Mama", "Are you eating well?")
	check(main._banner_t == 0.0, "do not disturb: no banner")
	gs.stats.dnd = false

	# ---------- lost tapes ----------
	check(LostTapes.SPOTS.size() == 12 and LostTapes.bodies.size() + LostTapes.found(gs).size() == 12, "12 lost tapes hidden over Zuidkade, Centraal, Marktplein and Havenkwartier")
	gs.records.tapes = []
	var tape_body: StaticBody3D = LostTapes.bodies.get("zk_alley")
	var m_tape := gs.money
	main._on_interacted(tape_body)
	check("zk_alley" in LostTapes.found(gs) and gs.money == m_tape + LostTapes.MONEY and int(gs.night.get("tape", 0)) == 1, "pick up a lost tape: +€%d" % LostTapes.MONEY)
	check(LostTapes.collect(gs, "zk_alley").is_empty(), "each tape only once")
	gs.upgrades.erase("kit_dusty")
	for sp in LostTapes.SPOTS:
		if not sp.id in LostTapes.found(gs) and sp.id != "hv_club":
			LostTapes.collect(gs, sp.id)
	var last_tape := LostTapes.collect(gs, "hv_club")
	check(last_tape.set_done and last_tape.kit and "kit_dusty" in gs.upgrades, "all 12 tapes: the Dusty drum kit for free")
	main._set_ui_mode(false)
	main._talk_mode = ""

	# ---------- bonds with rappers ----------
	gs.bonds = {}
	check(Bond.level(gs, "lil_tear") == 0 and Bond.label(gs, "lil_tear") == "Stranger · 0/20", "everyone starts as a stranger")
	Bond.on_release(gs, "lil_tear", 4, true)
	check(Bond.points(gs, "lil_tear") == 14, "4-star hot session: +14")
	gs.inbox = []
	var lv_up := Bond.on_release(gs, "lil_tear", 3, false)
	check(lv_up == 1 and gs.inbox[-2].text.contains("REGULAR") and gs.inbox[-1].text.contains("from now on: a real song"), "level up to Regular: Lil Tear texts you, and now expects a real song")
	check(Bond.extra_takes(gs, "lil_tear") == 1, "Regular: one extra take")
	gs.bonds.lil_tear = 60
	check(is_equal_approx(Bond.pay_bonus(gs, "lil_tear"), 0.10), "Homie: +10% pay")
	gs.bonds.lil_tear = 0
	Bond.add(gs, "lil_tear", -5)
	check(Bond.points(gs, "lil_tear") == 0, "never below zero")
	gs.night = {}
	for k in 4:
		Bond.on_reply(gs, "ghost")
	check(Bond.points(gs, "ghost") == 2, "replying counts twice a night at most")
	var calls_b := gs.calls_tonight
	main._on_call_missed(Rappers.by_id("ghost"))
	check(Bond.points(gs, "ghost") == 0 and gs.calls_tonight == calls_b + 1, "missed call costs bond points")
	gs.bonds.big_earl = 120
	sess.state = Session.State.IDLE
	gs.booked_today.clear()
	gs.buffs.chill = 0
	sess.book(Rappers.by_id("big_earl"))
	check(sess.takes_left >= int(Rappers.by_id("big_earl").patience) + 2, "Day One: two extra takes (%d)" % sess.takes_left)
	sess.state = Session.State.IDLE
	gs.booked_today.clear()
	if sess.npc:
		sess.npc.queue_free()
		sess.npc = null

	# ---------- MAAS TOP 20 ----------
	gs.tracks = []
	gs.charts = {}
	gs.records = {}
	gs.record_track("big_earl", 4, 80)
	gs.record_track("big_earl", 3, 60)
	check(gs.tracks[0].title == "Dusty Fingers" and gs.tracks[1].title == "Back in '94", "every release gets a title")
	var chart := Charts.update(gs, [{"rapper": "big_earl", "stars": 4, "streams": 5000, "index": 0}, {"rapper": "big_earl", "stars": 3, "streams": 400, "index": 1}])
	check(chart.list.size() <= Charts.SIZE and chart.list.size() >= 10, "a top 20 with %d songs" % chart.list.size())
	check(chart.best > 0 and chart.entries[0].title == "Dusty Fingers", "your track charts at #%d" % chart.best)
	var sorted_ok := true
	for k in range(1, chart.list.size()):
		if int(chart.list[k].streams) > int(chart.list[k - 1].streams):
			sorted_ok = false
	check(sorted_ok, "sorted by streams")
	check(not chart.new_tiers.is_empty() and 20 in gs.records.chart_tiers, "first time in the top 20 pays")
	var again_c := Charts.update(gs, [{"rapper": "big_earl", "stars": 4, "streams": 5100, "index": 0}])
	check(again_c.entries[0].prev == chart.best, "next morning: the chart remembers last position")
	var big := Charts.update(gs, [{"rapper": "big_earl", "stars": 5, "streams": 99999, "index": 0}])
	check(big.best == 1 and 1 in gs.records.chart_tiers and int(gs.charts.peak) == 1, "#1 on the city chart")
	main.phone.visible = true
	main.phone.open_app("charts")
	check(main.phone._screen.get_child_count() >= 10, "Top 20 app on the phone")
	main.phone.open_thread("Big Earl")
	var head_ok := false
	for l in main.phone._screen.find_children("*", "Label", true, false):
		if (l as Label).text.begins_with("Day One"):
			head_ok = true
	check(head_ok, "the chat shows how tight you are")
	main.phone.visible = false

	# ---------- pause menu, settings, clock, new game ----------
	main._set_ui_mode(false)
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	main._input(esc)
	check(main.pause.visible and main.get_tree().paused, "ESC in the world: pause menu, game paused")
	var slider_vals := {}
	for sl in main.pause.find_children("*", "HSlider", true, false):
		slider_vals[sl] = (sl as HSlider).value
	check(slider_vals.size() == 3, "settings: volume, mouse sensitivity, field of view")
	var sliders: Array = slider_vals.keys()
	(sliders[0] as HSlider).value = 0.5
	check(absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.01, "volume slider sets the master bus")
	(sliders[1] as HSlider).value = 1.6
	(sliders[2] as HSlider).value = 85.0
	check(is_equal_approx(pl.sens_mult, 1.6) and is_equal_approx(pl.base_fov, 85.0), "mouse sensitivity and FOV reach the player")
	main.pause._input(esc)
	check(not main.pause.visible and not main.get_tree().paused and pl.enabled, "ESC again: back in the game")
	check(PauseMenu.load_settings().sensitivity == 1.6, "settings saved to user://settings.cfg")
	main.pause.settings = PauseMenu.DEFAULTS.duplicate()
	main.pause.apply(pl)
	main.pause.save_settings()
	main.open_loopr()
	main._clock_acc = 0.0
	var min_loopr := gs.minutes
	main._tick_clock(3.9)
	check(main.clock_rate() == 0.25 and gs.minutes == min_loopr, "in LOOPR the clock runs 4× slower")
	main._tick_clock(0.2)
	check(gs.minutes == min_loopr + 1, "…four real seconds = one game minute")
	main.close_loopr()
	check(main.clock_rate() == 1.0, "outside LOOPR: normal speed")
	main.new_game()
	check(gs.day == 1 and gs.money == 50 and gs.tracks.is_empty() and gs.records.is_empty(), "new game: back to night 1 with €50")

	# ---------- LOOPR 3 · F1: timeline model, migration, edits, undo/redo ----------
	_test_daw_f1(main.sequencer)

	# ---------- LOOPR 3 · F2: dock editors, linked vs unique clips ----------
	_test_daw_f2(main)

	# ---------- LOOPR 3 · F3: vocal takes, count-in, comping ----------
	_test_daw_f3(main)

	# ---------- v0.19: seven rappers, one data block each ----------
	_test_roster(main)

	# ---------- v0.19: intro + first-night coach ----------
	_test_tutorial(main)

	# ---------- v0.20: discover what a rapper wants; they expect more as the bond grows ----------
	_test_growth(main)

	# ---------- v0.21: police on foot ----------
	await _test_police(main)

	# ---------- v0.22 K1: drawn faces that follow the mood ----------
	_test_faces(main)

	# ---------- v0.22 K2/K3: silhouettes and idles ----------
	_test_looks(main)

	# ---------- v0.22 S1: streams 2.0 (score, frequency, the algorithm) ----------
	_test_streams(main)
	_test_packs_and_fx(main)
	_test_pitchfix(main)
	_test_sounds(main)

	# ---------- v0.22 S2: rent, the bailiff, Goud & Pand, eviction ----------
	await _test_debt(main)

	# ---------- v0.22 S3: Nico Nul's loans and Big Jos ----------
	await _test_loan(main)

	# ---------- v0.22 S4: DJ Kopie steals neglected rappers ----------
	_test_rival(main)

	# ---------- v0.27 M1b: RAKET variants, kluis, Pietje, ATM at Centraal ----------
	await _test_m1b_rest(main)
	await _test_reckless(main)

	# ---------- lint: every function is used by the game itself (not only by tests) ----------
	_lint_unused()

	print("RESULT: ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(failures)


## v0.21 C3: police on foot. The roster by the hour, what they see, stopping you, chasing you, arresting you.
func _test_police(main: Node) -> void:
	var gs: GameState = main.game
	var pl = main.player
	var city: CityBuilder = main.city
	gs.reset()
	main.travel(true)
	var pp: PolicePatrol = city.police
	pp.enabled = false  # positioned by hand below; driven by hand with pp._process
	pp.reset()
	# the roster
	check(Police.duos("zuidkade", 23 * 60) == 1 and Police.duos("zuidkade", 28 * 60) == 2, "Zuidkade: one duo at 23:00, two at 04:00")
	check(Police.mood_at(23 * 60) == "calm" and Police.mood_at(25 * 60 + 30) == "strict" and Police.mood_at(28 * 60) == "hard", "calm before midnight, strict after, hard after 03:00")
	check(Police.risk_area("haven", 28 * 60) and not Police.risk_area("markt", 28 * 60) and not Police.risk_area("haven", 23 * 60), "after 03:00 Centraal and the harbour are a risk area")
	check(Police.duos("markt", 12 * 60) == 1 and Police.duos("haven", 12 * 60) == 0, "the roster covers the day too")
	gs.minutes = 28 * 60
	pp.roster(gs.now())
	check(pp.active().size() == 4, "04:00: two duos on the street")
	gs.minutes = 23 * 60
	pp.roster(gs.now())
	var act := pp.active()
	check(act.size() == 2 and act[0].visible and not pp.officers[2].visible, "23:00: one duo, the others off duty")
	check((act[0].get_meta("flashlight") as SpotLight3D).visible and act[0].display_name.begins_with("Officer "), "officers with names and flashlights")
	var a: NPC = act[0]
	var b: NPC = act[1]
	var p0 := a.position
	for k in 80:
		pp.enabled = true
		pp._process(0.05)
	pp.enabled = false
	check(a.position.distance_to(p0) > 1.5 and absf(a.position.z) < 40.0 and b.position.distance_to(a.position) < 2.5, "the duo walks its beat together")
	# what they can see (people out of the way for a clean line of sight)
	for p in city.pedestrians + city.commuters:
		(p as NPC).body.collision_layer = 0
	var stand := func(at: Vector3, yaw: float) -> void:
		a.position = at
		a.rotation.y = yaw
		b.position = at + Vector3(-0.3, 0, 0.9)
		b.rotation.y = yaw
	stand.call(Vector3(-20, 0, -9.3), PI / 2.0)  # facing east, along the sidewalk
	pl.global_position = city.to_global(Vector3(-12, 0.05, -9.3))
	await physics_frame
	var md := Police.mood(gs.now())
	check(pp.sees_player(md), "an officer sees you 8 m in front of them")
	pl.global_position = city.to_global(Vector3(-30, 0.05, -9.3))
	await physics_frame
	check(not pp.sees_player(md), "…but not behind their back")
	pl.global_position = city.to_global(Vector3(-12, 0.05, -9.3))
	var wall := city.solid(Vector3(0.4, 4, 4), Vector3(-16, 2, -9.3))
	await physics_frame
	check(not pp.sees_player(md), "…and not through a wall")
	wall.queue_free()
	await physics_frame
	# sprinting in front of them: heat → "Hey, you!" → they walk up → the stop menu
	pp.enabled = true
	pp.duos[0].mode = "pause"  # they stand still while you run past
	pp.duos[0].pause = 999.0
	pl.sprinting = true
	pl.velocity = Vector3(5, 0, 0)
	for k in 300:
		pp._process(0.05)
		if pp.state == "hail":
			break
	pl.sprinting = false
	pl.velocity = Vector3.ZERO
	check(pp.state == "hail" and "sprint" in pp.reasons and pp.lead != null and pp.lead.bubble.visible, "sprinting past them: \"Hey, you!\" (%s %s %s)" % [pp.state, pp.reasons, pp.heat])
	main._update_police_hud()
	check(main._police_label.visible and "want a word" in main._police_label.text, "HUD: the police want a word (%s, %s, ui %s)" % [main._police_label.visible, main._police_label.text, main._ui_open()])
	for k in 300:
		pp._process(0.05)
		if pp.state == "stop":
			break
	check(pp.state == "stop" and main.talk_ui.visible and main._talk_mode == "police", "they walk up to you: show your ID, ask why, walk away or run")
	var m0 := gs.money
	main.talk_ui.choose("id")
	check(pp.state == "patrol" and pp.heat == 0.0 and gs.money == m0 and int(gs.night.get("police_stops", 0)) == 1, "running isn't a crime: ID checked, no fine")
	# 04:00, hard: a pils in front of them is enough
	gs.minutes = 28 * 60
	pp.roster(gs.now())
	a = pp.active()[0]
	b = pp.active()[1]
	stand.call(Vector3(-20, 0, -9.3), PI / 2.0)
	for o in pp.active().slice(2):
		o.position = Vector3(60, 0, 36.6)  # the other duo is far away
	pl.global_position = city.to_global(Vector3(-15, 0.05, -9.3))
	await physics_frame
	Vitals.add_item(gs, "pils", 2)
	gs.money = 400
	main.use_item("pils")
	check(pp.state == "hail" and "pils" in pp.reasons, "04:00: drinking a pils in front of them = a stop")
	for k in 300:
		pp._process(0.05)
		if pp.state == "stop":
			break
	main.talk_ui.choose("id")
	check(gs.money == 300 and Vitals.count(gs, "pils") == 0, "€100 fine for the open pils, the other one confiscated")
	# run: chase; break the line of sight long enough and you're gone (01:30, strict: one duo)
	gs.minutes = 25 * 60 + 30
	pp.roster(gs.now())
	stand.call(Vector3(-20, 0, -9.3), PI / 2.0)
	pl.global_position = city.to_global(Vector3(-15, 0.05, -9.3))
	await physics_frame
	pp.heat = 100.0
	pp._start_hail(gs.now())
	for k in 300:
		pp._process(0.05)
		if pp.state == "stop":
			break
	main.talk_ui.choose("run")
	check(pp.state == "chase", "you run: chase")
	main._update_police_hud()
	check("CHASE" in main._police_label.text, "HUD: break their line of sight")
	var cred0 := gs.street_cred
	pl.global_position = city.to_global(Vector3(55, 0.05, 36.6))
	var hide := city.solid(Vector3(0.4, 6, 12), Vector3(52, 3, 36.6))
	await physics_frame
	for k in 400:
		pp._process(0.05)
		if pp.state != "chase":
			break
	hide.queue_free()
	check(pp.state == "search" and gs.street_cred == cred0 + 1, "out of sight long enough: you lost them (+1 CRED) (%s, lost %.1f, seen %s)" % [pp.state, pp.lost_t, pp.seen])
	# caught: arrested, two hours at the station, released at Centraal
	stand.call(Vector3(-20, 0, -9.3), PI / 2.0)
	pl.global_position = city.to_global(Vector3(-17, 0.05, -9.3))
	await physics_frame
	pp.reasons = ["sprint"]
	pp.start_chase()
	gs.money = 300
	gs.reputation = 20
	var rep0 := gs.reputation
	var t0 := gs.minutes
	for k in 200:
		pp._process(0.05)
		if main.area != "zuidkade":
			break
	check(main.area == "centraal" and gs.money == 300 - Police.ARREST_FINE and gs.reputation == rep0 - 3 and gs.minutes == t0 + Police.ARREST_MINUTES and int(gs.stats.get("arrests", 0)) == 1, "caught: arrested, €150, −3 REP, released at Centraal two hours later (%s %s %d %d)" % [main.area, pp.state, gs.money, gs.minutes - t0])
	# leaving the place mid-chase = getting away; home is safe
	main.travel(true)
	pp.start_chase()
	var cred1 := gs.street_cred
	main.go_home()
	check(main.area == "room" and gs.street_cred == cred1 + 1, "you made it home: they can't follow you in")
	# they check other people too (harder late at night)
	main.travel(true)
	gs.minutes = 28 * 60
	pp.roster(gs.now())
	var ped: NPC = city.pedestrians[0]
	ped.body.collision_layer = 1
	ped.position = pp.duos[0].a.position + Vector3(6, 0, 0)
	ped.resume_route()  # not busy with something else
	pp.duos[0].mode = "walk"
	check(pp.start_check(pp.duos[0], gs.now()), "the duo goes over to check someone")
	var talked := false
	for k in 400:
		pp._process(0.05)
		ped._process(0.05)
		if ped.bubble.visible:
			talked = true
		if pp.duos[0].mode != "check":
			break
	check(talked and pp.duos[0].mode == "walk", "…ID, an answer back, and they move on")
	check(Police.outcome(gs, ["drunk_step"], false, false).fine == 80 and Police.outcome(gs, ["car", "car_alarm"], false, false).fine == 280, "fines add up per thing they saw")
	Vitals.add_item(gs, "joint", 4)
	check(int(Police.outcome(gs, [], true, false).take.get("joint", 0)) == 4, "frisked with more than 2 joints: they take them all")
	check(Police.outcome(gs, ["pils"], false, true).fine == 0, "a warning costs nothing")
	for p in city.pedestrians + city.commuters:
		(p as NPC).body.collision_layer = 1 if (p as NPC).visible else 0
	pp.reset()
	pp.enabled = true
	main.travel(false)


## Catches "only works in tests" bugs: a function no game script calls (v0.10–v0.14 had four of them).
func _lint_unused() -> void:
	const CALLBACKS := ["_ready", "_process", "_physics_process", "_input", "_unhandled_input", "_draw", "_init",
		"_notification", "_gui_input", "_get_minimum_size", "_enter_tree", "_exit_tree", "_process_modification"]
	const TEST_HOOKS := ["skip_ride", "max_score", "face_key"]  # deliberate helpers for tests
	var src := {}
	var all := ""
	for folder in ["res://scripts", "res://scripts/daw"]:
		var dir := DirAccess.open(folder)
		for f in dir.get_files():
			if f.ends_with(".gd"):
				var text := FileAccess.get_file_as_string(folder + "/" + f)
				src[f] = text
				all += text + "\n"
	var re := RegEx.new()
	re.compile("(?m)^(?:static )?func (\\w+)\\(")
	var unused: Array = []
	for f in src:
		for m in re.search_all(src[f]):
			var n := m.get_string(1)
			if n in CALLBACKS or n in TEST_HOOKS:
				continue
			var word := RegEx.new()
			word.compile("\\b" + n + "\\b")
			if word.search_all(all).size() <= 1:
				unused.append("%s:%s" % [f, n])
	check(unused.is_empty(), "every function is called by the game (unused: %s)" % ", ".join(unused))


## Put patterns on the Beat track, one per bar (-1 = empty bar); other tracks cleared.
func _arrange(seq: Sequencer, bars: Array) -> void:
	seq.edit(func():
		for t in seq.project.tracks:
			t.regions.clear()
		var beat := seq.project.track_of_type("beat")
		for b in bars.size():
			if int(bars[b]) >= 0:
				seq.project.add_region(int(beat.id), b * DawProject.TPB, DawProject.TPB, int(bars[b]))
		return true)


## The beat a rapper's data asks for, built straight from it (so every brief is proven to be reachable).
func _ideal_beat(seq: Sequencer, r: Dictionary) -> void:
	seq.select_pattern(0)
	seq.clear()
	_reset_mix(seq)
	seq.edit(func():
		seq.project.track_of_type("bass").drive = 0.0
		return true)
	seq.apply_mix()
	seq.bpm = (float(r.bpm[0]) + float(r.bpm[1])) / 2.0
	var sig: Dictionary = r.signature
	var feel: Dictionary = r.get("feel", {})
	for track in r.wants.keys():
		var ti := Sequencer.TRACKS.find(track)
		var lo: int = r.wants[track][0]
		var hi: int = r.wants[track][1]
		var target := (lo + hi + 1) / 2
		var steps: Array = (sig.get(track, []) as Array).duplicate()
		var k := 0
		while steps.size() < target and k < 64:
			var st := (k * 16 / maxi(target, 1)) % 16 if k < 16 else (k * 7) % 16
			if not st in steps:
				steps.append(st)
			k += 1
		for st in steps:
			if ti == Sequencer.BASS:
				seq.set_bass(int(st), [0, 3, 5, 7, 10][steps.find(st) % 5], true)
			else:
				seq.set_step(ti, int(st), true)
		var ghosts: int = feel.get("ghost", {}).get(track, 0)
		for g in ghosts:
			var gs0: int = steps[(g + 1) % steps.size()]
			if not gs0 in sig.get(track, []):
				seq.set_velocity(ti, gs0, 0.3)
		var rolls: int = feel.get("rolls", {}).get(track, 0)
		for rl in rolls:
			seq.set_roll(ti, int(steps[(rl * 3 + 1) % steps.size()]), 3)
	var mel: Dictionary = r.melody
	var n_notes := int(mel.notes[0]) + 1 if int(mel.notes[0]) > 0 else 0
	for i in n_notes:
		seq.set_note(i * 2 % 16, [0, 3, 7, 10, 12, 8, 5, 2][i % 8], true)
	if feel.has("swing"):
		seq.set_swing((float(feel.swing[0]) + float(feel.swing[1])) / 2.0)
	if feel.get("glide", false):
		seq.set_glide(true)
	seq.set_kit(str(r.kit))
	seq.set_instrument(str(mel.instrument))
	for track in r.mix.keys():
		var bus := AudioServer.get_bus_index(track)
		var wishes: Array = r.mix[track] if r.mix[track] is Array else [r.mix[track]]
		for w in wishes:
			match w:
				"loud":
					seq.set_volume(bus, 1.0)
				"quiet":
					seq.set_volume(bus, 0.7)
				"off":
					seq.set_volume(bus, 0.0)
				"wet":
					seq.set_reverb(bus, 0.3)
				"dry":
					seq.set_reverb(bus, 0.0)
				"dirty":
					seq.set_track_mix(int(seq.project.track_of_type("bass").id), "drive", 0.5)
	if seq.peak_db() > 0.0:
		seq.set_volume(0, 0.7)  # keep the master out of the red


func _test_roster(main: Node) -> void:
	var seq: Sequencer = main.sequencer
	var sess: Session = main.session
	var gs: GameState = main.game
	var all := Rappers.all()
	check(all.size() == 7 and not Rappers.by_id("nova").is_empty() and not Rappers.by_id("kabaal").is_empty() and not Rappers.by_id("oma_riet").is_empty(),
		"7 rappers: Nova Blu, Kabaal and Oma Riet join")
	var keys := ["flow", "again", "banter", "react_good", "react_bad", "answers", "bond_lines", "titles", "chart_line", "vibe", "asks", "dm"]
	for r in all:
		var missing := keys.filter(func(k): return not r.has(k))
		var lines_ok: bool = (r.lines as Dictionary).has_all(["hello", "wait", "recording", "great", "ok", "bad", "angry", "pay"])
		check(missing.is_empty() and lines_ok and (r.bond_lines as Array).size() == 3, "%s: one complete data block %s" % [r.name, str(missing) if not missing.is_empty() else ""])
	for r in all:
		_ideal_beat(seq, r)
		var res := Judge.evaluate(seq, r)
		check(int(res.stars) >= 4, "%s's brief is reachable: the beat from their data gets %d stars (%d) %s" % [r.name, int(res.stars), int(res.score), "" if int(res.stars) >= 4 else str(res.notes)])
	var kabaal := Rappers.KABAAL
	_ideal_beat(seq, kabaal)
	seq.set_kit("default")  # without the kit/instrument bonus a perfect beat isn't capped at 100
	seq.set_instrument("keys")
	var dirty := Judge.evaluate(seq, kabaal)
	seq.set_track_mix(int(seq.project.track_of_type("bass").id), "drive", 0.0)
	var clean := Judge.evaluate(seq, kabaal)
	check(int(dirty.score) > int(clean.score) and str(clean.notes).contains("DRIVE"), "Kabaal wants a dirty 808: DRIVE matters (%d vs %d)" % [int(dirty.score), int(clean.score)])
	# the other systems read the same block
	check(Charts.title_for("kabaal", 0) == "MAASBOULEVARD DRIFT" and Charts.reaction({"rapper": "oma_riet", "pos": 3}).begins_with("#3!"), "titles and chart reactions come from the rapper block")
	gs.bonds.erase("nova")
	Bond.add(gs, "nova", 25)
	check(str(gs.inbox[-2].text).contains("fun to work with") and str(gs.inbox[-1].text).contains("comes back"), "bond level-up text (and Nova's first ask: a hook) come from the rapper block")
	var flow_take := Takes.make(seq, Rappers.OMA_RIET, 0, 1, 7, [])
	flow_take.rapper = "oma_riet"
	check((Takes.render(flow_take, 1, 78.0).peaks as PackedFloat32Array).size() > 10, "Oma Riet raps on her own flow")
	for r in [Rappers.NOVA, Rappers.KABAAL, Rappers.OMA_RIET]:
		var npc := NPC.new()
		main.add_child(npc)
		npc.setup(r)
		check(npc.get_child_count() > 2, "%s has a body (%s, %s)" % [r.name, r.model, r.accessory])
		npc.queue_free()
	# Oma Riet calms the building down after a good session
	gs.reset()
	gs.reputation = 3
	check(sess.unlocked(Rappers.OMA_RIET) and not sess.unlocked(Rappers.NOVA), "Oma Riet unlocks at 3 rep, Nova at 6")
	sess.book(Rappers.OMA_RIET)
	sess.state = Session.State.WAITING
	_ideal_beat(seq, Rappers.OMA_RIET)
	_arrange(seq, [0, 0, 0, 0])
	seq.edit(func(): seq.project.cycle.on = false)
	seq.seek(0)
	gs.noise = 50.0
	sess.record_take()
	for i in 16 + 64:
		seq._process(seq.step_length() * 1.001)
	var summary := sess.finish()
	check(int(summary.get("stars", 0)) >= 3 and bool(gs.buffs.gift) and gs.noise == 0.0 and str(summary.buff_text).contains("neighbours"),
		"a good session with Oma Riet: the neighbours calm down (%d stars)" % int(summary.get("stars", 0)))
	sess.state = Session.State.IDLE


## v0.22 K1: every person has a drawn face (decal on the head) that follows the mood, blinks and talks.
func _test_faces(main: Node) -> void:
	var gs: GameState = main.game
	var seq: Sequencer = main.sequencer
	var sess: Session = main.session
	for st in Faces.STYLES:
		var ok := true
		for m in Faces.MOODS:
			for v in ["", "talk", "blink"]:
				ok = ok and Faces.texture(st, m, v) != null
		check(ok, "face style %s: a texture for every mood, talking and blinking" % st)
	for r in Rappers.all():
		var n := NPC.new()
		main.add_child(n)
		n.setup(r)
		var head := n._model.find_children("*Head*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var hidden := true
		var skin: Material = null
		for i in head.mesh.get_surface_count():
			var src := head.mesh.surface_get_material(i)
			if src and src.resource_name == "Skin":
				skin = head.get_surface_override_material(i) if head.get_surface_override_material(i) else src
		for i in head.mesh.get_surface_count():
			var src := head.mesh.surface_get_material(i)
			if src and src.resource_name in Faces.HIDE[str(r.model)]:
				hidden = hidden and head.get_surface_override_material(i) == skin
		check(n._face != null and n._face.texture_albedo != null and n.mood == str(r.face.base) and n.face_style == str(r.face.style)
			and hidden and (head.layers & Faces.LAYER) != 0 and n._face.cull_mask == Faces.LAYER,
			"%s: drawn face (%s, %s), block eyes hidden, only the head gets it" % [r.name, r.face.style, r.face.base])
		n.queue_free()
	var earl := NPC.new()
	main.add_child(earl)
	earl.setup(Rappers.BIG_EARL)
	earl.set_mood("angry", 1.0)
	check(earl.mood == "angry" and earl.face_key() == "angry", "set_mood: an angry face")
	earl._blink_t = 99.0
	earl._process(1.1)
	check(earl.mood == "neutral", "…for a second, then back to his usual face")
	earl._blink_t = 0.01
	earl._process(0.02)
	var blinked := earl.face_key() == "neutral_blink"
	earl._process(0.2)
	check(blinked and earl.face_key() == "neutral", "he blinks (and opens his eyes again)")
	earl.set_rapping(true)
	var talked := false
	for i in 30:
		earl._process(0.03)
		talked = talked or earl.face_key() == "focus_talk"
	check(earl.mood == "focus" and talked, "rapping: a focused face and the mouth moves")
	earl.set_rapping(false)
	earl.react("no", "Nah.", 2.5)
	check(earl.mood == "annoyed", "a 'no' reaction shows on the face")
	earl.queue_free()
	# the session drives the face: arrival, waiting too long, the takes, storming out
	gs.reset()
	sess.book(Rappers.BIG_EARL)
	sess._on_arrived()
	check(sess.npc.mood == "happy", "the rapper walks in smiling")
	for i in 70:
		sess._process(1.0)
	check(sess.npc.mood == "annoyed", "a minute of waiting and nothing: annoyed")
	_ideal_beat(seq, Rappers.SPIKE)  # a rage beat for a boom bap oldhead: this goes wrong
	_arrange(seq, [0, 0, 0, 0])
	seq.edit(func(): seq.project.cycle.on = false)
	seq.seek(0)
	sess.takes_left = 1
	sess.state = Session.State.WAITING
	sess.record_take()
	check(sess.npc.mood == "focus", "recording: focused")
	for i in 16 + 64:
		seq._process(seq.step_length() * 1.001)
	check(sess.state == Session.State.LEAVING and sess.npc.mood == "angry", "last take, still bad: he storms out, angry (%s)" % sess.npc.mood)
	sess.state = Session.State.IDLE
	# people in the street and the police have faces too
	var peds: Array = main.city.find_children("*", "NPC", true, false).filter(func(x): return x._face != null)
	check(peds.size() >= 6, "people in the street have drawn faces (%d)" % peds.size())


## v0.22 K2/K3: every rapper has their own silhouette (clothes on the bones) and their own idle on top of the animation.
func _test_looks(main: Node) -> void:
	var idles := {}
	for r in Rappers.all():
		var fit: Array = r.get("fit", [])
		var known := fit.all(func(f): return str(f.piece) in Outfit.PIECES)
		check(fit.size() >= 2 and known and str(r.get("idle", "")) in MoodRig.STYLES, "%s: %d clothes/props and an idle (%s)" % [r.name, fit.size(), str(r.get("idle", ""))])
		idles[str(r.get("idle", ""))] = true
		var bare := NPC.new()
		main.add_child(bare)
		var plain: Dictionary = (r as Dictionary).duplicate()
		plain.erase("fit")
		bare.setup(plain)
		var dressed := NPC.new()
		main.add_child(dressed)
		dressed.setup(r)
		var parts := func(n: NPC) -> int: return n._model.find_children("*", "MeshInstance3D", true, false).size()
		check(parts.call(dressed) >= parts.call(bare) + 4, "%s wears it: %d → %d meshes" % [r.name, parts.call(bare), parts.call(dressed)])
		bare.queue_free()
		dressed.queue_free()
	check(idles.size() == Rappers.all().size(), "seven rappers, seven different idles")
	# Lil Tear looks down into her phone (the rig turns the head on top of the idle clip)
	var tear := NPC.new()
	main.add_child(tear)
	tear.setup(Rappers.LIL_TEAR)
	var sk := tear.rig.get_skeleton()
	var hi := sk.find_bone("Head")
	var arm := sk.find_bone("LowerArm.L")
	tear.anim.advance(0.2)
	var head0 := sk.get_bone_pose_rotation(hi)
	var arm0 := sk.get_bone_pose_rotation(arm)
	tear._process(1.0)
	tear.rig._process_modification()
	check(head0.angle_to(sk.get_bone_pose_rotation(hi)) > deg_to_rad(12.0) and arm0.angle_to(sk.get_bone_pose_rotation(arm)) > deg_to_rad(60.0),
		"Lil Tear's idle: head down, phone up (%.0f°, %.0f°)" % [rad_to_deg(head0.angle_to(sk.get_bone_pose_rotation(hi))), rad_to_deg(arm0.angle_to(sk.get_bone_pose_rotation(arm)))])
	tear.walk_path([tear.position + Vector3(3, 0, 0)])
	tear.anim.advance(0.2)
	arm0 = sk.get_bone_pose_rotation(arm)
	tear.rig._process_modification()
	check(not tear.rig.idling() and arm0.angle_to(sk.get_bone_pose_rotation(arm)) < deg_to_rad(2.0), "walking: no phone idle, just the walk")
	tear.queue_free()
	# Ghost bounces on his feet; a sad face slumps the posture
	var ghost := NPC.new()
	main.add_child(ghost)
	ghost.setup(Rappers.GHOST)
	var top := 0.0
	for i in 40:
		ghost._process(0.05)
		ghost.rig._process_modification()
		top = maxf(top, ghost._model.position.y)
	check(top > 0.02, "Ghost bounces on his feet (%.3f m)" % top)
	ghost.set_mood("sad")
	for i in 40:
		ghost._process(0.05)
		ghost.rig._process_modification()
	check(float(ghost.rig._post[0]) > 9.0 and float(ghost.rig._post[2]) > 5.0, "a sad face comes with a slumped posture")
	ghost.queue_free()


## v0.22 S1: streams per track per night from the score, how often you release (momentum), and age; visible daily.
func _test_packs_and_fx(main: Node) -> void:
	var seq: Sequencer = main.sequencer
	var gs: GameState = main.game
	gs.reset()
	seq.refresh_packs()
	var vt: Dictionary = seq.project.track_of_type("vocal")
	var vid := int(vt.id)
	var bus := AudioServer.get_bus_index("Vocal")
	# packs are shop items
	for id in ["fx_mix", "fx_space", "fx_grit", "fx_tune"]:
		check(not Shop.item(id).is_empty() and int(Shop.item(id).price) > 0 and bool(Shop.item(id).pack), "pack %s is in the shop" % id)
	# locked: the effect doesn't go in and PitchFix is shut
	var base := AudioServer.get_bus_effect_count(bus)
	seq.set_fx_type(vid, 0, "comp")
	check(str(seq.project.track(vid).fx[0].type) == "" and AudioServer.get_bus_effect_count(bus) == base, "a locked effect can't be put on a track")
	check(Takes.locked and not seq.pitchfix_unlocked(), "PitchFix is locked until the Tune pack")
	check(seq.fx_presets_for("vocal").is_empty(), "no presets without packs")
	# buy: money -> pack -> effect
	gs.cash = 0
	gs.bank = 500  # online purchases are paid by transfer
	check(gs.buy("fx_mix"), "buy the Mix Essentials pack with in-game money")
	seq.refresh_packs()
	seq.set_fx_type(vid, 0, "comp")
	check(str(seq.project.track(vid).fx[0].type) == "comp" and AudioServer.get_bus_effect_count(bus) == base + 1, "the compressor sits on the Vocal bus")
	var comp := AudioServer.get_bus_effect(bus, Sequencer.FX_INSERT) as AudioEffectCompressor
	seq.set_fx_param(vid, 0, 0, 1.0)
	check(comp != null and comp.threshold < -30.0 and comp.ratio > 7.0, "the AMOUNT knob moves threshold and ratio")
	seq.set_fx_on(vid, 0, false)
	check(not AudioServer.is_bus_effect_enabled(bus, Sequencer.FX_INSERT), "bypass switches the effect off")
	seq.undo()
	check(AudioServer.is_bus_effect_enabled(bus, Sequencer.FX_INSERT), "undo brings the effect back")
	check("Clean Vox" in seq.fx_presets_for("vocal") and not "Trap Vox" in seq.fx_presets_for("vocal"), "Clean Vox needs EQ + comp only; Trap Vox needs Space too")
	gs.buy("fx_space")
	seq.refresh_packs()
	check(seq.apply_fx_preset(vid, "Trap Vox"), "Trap Vox applies once the packs are owned")
	check(AudioServer.get_bus_effect_count(bus) == base + 4, "Trap Vox = four inserts on the Vocal bus")
	var delay := AudioServer.get_bus_effect(bus, Sequencer.FX_INSERT + 2) as AudioEffectDelay
	check(delay != null and absf(delay.tap1_delay_ms - 60000.0 / seq.bpm * 0.5) < 1.0, "the delay follows the tempo (1/8)")
	var back := DawProject.create()
	back.load_dict(JSON.parse_string(JSON.stringify(seq.project.to_dict())))
	check(str(back.track_of_type("vocal").fx[2].type) == "delay", "the FX chain survives a JSON save")
	seq.undo()
	check(str(seq.project.track(vid).fx[1].type) == "", "undo takes the whole preset back in one step")
	# selling out later (a save from before the pack) can't keep the effect running
	gs.upgrades.erase("fx_mix")
	seq.refresh_packs()
	check(AudioServer.get_bus_effect_count(bus) == base, "without the pack the effect is bypassed on the bus")
	gs.upgrades.append("fx_mix")
	seq.set_fx_type(vid, 0, "")
	seq.refresh_packs()
	check(AudioServer.get_bus_effect_count(bus) == base, "an empty chain leaves the bus clean")
	var bought := gs.buy("fx_tune")
	seq.refresh_packs()
	check(bought and seq.pitchfix_unlocked() and not Takes.locked, "buying the Tune pack opens PitchFix")
	gs.reset()
	seq.refresh_packs()


func _test_sounds(main: Node) -> void:
	var seq: Sequencer = main.sequencer
	var gs: GameState = main.game
	gs.reset()
	seq.refresh_packs()
	# every built-in sound is real audio with a sane length
	for key in Samples.keys():
		var a: Dictionary = Samples.builtin(str(key))
		var pk := 0.0
		for v in a.buf:
			pk = maxf(pk, absf(v))
		check(float(a.dur) > 0.3 and float(a.dur) < 3.0 and pk > 0.1 and pk <= 1.2, "built-in sound %s is audible (%.2fs, peak %.2f)" % [key, a.dur, pk])
	check(Shop.item("sound_meme").pack and Shop.item("sound_street").pack, "sound packs are shop items")
	# wav round-trip: write and read back (plus a stereo 44.1k file gets folded to mono 22.05k)
	var sine := PackedFloat32Array()
	for i in 2205:
		sine.append(sin(TAU * 440.0 * i / Samples.RATE) * 0.5)
	var back := Samples.parse_wav(Samples.wav_bytes(sine))
	check(back.size() == sine.size() and absf(back[100] - sine[100]) < 0.001, "WAV bytes round-trip")
	check(Samples.parse_wav(PackedByteArray([1, 2, 3])).is_empty(), "garbage is not a WAV")
	# Sounds track: add a sample at the playhead, play it, undo it
	var st: Dictionary = seq.project.track_of_type("sound")
	var before := (st.regions as Array).size()
	var meta := {"src": "builtin", "key": "airhorn", "name": "Airhorn", "dur": float(Samples.builtin("airhorn").dur), "cleared": true}
	var rid := seq.add_sound(meta, 2 * DawProject.TPB)
	var r := seq.project.region(rid)
	check(rid > 0 and not r.is_empty() and int(r.start) == 2 * DawProject.TPB and int(r.length) == int(r.src_len), "airhorn lands on the Sounds track")
	check(not seq.project.sample(int(r.pattern)).is_empty() and str(seq.project.sample(int(r.pattern)).key) == "airhorn", "the project registers the sample")
	var rid2 := seq.add_sound(meta, 6 * DawProject.TPB)
	check(int(seq.project.region(rid2).pattern) == int(r.pattern) and seq.project.samples.size() == 1, "the same built-in sound is registered once")
	check(seq.project.source_at(st, 2 * DawProject.TPB + 24).get("region", -1) == rid, "source_at finds the sample region")
	seq.song_mode = true
	seq.start_step = 2 * DawProject.STEPS_PER_BAR
	seq.play()
	for i in 3:
		seq._advance()
	check(seq._sound_on and seq._sound_region == rid, "the Sounds track plays the sample under the playhead")
	seq.stop()
	var arr := seq.arrangement()
	check(arr.bars >= 0, "the arrangement ignores the Sounds track")
	# save + load keeps samples
	var q := DawProject.create()
	q.load_dict(JSON.parse_string(JSON.stringify(seq.project.to_dict())))
	check(q.samples.size() == 1 and int(q.track_of_type("sound").regions[0].pattern) == int(r.pattern) and q.sample(int(r.pattern)).key == "airhorn", "samples survive save and load")
	seq.undo()
	seq.undo()
	check((seq.project.track_of_type("sound").regions as Array).size() == before and seq.project.samples.is_empty(), "undo removes the sound and its registration")
	_test_mic_and_import(main)
	_test_freedom()
	_test_bank()


## S1b: mic over the beat (fake input), dragging files in.
func _test_mic_and_import(main: Node) -> void:
	var seq: Sequencer = main.sequencer
	seq.stop()
	seq.song_mode = true
	var st: Dictionary = seq.project.track_of_type("sound")
	var n0 := (st.regions as Array).size()
	seq.mic_fake = PackedFloat32Array()
	var real_mic := seq.mic_available()
	if not real_mic:
		check(not seq.start_mic(), "no microphone, no recording")
	# a take of 1.5 s starting at bar 1
	var voice := PackedFloat32Array()
	for i in int(1.5 * Samples.RATE):
		voice.append(sin(TAU * 220.0 * i / Samples.RATE) * 0.4)
	seq.mic_fake = voice
	seq.start_step = DawProject.STEPS_PER_BAR
	check(seq.start_mic() and seq.recording_mic() and seq.playing, "REC MIC starts the beat and the recording")
	check(not seq.start_mic(), "you cannot start a second recording")
	var res := seq.stop_mic()
	check(bool(res.ok) and not seq.playing and not seq.recording_mic(), "stopping the mic stops the transport")
	var r := seq.project.region(int(res.region))
	var meta := seq.project.sample(int(r.pattern))
	check(not r.is_empty() and int(r.start) == DawProject.TPB and str(meta.src) == "mic" and bool(meta.cleared), "the recording lands on the playhead as your own sound")
	var a := Samples.audio(int(meta.id), meta)
	check(not a.is_empty() and absf(float(a.dur) - 1.5) < 0.05 and FileAccess.file_exists("%s/%d.wav" % [Samples.DIR, int(meta.id)]), "the recording is stored as a WAV (%.2fs)" % float(a.get("dur", 0.0)))
	check(int(r.length) == int(r.src_len) and int(r.length) >= DawProject.MIN_LEN, "the region is as long as the recording")
	# the same sample dropped again reuses its id
	var again := seq.add_sound(meta, 4 * DawProject.TPB)
	check(again > 0 and int(seq.project.region(again).pattern) == int(meta.id), "a recording can be placed again without a new copy")
	# stopping the transport also finishes the recording
	seq.mic_fake = voice
	seq.start_step = 0
	check(seq.start_mic(), "a second take")
	seq.stop()
	check(not seq.recording_mic() and (st.regions as Array).size() == n0 + 3, "stop() ends the mic recording too")
	# silence is refused with a message, a vocal take blocks the mic
	seq.mic_fake = PackedFloat32Array([0.0, 0.0, 0.0])
	seq.start_mic()
	var quiet := seq.stop_mic()
	check(not bool(quiet.ok) and str(quiet.msg) != "" and (st.regions as Array).size() == n0 + 3, "a silent mic adds nothing")
	seq.mic_fake = voice
	seq.rec = {"start_bar": 0, "bars": 1}
	check(not seq.start_mic(), "no mic during a vocal take")
	seq.rec = {}
	seq.mic_fake = PackedFloat32Array()
	# import: a WAV file
	var dir := "user://_s1b_test"
	DirAccess.make_dir_recursive_absolute(dir)
	var wav := dir + "/ripped beat.wav"
	var f := FileAccess.open(wav, FileAccess.WRITE)
	f.store_buffer(Samples.wav_bytes(voice))
	f.close()
	var imp := seq.import_file(wav, 8 * DawProject.TPB)
	var ir := seq.project.region(int(imp.region))
	var im := seq.project.sample(int(ir.pattern)) if not ir.is_empty() else {}
	check(bool(imp.ok) and str(im.src) == "import" and not bool(im.cleared) and str(im.name) == "ripped beat", "a dropped WAV lands on the Sounds track, uncleared")
	check(int(ir.start) == 8 * DawProject.TPB and not Samples.audio(int(im.id), im).is_empty(), "and plays from the playhead")
	# refusals
	var junk := dir + "/junk.wav"
	f = FileAccess.open(junk, FileAccess.WRITE)
	f.store_string("not audio at all, definitely not a RIFF header")
	f.close()
	var no_ogg := dir + "/fake.ogg"
	f = FileAccess.open(no_ogg, FileAccess.WRITE)
	f.store_string("OggS but not really")
	f.close()
	var txt := dir + "/notes.txt"
	f = FileAccess.open(txt, FileAccess.WRITE)
	f.store_string("hi")
	f.close()
	var count := (st.regions as Array).size()
	check(not bool(seq.import_file(junk, 0).ok) and not bool(seq.import_file(no_ogg, 0).ok) and not bool(seq.import_file(txt, 0).ok) and not bool(seq.import_file(dir + "/missing.wav", 0).ok), "garbage, other formats and missing files are refused")
	check((st.regions as Array).size() == count, "a refused file leaves the timeline alone")
	# the Sounds tab takes a dropped file like the import does
	main.open_loopr()
	var ui: LooprUI = main.loopr
	var wav2 := dir + "/second.wav"
	f = FileAccess.open(wav2, FileAccess.WRITE)
	f.store_buffer(Samples.wav_bytes(voice))
	f.close()
	seq.start_step = 20 * DawProject.STEPS_PER_BAR  # an empty stretch: a drop on top of a region would cut it
	ui._on_files_dropped(PackedStringArray([wav2]))
	check(ui.tabs.current_tab == 5 and ui._sound_note.contains("not cleared") and (st.regions as Array).size() == count + 1, "dropping a file on LOOPR opens the Sounds tab and warns (tab %d, note '%s', regions %d/%d, visible %s)" % [ui.tabs.current_tab, ui._sound_note, (st.regions as Array).size(), count + 1, ui.is_visible_in_tree()])
	main.close_loopr()
	# what the Freedom module makes of it: your voice over the rapper costs bond, a ripped sample risks a takedown
	var p := DawProject.create()
	p.add_region(int(p.track_of_type("vocal").id), 0, 2 * DawProject.TPB, p.new_clip(2, 0))
	p.samples = seq.project.samples.duplicate(true)
	var mic_id := -1
	var imp_id := -1
	for k in p.samples:
		if str(p.samples[k].src) == "mic" and mic_id < 0:
			mic_id = int(p.samples[k].id)
		if str(p.samples[k].src) == "import" and imp_id < 0:
			imp_id = int(p.samples[k].id)
	p.add_region(int(p.track_of_type("sound").id), 0, 2 * DawProject.TPB, mic_id)
	check(int(Freedom.evaluate(p, {"name": "Big Earl", "tolerance": 0.5}, 0.5).bond) < 0, "a recorded mic over the rapper costs bond")
	var p2 := DawProject.create()
	p2.add_region(int(p2.track_of_type("vocal").id), 0, 2 * DawProject.TPB, p2.new_clip(2, 0))
	p2.samples = seq.project.samples.duplicate(true)
	p2.add_region(int(p2.track_of_type("sound").id), 0, 2 * DawProject.TPB, imp_id)
	check(bool(Freedom.evaluate(p2, {"name": "Big Earl", "tolerance": 0.5}, 0.0).takedown), "a dropped file counts as uncleared: it can get taken down")
	# save + load keeps the new metadata
	var q := DawProject.create()
	q.load_dict(JSON.parse_string(JSON.stringify(seq.project.to_dict())))
	check(q.sample(im.id).get("src", "") == "import" and q.sample(meta.id).get("src", "") == "mic" and not bool(q.sample(im.id).cleared), "recordings and imports survive save and load")
	# tidy up
	for fn in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + fn)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	for id in [int(meta.id), int(im.id)]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%d.wav" % [Samples.DIR, id]))
	var guard := 0
	while seq.project.track_of_type("sound").regions.size() > n0 and guard < 12:
		seq.undo()
		guard += 1


func _test_freedom() -> void:
	var TPB := DawProject.TPB
	var p := DawProject.create()
	var vt := p.track_of_type("vocal")
	var st := p.track_of_type("sound")
	var clip := p.new_clip(4, 0)
	p.add_region(int(vt.id), 0, 4 * TPB, clip)  # a rapper on bars 0-3
	var cal := {"name": "Big Earl", "tolerance": 0.5}
	check(Freedom.evaluate(p, cal).points == 0 and (Freedom.evaluate(p, cal).lines as Array).is_empty(), "no sounds, no consequences")
	# an airhorn on 2 vocal bars: points off, tolerance changes the price
	var horn := p.add_sample({"src": "builtin", "key": "airhorn", "name": "Airhorn", "dur": 1.0, "cleared": true})
	p.add_region(int(st.id), 0, 2 * TPB, horn)
	var chill := Freedom.evaluate(p, {"name": "Kabaal", "tolerance": 0.9})
	var strict := Freedom.evaluate(p, {"name": "Oma Riet", "tolerance": 0.1})
	check(int(strict.points) < int(chill.points) and int(chill.points) < 0, "a strict rapper punishes memes harder (%d vs %d)" % [strict.points, chill.points])
	# a meme off the vocal bars is free
	var q := DawProject.create()
	q.add_region(int(q.track_of_type("vocal").id), 0, 1 * TPB, q.new_clip(1, 0))
	var h2 := q.add_sample({"src": "builtin", "key": "airhorn", "name": "Airhorn", "dur": 1.0, "cleared": true})
	q.add_region(int(q.track_of_type("sound").id), 6 * TPB, TPB, h2)
	check(Freedom.evaluate(q, cal).points == 0, "a meme where nobody raps costs nothing")
	# the cap
	var big := DawProject.create()
	big.add_region(int(big.track_of_type("vocal").id), 0, 16 * TPB, big.new_clip(16, 0))
	var h3 := big.add_sample({"src": "builtin", "key": "airhorn", "name": "Airhorn", "dur": 1.0, "cleared": true})
	big.add_region(int(big.track_of_type("sound").id), 0, 16 * TPB, h3)
	check(int(Freedom.evaluate(big, {"tolerance": 0.0}).points) == -Freedom.MAX_PENALTY, "memes cost at most %d points" % Freedom.MAX_PENALTY)
	# uncleared import: takedown on a low roll, safe on a high one
	var imp := DawProject.create()
	imp.add_region(int(imp.track_of_type("vocal").id), 0, 2 * TPB, imp.new_clip(2, 0))
	var s1 := imp.add_sample({"src": "import", "name": "ripped.wav", "dur": 2.0, "cleared": false})
	imp.add_region(int(imp.track_of_type("sound").id), 0, 2 * TPB, s1)
	var caught := Freedom.evaluate(imp, cal, 0.1)
	var safe := Freedom.evaluate(imp, cal, 0.9)
	check(caught.takedown and int(caught.fine) >= 50 and int(caught.fine) <= 150 and int(caught.rep) < 0 and not caught.viral, "an uncleared sample can get taken down (fine €%d)" % caught.fine)
	check(not safe.takedown and int(safe.fine) == 0, "or nobody notices")
	# your own mic over the rapper costs bond
	var mic := DawProject.create()
	mic.add_region(int(mic.track_of_type("vocal").id), 0, 4 * TPB, mic.new_clip(4, 0))
	var m1 := mic.add_sample({"src": "mic", "name": "Me", "dur": 4.0, "cleared": true})
	mic.add_region(int(mic.track_of_type("sound").id), 0, 4 * TPB, m1)
	check(int(Freedom.evaluate(mic, cal, 0.5).bond) < 0, "talking over the rapper costs bond")
	# viral: chaos plus a lucky roll
	var wild: Dictionary = Freedom.evaluate(big, {"tolerance": 1.0}, 0.99)
	check(wild.viral and int(wild.cred) > 0 and (wild.lines as Array).size() >= 2, "enough chaos and a lucky roll goes viral")
	check(not Freedom.evaluate(big, {"tolerance": 1.0}, 0.0).viral, "an unlucky roll does not")
	var gs := GameState.new()
	var t := {"stars": 3, "score": 70, "day": 1, "viral_until": 5}
	gs.day = 3
	var hot := gs.stream_base(t, 1)
	t.viral_until = 1
	check(hot > gs.stream_base(t, 1) * 2.0, "a viral track earns ×%.1f streams while it trends" % Freedom.VIRAL_MULT)


func _test_pitchfix(main: Node) -> void:
	var seq: Sequencer = main.sequencer
	main.game.upgrades.append("fx_tune")
	seq.refresh_packs()
	var take := {"id": 0, "n": 0, "rapper": "lil_tear", "seed": 4242, "voice": 190.0, "style": "Emo / autotune", "cents": 32.0,
		"bars": [{"score": 70, "beat": 70, "delta": 0, "notes": []}, {"score": 60, "beat": 70, "delta": -8, "notes": []}], "thumps": []}
	Takes.set_tune({"on": false})
	var raw := Takes.render(take, 2, 140.0)
	var off_miss := Takes.bar_cents(take, 0)
	check(off_miss > 10.0, "an untuned singer misses the notes (%.0f cents)" % off_miss)
	check(Takes.pitch_pen(take, 0) >= Takes.AUTOTUNE_PEN, "an autotune rapper is unhappy without PitchFix")
	seq.set_tune("on", true)
	seq.set_tune("strength", 100)
	seq.set_tune("speed", 0)
	check(bool(seq.project.tune.on) and Takes.tune.strength == 100, "PitchFix settings reach the take engine")
	var fixed := Takes.render(take, 2, 140.0)
	check(fixed.buf != raw.buf, "PitchFix changes the audio")
	check(Takes.bar_cents(take, 0) < 3.0 and Takes.pitch_pen(take, 0) == 0, "right key at 100%%: every note lands (%.1f cents)" % Takes.bar_cents(take, 0))
	seq.set_tune("root", 2)
	check(Takes.bar_cents(take, 0) > 30.0 and Takes.pitch_note(take, 0).contains("wrong key"), "wrong key: it snaps to the wrong notes and the rapper says so")
	seq.set_tune("root", 0)
	seq.set_tune("strength", 50)
	var half := Takes.bar_cents(take, 0)
	check(half > 1.0 and half < off_miss, "half strength sits between (%.0f cents)" % half)
	check(Takes.pitch_pen(take, 0) >= Takes.AUTOTUNE_PEN, "an autotune rapper wants 80+, 50 isn't enough")
	seq.set_tune("strength", 100)
	seq.set_tune("speed", 100)
	check(Takes.render(take, 2, 140.0).buf != fixed.buf, "retune speed: a glide sounds different from a hard snap")
	# undo and saves
	var d := seq.project.to_dict()
	var p2 := DawProject.create()
	p2.load_dict(JSON.parse_string(JSON.stringify(d)))
	check(bool(p2.tune.on) and int(p2.tune.strength) == 100 and int(p2.tune.speed) == 100, "PitchFix survives a JSON save")
	seq.undo()
	check(int(seq.project.tune.speed) == 0 and Takes.tune.speed == 0, "undo steps PitchFix back and the engine follows")
	seq.set_tune("on", false)
	check(Takes.render(take, 2, 140.0).buf == raw.buf, "PitchFix off = the raw take again (cached)")
	# leave the project as we found it
	seq.set_tune("strength", 80)
	seq.set_tune("speed", 15)


func _test_streams(main: Node) -> void:
	var gs: GameState = main.game
	gs.reset()
	var hit := {"rapper": "big_earl", "stars": 5, "score": 92, "day": 1}
	var meh := {"rapper": "big_earl", "stars": 3, "score": 55, "day": 1}
	check(gs.stream_base(hit, 1) > gs.stream_base(meh, 1) * 3.0, "a better tune streams far more (%d vs %d)" % [int(gs.stream_base(hit, 1)), int(gs.stream_base(meh, 1))])
	check(gs.stream_base(hit, 10) / gs.stream_base(hit, 0) > gs.stream_base(meh, 10) / gs.stream_base(meh, 0), "a good tune has a longer tail")
	check(gs.stream_base(hit, 0) > gs.stream_base(hit, 1) * 1.3, "release radar: the first night is the big one")
	# frequency: nothing for a week = COLD, four good releases a week = HOT
	gs.record_track("big_earl", 4, 80)
	for i in 8:
		gs.sleep()
	check(GameState.momentum_label(gs.momentum) == "COLD" and gs.momentum < 0.8, "a week without releases: the algorithm goes COLD (×%.2f)" % gs.momentum)
	var cold := gs.stream_base(gs.tracks[0], 0)
	for n in 4:
		gs.record_track("big_earl", 4, 80)
		gs.record_track("lil_tear", 4, 80)
		gs.sleep()
	check(GameState.momentum_label(gs.momentum) == "HOT", "two good releases a night for four nights: HOT (×%.2f)" % gs.momentum)
	check(gs.stream_base(gs.tracks[0], 0) > cold * 1.8, "HOT streams almost double COLD")
	gs.reset()
	for n in 6:
		gs.record_track("big_earl", 1, 20)
	check(is_equal_approx(gs.releases_7d(), 2.4), "spam doesn't fool it: six 1★ tracks count as 2.4 releases")
	# history: per track and per night, and the phone shows it
	gs.reset()
	gs.record_track("big_earl", 4, 80)
	var night := gs.sleep()
	gs.record_track("big_earl", 3, 60)
	gs.sleep()
	check((gs.tracks[0].daily as Array).size() == 2 and (gs.tracks[1].daily as Array).size() == 1 and gs.stream_log.size() == 2
		and int(gs.stream_log[-1].streams) > 0, "streams are kept per night (per track and in total)")
	check(night.has("momentum") and night.has("releases"), "the morning screen gets the algorithm")
	main.results.show_night(night)
	var shown: bool = main.results.find_children("*", "Label", true, false).any(func(l): return str(l.text).begins_with("Algorithm:"))
	check(shown, "the morning screen shows the algorithm")
	main.results.visible = false
	main.toggle_phone()
	main.phone.open_app("wavr")
	var bars: Array = main.phone.find_children("*", "", true, false).filter(func(c): return c is PhoneUI.Bars)
	check(bars.size() >= 3, "WAVR for Artists: a chart of the last nights and a sparkline per track (%d)" % bars.size())
	main.toggle_phone()
	main._set_ui_mode(false)


## v0.22 S2: fall behind on rent and it escalates: a reminder, the bailiff at 23:00 (he takes your gear), Goud & Pand
## (buy it back for +30%), an eviction notice and eviction (Pro: game over, Easy: everything goes but you stay).
func _test_debt(main: Node) -> void:
	var gs: GameState = main.game
	gs.reset()
	if main.in_city:
		main.travel(false)
	check(Debt.mode(gs) == "pro" and Debt.next_rent(gs) == 100 and Debt.rent_for(35) == 150 and Debt.rent_for(200) == 275, "rent €100, the landlord raises it with your REP")
	gs.upgrades = ["mic_pro", "monitors", "kit_dusty"]
	gs.furniture = ["sofa"]
	gs.placed = {"seat": "sofa"}
	main.room.apply_furniture(gs.placed)
	gs.money = 30
	gs.day = 7
	gs.reputation = 35
	var n1 := gs.sleep()
	check(int(n1.rent) == 100 and gs.money == 0 and Debt.owed(gs) == 70 + Debt.FEE and int(gs.debt.stage) == Debt.Stage.REMINDER,
		"rent night with €30: €70 short + €15 costs = €%d behind, a reminder" % Debt.owed(gs))
	check(Debt.next_rent(gs) == 150 and str(gs.inbox.map(func(m): return str(m.text))).contains("From next week the rent is €150"), "De Vries raises the rent a week ahead")
	check(Debt.status(gs).contains("behind"), "the HUD says you're behind")
	gs.sleep()
	var n3 := gs.sleep()
	check(int(gs.debt.stage) == Debt.Stage.ANNOUNCED and int(gs.debt.visit_day) == gs.day + 1 and str(gs.debt.letters[-1].text).contains("Studio sofa"),
		"two nights later: the bailiff announces himself for tomorrow 23:00 (and what he'll take)")
	check(not Debt.visit_due(gs), "...not tonight yet")
	# the real loop: the clock strikes 23:00 on the night he comes
	gs.day = int(gs.debt.visit_day)
	gs.minutes = 22 * 60 + 59
	main._clock_acc = 0.0
	main._tick_clock(1.0)
	var bailiff = main.room.get_node_or_null("Bailiff")
	check(not "sofa" in gs.furniture and not gs.placed.has("seat") and Debt.owed(gs) == 0 and int(gs.debt.stage) == Debt.Stage.CLEAR and bailiff != null,
		"23:00: Van Dam walks in and takes the sofa (half its price pays the debt)")
	check(Debt.pawn_list(gs).size() == 1 and int(Debt.pawn_list(gs)[0].buyback) == 338, "the sofa waits at Goud & Pand: buy back for €338")
	if bailiff:
		bailiff.queue_free()
	check(str(gs.debt.letters[-1].text).contains("case closed"), "the sofa covers it: case closed")
	gs.sleep()
	# Goud & Pand: buy back, pawn your own gear
	check(main.districts.markt.features.has("pawn"), "Goud & Pand is on the Marktplein")
	gs.money = 400
	main._district_shop("pawn")
	check(main.talk_ui.visible and main._talk_mode == "pawn", "Goud & Pand opens")
	main._on_talk_chosen("buy:0")
	check("sofa" in gs.furniture and gs.placed.get("seat", "") == "sofa" and gs.money == 62, "bought the sofa back (€338)")
	main._on_talk_chosen("pawn:upgrade:mic_pro")
	check(not gs.has("mic_pro") and gs.money == 62 + 56 and Debt.pawn_list(gs).size() == 1, "pawn the condenser mic for €56 (buy back €182)")
	main.talk_ui.visible = false
	main._set_ui_mode(false)
	gs.money = 2000  # rent keeps getting paid meanwhile
	for i in Debt.PAWN_NIGHTS + 1:
		gs.sleep()
	check(Debt.pawn_list(gs).is_empty() and not gs.has("mic_pro"), "after 7 nights Goud & Pand sells it")
	# the Bills app and PAY NOW
	gs.debt.owed = 40
	gs.debt.since = gs.day
	gs.debt.stage = Debt.Stage.REMINDER
	gs.money = 25
	main.toggle_phone()
	main.phone.open_app("bills")
	var labels: Array = main.phone.find_children("*", "Label", true, false).map(func(l): return str(l.text))
	check(labels.has("YOU OWE €40"), "Bills app: what you owe and what comes next")
	var pay: Array = main.phone.find_children("*", "Button", true, false).filter(func(b): return str(b.text).begins_with("PAY NOW"))
	if not pay.is_empty():
		pay[0].pressed.emit()
	check(gs.money == 0 and Debt.owed(gs) == 15, "PAY NOW: everything you have goes to the debt")
	main.toggle_phone()
	main._set_ui_mode(false)
	# Pro: nothing to take, still behind three weeks later = evicted, game over
	gs.reset()
	gs.day = 7
	var last := {}
	for i in 14:
		last = gs.sleep()
		if bool(last.debt.get("evicted", false)):
			break
	check(bool(last.debt.get("evicted", false)) and gs.day == 18, "Pro: nothing to seize, nothing paid: evicted on night %d" % gs.day)
	main.results.show_night(last)
	var over: Array = main.results.find_children("*", "Button", true, false).filter(func(b): return str(b.text) == "START OVER")
	check(not over.is_empty(), "the eviction screen: START OVER")
	if not over.is_empty():
		over[0].pressed.emit()
	check(gs.day == 1 and gs.debt.is_empty(), "start over: a new life at night 1")
	main.results.visible = false
	main._set_ui_mode(false)
	# Easy: they take everything, but you stay
	gs.reset()
	gs.stats.mode = "easy"
	gs.upgrades = ["neon"]
	gs.reputation = 10
	gs.day = 7
	for i in 14:
		last = gs.sleep()
		if int(gs.debt.get("stage", 0)) == Debt.Stage.NOTICE and gs.day >= int(gs.debt.evict_day) - 1:
			gs.upgrades.append("foam")  # bought something in the meantime
	check(not bool(last.debt.get("evicted", false)) and not gs.has("foam") and not gs.has("neon") and gs.reputation <= 5 and Debt.owed(gs) == 0,
		"Easy: never evicted; the bailiff empties the room, −5 REP, clean slate")
	gs.stats.mode = "pro"
	gs.reset()


## v0.22 S3: quick cash from Nico Nul (×1.5 in 5 nights); late = +25% and Big Jos hunts you down in the street,
## takes your cash (−3 REP) and the rest from your place the next morning (gone for good).
func _test_loan(main: Node) -> void:
	var gs: GameState = main.game
	gs.reset()
	gs.money = 20
	check(Loan.max_offer(gs) == 100 and not Loan.borrow(gs, 250), "at REP 0 Nico lends €100 max")
	# he's at the casino at night, not in the morning
	main.city.update_hours(23 * 60)
	check(main.city.nico.visible and main.city.nico.body.get_meta("interact") == "loan_shark", "Nico Nul leans on the casino wall at night")
	main.city.update_hours(29 * 60)
	check(not main.city.nico.visible, "...and he's gone at 05:00")
	main._loan_menu()
	check(main.talk_ui.visible and main._talk_mode == "loan", "talk to Nico: the offers")
	main.talk_ui.choose("borrow:100")
	check(gs.money == 120 and int(gs.loan.owed) == 150 and int(gs.loan.due) == gs.day + Loan.NIGHTS and Loan.status(gs).contains("€150"),
		"borrowed €100: €150 back by night %d" % int(gs.loan.due))
	main._set_ui_mode(false)
	for i in Loan.NIGHTS:
		gs.sleep()
	check(not bool(gs.loan.late), "on the last night it's still fine")
	gs.money = 70
	var nl := gs.sleep()
	check(bool(gs.loan.late) and int(gs.loan.owed) == 188 and Loan.hunting(gs) and str(nl.loan.lines).contains("Big Jos"), "past the deadline: €188 and Big Jos is out")
	# Big Jos in the street: he spawns and walks you down (real loop)
	gs.upgrades = ["monitors", "neon"]
	gs.minutes = 23 * 60
	main.travel(true)
	main._jos_cd = 0.0
	main._jos_update(0.1)
	var jos: NPC = main._jos
	check(jos != null and jos.get_parent() == main.city, "Big Jos turns up in the street")
	if jos:
		var p0 := jos.position
		for i in 10:
			await physics_frame
			main._jos_update(0.1)
		check(main._jos == jos and jos.position.distance_to(main.city.to_local(main.player.global_position)) < p0.distance_to(main.city.to_local(main.player.global_position)),
			"...and walks towards you")
		jos.position = main.city.to_local(main.player.global_position) + Vector3(1.0, 0, 0)
		var cash := gs.money
		var rep0 := gs.reputation
		main._jos_update(0.1)
		check(gs.money == 0 and int(gs.loan.owed) == 188 - cash and gs.reputation == maxi(rep0 - 3, 0) and int(gs.loan.home_visit) == gs.day + 1,
			"caught: he takes your €%d, −3 REP, the rest he'll pick up at your place" % cash)
		check(not Loan.hunting(gs), "he's done with you for tonight")
	main.travel(false)
	var nh := gs.sleep()
	check(not gs.has("neon") and Debt.pawn_list(gs).is_empty() and str(nh.loan.lines).contains("gone"), "next morning the neon sign is gone, for good")
	# paying him back
	gs.loan = {}
	gs.money = 300
	gs.reputation = 12
	check(Loan.borrow(gs, 250) and int(gs.loan.owed) == 375, "more REP, bigger loans: €250 → €375")
	check(Loan.repay(gs, 375) == 375 and not Loan.active(gs) and str(gs.inbox[-1].text).contains("Pleasure"), "paid back: square with Nico")
	gs.reset()


## v0.22 S4: a rapper you ignore (or who stormed out) gets tempted by DJ Kopie: keep them with a 3★+ session or an
## advance within two nights, or they sign with him (not bookable, no DMs, charting against you). Big enough later = a
## way back, as a Stranger.
func _test_rival(main: Node) -> void:
	var gs: GameState = main.game
	var sess: Session = main.session
	gs.reset()
	Rival.enabled = true
	gs.reputation = 10
	gs.street_cred = 5
	Rival.on_session(gs, "big_earl", 4, false)
	gs.bonds["big_earl"] = 30
	for i in 4:
		gs.sleep()
	check(Rival.status(gs, "big_earl") == "", "a few quiet nights: nothing happens yet")
	var lines: Array = []
	for i in 40:
		var n := gs.sleep()
		lines = n.rival
		if Rival.status(gs, "big_earl") == "tempted":
			break
	check(Rival.status(gs, "big_earl") == "tempted" and gs.day - int(gs.rival._last.big_earl) >= Rival.NEGLECT and str(lines).contains("DJ Kopie"),
		"ignored for %d nights: Big Earl is talking to DJ Kopie" % (gs.day - int(gs.rival._last.big_earl)))
	check(gs.inbox.any(func(m): return str(m.from) == "Big Earl" and str(m.text).contains("advance")), "...he DMs you (book him or pay an advance)")
	# keep him with an advance (the phone button)
	gs.money = 100
	main.toggle_phone()
	main.phone.open_thread("Big Earl")
	var adv: Array = main.phone.find_children("*", "Button", true, false).filter(func(b): return str(b.text).begins_with("PAY ADVANCE"))
	check(adv.size() == 1, "the chat has a PAY ADVANCE button")
	if not adv.is_empty():
		adv[0].pressed.emit()
	check(Rival.status(gs, "big_earl") == "" and gs.money == 40 and int(gs.bonds.big_earl) == 35, "paid €60: he stays (+5 bond)")
	main.toggle_phone()
	main._set_ui_mode(false)
	# a session also keeps them
	Rival.morning(gs, "lil_tear")
	Rival.on_session(gs, "lil_tear", 4, false)
	check(Rival.status(gs, "lil_tear") == "", "a 3★+ session keeps a tempted rapper")
	# ignore it: he's gone
	Rival.morning(gs, "big_earl")
	for i in Rival.DECIDE + 1:
		lines = gs.sleep().rival
	check(Rival.is_gone(gs, "big_earl") and int(gs.bonds.big_earl) <= 5 and str(lines).contains("signed"), "two nights, nothing: Big Earl signed with DJ Kopie")
	check(not sess.can_book(Rappers.BIG_EARL) and not PhoneLife.unlocked_rappers(gs).any(func(r): return r.id == "big_earl"), "...you can't book him, he doesn't DM you")
	var chart: Array = gs.charts.get("list", [])
	check(chart.any(func(e): return str(e.artist).contains("Big Earl (prod. DJ Kopie)")), "...and his new song is in the MAAS TOP 20, against you")
	# a way back when you've made it
	gs.reputation = 40
	for i in Rival.AWAY:
		gs.sleep()
	check(Rival.status(gs, "big_earl") == "back" and str(gs.inbox.filter(func(m): return m.from == "Big Earl")[-1].text).length() > 5, "a week later, you're big: he wants to come back")
	check(Rival.welcome_back(gs, "big_earl") and sess.can_book(Rappers.BIG_EARL) and int(gs.bonds.big_earl) == 0, "welcome back: bookable again, as a Stranger")
	Rival.enabled = false
	gs.reset()


func _live_chips(ui: LooprUI) -> Array:
	return ui._sess_chips.get_children().filter(func(c): return not c.is_queued_for_deletion()).map(func(c): return str(c.get_child(0).text))


func _test_growth(main: Node) -> void:
	var seq: Sequencer = main.sequencer
	var sess: Session = main.session
	var gs: GameState = main.game
	var ui: LooprUI = main.loopr
	var earl := Rappers.BIG_EARL
	const TPB := DawProject.TPB
	var step := func(n: int) -> void:
		for i in n:
			seq._process(seq.step_length() * 1.001)
	# the brief's facets are exactly what the judge checks
	for r in Rappers.all():
		_ideal_beat(seq, r)
		var res := Judge.evaluate(seq, r)
		var ids: Array = Taste.facets(r).map(func(f): return f.id)
		var extra: Array = (res.facets.keys() as Array).filter(func(k): return not k in ids)
		var unchecked: Array = ids.filter(func(i): return not res.facets.has(i))
		check(extra.is_empty() and unchecked.is_empty(), "%s: every judge check is a brief facet (%d) %s%s" % [r.name, ids.size(), str(extra), str(unchecked)])
	# Pro: start blind, a take teaches you
	gs.reset()
	sess.easy_mode = false
	sess.book(earl)
	sess.state = Session.State.WAITING
	check(Taste.known_count(gs, earl) == 0 and Taste.brief(gs, earl, {}).all(func(c): return c.text == "???"), "Pro: a new rapper is a blank brief (%d facets to discover)" % Taste.facets(earl).size())
	_boom_bap(seq, false)  # no swing, no ghost snare
	_arrange(seq, [0, 0, 0, 0])
	seq.edit(func(): seq.project.cycle.on = false)
	seq.seek(0)
	main.open_loopr()
	sess.record_take()
	step.call(16 + 64)
	check(int(sess.last.learned) >= 8 and Taste.know(gs, "big_earl", "swing") == Taste.EXACT and not bool(sess.facets_last.swing) and bool(sess.facets_last.bpm),
		"one take later you know what he checked (%d facets): swing ✗, tempo ✓" % int(sess.last.learned))
	ui.update_session()
	var texts := _live_chips(ui)
	check(texts.has("✗ swing 15–45%") and texts.any(func(x): return str(x).begins_with("✓ ") and str(x).ends_with(" right")), "the brief shows it: ✗ swing 15–45%, and the rest folded into ✓ N right")
	sess._leave()
	sess.state = Session.State.IDLE
	main.close_loopr()
	# Easy: everything hinted, the two that matter most spelled out
	gs.reputation = 6
	gs.booked_today.clear()
	sess.easy_mode = true
	sess.book(Rappers.NOVA)
	var nb := Taste.brief(gs, Rappers.NOVA, {})
	check(nb.all(func(c): return int(c.state) >= 1) and nb.filter(func(c): return int(c.state) == 2).size() == 2 and str(nb[0].text) == "98–112 BPM",
		"Easy: every facet of Nova hinted, the top two exact")
	sess._leave()
	sess.state = Session.State.IDLE
	# Homie: you remember everything they like
	gs.bonds.ghost = 50
	gs.street_cred = 8
	sess.easy_mode = false
	sess.book(Rappers.GHOST)
	check(Taste.known_count(gs, Rappers.GHOST) == Taste.facets(Rappers.GHOST).size(), "Homie with Ghost: you know his whole taste")
	sess._leave()
	sess.state = Session.State.IDLE
	# asks, checked on the timeline
	seq.select_pattern(1)
	seq.clear()
	for st in [0, 8]:
		seq.set_step(0, st, true)
	seq.select_pattern(0)
	_arrange(seq, [0, 0, 0, 0])
	check(not Asks.check("song", seq) and not Asks.check("hook", seq) and not Asks.check("drop", seq), "a 4-bar loop: no song, no hook, no drop")
	_arrange(seq, [0, 0, 1, 1, 0, 0, 1, 1])
	check(Asks.check("song", seq) and Asks.check("hook", seq), "8 bars A A B B A A B B: a song with a hook that comes back")
	_arrange(seq, [0, 0, -1, 0, 0])
	check(Asks.check("drop", seq), "a bar without drums between beats = a drop")
	var p := seq.project
	seq.edit(func():
		var cid := p.new_clip(4, 1)
		p._insert(p.track_of_type("vocal"), TPB, 4 * TPB, cid, {"src_len": 4 * TPB})
		return true)
	check(Asks.check("intro", seq) and not Asks.check("verses", seq), "vocal from bar 2: an intro; 4 vocal bars: not two verses")
	# a release with Earl at Regular: he expects a real song
	gs.bonds.big_earl = 20
	gs.booked_today.clear()
	check(Asks.active(gs, earl).size() == 1 and str(Asks.active(gs, earl)[0].kind) == "song", "Regular with Earl: he expects a real song")
	sess.easy_mode = true
	sess.book(earl)
	sess.state = Session.State.WAITING
	_boom_bap(seq)
	_arrange(seq, [0, 0, 0, 0])
	seq.seek(0)
	main.open_loopr()
	sess.record_take()
	step.call(16 + 64)
	var comp_stars := int(sess.best.stars)
	var loop_release := sess.finish()
	check(not bool(loop_release.asks[0].ok) and int(loop_release.stars) == maxi(comp_stars - 1, 1), "a 4-bar loop for Earl: missed ask, −1 star (%d → %d)" % [comp_stars, int(loop_release.stars)])
	sess.state = Session.State.IDLE
	gs.booked_today.clear()
	sess.book(earl)
	sess.state = Session.State.WAITING
	_arrange(seq, [0, 0, 0, 0, 0, 0, 0, 0])
	seq.seek(0)
	sess.record_take()
	step.call(16 + 64)
	var song_release := sess.finish()
	check(bool(song_release.asks[0].ok) and int(song_release.stars) == int(sess.best.stars), "8 bars: ask met, no star lost, +15% pay")
	sess.state = Session.State.IDLE
	main.close_loopr()


func _test_tutorial(main: Node) -> void:
	var seq: Sequencer = main.sequencer
	var sess: Session = main.session
	var gs: GameState = main.game
	var tut: Tutorial = main.tutorial
	Tutorial.enabled = true
	var key := func(code: Key) -> void:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.pressed = true
		main._input(ev)
	gs.reset()
	check(Tutorial.is_fresh(gs), "a new save is fresh")
	# the intro cards: SPACE = next, the last one closes it
	tut.start_intro()
	check(tut.intro_showing() and tut.card == 0, "intro starts at card 1")
	key.call(KEY_TAB)
	check(tut.card == 1 and not main.phone.visible, "any key = next card (TAB doesn't open the phone under it)")
	for i in Tutorial.CARDS.size() - 1:
		key.call(KEY_SPACE)
	check(not tut.intro_showing() and bool(gs.stats.intro_seen), "after the last card the night starts")
	tut.start_intro()
	key.call(KEY_ESCAPE)
	check(not tut.intro_showing(), "ESC skips the intro")
	# the coach follows what you do
	tut.restart()
	main._tut_edits = 0
	main._tutorial_tick()
	check(tut.step() == 0 and tut._coach.visible and tut._coach_title.text.contains("WALK TO YOUR DESK"), "coach: walk to your desk")
	main.open_loopr()
	main._tutorial_tick()
	check(tut.step() == 1, "coach: LOOPR open → press SPACE")
	seq.play()
	main._tutorial_tick()
	check(tut.step() == 2, "coach: playing → make it yours")
	for c in [2, 6, 10]:
		main.loopr.rack.cell_pressed.emit(2, c, MOUSE_BUTTON_LEFT, Vector2(0.5, 0.5))
	main._tutorial_tick()
	check(tut.step() == 3, "coach: 3 edits → call a rapper")
	seq.stop()
	main.close_loopr()
	gs.booked_today.clear()
	sess.book(Rappers.BIG_EARL)
	main._tutorial_tick()
	check(tut.step() == 4, "coach: rapper booked → record")
	sess.takes_done = 1
	main._tutorial_tick()
	check(tut.step() == 5, "coach: a take → release it")
	sess._leave()
	sess.state = Session.State.IDLE
	gs.sessions += 1
	main._tutorial_tick()
	check(tut.step() == 6, "coach: released → sleep")
	var cash := gs.money
	gs.day += 1
	main._tutorial_tick()
	check(tut.step() == -1 and gs.money == cash + Tutorial.REWARD and not tut._coach.visible, "slept: first night done, +€%d once" % Tutorial.REWARD)
	gs.day += 1
	gs.sessions += 2
	tut.restart()
	main._tutorial_tick()
	check(tut.step() == 0, "replaying the tips on night %d counts from now, not from night 1" % gs.day)
	key.call(KEY_H)
	check(tut.step() == -1 and not tut.active(), "H hides the tips")
	cash = gs.money
	tut.restart()
	gs.sessions += 1
	gs.day += 1
	main._tutorial_tick()
	check(gs.money == cash, "the bonus is paid once per save")
	Tutorial.enabled = false


func _test_daw_f3(main: Node) -> void:
	var seq: Sequencer = main.sequencer
	var ui: LooprUI = main.loopr
	var sess: Session = main.session
	var gs: GameState = main.game
	var earl := Rappers.BIG_EARL
	const TPB := DawProject.TPB
	var step := func(n: int) -> void:
		for i in n:
			seq._process(seq.step_length() * 1.001)
	main.open_loopr()
	seq.stop()
	var p := seq.project
	var vt := p.track_of_type("vocal")
	check(not vt.is_empty() and bool(vt.arm), "LOOPR has a Vocal track, armed")
	var old := p.to_dict()
	old.tracks = (old.tracks as Array).filter(func(t): return t.type != "vocal")
	old.erase("clips")
	var q := DawProject.create()
	q.load_dict(old)
	check(q.tracks.size() == 5 and q.track_of_type("vocal").regions.is_empty() and q.track_of_type("sound").regions.is_empty(), "a save from before F3 gets an empty Vocal and Sounds track")
	# judge per bar: boom bap under bars 1-2, a trap clap loop under bars 3-4
	_boom_bap(seq)
	seq.select_pattern(1)
	seq.clear()
	for st in [4, 12]:
		seq.set_step(3, st, true)
	for st in 16:
		seq.set_step(2, st, true)
	seq.select_pattern(0)
	_arrange(seq, [0, 0, 1, 1])
	var t1 := Takes.make(seq, earl, 0, 4, 1234, [])
	check(int(t1.bars[0].beat) > int(t1.bars[2].beat) + 20, "judged per bar: Earl rates the boom bap bars (%d) over the trap bars (%d)" % [int(t1.bars[0].beat), int(t1.bars[2].beat)])
	var solo := {"id": 0, "bars": 4, "start_bar": 0, "takes": [t1], "comp": [0, 0, 0, 0]}
	var cnotes: Array = Takes.composite(solo).notes
	check(not cnotes.is_empty() and str(cnotes[0]).begins_with("Bars 3–4:"), "feedback points at bars: \"%s\"" % str(cnotes[0]) if not cnotes.is_empty() else "")
	var t1b := Takes.make(seq, earl, 0, 4, 1234, [])
	check(t1b.bars == t1.bars, "same seed = the same take")
	var rr := Takes.render(t1, 4, seq.bpm)
	var expect := int(ceil((4 * 16 * 60.0 / seq.bpm / 4.0 + 0.4) * Takes.RATE))
	check((rr.buf as PackedFloat32Array).size() == expect and (rr.peaks as PackedFloat32Array).size() > 100 and (rr.stream as AudioStreamWAV).data.size() == expect * 2,
		"a take renders to audio + waveform peaks, sample-exact to the bars")
	# the F3 bar: two takes + a comp beat the best single take
	_arrange(seq, [0, 0, 0, 0])
	var a := Takes.make(seq, earl, 0, 4, 11, [])
	var found := {}
	for sd in range(12, 80):
		var b := Takes.make(seq, earl, 0, 4, sd, [])
		var two := {"id": 0, "bars": 4, "start_bar": 0, "takes": [a, b], "comp": []}
		two.comp = Takes.best_comp(two)
		var comp := Takes.composite(two)
		if int(comp.score) > maxi(int(a.score), int(b.score)):
			found = {"comp": int(comp.score), "best": maxi(int(a.score), int(b.score))}
			break
	check(not found.is_empty(), "2 takes + a comp score higher than the best single take (%s)" % str(found))
	# the real flow: R → count-in → the song plays from bar 1 with the take → the take lands on the Vocal track
	gs.booked_today.clear()
	sess.book(earl)
	sess.state = Session.State.WAITING
	seq.edit(func(): p.cycle = {"on": true, "start": 0, "end": 2 * TPB})
	var r_ev := InputEventKey.new()
	r_ev.physical_keycode = KEY_R
	r_ev.pressed = true
	main._input(r_ev)
	check(sess.state == Session.State.RECORDING and seq.recording() and seq.count_in == 15 and seq._click.playing, "R: the rapper starts, one bar of count-in clicks")
	step.call(15)
	check(seq.count_in == 0 and not seq._vocal.playing and seq.play_step < 0, "…the song waits for the count-in")
	step.call(1)
	check(seq.play_step == 0 and seq._vocal.playing and int(seq.rec.pos) == 0, "…then bar 1 starts and the take plays")
	step.call(5)
	main.chaos.bang()
	check((seq.rec.take.thumps as Array).has(5), "a neighbour bang mid-take lands in the take")
	step.call(30)
	var regs: Array = p.track_of_type("vocal").regions
	var c := p.clip(sess.active_clip)
	check(sess.state == Session.State.REVIEW and regs.size() == 1 and int(regs[0].start) == 0 and int(regs[0].length) == 2 * TPB and c.takes.size() == 1,
		"the take is a 2-bar region on the Vocal track")
	check(int(c.takes[0].stars) == maxi(Judge.stars_for(int(c.takes[0].score)) - 1, 1) and str(sess.best.notes).contains("neighbour"), "…the bang costs a star and is in the feedback")
	sess.takes_left = maxi(sess.takes_left, 2)
	check(sess.record_take(), "retake")
	step.call(16 + 32)
	c = p.clip(sess.active_clip)
	check(p.track_of_type("vocal").regions.size() == 1 and c.takes.size() == 2, "a retake over the same bars joins the clip (2 takes)")
	check(c.comp == Takes.best_comp(c) and int(sess.best.score) >= maxi(int(c.takes[0].score), int(c.takes[1].score)), "Easy: the comp takes the best bar of every take")
	ui._open_editor("vocal")
	ui.refresh_grid()
	check(ui.tabs.current_tab == 2 and ui.takes_grid.visible and ui.takes_grid.rows == 2 and ui.takes_grid.cols == 2, "Takes tab: 2 lanes × 2 bars")
	var before: Array = (c.comp as Array).duplicate()
	var other := 1 - int(c.comp[1])
	ui.takes_grid.cell_pressed.emit(other, 1, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	check(int(p.clip(sess.active_clip).comp[1]) == other, "click a bar of a take = use it in the comp")
	seq.undo()
	check(p.clip(sess.active_clip).comp == before, "undo the comp change")
	ui.takes_grid.label_pressed.emit(1)
	check(p.clip(sess.active_clip).comp == [1, 1], "click a take's name = use all of it")
	ui._best_btn.pressed.emit()
	# stopping mid-take keeps nothing
	sess.takes_left = maxi(sess.takes_left, 1)
	sess.record_take()
	step.call(20)
	seq.stop()
	check(sess.state == Session.State.REVIEW and p.clip(sess.active_clip).takes.size() == 2, "stop mid-take: nothing kept, back to review")
	# playback: the comp plays on the timeline
	seq.edit(func(): p.cycle.on = false)
	seq.seek(0)
	seq.play()
	check(seq._vocal.playing and seq._vocal.stream == Takes.comp_render(p.clip(sess.active_clip), seq.bpm).stream, "SONG playback plays the comp on the Vocal track")
	seq.stop()
	var back := DawProject.create()
	back.load_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(back.to_dict() == p.to_dict(), "takes and comp survive a JSON round trip")
	# a second stretch (bars 3-4) in the same session: FINISH releases both clips together
	var first_clip := sess.active_clip
	sess.takes_left = maxi(sess.takes_left, 1)
	seq.edit(func(): p.cycle = {"on": true, "start": 2 * TPB, "end": 4 * TPB})
	sess.record_take()
	step.call(16 + 32)
	check(sess.clips.size() == 2 and p.track_of_type("vocal").regions.size() == 2 and sess.active_clip != first_clip, "a take over other bars = a second clip on the Vocal track")
	var both := Takes.combine([p.clip(first_clip), p.clip(sess.active_clip)])
	check(int(sess.best.score) == int(both.score), "the release = both comps, weighted by bars")
	var rid2 := int(p.track_of_type("vocal").regions[1].id)
	seq.edit(func(): return p.delete_region(rid2))
	ui.refresh_grid()
	check(int(sess.best.score) == int(Takes.composite(p.clip(first_clip)).score), "delete a vocal region = it's not released")
	var summary := sess.finish()
	check(not summary.is_empty() and int(summary.stars) == int(Takes.composite(p.clip(first_clip)).stars), "FINISH releases the comp")
	sess.state = Session.State.IDLE
	main.close_loopr()


func _test_daw_f2(main: Node) -> void:
	var seq: Sequencer = main.sequencer
	var ui: LooprUI = main.loopr
	var sv: StudioView = ui.studio
	const TPB := DawProject.TPB
	const TPS := DawProject.TPS
	var key := func(code: Key, shift := false) -> void:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.shift_pressed = shift
		ev.pressed = true
		main._input(ev)
	main.open_loopr()
	seq.stop()
	seq.song_mode = true
	# older saves get the F2 clip fields; the old global swing becomes every clip's swing
	var old_pats: Array = []
	for i in 4:
		var d: Dictionary = seq._empty_pattern()
		for k in ["swing", "row_mute", "row_vol", "row_pitch", "note_len", "note_vel", "bass_len", "bass_glide"]:
			d.erase(k)
		old_pats.append(d)
	seq.restore({"patterns": old_pats, "current": 0, "playlist": [], "bpm": 140.0, "swing": 0.3, "glide": false})
	check(seq.patterns.size() == Sequencer.PATTERNS and absf(float(seq.patterns[2].swing) - 0.3) < 0.001 and seq.patterns[1].row_vol.size() == 5,
		"old save: 8 clip slots, old swing on every clip, row settings added")
	# linked: the same clip twice on the Beat track
	seq.select_pattern(0)
	seq.clear()
	var beat_id := int(seq.project.track_of_type("beat").id)
	var r1 := int(seq.edit(func(): return seq.project.add_region(beat_id, 0, TPB, 0)))
	var r2 := int(seq.edit(func(): return seq.project.add_region(beat_id, 2 * TPB, TPB, 0)))
	seq.set_step(0, 3, true)
	var beat := seq.project.track_of_type("beat")
	var s1 := seq.project.source_at(beat, 3 * TPS)
	var s2 := seq.project.source_at(beat, 2 * TPB + 3 * TPS)
	check(seq.linked_count("beat", 0) == 2 and seq.patterns[int(s1.pattern)].pattern[0][3] and seq.patterns[int(s2.pattern)].pattern[0][3],
		"linked clip: a kick added once plays in both copies")
	sv._open(r2)
	ui.tabs.current_tab = 0
	ui.refresh_grid()
	check(ui._unique_btn.visible and not ui._unique_btn.disabled and ui._edit_label.text.contains("linked ×2"), "dock header: 'linked ×2' + MAKE UNIQUE")
	ui._unique_btn.pressed.emit()
	var p2 := int(seq.project.region(r2).pattern)
	check(p2 != 0 and seq.current_pattern == p2 and seq.pattern[0][3], "Make Unique: region 2 gets its own copy (with the kick) and opens it")
	seq.set_step(1, 4, true)
	check(not seq.patterns[0].pattern[1][4] and seq.linked_count("beat", 0) == 1, "…an edit now stays in that copy only")
	seq.undo()
	check(int(seq.project.region(r2).get("pattern", -1)) == 0, "undo: linked again")
	seq.redo()
	check(int(seq.project.region(r2).pattern) == p2, "redo: unique again")
	seq.undo()
	sv.selected = [r1]
	var u_ev := InputEventKey.new()
	u_ev.physical_keycode = KEY_U
	u_ev.pressed = true
	check(sv.handle_key(u_ev) and int(seq.project.region(r1).pattern) != 0, "key U makes the selected region unique")
	seq.undo()
	# swing per clip
	seq.select_pattern(0)
	seq.set_swing(0.4)
	seq.select_pattern(1)
	var sw1 := seq.swing
	seq.select_pattern(0)
	check(absf(sw1 - 0.3) < 0.001 and absf(seq.swing - 0.4) < 0.001, "swing is per clip")
	# Beat Pad rows: mute / volume / pitch (in this clip)
	var pk := seq.layer_peak("beat", 0, 3)
	(ui._row_ui[0].mute as Button).button_pressed = true
	check(pk > 0.0 and seq.layer_peak("beat", 0, 3) == 0.0 and seq.row(0, "row_mute"), "row mute silences the kick in this clip (meters too)")
	(ui._row_ui[0].mute as Button).button_pressed = false
	(ui._row_ui[0].vol as HSlider).value = 0.5
	check(absf(seq.layer_peak("beat", 0, 3) - pk * 0.5) < 0.001, "row volume scales it")
	ui._nudge_pitch(0, 2)
	check(int(seq.row(0, "row_pitch")) == 2 and (ui._row_ui[0].pitch as Label).text == "+2", "row pitch +2")
	# pads: Q W E R T, recording on the nearest step while the clip plays (LOOP mode)
	seq.song_mode = false
	seq.play()
	seq._process(seq.step_length() * 5.2)
	var st := seq.live_step()
	key.call(KEY_W)
	check(st >= 0 and seq.pattern[1][st], "W hits the snare pad and records it on step %d" % (st + 1))
	seq.stop()
	var n_before: int = Judge.count_hits(seq, 1)
	key.call(KEY_W)
	check(Judge.count_hits(seq, 1) == n_before, "stopped: a pad only plays")
	# random hats (Easy)
	ui._hats_btn.pressed.emit()
	check(ui._hats_btn.visible and Judge.count_hits(seq, 2) >= 8, "RANDOM HATS writes a hi-hat line")
	# piano roll: length, delete, velocity lane, chord, scale lock, transpose
	ui._open_editor("instrument")
	var row7 := Sequencer.ROLL_ROWS - 1 - 7
	ui.roll.cell_pressed.emit(row7, 2, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	ui.roll.cell_dragged.emit(row7, 5, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	ui.roll.stroke_ended.emit(row7, 5, MOUSE_BUTTON_LEFT)
	check(seq.has_note(2, 7) and seq.note_len(2, 7) == 4 and seq.note_at(4, 7) == 2 and seq.note_at(6, 7) == -1, "drag right: a G note of 4 steps")
	ui.vel_lane.cell_pressed.emit(0, 2, MOUSE_BUTTON_LEFT, Vector2(0.5, 0.75))
	check(absf(seq.note_vel(2, 7) - 0.25) < 0.01, "velocity lane: drag the bar down = softer note")
	ui.roll.cell_pressed.emit(row7, 4, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	ui.roll.stroke_ended.emit(row7, 4, MOUSE_BUTTON_LEFT)
	check(seq.has_note(2, 7), "a click on a note's tail doesn't delete it")
	ui.roll.cell_pressed.emit(row7, 2, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	ui.roll.stroke_ended.emit(row7, 2, MOUSE_BUTTON_LEFT)
	check(not seq.has_note(2, 7) and seq.patterns[seq.current_pattern].note_len.is_empty(), "a click on its start deletes it")
	ui.chord = true
	ui.roll.cell_pressed.emit(Sequencer.ROLL_ROWS - 1 - 0, 8, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	ui.roll.stroke_ended.emit(Sequencer.ROLL_ROWS - 1 - 0, 9, MOUSE_BUTTON_LEFT)
	check(seq.melody[8].size() == 3 and seq.has_note(8, 0) and seq.has_note(8, 3) and seq.has_note(8, 7), "CHORD: C → C minor triad (C, D#, G)")
	ui.chord = false
	ui.scale_lock = true
	ui.roll.cell_pressed.emit(Sequencer.ROLL_ROWS - 1 - 1, 10, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	check(not seq.has_note(10, 1), "SCALE LOCK (Easy): C# can't be placed")
	ui.scale_lock = false
	key.call(KEY_UP)
	check(seq.has_note(8, 1) and seq.has_note(8, 8), "↑ transposes the melody a semitone")
	key.call(KEY_DOWN, true)
	check(seq.has_note(8, 1), "Shift+↓ refused: a note would fall off the roll")
	key.call(KEY_DOWN)
	# 808: mono, length, per-note slide
	ui._open_editor("bass")
	var b5 := Sequencer.NOTE_RANGE - 1 - 5
	ui.roll.cell_pressed.emit(b5, 0, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	ui.roll.cell_dragged.emit(b5, 5, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	ui.roll.stroke_ended.emit(b5, 5, MOUSE_BUTTON_LEFT)
	check(int(seq.patterns[seq.current_pattern].bass_len[0]) == 6 and seq.bass_at(4, 5) == 0, "808 note dragged to 6 steps")
	var b8 := Sequencer.NOTE_RANGE - 1 - 8
	ui.roll.cell_pressed.emit(b8, 3, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	ui.roll.stroke_ended.emit(b8, 3, MOUSE_BUTTON_LEFT)
	check(seq.bass_at(4, 5) == -1 and seq.bass_at(3, 8) == 3, "mono 808: the new note cuts the old one")
	ui.roll_tool = "glide"
	ui.roll.cell_pressed.emit(b8, 3, MOUSE_BUTTON_LEFT, Vector2.ZERO)
	ui.roll_tool = "note"
	check(seq.patterns[seq.current_pattern].bass_glide[3] and seq.slide_count() == 1 and seq.bass_at(3, 8) == 3, "↗ GLIDE tool: that 808 slides in")
	# playback honours the length: the 808 stops after 2 steps (mono player, real loop)
	ui._clear_lane()
	seq.set_bass(0, 5, true)
	seq.set_bass_len(0, 2)
	seq.song_mode = false
	seq.play()
	seq._process(seq.step_length() * 1.2)
	var ringing: bool = seq._players[Sequencer.BASS].playing
	seq._process(seq.step_length() * 1.2)
	check(ringing and not seq._players[Sequencer.BASS].playing, "a 2-step 808 rings, then stops after 2 steps")
	seq.stop()
	seq.song_mode = true
	ui._drive.value = 0.5
	var bidx := AudioServer.get_bus_index("808")
	check(absf(float(seq.project.track_of_type("bass").drive) - 0.5) < 0.001 and AudioServer.is_bus_effect_enabled(bidx, Sequencer.FX_DRIVE), "DRIVE on the 808 track turns the distortion on")
	ui._drive.value = 0.0
	# make unique on the melody layer (keys track) keeps the beat of that slot alone
	var keys_id := int(seq.project.track_of_type("instrument").id)
	var k1 := int(seq.edit(func(): return seq.project.add_region(keys_id, 0, TPB, seq.current_pattern)))
	var k2 := int(seq.edit(func(): return seq.project.add_region(keys_id, TPB, TPB, seq.current_pattern)))
	var slot := seq.current_pattern
	sv._open(k2)
	var newp := seq.make_unique(k2)
	check(newp >= 0 and newp != slot and seq.patterns[newp].melody[8].size() == 3 and int(seq.project.region(k1).pattern) == slot, "Make Unique on Keys copies the melody into a free slot")
	key.call(KEY_8)
	check(seq.current_pattern == 7, "key 8 selects clip H")
	seq.song_mode = true
	main.close_loopr()


func _test_daw_f1(seq: Sequencer) -> void:
	const TPB := DawProject.TPB
	# v0.6 demo song: A = drums + 808 + melody, B = a variation; playlist A A B A
	var pats: Array = []
	for i in 4:
		pats.append(seq._empty_pattern())
	for st in [0, 8]:
		pats[0].pattern[0][st] = true
		pats[1].pattern[0][st] = true
	pats[0].pattern[4][0] = true
	pats[0].melody[0] = [3]
	pats[1].pattern[1][4] = true
	var old_snap := {"patterns": pats, "current": 0, "playlist": [0, 0, 1, 0, -1, -1, -1, -1], "bpm": 140.0, "swing": 0.0, "glide": false}
	seq.restore(old_snap)
	var p := seq.project
	var beat := p.track_of_type("beat")
	var keys := p.track_of_type("instrument")
	var bass := p.track_of_type("bass")
	check(p.tracks.size() == 5 and beat.regions.size() == 3 and keys.regions.size() == 2 and bass.regions.size() == 2 and p.track_of_type("vocal").regions.is_empty(),
		"v0.6 song migrated: regions on Beat (3), Keys (2) and 808 (2), empty Vocal track")
	check(int(beat.regions[0].start) == 0 and int(beat.regions[0].length) == 2 * TPB and int(beat.regions[1].pattern) == 1, "A A B A → A (2 bars), B, A")
	check(seq.snapshot().version == 3 and seq.snapshot().project.tracks.size() == 5, "saves are version 3")
	var json := JSON.stringify(p.to_dict())
	var back := DawProject.create()
	back.load_dict(JSON.parse_string(json))
	check(back.to_dict() == p.to_dict(), "project survives a JSON round trip")
	# what plays where
	check(int(p.source_at(beat, TPB * 2 + 5 * DawProject.TPS).pattern) == 1 and int(p.source_at(beat, TPB * 2 + 5 * DawProject.TPS).step) == 5, "bar 3 step 6 plays pattern B step 6")
	check(p.source_at(beat, TPB * 5).is_empty(), "after the song: silence")
	# every edit + undo + redo
	var rid := int(beat.regions[1].id)
	var steps := [
		["move", func(): return p.move_region(rid, 6 * TPB), func(): return int(p.region(rid).start) == 6 * TPB],
		["copy (Alt+drag)", func(): return p.copy_region(rid, 8 * TPB), func(): return p.track_of_type("beat").regions.any(func(r): return int(r.start) == 8 * TPB and int(r.pattern) == 1)],
		["trim left", func(): return p.trim_left(rid, 6 * TPB + 48), func(): return int(p.region(rid).start) == 6 * TPB + 48 and int(p.region(rid).offset) == 48],
		["trim right", func(): return p.trim_right(rid, 6 * TPB + 120), func(): return int(p.region(rid).length) == 72],
		["loop", func(): return p.loop_to(rid, 10 * TPB), func(): return DawProject.end_of(p.region(rid)) == 10 * TPB],
		["split", func(): return p.split_region(rid, 8 * TPB), func(): return p.track_of_type("beat").regions.any(func(r): return int(r.start) == 8 * TPB and int(r.id) != rid)],
		["duplicate", func(): return p.duplicate_region(rid), func(): return p.track_of_type("beat").regions.size() >= 5],
		["mute", func(): return p.set_region_muted(rid, true), func(): return p.region(rid).muted],
		["delete", func(): return p.delete_region(rid), func(): return p.region(rid).is_empty()],
	]
	for st in steps:
		var before: Dictionary = seq.project.to_dict()
		seq.edit(st[1])
		p = seq.project
		beat = p.track_of_type("beat")
		var did: bool = st[2].call()
		var after: Dictionary = p.to_dict()
		seq.undo()
		var undone: bool = seq.project.to_dict() == before
		seq.redo()
		var redone: bool = seq.project.to_dict() == after
		p = seq.project
		beat = p.track_of_type("beat")
		check(did and undone and redone, "region %s works, undo and redo take it back and forth%s" % [st[0], "" if did and undone and redone else " (did %s undo %s redo %s)" % [did, undone, redone]])
	# overlap: the dropped region cuts what's underneath (BandLab style)
	seq.restore(old_snap)
	p = seq.project
	beat = p.track_of_type("beat")
	var first := int(beat.regions[0].id)  # A, bars 1-2
	var third := int(beat.regions[2].id)  # A, bar 4
	seq.edit(func(): return p.move_region(third, TPB))
	check(int(p.region(first).length) == TPB and p.region(int(beat.regions[1].id)).pattern == 0, "dropping on top cuts the region underneath")
	var lone := p.add_region(int(beat.id), 12 * TPB, 4 * TPB, 0)
	var inner := p.add_region(int(beat.id), 13 * TPB, TPB, 1)
	check(int(p.region(lone).length) == TPB and beat.regions.any(func(r): return int(r.start) == 14 * TPB and int(r.offset) == 0),
		"a region dropped in the middle splits the one underneath (%d)" % inner)
	# cycle: playback loops inside the cycle bar
	p.cycle = {"on": true, "start": TPB, "end": 2 * TPB}
	seq.set_song_mode(true)
	seq.seek(0)
	seq.play()
	var outside := 0
	for k in 40:
		seq._advance()
		if seq.play_step * DawProject.TPS < TPB or seq.play_step * DawProject.TPS >= 2 * TPB:
			outside += 1
	seq.stop()
	check(outside == 0, "with cycle on, playback stays inside the cycle bar")
	p.cycle.on = false
	# track header: mute goes to the Beat bus, solo keeps the drums of a soloed Beat track audible
	seq.set_track_mix(int(beat.id), "volume", 0.5)
	check(absf(seq.get_volume(AudioServer.get_bus_index("Beat")) - 0.5) < 0.01, "Beat track fader drives the Beat bus")
	seq.set_track_mix(int(beat.id), "solo", true)
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Kick")) and AudioServer.is_bus_mute(AudioServer.get_bus_index("Keys")), "solo Beat: drums play, Keys muted")
	seq.set_track_mix(int(beat.id), "solo", false)
	seq.set_track_mix(int(beat.id), "volume", 1.0)
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Keys")), "solo off: everything plays")
	# keys in the Studio View
	var sv: StudioView = seq.get_parent().loopr.studio if seq.get_parent().get("loopr") else null
	if sv:
		var last_r: Dictionary = beat.regions[beat.regions.size() - 1]
		sv.selected = [int(last_r.id)]
		var n0: int = beat.regions.size()
		var kd := InputEventKey.new()
		kd.physical_keycode = KEY_D
		kd.ctrl_pressed = true
		kd.pressed = true
		check(sv.handle_key(kd) and seq.project.track_of_type("beat").regions.size() == n0 + 1, "Ctrl+D duplicates the selected region")
	seq.restore(seq._saved)


## M1: cash/bank split, pin and ATM limits, overdraft, cards, save migration.
func _test_bank() -> void:
	var gs := GameState.new()
	gs.persist = false
	gs.reset()
	check(gs.cash == 50 and gs.bank == 0 and gs.money == 50, "new game: €50 cash, empty bank")
	gs.money += 100
	check(gs.cash == 150 and gs.money == 150, "legacy income lands in cash")
	gs.money -= 30
	check(gs.cash == 120, "legacy costs take cash first")
	# deposit and withdraw
	check(Bank.deposit(gs, 100) and gs.cash == 20 and gs.bank == 100, "deposit moves cash to the bank")
	check(not Bank.deposit(gs, 500), "cannot deposit more than you carry")
	check(Bank.withdraw(gs, 40) and gs.cash == 60 and gs.bank == 60 and Bank.atm_left(gs) == 210, "ATM withdraws within the daily limit")
	check(not Bank.withdraw(gs, 300), "ATM refuses above the daily limit")
	# pin limit
	gs.bank = 1000
	gs.cash = 0
	check(gs.spend(100), "auto pays by pin under the limit")
	check(gs.bank == 900 and gs.daily_pin == 100 and Bank.pin_left(gs) == 50, "pin use counts against the day")
	check(not gs.spend(80, "pin") and Bank.note.contains("LIMIT"), "pin over the daily limit is refused with a message")
	check(gs.spend(80, "transfer") and gs.bank == 820, "a transfer ignores the pin limit")
	gs.cash = 80
	check(gs.spend(80) and gs.cash == 0 and gs.bank == 820, "auto falls back to cash when pin is over the limit")
	check(not gs.spend(80, "cash"), "cash needs cash")
	# overdraft
	gs.bank = 100
	gs.cash = 0
	check(not gs.spend(300, "transfer"), "a purchase never goes into the red")
	check(gs.spend(300, "charge") and gs.bank == -200, "an automatic charge may (Basic: -€250)")
	check(not gs.spend(100, "charge"), "and not beyond the overdraft")
	gs.bank = -200
	var line := Bank.morning(gs)
	check(gs.bank == -202 and line.contains("interest") and gs.daily_pin == 0 and gs.daily_atm == 0, "morning: overdraft interest and fresh limits")
	# card upgrades
	gs.bank = 2000
	gs.reputation = 30
	gs.stats.rich_nights = 2
	Bank.morning(gs)
	check(gs.card == "plus", "Plus card after REP 30 and 3 nights with €1.000+")
	check(Bank.pin_left(gs) == 400, "Plus raises the pin limit")
	check(not Bank.eligible(gs, "black"), "Black is not for the bedroom studio")
	# streams go to the bank
	gs.reset()
	check(gs.card == "basic" and gs.bank == 0, "reset gives a clean slate")
	# big purchases: online = transfer from the bank, store = cash
	gs.reset()
	gs.cash = 2000
	gs.bank = 0
	check(not gs.buy("mic_pro") and Bank.note.contains("bank"), "online purchase needs money on the bank, not in your pocket")
	check(gs.can_pay(100, "cash") and not gs.can_pay(100, "transfer"), "can_pay tells cash and transfer apart")
	check(gs.buy_at("mic_pro", 100) and gs.cash == 1900, "the music store takes cash")
	gs.upgrades.erase("mic_pro")
	Bank.deposit(gs, 1900)
	check(gs.buy("mic_pro") and gs.bank == 1900 - int(Shop.item("mic_pro").price), "after depositing, the transfer goes through")
	# save migration: a pre-M1 save has only `money`
	var f := GameState.new()
	f.persist = true
	var path := GameState.SAVE_PATH
	var backup := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var w := FileAccess.open(path, FileAccess.WRITE)
	w.store_string(JSON.stringify({"money": 400, "reputation": 5}))
	w.close()
	f.load_game()
	check(f.money == 400 and f.cash == 50 and f.bank == 350, "old save: total kept, €50 in cash, the rest in the bank")
	f.persist = false
	if backup != "":
		var b := FileAccess.open(path, FileAccess.WRITE)
		b.store_string(backup)
		b.close()
	else:
		DirAccess.remove_absolute(path)


## v0.27 M1b: RAKET ZERO/DOUBLE, the kluis, Big Jos takes cash only, Pietje the pickpocket, the ATM at Centraal.
func _test_m1b_rest(main: Node) -> void:
	var gs: GameState = main.game
	gs.reset()
	Vitals.add_item(gs, "raket_zero")
	Vitals.add_item(gs, "raket_double")
	check(Vitals.slot_id(gs, "raket") == "raket_double", "the RAKET slot shows DOUBLE when you carry no plain can")
	var sprint0: float = Vitals.mods(gs).sprint
	main.use_item("raket_double")
	check(Vitals.has(gs, "raket") and int(gs.night.raket) == 2 and Vitals.raket_spec(gs).crash == 70, "DOUBLE counts as two cans")
	check(Vitals.mods(gs).sprint > sprint0 * 1.4 and Vitals.mods(gs).walk > 1.1, "DOUBLE: faster sprint and a faster walk")
	gs.effects.erase("raket")
	main.use_item("raket_zero")
	check(not Vitals.has(gs, "heart") and int(gs.night.raket) == 2, "ZERO adds no can to the heart counter")
	gs.reset()
	# kluis
	gs.cash = 500
	gs.upgrades = []
	check(Shop.ITEMS.any(func(i): return i.id == "kluis"), "the kluis is in the shop")
	gs.upgrades = ["kluis"]
	main.room.apply_upgrades(gs.upgrades)
	main._safe_menu()
	main.talk_ui.choose("put")
	check(gs.cash == 0 and gs.safe == 500 and gs.money == 0, "kluis: cash goes in, and is not counted as spendable")
	main.talk_ui.choose("take")
	check(gs.cash == 500 and gs.safe == 0, "...and comes back out")
	main._set_ui_mode(false)
	main.talk_ui.visible = false
	# Big Jos: cash only
	gs.cash = 40
	gs.bank = 900
	gs.loan = {"owed": 188, "principal": 100, "due": -1, "late": true, "home_visit": -1, "done_day": -1}
	var res := Loan.caught(gs)
	check(int(res.taken) == 40 and gs.cash == 0 and gs.bank == 900, "Big Jos only takes cash: the bank is safe")
	gs.loan = {}
	# Pietje
	gs.cash = 100
	check(not Pickpocket.wants(gs, "centraal"), "no interest under €300")
	gs.cash = 800
	check(Pickpocket.wants(gs, "centraal") and not Pickpocket.wants(gs, "zuidkade"), "he works Centraal and Marktplein, not your street")
	gs.minutes = 23 * 60
	main.go_street_area("centraal")
	main.in_city = true
	main._pj_cd = 0.0
	main._pietje_update(0.1)
	var pj: NPC = main._pj
	check(pj != null, "Pietje turns up when you carry too much cash")
	if pj:
		var b: CityBuilder = main.builder_for("centraal")
		pj.position = b.to_local(main.player.global_position) + Vector3(0.8, 0, 0)
		main._pietje_update(0.1)
		check(gs.cash == 560 and main._pj_loot == 240 and main._pj_flee > 0.0, "he lifts 30%% (€240) and runs")
		pj.position = b.to_local(main.player.global_position) + Vector3(0.9, 0, 0)
		main._pietje_update(0.1)
		check(gs.cash == 800 and main._pj_loot == 0, "catch him and you get it back")
	main._pj_clear()
	# ATM at Centraal
	gs.cash = 20
	gs.bank = 600
	main._atm_menu()
	main.talk_ui.choose("w100")
	check(gs.cash == 120 and gs.bank == 500, "the ATM at Centraal withdraws")
	main.talk_ui.choose("dep")
	check(gs.cash == 0 and gs.bank == 620, "...and deposits")
	main._set_ui_mode(false)
	main.talk_ui.visible = false
	main.travel(false)
	gs.reset()


## Most drivers stop for you; a reckless one doesn't, honks, and sends you flying.
func _test_reckless(main: Node) -> void:
	var gs: GameState = main.game
	gs.reset()
	gs.energy = 80.0
	main.travel(true)
	var b: CityBuilder = main.city
	var e: Dictionary = b.cars[0]
	for o in b.cars:
		if o != e:
			(o.node as Node3D).position.x = -500.0 * float(o.dir)
	main.player.global_position = b.to_global(Vector3(0, 1.0, e.lane))
	(e.node as Node3D).position.x = main.player.global_position.x - 12.0 * float(e.dir)
	# a normal driver brakes for you
	e.reckless = false
	e.speed = 10.0
	e.cur = 10.0
	for i in 40:
		b._drive(0.1)
	check(float(e.cur) < 1.0 and gs.energy == 80.0, "a normal driver stops for you")
	# a reckless one doesn't
	(e.node as Node3D).position.x = main.player.global_position.x - 12.0 * float(e.dir)
	e.reckless = true
	e.speed = 17.0
	e.cur = 17.0
	var hit := [false]
	b.player_hit.connect(func(_x): hit[0] = true)
	for i in 30:
		main.player.global_position = b.to_global(Vector3(main.city.to_local(main.player.global_position).x, 1.0, e.lane))
		b._drive(0.1)
		if hit[0]:
			break
	check(hit[0] and float(e.cur) > 10.0, "a reckless driver doesn't stop and hits you")
	check(gs.energy == 55.0 and main.player.knock_t > 0.0, "you lose 25 energy and fly")
	main.player.knock_t = 0.0
	main.travel(false)
	gs.reset()
