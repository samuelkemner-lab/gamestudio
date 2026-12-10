class_name Transit
extends RoomBuilder
## Public transport: the underground metro (4 stations) and the rides on tram 4 and bus 38 / N38.
## Everything runs on the timetable (Timetable, docs/CITY_LIFE_MASTERPROMPT.md §4).
##
## Metro: one platform set is built once and re-dressed per station (name boards, accent colour,
## departure board). A train comes in from the west tunnel at the times on the board (not when you
## arrive), opens its doors for a while and leaves east. Walk up to an open door, E → pick a stop →
## you sit down, the doors close, the train pulls out, the tunnel lights rush past; a short fade later
## you roll into the next station and step out onto the platform. After the last train: no more trains.
## Tram / bus: the vehicle at the street stop (CityBuilder service) opens its doors; E at an open door →
## sit → it drives off down the street → fade → the same line's vehicle pulls into the destination stop.

signal ride_started(dest: String)
signal ride_finished(dest: String)

const STATIONS := {
	"zuidkade": {"name": "Zuidkade", "accent": Color("1fb5a5"), "tram": true},
	"centraal": {"name": "Centraal", "accent": Color("e3261c"), "tram": true},
	"markt": {"name": "Marktplein", "accent": Color("f2b630"), "tram": true},
	"haven": {"name": "Havenkwartier", "accent": Color("2f7de1"), "tram": false},
}
const LINE_ORDER := ["zuidkade", "centraal", "markt", "haven"]
const FARE := 2  # metro gate / tram card reader / day bus (the night bus costs more: Timetable.fare)
const PLAT_HALF := 32.0  # platform runs x -32..32
const TRAIN_HALF := 19.8
const V_IN := 16.0  # m/s entering the station
const DECEL := 2.0
const ACCEL := 2.3
const DWELL := 12.0
const APPROACH := 9.5  # seconds from the tunnel mouth to standing still at the platform
const FINE := 50
const INSPECT_CHANCE := {"metro": 0.3, "tram": 0.22, "bus": 0.0}  # the bus driver already checked you

var main: Node  # main.gd
var station := "zuidkade"  # which station the platform is dressed as
var train: Node3D
var train_doors: Array = []
var door_bodies: Array = []  # one E-slab per door on the platform side, solid only while the doors are open
var exit_body: StaticBody3D
var state := "away"  # away | arriving | dwell | departing
var t := 0.0
var slot := -1.0  # the timetable arrival this train is running for
var served := -9999.0  # the last arrival that has been served at this platform
var door_f := 0.0
var crowd_entry := {}  # the train as a vehicle entry for the people waiting on the platform
var ride := {}  # {kind: metro|tram, dest, phase, ...}
var _accent_mats: Array[StandardMaterial3D] = []
var _name_labels: Array[MeshInstance3D] = []
var _board_label: MeshInstance3D
var _board_foot: MeshInstance3D
var _train_dest: MeshInstance3D
var _rumble: AudioStreamPlayer3D
var _chime: AudioStreamPlayer3D
var _hum: AudioStreamPlayer
var _arrive_from := -64.0
var _arr_phase := "brake"
var force_inspection := -1  # tests: 1 = always, 0 = never, -1 = random
var _inspector: NPC


func build_station() -> void:
	name = "Metro"
	_platform()
	_tunnels()
	_train()
	_crowd(crowd_entry, [Vector3(-10.0, 0, 4.4), Vector3(13.0, 0, 3.9)], Vector3(26.0, 0, 8.2), PI)
	dress("zuidkade")


# ================= Platform =================

