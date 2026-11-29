extends SceneTree
## Counts nodes, meshes, lights and shadow casters per area (for performance checks).

func _initialize() -> void:
	_run.call_deferred()


func _count(n: Node, out: Dictionary) -> void:
	out.nodes += 1
	if n is MeshInstance3D:
		out.meshes += 1
	if n is MultiMeshInstance3D:
		out.multimesh += 1
	if n is Light3D:
		out.lights += 1
		if (n as Light3D).shadow_enabled:
			out.shadow_lights += 1
	if n is GPUParticles3D or n is CPUParticles3D:
		out.particles += 1
	if n is AudioStreamPlayer or n is AudioStreamPlayer3D:
		out.audio += 1
	for c in n.get_children():
		_count(c, out)


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var areas := {"room": main.room, "zuidkade": main.city, "metro": main.transit}
	for k in main.districts:
		areas[k] = main.districts[k]
	for k in areas:
		var out := {"nodes": 0, "meshes": 0, "multimesh": 0, "lights": 0, "shadow_lights": 0, "particles": 0, "audio": 0}
		_count(areas[k], out)
		print("%-10s %s" % [k, out])
	quit()
