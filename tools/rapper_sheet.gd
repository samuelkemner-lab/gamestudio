extends SceneTree
## Every rapper side by side: full body on top, a face close-up under it. Quick look-dev without SDFGI.
## xvfb-run -a godot --path . --rendering-driver vulkan -s tools/rapper_sheet.gd -- out.png [mood] [anim]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "/tmp/rappers.png"
	var mood := args[1] if args.size() > 1 else ""
	var anim_key := args[2] if args.size() > 2 else "idle"
	var turn := float(args[3]) if args.size() > 3 else 0.0  # look from the side (degrees)
	var list: Array = Rappers.all()
	var cell := 300
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(cell * list.size(), cell * 3 + 40)
	DisplayServer.window_set_size(root.size)
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1d2029")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9d2ff")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	world.add_child(sun)
	sun.basis = Basis.looking_at(Vector3(-0.4, -0.8, -0.9).normalized())
	var rim := OmniLight3D.new()
	rim.light_color = Color("ff4fd8")
	rim.light_energy = 1.2
	rim.omni_range = 30.0
	world.add_child(rim)
	rim.position = Vector3(list.size() * 1.6 * 0.5, 2.5, -3.0)
	var ui := HBoxContainer.new()
	ui.add_theme_constant_override("separation", 0)
	var grid := GridContainer.new()
	grid.columns = list.size()
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	root.add_child(grid)
	var npcs: Array = []
	for i in list.size():
		var n := NPC.new()
		world.add_child(n)
		n.setup(list[i])
		n.position = Vector3(i * 1.6, 0, 0)
		n.rotation_degrees.y = turn
		n.play(anim_key)
		if mood != "" and n.has_method("set_mood"):
			n.call("set_mood", mood)
		npcs.append(n)
	for row in 2:
		for i in list.size():
			var svc := SubViewportContainer.new()
			var hgt := cell * 2 if row == 0 else cell
			svc.custom_minimum_size = Vector2(cell, hgt)
			svc.stretch = true
			var sv := SubViewport.new()
			sv.size = Vector2i(cell, hgt)
			sv.world_3d = root.world_3d
			sv.msaa_3d = Viewport.MSAA_4X
			svc.add_child(sv)
			grid.add_child(svc)
			var cam := Camera3D.new()
			sv.add_child(cam)
			var base := Vector3(i * 1.6, 0, 0)
			if row == 0:
				cam.fov = 36.0
				cam.position = base + Vector3(0.0, 1.0, 3.0)
				cam.look_at(base + Vector3(0, 0.88, 0), Vector3.UP)
			else:
				cam.fov = 22.0
				cam.position = base + Vector3(0.1, 1.62, 1.15)
				cam.look_at(base + Vector3(0, 1.58, 0), Vector3.UP)
	for i in list.size():
		var lbl := Label.new()
		lbl.text = str(list[i].name)
		lbl.position = Vector2(i * cell + 8, cell * 3 + 6)
		lbl.add_theme_font_size_override("font_size", 22)
		root.add_child(lbl)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
