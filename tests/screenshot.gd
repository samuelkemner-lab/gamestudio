extends SceneTree
## Renders screenshots for visual checks (needs a display, e.g. xvfb-run + vulkan).
## godot --path . --rendering-driver vulkan -s tests/screenshot.gd -- <out_dir> [shot names...]

# [name, player position, yaw degrees, pitch degrees]
const SHOTS := [
	["room", Vector3(-1.3, 0.05, 2.1), -28.0, -14.0],
	["desk", Vector3(-0.55, 0.05, -1.05), 8.0, -16.0],
	["window", Vector3(0.2, 0.05, 0.6), -75.0, -6.0],
	["bed", Vector3(-0.4, 0.05, -0.6), -128.0, -18.0],
	["corner", Vector3(1.2, 0.05, -0.4), 150.0, -14.0],
	["booth", Vector3(0.3, 0.05, 0.2), -35.0, -4.0],
]


func _initialize() -> void:
	_run.call_deferred()


func _save(path: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)


func _run() -> void:
	PhoneLife.enabled = false  # no calls or banners popping up in screenshots
	var out := "/tmp"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var only := args.slice(1)
	root.size = Vector2i(1600, 900)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	if only.size() == 0 or only.has("menu"):
		await _save(out + "/shot_menu.png")
	main.chaos.crashes_enabled = false
	main.start_game()
	main.sequencer.play()
	for i in 10:
		await process_frame

	for s in SHOTS:
		if only.size() > 0 and not only.has(s[0]):
			continue
		main.player.position = s[1]
		main.player.rotation.y = deg_to_rad(s[2])
		main.player.camera.rotation.x = deg_to_rad(s[3])
		for i in 6:
			await physics_frame
		await _save(out + "/shot_%s.png" % s[0])

	var want := func(n): return only.size() == 0 or only.has(n)

	if want.call("lineup"):
		var npcs := []
		var x := -1.5
		for r in Rappers.all():
			var n := NPC.new()
			main.add_child(n)
			n.setup(r)
			n.global_position = Vector3(x, 0, -0.1 - 0.25 * float(npcs.size() % 2))
			n.rotation.y = deg_to_rad(-x * 14)
			n.say(r.name + "\n" + r.style, 30.0)
			npcs.append(n)
			x += 0.55
		main.player.position = Vector3(0.15, 0.05, 2.3)
		main.player.rotation.y = deg_to_rad(0)
		main.player.camera.rotation.x = deg_to_rad(-8)
		for i in 12:
			await physics_frame
		await _save(out + "/shot_lineup.png")
		for n in npcs:
			n.queue_free()

	if want.call("v22_room"):
		# v0.22: a face up close, the bailiff walking in, WAVR for Artists and the Bills app
		var g: GameState = main.game
		g.reputation = 22
		g.street_cred = 8
		for i in 9:
			g.record_track(["big_earl", "lil_tear", "kabaal"][i % 3], 3 + i % 3, 62 + (i * 7) % 33, i % 2 == 0)
			g.sleep()
		main.results.visible = false
		g.upgrades = ["mic_pro", "monitors", "neon"]
		g.furniture = ["sofa", "rug_round"]
		g.placed = {"seat": "sofa", "rug": "rug_round"}
		main.room.apply_upgrades(g.upgrades)
		main.room.apply_furniture(g.placed)
		g.money = 40
		var dbt := Debt.state(g)
		dbt.owed = 135
		dbt.since = g.day - 2
		dbt.stage = Debt.Stage.ANNOUNCED
		dbt.visit_day = g.day
		Debt.letter(g, Debt.AGENCY, "Reminder", "You owe €135 (incl. €15 costs). Pay within 2 nights to avoid further action.")
		Debt.letter(g, Debt.BAILIFF, "Seizure notice", "Tomorrow night at 23:00 I'll come by for €135. Likely items: Studio sofa, Neon sign, Condenser mic.")
		g.minutes = 22 * 60 + 40
		main.session.book(Rappers.LIL_TEAR)
		var tear: NPC = main.session.npc as NPC
		tear.global_position = Session.PATH_IN.back()
		tear._path.clear()
		main.session._on_arrived()
		tear.set_mood("sad")
		main.player.position = tear.global_position + Vector3(-0.55, 0.0, 0.95)
		main.player.look_at_point(tear.global_position + Vector3(0, 1.55, 0))
		for i in 30:
			await physics_frame
		await _save(out + "/shot_v22_face.png")
		g.minutes = 23 * 60
		main.bailiff_visit()
		main.player.position = Vector3(0.9, 0.05, -0.6)
		main.player.look_at_point(Vector3(-0.6, 1.2, 1.3))
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 4000:
			await process_frame
		await _save(out + "/shot_v22_bailiff.png")
		main.toggle_phone()
		main.phone.open_app("wavr")
		await _save(out + "/shot_v22_wavr.png")
		Loan.borrow(g, 100)
		main.phone.open_app("bills")
		await _save(out + "/shot_v22_bills.png")
		main.toggle_phone()
		main.session.state = Session.State.IDLE

	if want.call("v22_face"):
		# v0.22: a drawn face up close, in the booth light
		main.session.book(Rappers.BIG_EARL)
		var earl: NPC = main.session.npc as NPC
		earl.global_position = Session.PATH_IN.back()
		earl._path.clear()
		main.session._on_arrived()
		earl.set_mood("angry")
		earl.bubble.visible = false
		var ry := earl.global_rotation.y
		var fwd := Vector3(sin(ry), 0.0, cos(ry))
		main.player.position = earl.global_position + fwd * 1.05 + fwd.cross(Vector3.UP) * 0.25
		main.player.look_at_point(earl.global_position + Vector3(0, 1.5, 0))
		for i in 30:
			await physics_frame
		earl.bubble.visible = false
		await _save(out + "/shot_v22_face.png")
		main.session.state = Session.State.IDLE
		earl.queue_free()

	if want.call("v22_street"):
		# v0.22: Nico Nul by the casino, Big Jos coming for you, Goud & Pand on the Marktplein
		var g2: GameState = main.game
		var pl2 = main.player
		main.travel(true)
		g2.minutes = 23 * 60 + 30
		main.city.update_hours(g2.minutes)
		main.city.police.enabled = false
		pl2.global_position = main.city.to_global(Vector3(-51.0, 0.05, 6.0))
		pl2.look_at(main.city.to_global(Vector3(-55.5, 1.35, 7.0)), Vector3.UP)
		pl2.rotation.x = 0.0
		pl2.camera.rotation.x = deg_to_rad(-3.0)
		main.city.nico.say("Need a little something? 0% interest*", 30.0)
		for i in 60:
			await process_frame
		await _save(out + "/shot_v22_nico.png")
		g2.loan = {"owed": 188, "principal": 100, "due": g2.day - 1, "late": true, "home_visit": -1, "done_day": -1}
		main._jos_cd = 0.0
		main._jos_update(0.1)
		if main._jos:
			main._jos.position = main.city.to_local(pl2.global_position) + Vector3(-4.5, 0, 0.6)
			main._jos.face(pl2.global_position)
			main._jos.say("Oi! Nico sends his regards.", 30.0)
			main._jos.play("run")
		pl2.look_at(main.city.to_global(main.city.to_local(pl2.global_position) + Vector3(-4.5, 1.4, 0.6)), Vector3.UP)
		pl2.rotation.x = 0.0
		for i in 30:
			await process_frame
		await _save(out + "/shot_v22_jos.png")
		g2.loan = {}
		main._jos_update(0.1)
		main._activate_area("markt")
		var dm: DistrictBuilder = main.districts.markt
		pl2.global_position = dm.to_global(Vector3(-28.5, 0.05, 1.5))
		pl2.look_at(dm.to_global(Vector3(-34.0, 2.6, -10.0)), Vector3.UP)
		pl2.rotation.x = 0.0
		pl2.camera.rotation.x = deg_to_rad(4.0)
		for i in 60:
			await process_frame
		await _save(out + "/shot_v22_pawn.png")
		main.city.police.enabled = true

	if want.call("brief"):
		# v0.20: Big Earl at Regular, Pro mode, after one take with a few mistakes
		var sq: Sequencer = main.sequencer
		var ss: Session = main.session
		var gm: GameState = main.game
		sq.stop()
		sq.select_pattern(0)
		sq.clear()
		sq.bpm = 92
		for st in [0, 7, 10]:
			sq.set_step(0, st, true)
		for st in [4, 12]:
			sq.set_step(1, st, true)
		for st in range(0, 16, 2):
			sq.set_step(2, st, true)
		var tpb := DawProject.TPB
		sq.edit(func():
			for tr in sq.project.tracks:
				tr.regions.clear()
			sq.project.add_region(int(sq.project.track_of_type("beat").id), 0, 4 * tpb, 0)
			sq.project.cycle = {"on": false, "start": 0, "end": 4 * tpb}
			return true)
		gm.known.erase("big_earl")
		gm.bonds.big_earl = 22
		gm.booked_today.clear()
		ss.easy_mode = false
		ss.book(Rappers.BIG_EARL)
		ss.state = Session.State.WAITING
		ss.takes_left = 4
		sq.seek(0)
		ss.record_take()
		for i in 16 + 64:
			sq._process(sq.step_length() * 1.001)
		main.open_loopr()
		main.loopr.update_session()
		for i in 8:
			await process_frame
		await _save(out + "/shot_brief.png")
		main.close_loopr()
		var summary := ss.finish()
		main.results.show_summary(summary)
		for i in 8:
			await process_frame
		await _save(out + "/shot_brief_results.png")
		main.results.visible = false

	if want.call("intro"):
		Tutorial.enabled = true
		main.tutorial.start_intro()
		for i in 3:
			main.tutorial.next_card()
		for i in 20:
			await process_frame
		await _save(out + "/shot_intro.png")
		main.tutorial.end_intro()
		main._set_ui_mode(false)
		main.tutorial.restart()
		main._tutorial_tick()
		for i in 6:
			await process_frame
		await _save(out + "/shot_coach_room.png")
		main.open_loopr()
		main._tutorial_tick()
		for i in 6:
			await process_frame
		await _save(out + "/shot_coach_loopr.png")
		main.close_loopr()
		Tutorial.enabled = false

	if want.call("phone"):
		main.call_ui.ring(Rappers.LIL_TEAR)
		main.toggle_phone()
		await _save(out + "/shot_phone.png")
		main.call_ui.decline()
		main.phone.open_thread("Lil Tear")
		await _save(out + "/shot_phone_chat.png")
		main.phone.open_app("huisraad")
		await _save(out + "/shot_phone_huisraad.png")
		main.phone.open_app("ruilmarkt")
		await _save(out + "/shot_phone_ruilmarkt.png")
		main.game.deliveries = 1
		main.game.check_goals()
		main.phone.open_app("goals")
		await _save(out + "/shot_phone_goals.png")
		main.toggle_phone()

	if want.call("furnished"):
		main.game.money = 2000
		for id in ["sofa", "rug_persian", "glass_table", "tv_console", "led_panel", "lamp_warm"]:
			main.game.buy_furniture(id)
		main.room.apply_furniture(main.game.placed)
		main.player.position = Vector3(1.1, 0.05, -1.5)
		main.player.rotation.y = deg_to_rad(128.0)
		main.player.camera.rotation.x = deg_to_rad(-12.0)
		for i in 20:
			await process_frame
		await _save(out + "/shot_furnished.png")

	if want.call("session"):
		main.session.book(Rappers.BIG_EARL)
		var npc: NPC = main.session.npc as NPC
		npc.global_position = Session.PATH_IN.back()
		npc._path.clear()
		main.session._on_arrived()
		main.player.position = Vector3(-0.6, 0.05, -1.2)
		main.player.look_at_point(Vector3(1.45, 1.15, -1.3))
		for i in 12:
			await physics_frame
		await _save(out + "/shot_rapper.png")
		var sq: Sequencer = main.sequencer
		sq.clear()
		sq.bpm = 90
		for st in [0, 7, 10]:
			sq.set_step(0, st, true)
		for st in [4, 12]:
			sq.set_step(1, st, true)
		for st in [0, 2, 4, 6, 8, 10, 12, 14, 15]:
			sq.set_step(2, st, true)
		main.loopr.bpm_box.value = 90
		main.session.record_take()
		for i in 40:
			await process_frame
		await _save(out + "/shot_rapping.png")
		main.session.end_take()
		main.open_loopr()
		for i in 6:
			await process_frame
		await _save(out + "/shot_loopr_session.png")
		main.close_loopr()
		main.session.finish()
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 1800:
			await process_frame
		await _save(out + "/shot_results.png")
		main.results.visible = false
		main._set_ui_mode(false)

	if want.call("cop"):
		main.chaos.call_police()
		var cop = main.chaos._cop
		cop.global_position = Vector3(-0.4, 0, 0.6)
		cop._path.clear()
		main.chaos._cop_arrived()
		main.player.position = Vector3(-0.6, 0.05, -1.2)
		main.player.look_at_point(Vector3(-0.4, 1.3, 0.6))
		for i in 12:
			await physics_frame
		await _save(out + "/shot_cop.png")

	if want.call("roll"):
		var sq: Sequencer = main.sequencer
		for i in 8:
			sq.set_note(i * 2, [0, 3, 7, 10, 12, 10, 7, 3][i], true)
		main.open_loopr()
		var tabs2: TabContainer = main.loopr.find_children("*", "TabContainer", true, false)[0]
		tabs2.current_tab = 1
		await _save(out + "/shot_roll.png")
		main.loopr.show_crash()
		await _save(out + "/shot_crash.png")
		main.loopr._crash.visible = false
		tabs2.current_tab = 0
		main.close_loopr()

	if want.call("phonelife"):
		var g: GameState = main.game
		g.night = {"jobs": ["release_3star", "busk", "earn_150"], "jobs_done": ["busk"], "busk": 1, "earned": 85}
		g.reputation = maxi(g.reputation, 20)
		g.street_cred = maxi(g.street_cred, 16)
		main._update_jobs()
		main.player.position = Vector3(-0.2, 0.05, -0.2)
		main.player.rotation.y = deg_to_rad(-95)
		main.player.camera.rotation.x = deg_to_rad(-4)
		for i in 8:
			await physics_frame
		await _save(out + "/shot_jobs_hud.png")
		for line in [["Spike", "i'm at the snackbar. who wants a kapsalon"], ["Big Earl", "bring two"], ["Lil Tear", "no onions pls they make me cry. more than usual"]]:
			g.message(PhoneLife.CREW, "%s: %s" % line)
		main.toggle_phone()
		main.phone.open_thread(PhoneLife.CREW)
		await _save(out + "/shot_phone_crew.png")
		var o := PhoneLife._make_offer(g, PhoneLife.offer("kees_fish"))
		g.message(str(o.from), str(o.text))
		main.phone.open_thread("Ome Kees")
		await _save(out + "/shot_phone_offer.png")
		main.phone.open_app("goals")
		await _save(out + "/shot_phone_tonight.png")
		main.toggle_phone()

	if want.call("v15"):
		var g: GameState = main.game
		g.bonds = {"big_earl": 62, "lil_tear": 24}
		g.record_track("big_earl", 4, 82)
		g.record_track("lil_tear", 3, 64)
		main._set_ui_mode(true)
		main.pause.open()
		await _save(out + "/shot_pause.png")
		main.pause.resume()
		var night := g.sleep()
		main.results.show_night(night)
		await _save(out + "/shot_night_chart.png")
		main.results.visible = false
		main.toggle_phone()
		main.phone.open_app("charts")
		await _save(out + "/shot_phone_charts.png")
		g.message("Big Earl", "listening to tapes from '94. they don't make drums like that no more")
		main.phone.open_thread("Big Earl")
		await _save(out + "/shot_phone_bond.png")
		main.toggle_phone()

	if want.call("shop"):
		main.game.money = 400
		main.toggle_phone()
		main.phone.open_app("gear")
		await _save(out + "/shot_shop.png")
		main.toggle_phone()

	if want.call("upgrades"):
		main.game.money = 5000
		for it in Shop.ITEMS:
			main.game.buy(it.id)
		main.room.apply_upgrades(main.game.upgrades)
		main.player.position = Vector3(-1.3, 0.05, 2.1)
		main.player.rotation.y = deg_to_rad(-28)
		main.player.camera.rotation.x = deg_to_rad(-12)
		for i in 8:
			await physics_frame
		await _save(out + "/shot_upgrades.png")
		main.player.position = Vector3(-0.2, 0.05, -0.2)
		main.player.rotation.y = deg_to_rad(-95)
		main.player.camera.rotation.x = deg_to_rad(-4)
		for i in 8:
			await physics_frame
		await _save(out + "/shot_neon.png")

	if want.call("arcade"):
		main._set_ui_mode(true)
		var arc: ArcadeUI = main.arcade
		arc.open(7)
		arc.set_process(false)
		arc.t = 9.0
		for n in arc.notes:
			if float(n.t) < 8.95:
				n.state = "hit"
		arc.score = 8400
		arc.combo = 23
		arc._flash = ["PERFECT", 0.3]
		arc._lane_flash[1] = 0.1
		arc._layout()
		arc.queue_redraw()
		await _save(out + "/shot_arcade.png")
		arc.quit()
		arc.set_process(true)

	if want.call("night"):
		main.game.record_track("lil_tear", 4, 82)
		main.go_to_sleep()
		await _save(out + "/shot_night.png")
		main.results.visible = false
		main._set_ui_mode(false)

	var city_views: Array = []
	for n in only:
		if str(n).begins_with("city_"):
			city_views.append(str(n))
	if want.call("city") or city_views.size() > 0:
		if "city_step" in city_views:
			main.game.estep.owned = true
			main._spawn_step()
		main.travel(true)
		var c: CityBuilder = main.city
		if "city_step" in city_views:
			var sp: Vector3 = main.estep.position
			main.player.global_position = c.to_global(sp + Vector3(-1.6, 0.05, 2.6))
			main.player.look_at(c.to_global(sp + Vector3(0, 1.0, 0)), Vector3.UP)
			main.player.rotation.x = 0.0
			main.player.camera.rotation.x = deg_to_rad(-18.0)
			for i in 40:
				await process_frame
			await _save(out + "/shot_city_step.png")
			main.player.mount(main.estep)
			main.player.global_position = c.to_global(Vector3(-30, 0.05, -1.7))
			main.player.rotation.y = deg_to_rad(-90.0)
			main.estep.speed = 6.0
			for i in 40:
				await process_frame
			await _save(out + "/shot_city_ride.png")
			main.player.dismount()
		# [name, local pos, yaw deg, pitch deg]
		for v in [
			["city_home", Vector3(-42, 0.05, -6.5), 180.0, -2.0],
			["city_street", Vector3(-66, 0.05, 1.5), -80.0, 2.0],
			["city_shops", Vector3(-22, 0.05, 1.0), 0.0, 8.0],
			["city_casino", Vector3(-50, 0.05, -7.5), 180.0, 9.0],
			["city_east", Vector3(14, 0.05, 8.0), 25.0, 4.0],
			["city_quay", Vector3(24, 0.05, 37.5), 165.0, 3.0],
			["city_skyline", Vector3(10, 0.05, 38.6), 175.0, 7.0],
			["city_bridge", Vector3(-30, 0.05, 38.6), 120.0, 14.0],
			["city_alley", Vector3(20, 0.05, 30.0), 0.0, 4.0],
			["city_rain", Vector3(-30, 0.05, 8.2), -60.0, 3.0],
			["city_kaderun", Vector3(66, 0.05, 37.0), 90.0, 1.0],
			["city_quayrow", Vector3(-10, 0.05, 39.2), 25.0, 16.0],
			["city_roofs", Vector3(-30, 0.05, -1.0), -70.0, 22.0],
		]:
			if city_views.size() > 0 and not v[0] in city_views:
				continue
			if v[0] == "city_rain":
				c.apply_weather("rain")
			if v[0] == "city_kaderun":
				main.trial.set_process(false)
				main.trial.begin()
				main.trial.t = 4.2
				for it in ["raket", "joint", "water"]:
					Vitals.add_item(main.game, it)
			main.player.global_position = c.to_global(v[1])
			main.player.rotation.y = deg_to_rad(v[2])
			main.player.camera.rotation.x = deg_to_rad(v[3])
			for i in 40:
				await process_frame
			await _save(out + "/shot_%s.png" % v[0])
		if city_views.size() > 0:
			main.travel(false)
			quit()
			return
		main.game.money = 420
		main.open_shop("casino")
		await main.city_ui.spin_slots(50)
		await _save(out + "/shot_city_casino_ui.png")
		main.city_ui.close()
		main.open_shop("music")
		await _save(out + "/shot_city_music_ui.png")
		main.city_ui.close()
		main.open_shop("snackbar")
		await _save(out + "/shot_city_snack_ui.png")
		main.city_ui.close()
		main.travel(false)

	# metro, tram and the new districts: names start with "t_"
	var tviews: Array = []
	for n in only:
		if str(n).begins_with("t_"):
			tviews.append(str(n))
	if tviews.size() > 0:
		var tr: Transit = main.transit
		var pl = main.player
		var settle := func(n: int) -> void:
			for i in n:
				await process_frame
		if "t_entrance" in tviews:
			main.travel(true)
			var ep: Vector3 = main.city.metro_exit_point()
			pl.global_position = ep + Vector3(-5.0, 0, -3.5)
			pl.look_at(main.city.metro_entrance.global_position + Vector3(0, 1.2, 0), Vector3.UP)
			pl.rotation.x = 0.0
			pl.camera.rotation.x = deg_to_rad(4.0)
			await settle.call(40)
			await _save(out + "/shot_t_entrance.png")
		if "t_platform" in tviews or "t_depart" in tviews or "t_tunnel" in tviews:
			main.travel(true)
			main.enter_metro("zuidkade")
			await settle.call(50)
			main.game.minutes = 22 * 60 + 38  # the 22:37 is in, doors open
			main.game.frac = 0.0
			tr.sync(main.game.now())
			tr.t = 0.0
			if "t_platform" in tviews:
				pl.global_position = tr.to_global(Vector3(-6.0, 0.05, 7.2))
				pl.rotation.y = deg_to_rad(-35.0)
				pl.camera.rotation.x = deg_to_rad(-4.0)
				await settle.call(40)
				await _save(out + "/shot_t_platform.png")
			main._board("metro", "centraal")
			# freeze the automatic ride so we can photograph its stages
			tr.set_process(false)
			if "t_depart" in tviews:
				tr.door_f = 0.0
				RoomBuilder.set_doors(tr.train_doors, 0.0)
				tr.state = "departing"
				tr.t = 3.2
				tr.train.position.x = 0.5 * Transit.ACCEL * tr.t * tr.t
				tr._ride_update(0.0)
				pl.camera.rotation.x = deg_to_rad(-2.0)
				await settle.call(30)
				await _save(out + "/shot_t_depart.png")
			if "t_tunnel" in tviews:
				tr.state = "departing"
				tr.train.position.x = 120.0
				tr._ride_update(0.0)
				pl.rotation.y += deg_to_rad(30.0)
				await settle.call(30)
				await _save(out + "/shot_t_tunnel.png")
			tr.set_process(true)
			tr.skip_ride()
			main.exit_metro()
			await settle.call(50)
		if "t_inspect" in tviews:
			main.travel(true)
			main.enter_metro("zuidkade")
			await settle.call(50)
			tr.state = "dwell"
			tr.t = 0.0
			tr.door_f = 1.0
			tr.train.position.x = 0.0
			tr.train.visible = true
			tr.force_inspection = 1
			main._board("metro", "markt", false)
			tr.ride.phase = "switching"
			tr._metro_switch()
			for k in 2000:
				tr._process(0.02)
				if main._talk_mode == "inspect":
					break
			for k in 120:
				tr._cycle(0.05)
			tr._ride_update(0.0)
			pl.rotation.y += deg_to_rad(48.0)
			pl.camera.rotation.x = deg_to_rad(6.0)
			tr.set_process(false)
			await settle.call(40)
			await _save(out + "/shot_t_inspect.png")
			tr.set_process(true)
			main.talk_ui.close()
			tr.skip_ride()
			main.exit_metro()
			await settle.call(50)
		if "t_busstop" in tviews:
			main.travel(true)
			main.game.minutes = 25 * 60 + 30 + 16 + 1  # the 01:46 night bus at Zuidkade
			main.game.frac = 0.0
			main.city.sync_services(main.game.now())
			main.city.update_hours(main.game.minutes)
			main.city.set_process(false)
			pl.global_position = main.city.to_global(Vector3(CityBuilder.BUS_STOP_X + 15.0, 0.05, -7.6))
			pl.look_at(main.city.to_global(Vector3(CityBuilder.BUS_STOP_X - 2.0, 1.5, -5.6)), Vector3.UP)
			pl.rotation.x = 0.0
			pl.camera.rotation.x = deg_to_rad(-2.0)
			await settle.call(40)
			await _save(out + "/shot_t_busstop.png")
			main.city.set_process(true)
		if "t_police" in tviews:
			main.travel(true)
			main.game.minutes = 28 * 60  # 04:00: two duos, flashlights
			main.game.frac = 0.0
			main.city.update_hours(main.game.minutes)
			var pp: PolicePatrol = main.city.police
			pp.enabled = false
			var o: Array[NPC] = pp.active()
			for p in main.city.pedestrians:
				p.visible = false  # just the duo in frame
			o[0].position = Vector3(-19.0, 0, -8.9)
			o[0].rotation.y = deg_to_rad(75.0)
			o[1].position = Vector3(-19.4, 0, -7.8)
			o[1].rotation.y = deg_to_rad(95.0)
			o[0].say("Evening. Hold on a second, please.", 30.0)
			pl.global_position = main.city.to_global(Vector3(-15.6, 0.05, -8.0))
			pl.look_at(main.city.to_global(Vector3(-19.2, 1.2, -8.4)), Vector3.UP)
			pl.rotation.x = 0.0
			pl.camera.rotation.x = deg_to_rad(-4.0)
			await settle.call(40)
			await _save(out + "/shot_t_police.png")
			pp.enabled = true
		if "t_tramstop" in tviews or "t_tram_inside" in tviews:
			main.travel(true)
			var e: Dictionary = main.city.tram4
			main.game.minutes = 22 * 60 + 56  # the 22:55 tram 4 at Zuidkade
			main.game.frac = 0.0
			main.city.sync_services(main.game.now())
			main.city.set_process(false)
			if "t_tramstop" in tviews:
				pl.global_position = main.city.to_global(Vector3(-16.0, 0.05, 8.3))
				pl.look_at(main.city.to_global(Vector3(-8.0, 1.6, 2.2)), Vector3.UP)
				pl.rotation.x = 0.0
				pl.camera.rotation.x = deg_to_rad(-3.0)
				await settle.call(40)
				await _save(out + "/shot_t_tramstop.png")
			if "t_tram_inside" in tviews:
				main._tram_entry = e
				main._tram_builder = main.city
				main._board("tram", "centraal")
				main.transit._ride_update(0.0)
				pl.rotation.y += deg_to_rad(-25.0)
				pl.camera.rotation.x = deg_to_rad(-2.0)
				await settle.call(40)
				await _save(out + "/shot_t_tram_inside.png")
				main.transit.cancel_ride()
			main.city.set_process(true)
		for spec in [["t_centraal", "centraal", Vector3(0.0, 0.05, 4.0), 10.0, 14.0], ["t_markt", "markt", Vector3(22.0, 0.05, 4.0), 70.0, 8.0],
				["t_markt_shops", "markt", Vector3(-18.0, 0.05, 1.0), 180.0, 6.0],
				["t_haven", "haven", Vector3(-5.0, 0.05, 15.0), 160.0, 8.0], ["t_haven_water", "haven", Vector3(0.0, 0.05, 13.0), 0.0, 6.0],
				["t_markt_style", "markt", Vector3(17.0, 0.05, -1.5), 180.0, 9.0]]:
			if not spec[0] in tviews:
				continue
			main._activate_area(spec[1])
			var d: DistrictBuilder = main.districts[spec[1]]
			pl.global_position = d.to_global(spec[2])
			pl.rotation.y = deg_to_rad(spec[3])
			pl.camera.rotation.x = deg_to_rad(spec[4])
			await settle.call(60)
			await _save(out + "/shot_%s.png" % spec[0])
		quit()
		return

	if want.call("daw"):
		var sq: Sequencer = main.sequencer
		sq.stop()
		sq.select_pattern(0)
		sq.clear()
		sq.bpm = 142
		for st in [0, 10]:
			sq.set_step(0, st, true)
		sq.set_step(1, 8, true)
		for st in range(0, 16, 2):
			sq.set_step(2, st, true)
		sq.set_velocity(2, 2, 0.45)
		sq.set_velocity(2, 6, 0.55)
		sq.set_roll(2, 7, 3)
		sq.set_roll(2, 14, 4)
		sq.set_roll(2, 15, 2)
		sq.set_velocity(1, 13, 0.3)
		for b in [[0, 0], [3, 3], [6, 7], [10, 5], [13, 3]]:
			sq.set_bass(b[0], b[1], true)
		sq.set_bass_len(0, 3)
		sq.set_bass_glide(6, true)
		sq.set_bass_glide(10, true)
		for n in [[0, 7, 3, 0.9], [0, 3, 3, 0.7], [4, 8, 2, 0.6], [8, 10, 4, 1.0], [8, 15, 4, 0.8], [12, 7, 4, 0.5], [14, 12, 2, 0.4]]:
			sq.set_note(n[0], n[1], true)
			sq.set_note_len(n[0], n[1], n[2])
			sq.set_note_vel(n[0], n[1], n[3])
		sq.set_row(3, "row_vol", 0.7)
		sq.set_row(0, "row_pitch", -2)
		sq.set_swing(0.12)
		sq.clone_to_next()
		sq.set_roll(2, 4, 3)
		sq.set_step(3, 8, true)
		sq.select_pattern(0)
		# timeline: A A B B A B on Beat and 808, keys from bar 3, a cycle over bars 3-4, one muted region
		var tpb := DawProject.TPB
		sq.edit(func():
			var pr := sq.project
			for t in pr.tracks:
				t.regions.clear()
			for t in pr.tracks:
				var start_bar := 2 if t.type == "instrument" else 0
				for b in [[0, 0, 2], [2, 1, 2], [4, 0, 1], [5, 1, 1]]:
					if b[0] >= start_bar:
						pr.add_region(int(t.id), b[0] * tpb, b[2] * tpb, b[1])
			var lp := pr.add_region(int(pr.track_of_type("instrument").id), 6 * tpb, tpb, 0)
			pr.loop_to(lp, 9 * tpb)
			var muted := pr.add_region(int(pr.track_of_type("bass").id), 6 * tpb, tpb, 1)
			pr.set_region_muted(muted, true)
			pr.cycle = {"on": true, "start": 2 * tpb, "end": 4 * tpb}
			return true)
		main.loopr.studio._open(int(sq.project.track_of_type("beat").regions[0].id))
		main.loopr.studio.selected = [int(sq.project.track_of_type("beat").regions[0].id)]
		sq.set_reverb(AudioServer.get_bus_index("Keys"), 0.35)
		sq.set_volume(sq.bus_index(0), 0.7)
		sq.set_pan(sq.bus_index(2), 0.3)
		sq.set_locut(sq.bus_index(2), true)
		main.open_loopr()
		main.loopr.set_tool("vel")
		sq.play()
		for i in 20:
			await process_frame
		var tabs3: TabContainer = main.loopr.tabs
		await _save(out + "/shot_daw_rack.png")
		main.loopr.set_tool("draw")
		tabs3.current_tab = 1
		main.loopr.set_lane("808")
		for i in 4:
			await process_frame
		await _save(out + "/shot_daw_808.png")
		main.loopr.set_lane("melody")
		for i in 4:
			await process_frame
		await _save(out + "/shot_daw_keys.png")
		tabs3.current_tab = 3
		for i in 6:
			await process_frame
		await _save(out + "/shot_daw_mixer.png")
		sq.stop()
		tabs3.current_tab = 0
		main.close_loopr()

	if want.call("vocal"):
		# LOOPR 3 F3: three takes of Big Earl over a 4-bar boom bap, comped; then a take mid-recording
		var sq: Sequencer = main.sequencer
		var ss: Session = main.session
		sq.stop()
		sq.select_pattern(0)
		sq.clear()
		sq.bpm = 99  # a touch fast for Earl: not every bar is perfect, so the comp matters
		sq.set_swing(0.25)
		for st in [0, 7, 10]:
			sq.set_step(0, st, true)
		for st in [4, 12]:
			sq.set_step(1, st, true)
		for st in range(0, 16, 2):
			sq.set_step(2, st, true)
		for n in [[0, 3, 4], [4, 7, 4], [8, 10, 4], [12, 7, 4]]:
			sq.set_note(n[0], n[1], true)
			sq.set_note_len(n[0], n[1], n[2])
		sq.clone_to_next()
		sq.set_step(2, 5, true)
		sq.set_step(3, 12, true)
		sq.select_pattern(0)
		var tpb := DawProject.TPB
		sq.edit(func():
			var pr := sq.project
			for tr in pr.tracks:
				tr.regions.clear()
			for tr in pr.tracks:
				if tr.type == "beat" or tr.type == "instrument":
					for b in [[0, 0], [1, 0], [2, 1], [3, 0], [4, 0], [5, 1]]:
						pr.add_region(int(tr.id), b[0] * tpb, tpb, b[1])
			pr.cycle = {"on": false, "start": 0, "end": 4 * tpb}
			return true)
		main.game.booked_today.clear()
		ss.book(Rappers.BIG_EARL)
		ss.state = Session.State.WAITING
		ss.takes_left = 6
		sq.seek(0)
		for k in 3:
			ss.record_take()
			for i in 16 + 64:
				sq._process(sq.step_length() * 1.001)
		main.open_loopr()
		main.loopr._open_editor("vocal")
		main.loopr.refresh_grid()
		for i in 4:
			await process_frame
		main.loopr.studio.zoom_bars(9)
		for i in 4:
			await process_frame
		await _save(out + "/shot_vocal_takes.png")
		sq.seek(4 * tpb)
		ss.record_take()
		for i in 16 + 26:
			sq._process(sq.step_length() * 1.001)
		for i in 4:
			await process_frame
		await _save(out + "/shot_vocal_rec.png")
		sq.stop()
		main.close_loopr()

	if only.size() == 0 or only.has("loopr"):
		main.open_loopr()
		for i in 8:
			await process_frame
		await _save(out + "/shot_loopr.png")
		var tabs: TabContainer = main.loopr.find_children("*", "TabContainer", true, false)[0]
		tabs.current_tab = 3
		await _save(out + "/shot_mixer.png")
	quit()