func _platform() -> void:
	var g := group("Platform")
	var tile := mat(Color("d9d6cf"), 0.35, "plaster", 1.5)
	var dark := mat(Color("1c1d22"), 0.8, "")
	var concrete := mat(Color("4a4b52"), 0.85, "")
	# platform slab + floor collision (top at y = 0)
	part(g, box(Vector3(PLAT_HALF * 2.0, 1.25, 7.2)), Vector3(0, -0.625, 5.5), mat(Color("8d8a86"), 0.6, "plaster", 2.0))
	solid(Vector3(PLAT_HALF * 2.0 + 4.0, 1.0, 7.2), Vector3(0, -0.5, 5.5))
	part(g, box(Vector3(PLAT_HALF * 2.0, 0.02, 0.45)), Vector3(0, 0.011, 2.15), mat(Color("e8c21f"), 0.6, ""))
	part(g, box(Vector3(PLAT_HALF * 2.0, 0.015, 0.4)), Vector3(0, 0.008, 2.6), mat(Color("b8b4aa"), 0.8, ""))
	# track bed, rails, safety wall on the far side
	part(g, box(Vector3(PLAT_HALF * 2.0, 0.1, 6.0)), Vector3(0, -1.3, -1.0), concrete)
	var rail := mat(Color("9a9ca2"), 0.25, "")
	rail.metallic = 0.85
	for rz in [-0.72, 0.72]:
		part(g, box(Vector3(900, 0.12, 0.08)), Vector3(-150, -1.17, rz), rail)
	solid(Vector3(PLAT_HALF * 2.0 + 4.0, 3.0, 0.4), Vector3(0, 0.3, 1.65))  # can't jump onto the track
	# walls + ceiling
	part(g, box(Vector3(PLAT_HALF * 2.0, 5.6, 0.3)), Vector3(0, 1.5, -3.3), tile)
	part(g, box(Vector3(PLAT_HALF * 2.0, 4.6, 0.3)), Vector3(0, 2.3, 9.2), tile)
	solid(Vector3(PLAT_HALF * 2.0, 5.0, 0.4), Vector3(0, 2.5, 9.3))
	part(g, box(Vector3(PLAT_HALF * 2.0, 0.3, 12.8)), Vector3(0, 4.45, 2.9), dark)
	for ex in [-PLAT_HALF - 0.2, PLAT_HALF + 0.2]:
		part(g, box(Vector3(0.4, 4.6, 7.2)), Vector3(ex, 2.3, 5.5), tile)
		solid(Vector3(0.4, 5.0, 7.2), Vector3(ex, 2.5, 5.5))
	# accent stripes (station colour) on both walls
	for z in [-3.12, 9.02]:
		var am := mat(Color.WHITE, 0.5, "")
		_accent_mats.append(am)
		part(g, box(Vector3(PLAT_HALF * 2.0, 0.5, 0.04)), Vector3(0, 2.6, z), am)
	# columns, light strips, benches
	for x in range(-28, 29, 8):
		part(g, box(Vector3(0.6, 4.3, 0.6)), Vector3(x, 2.15, 6.0), mat(Color("2a2c33"), 0.5, ""))
		solid(Vector3(0.6, 4.3, 0.6), Vector3(x, 2.15, 6.0))
	for z in [3.0, 7.6]:
		part(g, box(Vector3(PLAT_HALF * 2.0 - 2.0, 0.06, 0.3)), Vector3(0, 4.27, z), glow(Color("eef2ff"), 2.4))
	for x in [-20.0, -4.0, 12.0]:
		part(g, box(Vector3(2.4, 0.08, 0.5)), Vector3(x, 0.46, 8.6), mat(Color("8a8f98"), 0.3, ""))
		part(g, box(Vector3(2.4, 0.5, 0.06)), Vector3(x, 0.75, 8.85), mat(Color("8a8f98"), 0.3, ""))
		solid(Vector3(2.4, 0.5, 0.6), Vector3(x, 0.25, 8.6))
	for x in [-24.0, 0.0, 24.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(x, 3.6, 5.0)
		l.light_color = Color("e8eeff")
		l.light_energy = 1.6
		l.omni_range = 14.0
		g.add_child(l)
	# station name boards on both walls
	for x in [-24.0, -8.0, 8.0, 24.0]:
		for side in [[-3.1, 0.0], [9.0, 180.0]]:
			var z: float = side[0]
			var ry: float = side[1]
			var dz := 0.06 if ry == 0.0 else -0.06
			part(g, box(Vector3(4.2, 0.8, 0.05)), Vector3(x, 1.9, z + dz), mat(Color("15161b"), 0.5, ""))
			_name_labels.append(text3d(g, "ZUIDKADE", Vector3(x, 1.9, z + dz * 2.0), Color.WHITE, 0.006, Vector3(0, ry, 0), 1.2))
	# advertising light boxes on the track wall between the name boards
	var ads := [Color("ff5a8a"), Color("3fc0ff"), Color("ffd060")]
	for i in 3:
		var ax: float = [-16.0, 0.0, 16.0][i]
		part(g, box(Vector3(3.0, 1.9, 0.08)), Vector3(ax, 1.75, -3.08), mat(Color("15161b"), 0.5, ""))
		part(g, box(Vector3(2.8, 1.7, 0.04)), Vector3(ax, 1.75, -3.02), glow(ads[i].lerp(Color.WHITE, 0.25), 0.7))
		part(g, box(Vector3(1.6, 0.25, 0.02)), Vector3(ax, 1.35, -2.99), glow(Color("101018"), 0.0))
	# hanging departure board
	part(g, box(Vector3(5.2, 0.9, 0.12)), Vector3(0, 3.55, 4.2), mat(Color("0a0a0c"), 0.5, ""))
	for hx in [-2.2, 2.2]:
		part(g, cyl(0.02, 0.6), Vector3(hx, 4.1, 4.2), mat(Color("444"), 0.4, ""))
	_board_label = text3d(g, "", Vector3(0, 3.62, 4.28), Color("ffb547"), 0.0024, Vector3.ZERO, 3.0)
	_board_foot = text3d(g, "", Vector3(0, 3.38, 4.28), Color("d98a2b"), 0.0014, Vector3.ZERO, 2.0)
	# exit: escalator up through the back wall + check-in poles
	var ex := 26.0
	part(g, box(Vector3(2.4, 0.12, 6.5)), Vector3(ex, 2.0, 11.6), mat(Color("6c7078"), 0.3, ""), Vector3(36, 0, 0))
	part(g, box(Vector3(2.8, 4.8, 0.2)), Vector3(ex, 2.4, 9.38), mat(Color("0d0d10"), 0.9, ""))
	part(g, box(Vector3(2.6, 0.12, 0.2)), Vector3(ex, 4.1, 9.0), glow(Color("2fd06b"), 3.0))
	text3d(g, "UITGANG  ·  EXIT", Vector3(ex, 4.1, 8.88), Color.WHITE, 0.0026, Vector3(0, 180, 0), 1.2)
	for px in [ex - 1.6, ex + 1.6]:
		part(g, box(Vector3(0.18, 1.1, 0.18)), Vector3(px, 0.55, 7.6), mat(Color("c9ccd2"), 0.3, ""))
		part(g, box(Vector3(0.16, 0.2, 0.05)), Vector3(px, 1.05, 7.5), glow(Color("2fd06b"), 1.6))
	exit_body = solid(Vector3(2.8, 2.6, 1.2), Vector3(ex, 1.3, 8.6), "metro_out", "Exit to the street")
	# ambience: station hum
	_hum = AudioStreamPlayer.new()
	_hum.stream = AmbienceSynth.city(6.0)
	_hum.pitch_scale = 0.6
	_hum.volume_db = -22.0
	add_child(_hum)


## Tunnel tubes on both sides of the platform with lights every few metres (they rush past when riding).
func _tunnels() -> void:
	var g := group("Tunnels")
	var wall := mat(Color("2a2b30"), 0.95, "")
	for span in [[-640.0, -PLAT_HALF], [PLAT_HALF, 320.0]]:
		var x0: float = span[0]
		var x1: float = span[1]
		var len := x1 - x0
		var cx := (x0 + x1) / 2.0
		part(g, box(Vector3(len, 0.2, 6.2)), Vector3(cx, -1.4, -0.4), wall)
		part(g, box(Vector3(len, 0.2, 6.2)), Vector3(cx, 3.6, -0.4), wall)
		part(g, box(Vector3(len, 5.0, 0.2)), Vector3(cx, 1.1, -3.4), wall)
		part(g, box(Vector3(len, 5.0, 0.2)), Vector3(cx, 1.1, 2.6), wall)
		var lights: Array[Transform3D] = []
		var x := x0 + 4.0
		while x < x1:
			lights.append(Transform3D(Basis().scaled(Vector3(14.0, 0.3, 4.0)), Vector3(x, 2.2, -3.28)))
			lights.append(Transform3D(Basis().scaled(Vector3(14.0, 0.3, 4.0)), Vector3(x + 5.0, 2.2, 2.48)))
			x += 10.0
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = box(Vector3(0.05, 0.1, 0.03))
		mm.instance_count = lights.size()
		for i in lights.size():
			mm.set_instance_transform(i, lights[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = glow(Color("ffe2b0"), 5.0)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mmi)
		for cz in [-3.25, 2.45]:
			part(g, cyl(0.04, len), Vector3(cx, 0.6, cz), mat(Color("111114"), 0.6, ""), Vector3(0, 0, 90))


# ================= Train =================

func _train() -> void:
	train = Node3D.new()
	train.name = "Train"
	add_child(train)
	var body := mat(Color("b9bec6"), 0.3, "")
	body.metallic = 0.6
	var stripe := mat(Color("e3261c"), 0.45, "")
	for k in 2:
		var holder := Node3D.new()
		holder.position = Vector3(0, 0, -9.9 + k * 19.8)
		train.add_child(holder)
		var car := carriage(holder, 19.4, 2.8, 2.35, 1.15, body, stripe, [-6.0, 0.0, 6.0], Color("eef2ff"))
		train_doors.append_array(car.doors)
	# cab front (+Z local = +X world) and rear
	for e in [-1.0, 1.0]:
		var cz: float = e * 19.9
		part(train, box(Vector3(2.8, 1.3, 0.5)), Vector3(0, 1.8, cz), body)
		part(train, box(Vector3(2.6, 1.2, 0.08)), Vector3(0, 2.9, cz + e * 0.08), mat(Color("08090c"), 0.05, ""), Vector3(e * -14.0, 0, 0))
		for hx in [-0.95, 0.95]:
			part(train, sphere(0.1), Vector3(hx, 1.55, cz + e * 0.27), glow(Color("fff3dc") if e > 0 else Color("ff2a1a"), 5.0))
	part(train, box(Vector3(1.8, 0.25, 0.05)), Vector3(0, 3.35, 20.18), mat(Color("050505"), 0.5, ""))
	_train_dest = text3d(train, "", Vector3(0, 3.35, 20.22), Color("ffb547"), 0.0032, Vector3.ZERO, 3.0)
	var hl := SpotLight3D.new()
	hl.position = Vector3(0, 1.6, 20.4)
	hl.rotation_degrees = Vector3(-4, 180, 0)
	hl.light_color = Color("fff3dc")
	hl.light_energy = 6.0
	hl.spot_range = 40.0
	hl.spot_angle = 22.0
	train.add_child(hl)
	train.rotation_degrees.y = 90.0
	train.position = Vector3(-400, -1.15, 0)
	train.visible = false
	set_doors(train_doors, 0.0)
	# E at an open door (platform side = world +Z = local -X), just in front of the safety wall
	for d in train_doors:
		if float(d[3]) != -1.0:
			continue
		var holder: Node3D = (d[0] as Node3D).get_parent().get_parent()
		var b := StaticBody3D.new()
		b.name = "Door"
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.3, 2.1, 1.3)
		col.shape = sh
		b.add_child(col)
		b.position = Vector3(-2.1, 1.15 + 1.05, holder.position.z + float(d[2]))
		b.collision_layer = 0
		b.set_meta("interact", "metro_door")
		b.set_meta("label", "Step in  (metro)")
		train.add_child(b)
		door_bodies.append(b)
	crowd_entry = {"node": train, "line": "metro", "door_bodies": door_bodies, "door_out": Vector3(0, 0, 0.5), "corridor": 4.4}
	_rumble = AudioStreamPlayer3D.new()
	_rumble.stream = AmbienceSynth.rumble()
	_rumble.unit_size = 14.0
	_rumble.volume_db = -60.0
	train.add_child(_rumble)
	_chime = AudioStreamPlayer3D.new()
	_chime.stream = AmbienceSynth.chime()
	_chime.position = Vector3(-1.4, 2.6, 0)
	train.add_child(_chime)


# ================= Dressing =================

static func station_name(id: String) -> String:
	return str(STATIONS.get(id, {}).get("name", id))


## Next station along the line after `id` (the line runs both ways; trains here head away from Zuidkade
## until Havenkwartier, then back).
func terminus() -> String:
	return "Zuidkade" if station == "haven" else "Havenkwartier"


func dress(id: String) -> void:
	station = id
	for b in door_bodies:
		(b as StaticBody3D).set_meta("label", "Step in  (metro → %s)" % terminus())
	var acc: Color = STATIONS[id].accent
	for m in _accent_mats:
		m.albedo_color = acc
	for l in _name_labels:
		(l.mesh as TextMesh).text = station_name(id).to_upper()
	(_train_dest.mesh as TextMesh).text = "→ " + terminus().to_upper()
	_update_board()


func _update_board() -> void:
	var now := _now()
	var txt := Timetable.board_line("metro", station, now)
	match state:
		"arriving":
			txt = "→ %s     ARRIVING" % terminus().to_upper()
		"dwell":
			txt = "→ %s     BOARDING · DOORS OPEN" % terminus().to_upper()
	if state == "away" and Timetable.closed("metro", station, now):
		txt = "NO MORE TRAINS TONIGHT"
	(_board_label.mesh as TextMesh).text = txt
	(_board_foot.mesh as TextMesh).text = Timetable.board_footer("metro", station)


func _now() -> float:
	return main.game.now() if main and main.game else 22.0 * 60.0


## The player just came down the escalator: show the platform as the timetable says it is right now.
## (No train appears just because you arrived: if it left a minute ago, you wait for the next one.)
func player_arrived() -> void:
	sync(_now())
	if is_inside_tree():
		_hum.play()


func sync(now: float) -> void:
	if is_riding():
		return
	var prev := Timetable.prev_arrival("metro", station, now)
	var nxt := Timetable.next_arrival("metro", station, now + 0.001)
	door_f = 0.0
	set_doors(train_doors, 0.0)
	_set_doors_active(false)
	if prev >= 0.0 and now - prev < DWELL - 1.6:
		train.visible = true
		train.position.x = 0.0
		state = "dwell"
		t = now - prev
		door_f = 1.0
		set_doors(train_doors, 1.0, -1.0)
		served = prev
	elif nxt >= 0.0 and nxt - now <= APPROACH:
		_start_arrival(1)
		slot = nxt
		var e := APPROACH - (nxt - now)
		if e < 1.5:
			train.position.x = _arrive_from + V_IN * e
			t = e
		else:
			_arr_phase = "brake"
			t = e - 1.5
			var tb := minf(t, V_IN / DECEL)
			train.position.x = -64.0 + V_IN * tb - 0.5 * DECEL * tb * tb
	elif prev >= 0.0 and now - prev < DWELL + 7.0:
		train.visible = true
		state = "departing"
		t = now - prev - DWELL
		train.position.x = 0.5 * ACCEL * t * t
		served = prev
	else:
		train.visible = false
		state = "away"
		served = maxf(prev, served)
	_update_board()


func player_left() -> void:
	_hum.stop()


func stops_between(a: String, b: String) -> int:
	return Timetable.stops_between("metro", a, b)


func _set_doors_active(on: bool) -> void:
	for b in door_bodies:
		(b as StaticBody3D).collision_layer = 1 if on else 0


# ================= Metro cycle =================

func _process(delta: float) -> void:
	_cycle(delta)
	_ride_update(delta)


func _cycle(delta: float) -> void:
	t += delta
	match state:
		"away":
			if ride.is_empty() or ride.kind != "metro":
				var now := _now()
				var nxt := Timetable.next_arrival("metro", station, maxf(now - 0.5, served + 1.0))
				if nxt >= 0.0 and nxt - now <= APPROACH:
					_start_arrival(1)
					slot = nxt
		"arriving":
			# cruise through the tunnel, then brake into the platform
			var v := V_IN
			if _arr_phase == "cruise":
				var x := _arrive_from + V_IN * t
				if x >= -64.0:
					x = -64.0
					_arr_phase = "brake"
					t = 0.0
				train.position.x = x
			else:
				var tb := minf(t, V_IN / DECEL)
				train.position.x = -64.0 + V_IN * tb - 0.5 * DECEL * tb * tb
				v = maxf(V_IN - DECEL * t, 0.0)
				if t >= V_IN / DECEL:
					train.position.x = 0.0
					state = "dwell"
					t = 0.0
					served = slot
					if train.is_inside_tree():
						_chime.play()
					_crowd_arrive(crowd_entry)
			_set_rumble(v)
		"dwell":
			var dwell: float = DWELL if ride.is_empty() else (3.0 if ride.get("phase", "") == "seated" else DWELL)
			if ride.get("hold", false):
				t = minf(t, 2.0)  # the doors stay open while the inspector is talking to you
			door_f = move_toward(door_f, 1.0 if t < dwell - 1.6 else 0.0, delta * 1.3)
			set_doors(train_doors, door_f, -1.0)
			_set_doors_active(door_f > 0.6 and t < dwell - 1.6)
			_set_rumble(0.0)
			if absf(t - (dwell - 1.6)) < delta and train.is_inside_tree():
				_chime.play()
			if t >= dwell:
				door_f = 0.0
				set_doors(train_doors, 0.0)
				_set_doors_active(false)
				state = "departing"
				t = 0.0
		"departing":
			train.position.x = 0.5 * ACCEL * t * t
			_set_rumble(ACCEL * t)
			if t > 7.0:
				train.visible = false
				state = "away"
				_set_rumble(0.0)
	if crowd_entry.has("crowd"):
		_crowd_tick(crowd_entry, delta)
	if Engine.get_process_frames() % 15 == 0:
		_update_board()


func _start_arrival(stops: int) -> void:
	train.visible = true
	_arrive_from = -64.0 - V_IN * (1.5 + 2.2 * (stops - 1))
	_arr_phase = "cruise"
	train.position.x = _arrive_from
	state = "arriving"
	t = 0.0
	door_f = 0.0
	set_doors(train_doors, 0.0)


func _set_rumble(v: float) -> void:
	_rumble.pitch_scale = 0.5 + v / 18.0
	_rumble.volume_db = lerpf(-60.0, -6.0, clampf(v / 10.0, 0.0, 1.0)) if v > 0.2 else -60.0
	if v > 0.2 and not _rumble.playing and _rumble.is_inside_tree():
		_rumble.play()


# ================= Rides =================

func is_riding() -> bool:
	return not ride.is_empty()


## Sit down in the metro (doors are open) heading for `dest`.
func board_metro(dest: String, checked_in := true) -> void:
	var p = main.player
	ride = {"kind": "metro", "dest": dest, "phase": "seated", "stops": stops_between(station, dest), "checked_in": checked_in}
	t = minf(t, 0.5) if state == "dwell" else t
	var seat_local := Vector3(0.95, 1.15, 3.0)  # far-side bench, looking out at the platform
	p.enter_pose("seat", train.to_global(seat_local), _yaw_facing(train.global_basis * Vector3(-1, 0, 0)), 1.12)
	p.pose_lock = true
	ride.seat = seat_local
	ride_started.emit(dest)


## Sit down in the tram / bus standing at its street stop (`entry` = its CityBuilder service).
func board_street(entry: Dictionary, builder: CityBuilder, dest: String, checked_in := true) -> void:
	var p = main.player
	var v: Node3D = entry.node
	var seat_local: Vector3 = entry.seat
	ride = {"kind": entry.kind, "line": entry.line, "dest": dest, "phase": "seated", "entry": entry, "builder": builder,
		"seat": seat_local, "start_x": v.position.x, "t": 0.0, "checked_in": checked_in}
	entry.dwell = minf(float(entry.dwell), 2.4)
	entry.rider = true
	p.enter_pose("seat", v.to_global(seat_local), _yaw_facing(v.global_basis * Vector3(-1, 0, 0)), 1.15)
	p.pose_lock = true
	ride_started.emit(dest)


func _yaw_facing(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func _ride_update(delta: float) -> void:
	if ride.is_empty() or main == null:
		return
	var p = main.player
	match ride.kind:
		"metro":
			p.global_position = train.to_global(ride.seat)
			p.rotation.y = _yaw_facing(train.global_basis * Vector3(-1, 0, 0))
			if ride.phase == "seated" and state == "departing" and t > 5.6:
				ride.phase = "switching"
				main.fade_through(_metro_switch)
			elif ride.phase == "arriving":
				ride.at = float(ride.get("at", 0.0)) + delta
				_maybe_inspect(train, ride.seat + Vector3(-0.9, 0.0, 1.2))
				if state == "dwell" and door_f > 0.85 and not ride.get("hold", false):
					_metro_step_out()
		_:
			var e: Dictionary = ride.entry
			var v: Node3D = e.node
			p.global_position = v.to_global(ride.seat)
			p.rotation.y = _yaw_facing(v.global_basis * Vector3(-1, 0, 0))
			ride.t = float(ride.t) + delta
			if ride.phase == "seated" and (absf(v.position.x - float(ride.start_x)) > 48.0 or float(ride.t) > 16.0):
				ride.phase = "switching"
				main.fade_through(_street_switch)
			elif ride.phase == "arriving":
				ride.at = float(ride.get("at", 0.0)) + delta
				_maybe_inspect(v, ride.seat + Vector3(-0.9, 0.0, 1.1))
				if ride.get("hold", false) and e.state == "dwell":
					e.dwell = maxf(float(e.dwell), 3.0)  # it waits until you're done with the inspector
				if e.state == "dwell" and float(e.door_f) > 0.85 and not ride.get("hold", false):
					_street_step_out()


# ================= Ticket inspection =================

## Roll once per ride (at the start of the arrival leg) whether inspectors are on board.
func _roll_inspection() -> void:
	var chance: float = INSPECT_CHANCE.get(ride.kind, 0.25)
	ride.inspect = force_inspection == 1 or (force_inspection == -1 and randf() < chance)


## An inspector steps up to your seat a moment after the fade and asks for your ticket.
func _maybe_inspect(vehicle: Node3D, spot_local: Vector3) -> void:
	if not ride.get("inspect", false) or ride.get("inspected", false) or float(ride.get("at", 0.0)) < 1.2:
		return
	ride.inspected = true
	ride.hold = true
	_inspector = NPC.new()
	_inspector.name = "Inspector"
	vehicle.add_child(_inspector)
	_inspector.setup(Rappers.INSPECTOR)
	_inspector.position = spot_local
	_inspector.face(main.player.global_position)
	_inspector.say("Goedenavond. Ticket inspection. Your card, please.", 4.0)
	main.inspection(bool(ride.checked_in))


## main.gd calls this when the conversation is over. `run` = try to get away at the stop.
func inspection_done(run := false) -> void:
	ride.hold = false
	ride.run = run


func _remove_inspector() -> void:
	if _inspector and is_instance_valid(_inspector):
		_inspector.queue_free()
	_inspector = null


## Under the fade: re-dress the platform as the destination and roll the train in from the tunnel.
func _metro_switch() -> void:
	var stops: int = maxi(int(ride.stops), 1)
	dress(ride.dest)
	_start_arrival(stops)
	# this train counts as the scheduled one at the destination (no second train right behind it)
	var now := _now()
	var near := Timetable.nearest_arrival("metro", ride.dest, now)
	slot = near if near >= 0.0 else now
	ride.phase = "arriving"
	ride.at = 0.0
	_roll_inspection()
	main.player.global_position = train.to_global(ride.seat)


func _metro_step_out() -> void:
	var p = main.player
	var dest: String = ride.dest
	# step out at the nearest door onto the platform, facing away from the train
	p.pose_lock = false
	p._pose_exit = to_global(Vector3(clampf(to_local(p.global_position).x, -14.0, 14.0), 0.05, 3.2))
	p.leave_pose()
	p.rotation.y = PI
	var ran: bool = ride.get("run", false)
	ride = {}
	_remove_inspector()
	if ran:
		main.run_from_inspector()
	ride_finished.emit(dest)


## Under the fade: the same line's vehicle in the destination district rolls into its stop with you on it.
func _street_switch() -> void:
	var dest: String = ride.dest
	var b: CityBuilder = main.go_street_area(dest)
	(ride.entry as Dictionary).rider = false
	var e: Dictionary = b.services[ride.line]
	e.rider = true
	var v: Node3D = e.node
	var now := _now()
	var near := Timetable.nearest_arrival(ride.line, dest, now)
	b._service_spawn(e, near if near >= 0.0 else now, 46.0)
	e.cur = 6.0
	ride.entry = e
	ride.builder = b
	ride.phase = "arriving"
	ride.at = 0.0
	_roll_inspection()
	main.player.global_position = v.to_global(ride.seat)


func _street_step_out() -> void:
	var p = main.player
	var b: CityBuilder = ride.builder
	var dest: String = ride.dest
	p.pose_lock = false
	p._pose_exit = b.to_global(b.exit_point(ride.entry))
	p.leave_pose()
	p.rotation.y = 0.0 if float(ride.entry.lane) < 0.0 else PI
	var ran: bool = ride.get("run", false)
	(ride.entry as Dictionary).rider = false
	ride = {}
	_remove_inspector()
	if ran:
		main.run_from_inspector()
	ride_finished.emit(dest)


## Leaving everything (dawn): stand up and forget the ride.
func cancel_ride() -> void:
	if ride.is_empty():
		return
	main.player.pose_lock = false
	main.player.leave_pose()
	ride = {}
	_remove_inspector()


## Tests / skipping: finish the current ride instantly.
func skip_ride() -> void:
	if ride.is_empty():
		return
	ride.hold = false
	if ride.kind == "metro":
		if ride.phase == "seated":
			_metro_switch()
			ride.hold = false
		state = "dwell"
		t = 0.0
		train.position.x = 0.0
		door_f = 1.0
		_metro_step_out()
	else:
		if ride.phase == "seated":
			_street_switch()
			ride.hold = false
		var e: Dictionary = ride.entry
		(e.node as Node3D).position.x = e.stop_x
		e.state = "dwell"
		e.dwell = 10.0
		e.door_f = 1.0
		_street_step_out()
