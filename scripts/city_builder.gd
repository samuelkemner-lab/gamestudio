class_name CityBuilder
extends RoomBuilder
## The outside world: "Zuidkade", a night street in a Rotterdam-like harbour city.
## Shops you can visit (music store, coffeeshop, snackbar, night shop, casino, pro studio),
## your flat (Kade 17), parked + driving cars, pedestrians, the quay with the river and a bridge.
## Models: Kenney City Kit Commercial / Roads, Car Kit, Retro Urban Kit (CC0). Everything else procedural.
## Local axes: main street runs along X (z = 0). North side front line z = -LINE, south side z = +LINE.

const ROADS := "res://assets/models/kenney_roads/%s.glb"
const CARS := "res://assets/models/kenney_cars/%s.glb"
const RETRO := "res://assets/models/kenney_retro_urban/%s.glb"
const ROAD_HW := 6.0  # half width of the main road
const LINE := 10.0  # building line (road + 4 m sidewalk)
const X_MIN := -70.0
const X_MAX := 70.0
const CROSS_X := 20.0  # side street to the quay
const QUAY_Z := 34.0
const WATER_Z := 40.0
const BSCALE := 11.0  # Kenney commercial buildings -> metres
const CAR_SCALE := 1.7

## Shops: id, name, x, side (-1 north / +1 south), width, colour, window colour, small text, door label
const SHOPS := [
	{"id": "home", "name": "KADE 17", "x": -42.0, "side": -1, "w": 10.0, "color": Color("ffb070"), "glass": Color("ffcf9a"), "sub": "7TH FLOOR · YOUR FLAT", "door": "Go home (Kade 17)"},
	{"id": "music", "name": "WAX & WIRES", "x": -28.0, "side": -1, "w": 11.0, "color": Color("25d9f5"), "glass": Color("5fe3ff"), "sub": "MUSIC GEAR · SYNTHS · KITS", "door": "Enter Wax & Wires (music store)"},
	{"id": "coffeeshop", "name": "GROENE WOLK", "x": -14.0, "side": -1, "w": 11.0, "color": Color("4ade80"), "glass": Color("7dffa8"), "sub": "COFFEESHOP · 18+", "door": "Enter Groene Wolk (coffeeshop)"},
	{"id": "snackbar", "name": "SNACKBAR DE HOEK", "x": 0.0, "side": -1, "w": 11.0, "color": Color("fbbf24"), "glass": Color("ffe08a"), "sub": "KAPSALON · FRIKANDEL · FRIET", "door": "Enter Snackbar De Hoek"},
	{"id": "nightshop", "name": "NACHTWINKEL", "x": 30.0, "side": -1, "w": 10.0, "color": Color("f472b6"), "glass": Color("ffb3dc"), "sub": "OPEN 24/7", "door": "Enter Nachtwinkel (24/7)"},
	{"id": "studio", "name": "MAAS SOUND", "x": -24.0, "side": 1, "w": 12.0, "color": Color("a78bfa"), "glass": Color("c4b5fd"), "sub": "PRO RECORDING STUDIOS", "door": "Maas Sound Studios"},
]

var spawn_local := Vector3(-42.0, 0.05, -8.4)
var city_env: Environment
var wetness := 0.65
var _wet_mats: Array[ShaderMaterial] = []
var _car_mat: ShaderMaterial
var game: GameState  # set by main (reputation for being recognised)

## Closing time per shop in game minutes (the night runs 22:00 = 1320 .. 06:00 = 1800).
const HOURS := {"music": 24 * 60, "coffeeshop": 25 * 60, "snackbar": 27 * 60, "casino": 30 * 60, "nightshop": 99999, "studio": 99999, "home": 99999}
var _shop_state := {}  # id -> {shutter, lights, mats}
var _open := {}
var weather := "dry"
var _rain: GPUParticles3D
var _amb_city: AudioStreamPlayer
var _amb_rain: AudioStreamPlayer
var _amb_water: AudioStreamPlayer3D
var _signal_state := 0  # 0 green, 1 amber, 2 red (main road)
var _signal_t := 0.0
var _signal_lamps: Array = []  # [[green_mat, amber_mat, red_mat], ...]
var _greet_t := 0.0
var _greeted := {}
var _bouncer: NPC
var skyline: RotterdamSkyline
var tram4: Dictionary
var fish_spots: Array[StaticBody3D] = []
var metro_entrance: StaticBody3D
var station_id := "zuidkade"
var tram_stop_x := -8.0
const BUS_STOP_X := 18.0  # where bus 38 stops (westbound, north kerb)
var cat: StreetCat
var flocks: Array[PigeonFlock] = []
var _stare := {}
var _react_t := 0.0
var _chat_t := 6.0
var _chat_i := 0
var seats: Array[StaticBody3D] = []
var cam_attr: CameraAttributesPractical
var quality_high := true
var player: Node3D  # set by main, cars brake for it
signal player_hit(entry: Dictionary)
const RECKLESS_CHANCE := 0.18
var cars: Array = []  # [{node, dir, lane, speed, brake}]
var pedestrians: Array[NPC] = []
var _bmat: ShaderMaterial
var _chip: Node3D
var _rng := RandomNumberGenerator.new()
var _brake_mats := {}


func build_city() -> void:
	_rng.seed = 2026
	_base_remap = {"_defaultMat": mat(Color("2a2633"), 0.6, "")}
	_outdoor_environment()
	_car_mat = ShaderMaterial.new()
	_car_mat.shader = load("res://assets/shaders/kenney_tint.gdshader")
	_car_mat.set_shader_parameter("colormap", load("res://assets/models/kenney_cars/Textures/colormap.png"))
	_car_mat.set_shader_parameter("roughness_base", 0.28)
	_car_mat.set_shader_parameter("metallic_base", 0.35)
	_bmat = ShaderMaterial.new()
	_bmat.shader = load("res://assets/shaders/night_building.gdshader")
	_bmat.set_shader_parameter("colormap", load("res://assets/models/kenney_city/Textures/colormap.png"))
	_bmat.set_shader_parameter("per_building", true)
	_bmat.set_shader_parameter("lit_chance", 0.5)
	_bmat.set_shader_parameter("window_energy", 0.5)
	_bmat.set_shader_parameter("facade_brightness", 0.26)
	_ground_and_roads()
	_facades()
	_north_side()
	_south_side()
	_casino()
	_loan_shark()
	_quay_and_river()
	_street_lights()
	_street_props()
	_parked_cars()
	_tram_lines()
	_traffic()
	tram4 = _tram(tram_stop_x)
	_tram_shelter(tram_stop_x, 1, "Zuidkade")
	_crowd(tram4, [Vector3(tram_stop_x - 4.5, 0, 4.8), Vector3(tram_stop_x + 4.0, 0, 5.1)], Vector3(40.0, 0, 7.6), PI)  # → the metro
	_bus(BUS_STOP_X)
	_bus_stop(BUS_STOP_X, "Zuidkade")
	_crowd(bus38, [Vector3(BUS_STOP_X - 7.5, 0, -6.6), Vector3(BUS_STOP_X - 0.5, 0, -6.7)], Vector3(30.0, 0, -9.6), 0.0)  # → the night shop
	_fishing_spots([-45.0, -10.0, 26.0, 50.0], WATER_Z - 0.9, WATER_Z + 4.0)
	metro_entrance = _metro_entrance(Vector3(40.0, 0, 8.2), 180.0, "Zuidkade")
	metro_entrance.set_meta("station", "zuidkade")
	_traffic_lights()
	_pedestrians()
	# police on foot: the north sidewalk, and the south side + side street + quay
	_police_patrol("zuidkade", [
		[Vector3(-62, 0, -9.3), Vector3(62, 0, -9.3)],
		[Vector3(-62, 0, 9.3), Vector3(13.2, 0, 9.3), Vector3(13.2, 0, 36.6), Vector3(-58, 0, 36.6)],
	], [Vector3(-42, 0, -9.3), Vector3(0, 0, -9.3), Vector3(13.0, 0, -9.3), Vector3(-8, 0, 9.3), Vector3(-38, 0, 9.3), Vector3(13.2, 0, 36.6)])
	_smokers()
	_wildlife()
	_steam()
	_loose_props()
	_seats()
	_bounds_walls()
	_decals()
	_moon()


# ================= Outdoor light & post (REALISM R1) =================

## Night in a harbour city: AgX tonemapping, sky glowing orange from light pollution,
## SDFGI bounce light, SSR on wet ground, thin volumetric fog, cool-shadow / warm-highlight grade.
func _outdoor_environment() -> void:
	var e := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("04050c")
	sky_mat.sky_horizon_color = Color("3b2a33")  # sodium light pollution
	sky_mat.ground_horizon_color = Color("2a2028")
	sky_mat.ground_bottom_color = Color("07060a")
	sky_mat.sky_curve = 0.09
	sky_mat.sky_energy_multiplier = 0.9
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.55
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = 4 if Engine.get_version_info().minor >= 4 else Environment.TONE_MAPPER_ACES  # AgX
	e.tonemap_exposure = 1.25
	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 1.6
	e.ssr_enabled = true
	e.ssr_max_steps = 56
	e.ssr_fade_in = 0.1
	e.ssr_fade_out = 2.0
	e.ssr_depth_tolerance = 0.3
	e.sdfgi_enabled = true
	e.sdfgi_cascades = 4
	e.sdfgi_min_cell_size = 0.4
	e.sdfgi_use_occlusion = true
	e.sdfgi_read_sky_light = true
	e.sdfgi_bounce_feedback = 0.4
	e.sdfgi_energy = 1.2
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.3
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.007
	e.volumetric_fog_albedo = Color(0.78, 0.74, 0.86)
	e.volumetric_fog_length = 64.0
	e.volumetric_fog_gi_inject = 0.4
	# far haze (volumetric fog only reaches 64 m): the skyline across the river fades into the night
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("1b1824")
	e.fog_density = 0.55
	e.fog_depth_begin = 90.0
	e.fog_depth_end = 900.0
	e.fog_depth_curve = 1.6
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 0.9
	# 1D LUT: shadows lean cool blue, highlights lean warm
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.0, 0.0))
	g.set_color(1, Color(1.0, 0.97, 0.9))
	g.add_point(0.18, Color(0.15, 0.17, 0.23))
	g.add_point(0.5, Color(0.5, 0.5, 0.5))
	var lut := GradientTexture1D.new()
	lut.gradient = g
	lut.width = 256
	e.adjustment_color_correction = lut
	city_env = e
	cam_attr = CameraAttributesPractical.new()
	cam_attr.auto_exposure_enabled = true
	cam_attr.auto_exposure_scale = 0.55
	cam_attr.auto_exposure_min_sensitivity = 80.0
	cam_attr.auto_exposure_max_sensitivity = 900.0
	cam_attr.auto_exposure_speed = 1.2


## F9 in game: Low drops the expensive features (for weaker GPUs).
func apply_quality(high: bool) -> void:
	quality_high = high
	city_env.sdfgi_enabled = high
	city_env.ssr_enabled = high
	city_env.volumetric_fog_enabled = high
	city_env.ssao_enabled = high
	if not high:
		city_env.ambient_light_energy = 0.8
	else:
		city_env.ambient_light_energy = 0.55


## Window-shaped light projected onto the sidewalk (a light texture / projector).
static var _window_projector: ImageTexture
static func window_projector() -> ImageTexture:
	if _window_projector:
		return _window_projector
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var pane := 1.0
			var fx := fmod(x / 128.0 * 3.0, 1.0)
			if fx < 0.07 or fx > 0.93:
				pane = 0.08  # mullions
			if y < 10 or y > 118 or x < 6 or x > 122:
				pane = 0.0
			var soft := clampf(1.0 - Vector2(x - 64, y - 64).length() / 96.0, 0.0, 1.0)
			var v := pane * (0.55 + 0.45 * soft)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	_window_projector = ImageTexture.create_from_image(img)
	return _window_projector


# ================= PBR surfaces + wetness (REALISM R2) =================

const MAT_DIR := "res://assets/materials/%s/%s_1K-JPG_%s.jpg"

## ambientCG PBR set projected in world space, with wetness and puddles.
func pbr(set_name: String, tile: float, tint := Color.WHITE, puddle := 0.5, normal := 0.55, dirt := 0.35) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/wet_surface.gdshader")
	m.set_shader_parameter("albedo_tex", load(MAT_DIR % [set_name, set_name, "Color"]))
	m.set_shader_parameter("normal_tex", load(MAT_DIR % [set_name, set_name, "NormalGL"]))
	m.set_shader_parameter("rough_tex", load(MAT_DIR % [set_name, set_name, "Roughness"]))
	m.set_shader_parameter("tile_size", tile)
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter("puddles", puddle)
	m.set_shader_parameter("normal_strength", normal)
	m.set_shader_parameter("dirt", dirt)
	m.set_shader_parameter("wetness", wetness)
	_wet_mats.append(m)
	return m


## 0 = dry night, 1 = soaked. Driven by the weather.
func set_wetness(v: float) -> void:
	wetness = clampf(v, 0.0, 1.0)
	for m in _wet_mats:
		m.set_shader_parameter("wetness", wetness)


func set_rain(v: float) -> void:
	for m in _wet_mats:
		m.set_shader_parameter("rain", v)


## The "used" layer: gum, oil, cracks, manholes, drains, grime at the foot of the facades.
func _decals() -> void:
	var g := group("Decals")
	var add := func(kind: String, pos: Vector3, size: Vector3, rot_y := 0.0, mod := Color.WHITE) -> Decal:
		var d := DecalKit.make(kind, size, mod)
		d.position = pos
		d.rotation_degrees.y = rot_y
		g.add_child(d)
		return d
	# sidewalks: gum patches and cracks, every few metres
	for side in [-1, 1]:
		var x := X_MIN + 2.0
		while x < X_MAX - 2.0:
			var z: float = side * (ROAD_HW + 2.0) + _rng.randf_range(-1.2, 1.2)
			add.call("gum", Vector3(x, 0.1, z), Vector3(3.0, 0.6, 3.0), _rng.randf() * 360.0)
			if _rng.randf() < 0.45:
				add.call("crack", Vector3(x + 1.5, 0.1, side * (ROAD_HW + 2.0) + _rng.randf_range(-1.5, 1.5)), Vector3(1.8, 0.6, 1.8), _rng.randf() * 360.0)
			if _rng.randf() < 0.3:
				add.call("oil", Vector3(x + 0.7, 0.1, z), Vector3(1.2, 0.6, 1.2), _rng.randf() * 360.0, Color(1, 1, 1, 0.6))
			x += _rng.randf_range(4.0, 6.5)
	# road: oil stains in the parking lanes, under the traffic lanes, manholes, drains at the kerb
	for i in 34:
		var ox := _rng.randf_range(X_MIN, X_MAX)
		var oz: float = [-4.7, 4.7, -1.7, 1.7][i % 4] + _rng.randf_range(-0.4, 0.4)
		add.call("oil", Vector3(ox, 0.05, oz), Vector3(_rng.randf_range(1.5, 3.5), 0.6, _rng.randf_range(1.2, 2.4)), _rng.randf() * 180.0)
	for x in [-55.0, -22.0, 12.0, 46.0]:
		add.call("manhole", Vector3(x, 0.05, 0.9), Vector3(0.9, 0.5, 0.9))
	for x in range(-66, 70, 12):
		for side in [-1, 1]:
			add.call("drain", Vector3(x + 3.0, 0.05, side * (ROAD_HW - 0.35)), Vector3(0.9, 0.5, 0.5))
	for i in 12:
		add.call("crack", Vector3(_rng.randf_range(X_MIN, X_MAX), 0.05, _rng.randf_range(-5.5, 5.5)), Vector3(3.0, 0.6, 3.0), _rng.randf() * 360.0)
	# grime along the foot of the shopfronts (wall decals: -Y into the wall)
	for side in [-1, 1]:
		var x := X_MIN + 3.0
		while x < X_MAX - 3.0:
			var d: Decal = add.call("grime", Vector3(x, 0.5, side * (LINE - 0.1)), Vector3(4.0, 0.8, 1.2))
			d.rotation_degrees = Vector3(-90.0 if side == -1 else 90.0, 0.0, 0.0)
			d.rotation_degrees.y = 0.0 if side == -1 else 180.0
			x += 4.0


func spawn_point() -> Vector3:
	return to_global(spawn_local)


## Street side of the metro entrance pavilion (where you come up from the platform).
func metro_exit_point() -> Vector3:
	return metro_entrance.get_parent().to_global(Vector3(0, 0.05, 2.6))


## Yaw for the player stepping out of the pavilion (facing away from it).
func metro_exit_yaw() -> float:
	return (metro_entrance.get_parent() as Node3D).global_rotation.y + PI


# ================= Ground, roads, sidewalks =================

func _ground_and_roads() -> void:
	var g := group("Streets")
	var asphalt := pbr("Asphalt031", 4.0, Color(0.62, 0.62, 0.66), 0.55, 0.45)
	var walk := pbr("PavingStones128", 2.4, Color(0.78, 0.77, 0.8), 0.35, 0.7)
	var curb := pbr("Concrete034", 2.0, Color(0.7, 0.7, 0.72), 0.0, 0.4, 0.5)
	var paint := mat(Color("b9b7c2"), 0.45, "")
	var yellow := mat(Color("c9a93c"), 0.45, "")
	# ground collision (everything walkable is at y = 0)
	solid(Vector3(600, 1, 600), Vector3(0, -0.5, 0))
	# far ground
	part(g, box(Vector3(600, 0.1, 300 + WATER_Z)), Vector3(0, -0.08, (WATER_Z - 300) / 2.0), pbr("Asphalt031", 5.0, Color(0.3, 0.3, 0.33), 0.3, 0.3))
	# main road (continues into the dark both ways for traffic)
	part(g, box(Vector3(300, 0.04, ROAD_HW * 2)), Vector3(0, 0.0, 0), asphalt)
	for x in range(-148, 150, 6):
		_paint(g, Vector3(3.0, 0.004, 0.18), Vector3(x, 0.022, 0), paint)  # dashed centre line
	for z in [-3.4, 3.4]:
		_paint(g, Vector3(300, 0.004, 0.12), Vector3(0, 0.022, z), paint)  # parking lane line
	# sidewalks + curbs (visual height only, collision stays flat)
	for side in [-1, 1]:
		var z: float = side * (ROAD_HW + 2.0)
		part(g, box(Vector3(300, 0.12, 4.0)), Vector3(0, 0.06, z), walk)
		part(g, box(Vector3(300, 0.16, 0.22)), Vector3(0, 0.08, side * (ROAD_HW + 0.11)), curb)
	# side street to the quay
	part(g, box(Vector3(10.0, 0.04, QUAY_Z - ROAD_HW)), Vector3(CROSS_X, 0.0, (QUAY_Z + ROAD_HW) / 2.0), asphalt)
	for zz in range(9, 32, 6):
		part(g, box(Vector3(0.18, 0.02, 3.0)), Vector3(CROSS_X, 0.03, zz), paint)
	for sx in [-1, 1]:
		var x: float = CROSS_X + sx * 7.0
		part(g, box(Vector3(4.0, 0.12, QUAY_Z - LINE)), Vector3(x, 0.06, (QUAY_Z + LINE) / 2.0), walk)
		part(g, box(Vector3(0.22, 0.16, QUAY_Z - LINE)), Vector3(CROSS_X + sx * 5.11, 0.08, (QUAY_Z + LINE) / 2.0), curb)
	# zebra crossings
	for zx in [[-35.0, 0.0], [CROSS_X - 9.0, 0.0]]:
		for i in 7:
			_paint(g, Vector3(0.6, 0.004, ROAD_HW * 2 - 1.0), Vector3(zx[0] - 2.4 + i * 0.8, 0.022, zx[1]), paint)
	for i in 6:
		_paint(g, Vector3(9.0, 0.004, 0.5), Vector3(CROSS_X, 0.022, ROAD_HW + 1.4 + i * 0.7), paint)
	# yellow "no parking" in front of the casino
	_paint(g, Vector3(20.0, 0.004, 0.14), Vector3(-50.0, 0.022, ROAD_HW - 0.3), yellow)
	# street name signs (Dutch blue plates)
	_street_sign(g, Vector3(CROSS_X - 5.6, 0, LINE - 1.0), "Zuidkade", 0.0)
	_street_sign(g, Vector3(CROSS_X + 5.6, 0, LINE + 2.0), "Maasboulevard", 90.0)


func _paint(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
	var p := part(parent, box(size), pos, m)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _street_sign(parent: Node3D, pos: Vector3, text: String, rot_y: float) -> void:
	var s := Node3D.new()
	s.position = pos
	s.rotation_degrees.y = rot_y
	parent.add_child(s)
	part(s, cyl(0.05, 2.8), Vector3(0, 1.4, 0), mat(Color("8a8a98"), 0.4, ""))
	part(s, box(Vector3(1.5, 0.32, 0.04)), Vector3(0, 2.6, 0), mat(Color("1d4fb8"), 0.6, ""))
	text3d(s, text, Vector3(0, 2.6, 0.03), Color("f4f4f4"), 0.0036, Vector3.ZERO, 0.0)
	text3d(s, text, Vector3(0, 2.6, -0.03), Color("f4f4f4"), 0.0036, Vector3(0, 180, 0), 0.0)


# ================= Facades (REALISM R3) =================
# Continuous rows of Rotterdam-style houses: pre-war brick, post-war "wederopbouw" and plaster.
# Windows (interior-mapped) and their stone reveals are batched in MultiMeshes.

const FACADE_STYLES := {
	"prewar": {"wall": "Bricks097", "tile": 1.0, "win": Vector2(1.1, 1.9), "floor_h": 3.3, "lintel": true, "bands": true, "cornice": 0.7},
	"wederopbouw": {"wall": "Bricks101", "tile": 1.3, "win": Vector2(2.2, 1.45), "floor_h": 3.0, "lintel": false, "bands": false, "cornice": 0.25},
	"plaster": {"wall": "Plaster001", "tile": 3.0, "win": Vector2(1.25, 1.65), "floor_h": 3.1, "lintel": false, "bands": true, "cornice": 0.45},
}
const NORTH_ROW := [
	[-65.0, 10.0, 4, "plaster", ""], [-54.5, 11.0, 5, "wederopbouw", ""], [-42.0, 14.0, 7, "wederopbouw", "home"],
	[-28.0, 14.0, 4, "prewar", "music"], [-14.0, 14.0, 4, "prewar", "coffeeshop"], [0.0, 14.0, 3, "plaster", "snackbar"],
	[11.0, 8.0, 4, "prewar", ""], [19.0, 8.0, 5, "prewar", ""], [30.0, 14.0, 4, "wederopbouw", "nightshop"],
	[42.5, 11.0, 4, "plaster", ""], [53.5, 11.0, 5, "prewar", ""], [64.5, 11.0, 4, "wederopbouw", ""],
]
const SOUTH_ROW := [
	[-65.5, 9.0, 4, "prewar", ""], [-34.5, 9.0, 4, "plaster", ""], [-24.0, 12.0, 5, "wederopbouw", "studio"],
	[-13.5, 9.0, 4, "prewar", ""], [-3.5, 11.0, 4, "plaster", ""], [6.5, 9.0, 5, "prewar", ""],
	[35.0, 12.0, 4, "prewar", ""], [46.5, 11.0, 5, "wederopbouw", ""], [56.5, 9.0, 4, "plaster", ""], [65.5, 9.0, 4, "prewar", ""],
]
## The row facing the Maas (fronts at QUAY_Z, gap for the side street). "cafe" = glazed café with a terrace.
const QUAY_ROW := [
	[-64.0, 12.0, 4, "prewar", "cafe"], [-52.0, 12.0, 5, "plaster", ""], [-40.0, 12.0, 4, "prewar", "cafe"],
	[-28.0, 12.0, 6, "wederopbouw", ""], [-16.0, 12.0, 4, "plaster", "cafe"], [-4.0, 12.0, 5, "prewar", ""],
	[5.5, 9.0, 4, "prewar", "cafe"], [35.0, 10.0, 5, "prewar", ""], [45.5, 11.0, 4, "plaster", "cafe"],
	[57.0, 12.0, 6, "wederopbouw", ""], [67.0, 8.0, 4, "prewar", ""],
]
const PLASTER_TINTS := [Color(0.86, 0.8, 0.68), Color(0.72, 0.78, 0.82), Color(0.85, 0.74, 0.66), Color(0.78, 0.8, 0.72)]

var _win_batches := {}  # "w x h" -> {size, items: [[Transform3D, seed]]}
var _reveal_batch: Array[Transform3D] = []  # stone: reveals, sills, cornices, pilasters, brackets, balconies
var _metal_batch: Array[Transform3D] = []  # railings, antennas
var _roof_batch: Array[Transform3D] = []  # slate slopes (boxes)
var _prism_batch: Array[Transform3D] = []  # slate pitched roofs and dormer caps
var _wall_mats := {}


func _wall_mat(style: String, variant: int) -> ShaderMaterial:
	var key := "%s_%d" % [style, variant]
	if _wall_mats.has(key):
		return _wall_mats[key]
	var st: Dictionary = FACADE_STYLES[style]
	var tint: Color = Color(0.85, 0.82, 0.8) if style != "plaster" else PLASTER_TINTS[variant % PLASTER_TINTS.size()]
	if style == "prewar":
		tint = [Color(0.8, 0.74, 0.7), Color(0.62, 0.55, 0.52), Color(0.9, 0.8, 0.72)][variant % 3]
	elif style == "wederopbouw":
		tint = [Color(0.72, 0.62, 0.55), Color(0.55, 0.48, 0.45)][variant % 2]
	var m := pbr(st.wall, st.tile, tint, 0.0, 0.7, 0.55)
	_wall_mats[key] = m
	return m


func _facades() -> void:
	var stone := pbr("Concrete034", 1.5, Color(0.78, 0.76, 0.72), 0.0, 0.4, 0.5)
	var dark_stone := pbr("Concrete047A", 2.0, Color(0.42, 0.41, 0.43), 0.0, 0.5, 0.6)
	var i := 0
	for spec in NORTH_ROW:
		_facade(spec, -1, i, stone, dark_stone)
		i += 1
	for spec in SOUTH_ROW:
		_facade(spec, 1, i, stone, dark_stone)
		i += 1
	# backdrop: a taller row one block back, whose upper floors and roofs show above the street
	var back_styles := ["wederopbouw", "plaster", "prewar", "wederopbouw"]
	for k in 12:
		_facade([-66.0 + k * 12.0, 12.0, _rng.randi_range(6, 8), back_styles[k % back_styles.size()], ""], -1, 300 + k, stone, dark_stone, -26.0)
	for spec in QUAY_ROW:
		_facade(spec, -1, i, stone, dark_stone, QUAY_Z)
		if spec[4] == "cafe":
			_cafe_front(Vector3(spec[0], 0, QUAY_Z))
		i += 1
	_flush_facade_batches(stone)


func _facade(spec: Array, side: int, idx: int, stone: Material, dark_stone: Material, front_z := INF) -> void:
	var x: float = spec[0]
	var w: float = spec[1]
	var floors: int = spec[2]
	var style: String = spec[3]
	var shop: String = spec[4]
	var st: Dictionary = FACADE_STYLES[style]
	var plinth := 5.0 if shop != "" and shop != "home" else 4.2
	var fh: float = st.floor_h
	var top := plinth + floors * fh
	# front_z: a custom building line facing +z (the quay row); otherwise the street rows
	var facing := -side if front_z == INF else 1
	var fz := float(side) * LINE if front_z == INF else front_z
	var g := Node3D.new()
	g.name = "Facade_%d" % idx
	g.position = Vector3(x, 0, fz)
	g.rotation_degrees.y = 0.0 if facing == 1 else 180.0
	add_child(g)
	var wall := _wall_mat(style, idx)
	var roof := _pick_roof(style, w, floors)
	# top floor of a "setback" roof is built separately, recessed
	var main_floors := floors - 1 if roof == "setback" else floors
	var body_top := plinth + main_floors * fh
	part(g, box(Vector3(w, body_top + 0.4, 10.0)), Vector3(0, (body_top + 0.4) / 2.0, -5.0), wall)
	solid(Vector3(w, top, 10.0), Vector3(x, top / 2.0, fz - facing * 5.0))
	# plinth band
	_sbox(g, Vector3(w + 0.05, 0.4, 0.3), Vector3(0, plinth, 0.1))
	if shop == "cafe":
		_cafe_plinth(g, w, plinth, dark_stone, idx)
	elif shop == "":
		_plinth(g, w, plinth, dark_stone, idx)
	# pilasters at the party walls: each house reads as its own house, not one long block
	if style != "wederopbouw":
		for ex in [-w / 2.0 + 0.2, w / 2.0 - 0.2]:
			_sbox(g, Vector3(0.4, body_top - plinth, 0.14), Vector3(ex, plinth + (body_top - plinth) / 2.0, 0.07))
	# a bay window (erker) over the first floors of wider pre-war and plaster houses
	var win: Vector2 = st.win
	var cols := maxi(2, int((w - 1.2) / (win.x + 1.1)))
	var pitch := w / cols
	var bay_col := -1
	var bay_floors := 0
	if style != "wederopbouw" and w >= 9.0 and main_floors >= 3 and _rng.randf() < 0.55:
		bay_col = cols / 2
		bay_floors = mini(2, main_floors - 1)
		var bx := -w / 2.0 + pitch * (bay_col + 0.5)
		var bw := win.x + 1.0
		var by0 := plinth + 0.35
		var bh := bay_floors * fh
		part(g, box(Vector3(bw, bh, 0.75)), Vector3(bx, by0 + bh / 2.0, 0.37), wall)
		_sbox(g, Vector3(bw + 0.2, 0.18, 0.95), Vector3(bx, by0 + bh + 0.09, 0.42))  # cap
		_sbox(g, Vector3(bw + 0.1, 0.22, 0.9), Vector3(bx, by0 - 0.05, 0.4))  # base
		for f in bay_floors:
			_window(g, Vector3(bx, plinth + 0.35 + f * fh + 0.75 + win.y / 2.0, 0.75), win, false)
	# floors: windows, reveals, sills, lintels, bands, balconies
	var balconies := style == "wederopbouw" and _rng.randf() < 0.6
	var parapet_balcony := _rng.randf() < 0.5
	for f in main_floors:
		var y_floor := plinth + 0.35 + f * fh
		var y0 := y_floor + 0.75
		var cy := y0 + win.y / 2.0
		if st.bands and f > 0:
			_sbox(g, Vector3(w, 0.14, 0.12), Vector3(0, y_floor, 0.06))
		for c in cols:
			if c == bay_col and f < bay_floors:
				continue
			var cx := -w / 2.0 + pitch * (c + 0.5)
			_window(g, Vector3(cx, cy, 0.0), win, st.lintel)
			# French balcony: a little railing in front of some pre-war windows
			if style == "prewar" and f >= 1 and _rng.randf() < 0.3:
				_railing(g, cx, y0 - 0.05, 0.28, win.x + 0.2, 0.9)
		if balconies and f >= 1:
			# post-war: balcony strips along the whole facade
			var bd := 1.2
			_sbox(g, Vector3(w - 0.6, 0.16, bd), Vector3(0, y_floor + 0.1, bd / 2.0))
			if parapet_balcony:
				_sbox(g, Vector3(w - 0.6, 0.95, 0.08), Vector3(0, y_floor + 0.65, bd - 0.04))
			else:
				_railing(g, 0.0, y_floor + 0.18, bd - 0.05, w - 0.7, 1.0)
	# cornice (+ brackets on the older houses)
	var cor: float = st.cornice
	_sbox(g, Vector3(w + 0.3, cor, 0.45), Vector3(0, body_top + cor / 2.0, 0.15))
	if style == "prewar":
		_sbox(g, Vector3(w + 0.1, 0.18, 0.6), Vector3(0, body_top - 0.1, 0.25))
	if style != "wederopbouw":
		var n_br := int(w / 0.9)
		for k in n_br:
			_sbox(g, Vector3(0.16, 0.32, 0.32), Vector3(-w / 2.0 + (k + 0.5) * w / n_br, body_top - 0.24, 0.18))
	# zinc drainpipe on one edge
	var px := w / 2.0 - 0.2 if idx % 2 == 0 else -w / 2.0 + 0.2
	part(g, cyl(0.06, body_top), Vector3(px, body_top / 2.0, 0.12), mat(Color("6c6f76"), 0.35, ""))
	var roof_y := body_top + cor
	match roof:
		"gable":
			_gable_roof(g, w, roof_y, wall, idx)
		"mansard":
			_mansard_roof(g, w, roof_y)
		"setback":
			_setback_floor(g, w, roof_y, fh, win, wall)
		_:
			_flat_roof(g, w, roof_y, wall)
	# wall grime under every window column (rain streaks)
	if _rng.randf() < 0.7:
		var d := DecalKit.make("grime", Vector3(w * 0.9, 0.6, plinth * 0.5), Color(1, 1, 1, 0.5))
		g.add_child(d)
		d.position = Vector3(0, plinth + 0.8, 0.0)
		d.rotation_degrees = Vector3(-90, 0, 0)


## Roof shape per house: Dutch stepped/bell gables on narrow pre-war houses, mansards with dormers,
## a recessed top floor on post-war blocks, flat roofs with a parapet for the rest.
func _pick_roof(style: String, w: float, floors: int) -> String:
	var r := _rng.randf()
	match style:
		"prewar":
			if w <= 11.0 and r < 0.5:
				return "gable"
			return "mansard" if r < 0.8 else "flat"
		"plaster":
			return "mansard" if r < 0.45 else "flat"
		"wederopbouw":
			return "setback" if r < 0.5 and floors >= 4 else "flat"
	return "flat"


func _flat_roof(g: Node3D, w: float, roof_y: float, wall: Material) -> void:
	_sbox(g, Vector3(w, 0.9, 0.3), Vector3(0, roof_y + 0.45, -0.05))  # parapet
	_sbox(g, Vector3(w + 0.1, 0.1, 0.42), Vector3(0, roof_y + 0.95, -0.05))  # coping
	_roof_clutter(g, w, roof_y, wall)


## Stepped gable (trapgevel) or bell gable (klokgevel) in front of a pitched roof.
func _gable_roof(g: Node3D, w: float, roof_y: float, wall: Material, idx: int) -> void:
	var gh := minf(w * 0.55, 5.5)
	_prism(g, Vector3(w - 0.2, gh, 9.6), Vector3(0, roof_y + gh / 2.0, -5.0), Vector3.ZERO)  # the pitched roof behind
	if idx % 2 == 0:
		var steps := 4
		for k in steps:
			var sw := w * (1.0 - float(k) / steps * 0.78)
			var sh := gh / steps
			part(g, box(Vector3(sw, sh, 0.45)), Vector3(0, roof_y + sh * (k + 0.5), 0.0), wall)
			_sbox(g, Vector3(sw + 0.12, 0.1, 0.55), Vector3(0, roof_y + sh * (k + 1) + 0.05, 0.0))
	else:
		part(g, _prism_mesh(), Vector3(0, roof_y + gh / 2.0, 0.0), wall, Vector3.ZERO, Vector3(w * 0.9, gh, 0.45))
		part(g, box(Vector3(w * 0.9, 0.5, 0.45)), Vector3(0, roof_y + 0.25, 0.0), wall)
		_sbox(g, Vector3(0.6, 0.4, 0.55), Vector3(0, roof_y + gh + 0.1, 0.0))  # top ornament
	_window(g, Vector3(0, roof_y + gh * 0.38, 0.22), Vector2(0.8, 1.0), false)  # attic window


## Mansard: a steep slate slope above the cornice with dormers, and a flat top behind it.
func _mansard_roof(g: Node3D, w: float, roof_y: float) -> void:
	var mh := 2.7
	var lean := 1.1
	var slope_len := sqrt(mh * mh + lean * lean)
	var ang := atan2(lean, mh)
	_roofbox(g, Vector3(w - 0.1, slope_len, 0.22), Vector3(0, roof_y + mh / 2.0, -lean / 2.0), Vector3(-rad_to_deg(ang), 0, 0))
	_roofbox(g, Vector3(w - 0.1, mh, 8.6), Vector3(0, roof_y + mh / 2.0, -lean - 4.3), Vector3.ZERO)
	_sbox(g, Vector3(w, 0.12, 0.3), Vector3(0, roof_y + mh + 0.06, -lean))  # ridge trim
	var n := maxi(1, int(w / 3.6))
	for k in n:
		var dx := -w / 2.0 + (k + 0.5) * w / n
		var dz := -0.45
		_sbox(g, Vector3(1.4, 1.6, 1.3), Vector3(dx, roof_y + 1.05, dz - 0.4))
		_prism(g, Vector3(1.7, 0.7, 1.5), Vector3(dx, roof_y + 2.2, dz - 0.4), Vector3.ZERO)
		_window(g, Vector3(dx, roof_y + 1.05, dz + 0.26), Vector2(0.8, 1.05), false)


## Post-war: the top floor sits back behind a railing, with a long strip of glass.
func _setback_floor(g: Node3D, w: float, roof_y: float, fh: float, win: Vector2, wall: Material) -> void:
	var back := 2.0
	part(g, box(Vector3(w - 1.0, fh, 10.0 - back)), Vector3(0, roof_y + fh / 2.0, -back - (10.0 - back) / 2.0), wall)
	var n := maxi(2, int((w - 1.6) / (win.x + 0.6)))
	for k in n:
		_window(g, Vector3(-(w - 1.6) / 2.0 + (k + 0.5) * (w - 1.6) / n, roof_y + 0.6 + win.y / 2.0, -back), win, false)
	_sbox(g, Vector3(w - 0.8, 0.4, 0.5), Vector3(0, roof_y + fh + 0.2, -back + 0.1))  # roof edge
	_railing(g, 0.0, roof_y, 0.15, w - 0.4, 1.0)
	_roof_clutter(g, w - 1.0, roof_y + fh, wall)


func _roof_clutter(g: Node3D, w: float, roof_y: float, wall: Material) -> void:
	for k in _rng.randi_range(1, 3):
		var rx := _rng.randf_range(-w / 2.0 + 1.0, w / 2.0 - 1.0)
		match _rng.randi() % 4:
			0, 1:
				part(g, box(Vector3(0.7, 1.4, 0.7)), Vector3(rx, roof_y + 0.7, -_rng.randf_range(2, 8)), wall)  # chimney
			2:
				part(g, box(Vector3(1.1, 0.8, 0.8)), Vector3(rx, roof_y + 0.4, -_rng.randf_range(2, 8)), mat(Color("8c8f96"), 0.4, ""))  # air con
			3:
				_mbox(g, Vector3(0.06, 2.4, 0.06), Vector3(rx, roof_y + 1.2, -3.0))  # antenna
				_mbox(g, Vector3(1.2, 0.04, 0.04), Vector3(rx, roof_y + 2.1, -3.0))


## A metal railing: top rail + posts, centred on x at height y (bottom), `z` in front of the facade.
func _railing(g: Node3D, x: float, y: float, z: float, width: float, h: float) -> void:
	_mbox(g, Vector3(width, 0.05, 0.05), Vector3(x, y + h, z))
	_mbox(g, Vector3(width, 0.03, 0.03), Vector3(x, y + 0.12, z))
	var n := maxi(2, int(width / 0.14))
	for k in n + 1:
		_mbox(g, Vector3(0.025, h, 0.025), Vector3(x - width / 2.0 + width * k / n, y + h / 2.0, z))


## Café on the quay: a glazed front with a warm interior and an awning.
func _cafe_plinth(g: Node3D, w: float, h: float, dark_stone: Material, idx: int) -> void:
	part(g, box(Vector3(w, h - 0.2, 0.15)), Vector3(0, (h - 0.2) / 2.0, 0.07), dark_stone)
	var panes := maxi(2, int(w / 2.6))
	var pw := w / panes
	for k in panes:
		var px := -w / 2.0 + (k + 0.5) * pw
		# warm interior seen through the glass, a dark bar counter, and a slim frame
		# (in front of the dark plinth wall, whose face is at z 0.145)
		part(g, box(Vector3(pw - 0.5, 2.5, 0.04)), Vector3(px, 1.75, 0.17), _cafe_glass())
		part(g, box(Vector3(pw - 0.6, 0.9, 0.05)), Vector3(px, 0.95, 0.21), mat(Color("2a1d16"), 0.7, "wood", 1.0))
		_sbox(g, Vector3(0.12, 2.7, 0.2), Vector3(px - pw / 2.0 + 0.2, 1.75, 0.24))
		_sbox(g, Vector3(0.12, 2.7, 0.2), Vector3(px + pw / 2.0 - 0.2, 1.75, 0.24))
		_sbox(g, Vector3(pw - 0.3, 0.12, 0.2), Vector3(px, 3.05, 0.24))
		_sbox(g, Vector3(pw - 0.3, 0.14, 0.3), Vector3(px, 0.45, 0.26))
	var awning_col: Color = [Color("8c2f2f"), Color("2f5e4a"), Color("2a3f6a")][idx % 3]
	part(g, box(Vector3(w - 0.4, 0.12, 1.6)), Vector3(0, 3.5, 0.8), mat(awning_col, 0.85, "fabric"), Vector3(-14, 0, 0))


var _cafe_g: StandardMaterial3D
func _cafe_glass() -> StandardMaterial3D:
	if _cafe_g == null:
		_cafe_g = glow(Color("ffc98f"), 0.75)
		_cafe_g.albedo_color = Color(0.35, 0.25, 0.16)
		_cafe_g.roughness = 0.1
		_cafe_g.metallic_specular = 0.9
	return _cafe_g


func _sbox(g: Node3D, size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	_reveal_batch.append(g.transform * Transform3D(Basis.from_euler(rot * PI / 180.0) * Basis.from_scale(size), pos))


func _mbox(g: Node3D, size: Vector3, pos: Vector3) -> void:
	_metal_batch.append(g.transform * Transform3D(Basis().scaled(size), pos))


func _roofbox(g: Node3D, size: Vector3, pos: Vector3, rot: Vector3) -> void:
	_roof_batch.append(g.transform * Transform3D(Basis.from_euler(rot * PI / 180.0) * Basis.from_scale(size), pos))


func _prism(g: Node3D, size: Vector3, pos: Vector3, rot: Vector3) -> void:
	_prism_batch.append(g.transform * Transform3D(Basis.from_euler(rot * PI / 180.0) * Basis.from_scale(size), pos))


var _prism_unit: PrismMesh
func _prism_mesh() -> PrismMesh:
	if _prism_unit == null:
		_prism_unit = PrismMesh.new()
		_prism_unit.size = Vector3.ONE
	return _prism_unit


var _slate: StandardMaterial3D
## Slate roof tiles: rows of overlapping tiles, drawn in code (dark blue-grey, a bit wet).
func _slate_mat() -> StandardMaterial3D:
	if _slate:
		return _slate
	var img := Image.create(64, 64, true, Image.FORMAT_RGB8)
	for y in 64:
		var row := y / 8
		for x in 64:
			var shift := 4 if row % 2 == 0 else 0
			var edge := y % 8 == 7 or (x + shift) % 8 == 0
			var n := 0.42 + 0.06 * sin(float(x * 13 + row * 7)) + 0.04 * float((x * 7 + y * 3) % 5) / 5.0
			var v := n * (0.55 if edge else 1.0)
			img.set_pixel(x, y, Color(v * 0.82, v * 0.86, v))
	img.generate_mipmaps()
	_slate = StandardMaterial3D.new()
	_slate.albedo_texture = ImageTexture.create_from_image(img)
	_slate.albedo_color = Color(0.5, 0.52, 0.58)
	_slate.uv1_triplanar = true
	_slate.uv1_scale = Vector3(0.6, 0.6, 0.6)
	_slate.roughness = 0.55
	_slate.metallic = 0.1
	return _slate


## Ground floor of a house without a shop: a front door and either a closed shop (shutter + tag) or a window.
func _plinth(g: Node3D, w: float, h: float, dark_stone: Material, idx: int) -> void:
	part(g, box(Vector3(w, h - 0.2, 0.15)), Vector3(0, (h - 0.2) / 2.0, 0.07), dark_stone)
	var door_x := -w / 2.0 + 1.4 if idx % 2 == 0 else w / 2.0 - 1.4
	part(g, box(Vector3(1.2, 2.4, 0.12)), Vector3(door_x, 1.2, 0.12), mat(Color("2a2420"), 0.6, "wood", 1.0))
	part(g, box(Vector3(1.4, 0.12, 0.3)), Vector3(door_x, 2.5, 0.2), dark_stone)
	part(g, box(Vector3(0.05, 0.25, 0.05)), Vector3(door_x + 0.4, 1.15, 0.2), mat(Color("b8b2a0"), 0.3, ""))
	var rest := w - 3.2
	var rx := w / 2.0 - 1.6 - rest / 2.0 if idx % 2 == 0 else -w / 2.0 + 1.6 + rest / 2.0
	if idx % 3 != 1:
		# closed shop: ribbed shutter, faded sign plate, graffiti
		part(g, box(Vector3(rest, 3.0, 0.1)), Vector3(rx, 1.55, 0.14), _shutter_mat())
		part(g, box(Vector3(rest, 0.6, 0.08)), Vector3(rx, 3.45, 0.15), mat(Color("3b3a40"), 0.7, "plaster"))
		var tag := DecalKit.make("tag", Vector3(rest * 0.7, 0.6, 1.6))
		g.add_child(tag)
		tag.position = Vector3(rx, 1.4, 0.15)
		tag.rotation_degrees = Vector3(-90, 0, 0)
	else:
		_window(g, Vector3(rx, 2.0, 0.0), Vector2(minf(rest - 0.6, 3.0), 1.8), false)


var _shutter: StandardMaterial3D
func _shutter_mat() -> StandardMaterial3D:
	if _shutter:
		return _shutter
	var img := Image.create(8, 64, true, Image.FORMAT_RGB8)
	for y in 64:
		var v := 0.5 + 0.18 * sin(y / 64.0 * TAU * 8.0)
		for x in 8:
			img.set_pixel(x, y, Color(v, v, v * 1.03))
	img.generate_mipmaps()
	_shutter = StandardMaterial3D.new()
	_shutter.albedo_texture = ImageTexture.create_from_image(img)
	_shutter.albedo_color = Color(0.55, 0.56, 0.6)
	_shutter.uv1_triplanar = true
	_shutter.uv1_scale = Vector3(1, 1.0 / 0.95, 1) * 0.6
	_shutter.metallic = 0.5
	_shutter.roughness = 0.45
	return _shutter


## A window at `c` (local to facade g): stone reveals around it, a sill, maybe a lintel, and an
## interior-mapped glass quad, all queued for the MultiMesh batches.
func _window(g: Node3D, c: Vector3, size: Vector2, lintel: bool) -> void:
	var to_city := g.transform
	var depth := 0.24
	var t := 0.12
	var z := c.z  # the plane the window sits in (0 = facade, bays and dormers stick out)
	var reveal_specs := [
		[Vector3(c.x - size.x / 2.0 - t / 2.0, c.y, z + depth / 2.0), Vector3(t, size.y + t * 2.0, depth)],
		[Vector3(c.x + size.x / 2.0 + t / 2.0, c.y, z + depth / 2.0), Vector3(t, size.y + t * 2.0, depth)],
		[Vector3(c.x, c.y + size.y / 2.0 + t / 2.0, z + depth / 2.0), Vector3(size.x, t, depth)],
		[Vector3(c.x, c.y - size.y / 2.0 - 0.05, z + depth / 2.0 + 0.05), Vector3(size.x + 0.3, 0.1, depth + 0.1)],  # sill
	]
	if lintel:
		reveal_specs.append([Vector3(c.x, c.y + size.y / 2.0 + 0.25, z + 0.08), Vector3(size.x + 0.5, 0.3, 0.16)])
	for r in reveal_specs:
		_reveal_batch.append(to_city * Transform3D(Basis().scaled(r[1]), r[0]))
	var key := "%.2fx%.2f" % [size.x, size.y]
	if not _win_batches.has(key):
		_win_batches[key] = {"size": size, "items": []}
	_win_batches[key].items.append([to_city * Transform3D(Basis(), Vector3(c.x, c.y, z + 0.02)), _rng.randf()])


func _flush_facade_batches(stone: Material) -> void:
	var g := group("FacadeBatches")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box(Vector3.ONE)
	mm.instance_count = _reveal_batch.size()
	for i in _reveal_batch.size():
		mm.set_instance_transform(i, _reveal_batch[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Reveals"
	mmi.multimesh = mm
	mmi.material_override = stone
	g.add_child(mmi)
	var metal := mat(Color("26282d"), 0.4, "")
	metal.metallic = 0.6
	_batch_node(g, "Railings", box(Vector3.ONE), _metal_batch, metal)
	_batch_node(g, "RoofSlopes", box(Vector3.ONE), _roof_batch, _slate_mat())
	_batch_node(g, "RoofPrisms", _prism_mesh(), _prism_batch, _slate_mat())
	_metal_batch.clear()
	_roof_batch.clear()
	_prism_batch.clear()
	var shader: Shader = load("res://assets/shaders/interior_window.gdshader")
	for key in _win_batches.keys():
		var b: Dictionary = _win_batches[key]
		var q := QuadMesh.new()
		q.size = b.size
		var wm := MultiMesh.new()
		wm.transform_format = MultiMesh.TRANSFORM_3D
		wm.use_custom_data = true
		wm.mesh = q
		wm.instance_count = b.items.size()
		for i in b.items.size():
			wm.set_instance_transform(i, b.items[i][0])
			wm.set_instance_custom_data(i, Color(b.items[i][1], 0, 0, 0))
		var sm := ShaderMaterial.new()
		sm.shader = shader
		sm.set_shader_parameter("win_size", b.size)
		sm.set_shader_parameter("lit_chance", 0.42)
		var wi := MultiMeshInstance3D.new()
		wi.name = "Windows_" + key
		wi.multimesh = wm
		wi.material_override = sm
		wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(wi)


func _batch_node(parent: Node3D, n: String, mesh: Mesh, xfs: Array[Transform3D], m: Material) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = n
	mi.multimesh = mm
	mi.material_override = m
	parent.add_child(mi)


# ================= Buildings =================


func _north_side() -> void:
	# (the taller backdrop row behind is built with the facades: BACK_ROW)
	for s in SHOPS:
		if s.side == -1:
			_storefront(s)


func _south_side() -> void:
	for s in SHOPS:
		if s.side == 1:
			_storefront(s)
	# the row facing the quay is built with the facades (QUAY_ROW)
	# dumpsters in the side street
	for z in [14.0, 22.0]:
		kit(self, "detail-dumpster-closed", Vector3(CROSS_X - 8.4, 0, z), 90.0, 3.6, {}, RETRO)


func _storefront(s: Dictionary) -> void:
	var side: int = s.side
	var w: float = s.w
	var col: Color = s.color
	var g := Node3D.new()
	g.name = "Shop_" + str(s.id)
	g.position = Vector3(s.x, 0, side * LINE)
	g.rotation_degrees.y = 0.0 if side == -1 else 180.0
	add_child(g)
	var frame := mat(Color("1a1722"), 0.7, "plaster", 1.0)
	var trim := mat(col.darkened(0.55), 0.6, "")
	part(g, box(Vector3(w, 4.2, 0.4)), Vector3(0, 2.1, 0.12), frame)
	part(g, box(Vector3(w, 0.16, 0.5)), Vector3(0, 4.25, 0.16), trim)
	var is_home: bool = s.id == "home"
	if not is_home:
		# shop window: lit interior with a few silhouettes behind the glass
		var ww := w * 0.56
		var wx := -w * 0.19
		var glass_m := glow(Color(s.glass).darkened(0.25), 0.07)
		glass_m.albedo_color = Color(0.02, 0.025, 0.03)
		glass_m.roughness = 0.05
		part(g, box(Vector3(ww, 2.5, 0.05)), Vector3(wx, 1.6, 0.34), glass_m)
		_shop_reg(str(s.id)).mats.append(glass_m)
		for i in 3:
			part(g, box(Vector3(0.08, 2.5, 0.08)), Vector3(wx - ww / 2.0 + ww * (i + 1) / 4.0, 1.6, 0.37), frame)
		_window_dressing(g, str(s.id), wx, ww)
		# awning
		var aw := part(g, box(Vector3(w * 0.92, 0.1, 1.8)), Vector3(0, 3.55, 1.05), mat(col.darkened(0.35), 0.9, "fabric", 3.0), Vector3(-14, 0, 0))
		aw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		part(g, box(Vector3(w * 0.92, 0.35, 0.05)), Vector3(0, 3.18, 1.93), mat(col.darkened(0.2), 0.9, "fabric", 3.0))
	# door
	var dx: float = w * 0.32 if not is_home else 0.0
	part(g, box(Vector3(1.7, 2.7, 0.1)), Vector3(dx, 1.35, 0.33), frame)
	var door_m := glow(Color(s.glass).darkened(0.45), 0.25)
	door_m.albedo_color = Color(0.04, 0.05, 0.06)
	door_m.roughness = 0.05
	part(g, box(Vector3(1.4, 2.45, 0.05)), Vector3(dx, 1.25, 0.37), door_m)
	_shop_reg(str(s.id)).mats.append(door_m)
	part(g, box(Vector3(0.06, 0.5, 0.06)), Vector3(dx - 0.45, 1.2, 0.43), mat(Color("c9c9d4"), 0.3, ""))
	var door := solid(Vector3(1.8, 2.7, 0.6), g.transform * Vector3(dx, 1.35, 0.5), "shop", str(s.door), g.rotation_degrees.y)
	door.set_meta("shop_id", s.id)
	_shop_reg(str(s.id)).door_out = g.transform * Vector3(dx, 0.05, 2.2)  # street side of the door
	# sign: dark plate + neon text + neon tube outline
	var sign_w: float = minf(w * 0.86, 1.0 + str(s.name).length() * 0.62)
	part(g, box(Vector3(sign_w, 1.15, 0.18)), Vector3(0, 4.95, 0.3), mat(Color("0f0d15"), 0.6, ""))
	text3d(g, str(s.name), Vector3(0, 5.0, 0.41), col, 0.0125, Vector3.ZERO, 4.0)
	for yy in [4.42, 5.48]:
		part(g, box(Vector3(sign_w - 0.1, 0.04, 0.04)), Vector3(0, yy, 0.41), glow(col, 3.0))
	text3d(g, str(s.sub), Vector3(dx if is_home else -w * 0.19, 3.05 if not is_home else 3.0, 0.42), Color("f4efff") if not is_home else col, 0.0038, Vector3.ZERO, 1.2)
	if is_home:
		# intercom, house number, mailboxes, warm entrance lamp
		part(g, box(Vector3(0.3, 0.5, 0.06)), Vector3(1.25, 1.35, 0.36), mat(Color("8a8a98"), 0.35, ""))
		for i in 4:
			part(g, box(Vector3(0.18, 0.05, 0.02)), Vector3(1.25, 1.5 - i * 0.09, 0.4), glow(Color("ffd9a0"), 0.6))
		text3d(g, "17", Vector3(-1.2, 2.4, 0.4), Color("f4efff"), 0.006, Vector3.ZERO, 0.8)
		part(g, sphere(0.14), Vector3(0, 2.95, 0.55), glow(Color("ffcf9a"), 3.0))
	var l := OmniLight3D.new()
	l.position = g.transform * Vector3(0, 3.0, 2.4)
	l.light_color = col.lerp(Color.WHITE, 0.3)
	l.light_energy = 1.3 if not is_home else 1.0
	l.omni_range = 7.5
	l.light_volumetric_fog_energy = 0.6
	add_child(l)
	_shop_reg(str(s.id)).lights.append(l)
	if not is_home:
		# roller shutter, down when the shop is closed
		var sh := part(g, box(Vector3(w * 0.94, 3.05, 0.08)), Vector3(0, 1.55, 0.46), _shutter_mat())
		sh.visible = false
		_shop_reg(str(s.id)).shutter = sh
		# warm white shop light falling out of the window onto the wet sidewalk
		var sp := SpotLight3D.new()
		g.add_child(sp)
		sp.position = Vector3(-w * 0.19, 2.9, -0.4)
		sp.rotation_degrees = Vector3(-52, 180, 0)
		sp.light_color = Color(s.glass).lerp(Color("fff1dc"), 0.55)
		sp.light_energy = 5.0
		sp.spot_range = 9.0
		sp.spot_angle = 48.0
		sp.light_projector = window_projector()
		sp.light_volumetric_fog_energy = 0.3
		_shop_reg(str(s.id)).lights.append(sp)


## Things visible behind each shop window.
func _window_dressing(g: Node3D, id: String, wx: float, ww: float) -> void:
	var dark := mat(Color("120f18"), 0.8, "")
	match id:
		"music":
			for i in 3:
				var gx := wx - ww / 2.0 + 0.8 + i * 1.6
				part(g, capsule(0.28, 0.9), Vector3(gx, 0.9, 0.22), dark)  # guitar bodies
				part(g, box(Vector3(0.08, 0.9, 0.05)), Vector3(gx, 1.75, 0.22), dark)
			part(g, box(Vector3(1.4, 0.5, 0.4)), Vector3(wx + ww / 2.0 - 1.0, 0.7, 0.2), dark)  # synth on a stand
			part(g, box(Vector3(0.7, 1.1, 0.5)), Vector3(wx + ww / 2.0 - 0.6, 1.9, 0.2), dark)  # speaker
		"coffeeshop":
			for i in 4:
				part(g, cyl(0.09, 0.3), Vector3(wx - ww / 2.0 + 0.8 + i * 1.0, 1.9, 0.22), dark)  # jars
			part(g, box(Vector3(ww * 0.8, 0.08, 0.4)), Vector3(wx, 1.72, 0.2), dark)
			part(g, sphere(0.35), Vector3(wx + ww / 2.0 - 0.7, 0.8, 0.22), mat(Color("1d3a24"), 0.9, ""))  # plant
		"snackbar":
			part(g, box(Vector3(ww * 0.85, 1.0, 0.4)), Vector3(wx, 0.5, 0.2), dark)  # counter
			for i in 3:
				part(g, box(Vector3(0.9, 0.5, 0.04)), Vector3(wx - 1.2 + i * 1.2, 2.35, 0.3), glow(Color("fff3c4"), 0.9))  # menu boards
		"nightshop":
			for row in 3:
				part(g, box(Vector3(ww * 0.85, 0.06, 0.4)), Vector3(wx, 0.7 + row * 0.6, 0.2), dark)
				for i in 6:
					part(g, box(Vector3(0.2, 0.32, 0.18)), Vector3(wx - ww * 0.38 + i * ww * 0.15, 0.9 + row * 0.6, 0.22), mat(Color.from_hsv(_rng.randf(), 0.7, 0.6), 0.5, ""))
		"studio":
			part(g, box(Vector3(0.5, 0.2, 0.06)), Vector3(wx, 2.55, 0.4), glow(Color("ff3030"), 4.0))  # ON AIR light
			text3d(g, "ON AIR", Vector3(wx, 2.55, 0.44), Color("ffffff"), 0.0022, Vector3.ZERO, 0.5)


## Terrace in front of quay buildings: parasol, tables, string lights.
func _cafe_front(pos: Vector3) -> void:
	kit(self, "detail-parasol-a", pos + Vector3(-2.0, 0, 2.0), 0, 6.0, {}, CITY)
	for i in 2:
		part(self, cyl(0.45, 0.06), pos + Vector3(-3.0 + i * 2.2, 0.75, 1.4), mat(Color("2e2a38"), 0.6, ""))
		part(self, cyl(0.05, 0.75), pos + Vector3(-3.0 + i * 2.2, 0.37, 1.4), mat(Color("2e2a38"), 0.6, ""))
	for i in 8:
		part(self, sphere(0.06), pos + Vector3(-4.0 + i * 1.1, 3.0 - absf(sin(i * 0.8)) * 0.2, 0.5), glow(Color("ffd08a"), 4.0))


# ================= Casino =================

## Nico Nul hangs around outside the casino at night (Loan, S3). Gone between 04:00 and 22:00.
func _loan_shark() -> void:
	nico = NPC.new()
	nico.name = "Nico"
	add_child(nico)
	nico.setup(Loan.SHARK_DATA)
	nico.position = Vector3(-55.5, 0, 7.0)  # under the casino's marquee, by the kerb: clear of the walking lines
	nico.rotation.y = PI
	nico.body.set_meta("label", "Talk to Nico Nul (\"0% interest*\")")


func _casino() -> void:
	var cx := -50.0
	var g := Node3D.new()
	g.name = "Casino"
	g.position = Vector3(cx, 0, LINE)
	g.rotation_degrees.y = 180.0
	add_child(g)
	var body := mat(Color("2a1420"), 0.8, "plaster", 0.8)
	var gold := mat(Color("d4a73a"), 0.35, "")
	var red := mat(Color("7a1020"), 0.9, "fabric", 3.0)
	# building body (behind the facade line, local -z)
	part(g, box(Vector3(22, 13, 14)), Vector3(0, 6.5, -7.0), body)
	solid(Vector3(22, 13, 14), Vector3(cx, 6.5, LINE + 7.0))
	part(g, box(Vector3(22.4, 0.5, 14.4)), Vector3(0, 13.25, -7.0), mat(Color("1a0d14"), 0.7, ""))
	for i in 5:
		part(g, box(Vector3(0.6, 12.5, 0.5)), Vector3(-10.5 + i * 5.25, 6.25, 0.15), mat(Color("3a1c2a"), 0.7, "plaster"))
	# upper windows (purple glow)
	for row in 2:
		for i in 4:
			part(g, box(Vector3(3.6, 1.8, 0.05)), Vector3(-7.9 + i * 5.25, 7.5 + row * 3.0, 0.05), glow(Color("6a2a8a"), 0.5))
	# entrance: two glass doors, gold frames
	for dx in [-1.6, 1.6]:
		part(g, box(Vector3(2.6, 3.4, 0.08)), Vector3(dx, 1.7, 0.2), glow(Color("e0a850"), 0.35))
		part(g, box(Vector3(2.8, 0.12, 0.2)), Vector3(dx, 3.45, 0.24), gold)
	var door := solid(Vector3(6.0, 3.4, 0.8), g.transform * Vector3(0, 1.7, 0.6), "shop", "Enter Lucky Stack (casino)", 180.0)
	door.set_meta("shop_id", "casino")
	# marquee canopy with chasing bulbs
	part(g, box(Vector3(14, 0.7, 4.2)), Vector3(0, 4.4, 2.1), mat(Color("150a10"), 0.6, ""))
	part(g, box(Vector3(14.1, 0.18, 4.3)), Vector3(0, 4.0, 2.1), gold)
	var bulbs: Array[Transform3D] = []
	for i in 34:
		bulbs.append(Transform3D(Basis(), Vector3(-6.8 + i * 0.41, 3.92, 4.27)))
	for i in 10:
		bulbs.append(Transform3D(Basis(), Vector3(-7.07, 3.92, 0.3 + i * 0.4)))
		bulbs.append(Transform3D(Basis(), Vector3(7.07, 3.92, 0.3 + i * 0.4)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sphere(0.07)
	mm.instance_count = bulbs.size()
	for i in bulbs.size():
		mm.set_instance_transform(i, bulbs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = glow(Color("ffd27a"), 6.0)
	g.add_child(mmi)
	# big sign
	part(g, box(Vector3(16.5, 3.0, 0.4)), Vector3(0, 7.4, 0.4), mat(Color("0d070b"), 0.6, ""))
	text3d(g, "LUCKY STACK", Vector3(0, 7.65, 0.62), Color("ffcc4d"), 0.034, Vector3.ZERO, 5.0)
	text3d(g, "CASINO  ·  SLOTS  ·  ROULETTE  ·  OPEN ALL NIGHT", Vector3(0, 6.45, 0.62), Color("ff4d6d"), 0.0075, Vector3.ZERO, 3.0)
	for yy in [5.95, 8.85]:
		part(g, box(Vector3(16.2, 0.06, 0.06)), Vector3(0, yy, 0.62), glow(Color("ff4d6d"), 4.0))
	# spinning casino chip on the roof
	_chip = Node3D.new()
	_chip.position = Vector3(0, 16.5, -3.0)
	g.add_child(_chip)
	part(_chip, cyl(2.4, 0.5), Vector3.ZERO, glow(Color("e0244a"), 1.6), Vector3(90, 0, 0))
	part(_chip, cyl(1.7, 0.56), Vector3.ZERO, mat(Color("f2efe6"), 0.5, ""), Vector3(90, 0, 0))
	for i in 8:
		var a := TAU * i / 8.0
		part(_chip, box(Vector3(0.5, 0.5, 0.58)), Vector3(cos(a) * 2.05, sin(a) * 2.05, 0), mat(Color("f2efe6"), 0.5, ""), Vector3(0, 0, rad_to_deg(a)))
	text3d(_chip, "$", Vector3(0, 0, 0.31), Color("e0244a"), 0.03, Vector3.ZERO, 2.0)
	text3d(_chip, "$", Vector3(0, 0, -0.31), Color("e0244a"), 0.03, Vector3(0, 180, 0), 2.0)
	part(g, cyl(0.15, 3.0), Vector3(0, 14.5, -3.0), mat(Color("3a3a44"), 0.4, ""))
	# red carpet + velvet ropes
	part(g, box(Vector3(5.0, 0.03, 5.5)), Vector3(0, 0.13, 2.8), red)
	for side in [-1, 1]:
		for i in 3:
			part(g, cyl(0.06, 1.0), Vector3(side * 3.0, 0.62, 1.2 + i * 1.8), gold)
			part(g, sphere(0.1), Vector3(side * 3.0, 1.15, 1.2 + i * 1.8), gold)
		for i in 2:
			part(g, cyl(0.035, 1.8), Vector3(side * 3.0, 0.92, 2.1 + i * 1.8), red, Vector3(90, 0, 0))
	for spec in [[Vector3(0, 3.2, 3.5), Color("ffcf7a"), 3.2, 11.0], [Vector3(-6, 8, 2.5), Color("ff4d6d"), 2.0, 12.0], [Vector3(6, 8, 2.5), Color("ffcc4d"), 2.0, 12.0]]:
		var l := OmniLight3D.new()
		l.position = g.transform * spec[0]
		l.light_color = spec[1]
		l.light_energy = spec[2]
		l.omni_range = spec[3]
		l.shadow_enabled = spec[0].y < 4.0
		add_child(l)
	# bouncer at the door
	var bouncer := NPC.new()
	add_child(bouncer)
	bouncer.setup({"model": "business_male", "voice_hz": 95.0, "recolor": {}, "accessory": "", "name": "Dennis", "persona": "bouncer"})
	bouncer.position = g.transform * Vector3(2.4, 0, 1.1)
	bouncer.rotation.y = 0.0
	bouncer.name = "Bouncer"
	_bouncer = bouncer


func _process(delta: float) -> void:
	if _chip:
		_chip.rotation.y += delta * 0.8
	_tick_signals(delta)
	_drive(delta)
	if _rain and player and is_instance_valid(player):
		_rain.global_position = player.global_position + Vector3(0, 9.0, 0)
	_greet_t -= delta
	if _greet_t <= 0.0:
		_greet_t = 0.5
		_greet()
	_react_t -= delta
	if _react_t <= 0.0:
		_react_t = 0.2
		_reactions(0.2)
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = randf_range(8.0, 13.0)
		_smoker_chat()


# ================= Quay, river, bridge, skyline =================

func _quay_and_river() -> void:
	var g := group("Quay")
	var stone := pbr("PavingStones150", 3.0, Color(0.72, 0.7, 0.72), 0.45, 0.7)
	part(g, box(Vector3(140, 0.12, WATER_Z - QUAY_Z)), Vector3(0, 0.06, (QUAY_Z + WATER_Z) / 2.0), stone)
	part(g, box(Vector3(300, 3.0, 0.8)), Vector3(0, -1.5, WATER_Z + 0.4), pbr("Concrete047A", 3.0, Color(0.45, 0.45, 0.48), 0.0, 0.5, 0.6))
	# railing
	var rail := mat(Color("5c5a68"), 0.35, "")
	part(g, cyl(0.05, 140.0), Vector3(0, 1.05, WATER_Z - 0.2), rail, Vector3(0, 0, 90))
	part(g, cyl(0.035, 140.0), Vector3(0, 0.6, WATER_Z - 0.2), rail, Vector3(0, 0, 90))
	for x in range(-70, 71, 2):
		part(g, cyl(0.04, 1.05), Vector3(x, 0.52, WATER_Z - 0.2), rail)
	# benches + lamps on the boulevard
	for x in [-50.0, -30.0, 0.0, 34.0, 52.0]:
		kit(g, "detail-bench", Vector3(x, 0, WATER_Z - 1.4), 180, 3.2, {}, RETRO)
	# water: dark, glossy, with light reflections
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("070a16")
	water.metallic = 0.6
	water.roughness = 0.08
	part(g, box(Vector3(900, 0.1, 700)), Vector3(0, -1.2, WATER_Z + 350.5), water)
	var refl: Array[Transform3D] = []
	for i in 70:
		var rx := _rng.randf_range(-200, 220)
		var rz := _rng.randf_range(90, 240)
		refl.append(Transform3D(Basis().scaled(Vector3(_rng.randf_range(0.8, 2.5), 1, _rng.randf_range(30, 90))), Vector3(rx, -1.1, rz)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box(Vector3(1, 0.02, 1))
	mm.instance_count = refl.size()
	for i in refl.size():
		mm.set_instance_transform(i, refl[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = glow(Color("ffb46a"), 1.6)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mmi)
	# the view across the Maas: swan bridge, observation tower, market hall, cube houses, towers
	skyline = RotterdamSkyline.build(self, g)


# ================= Lights =================

func _street_lights() -> void:
	var g := group("StreetLights")
	var i := 0
	var spots: Array = []
	for x in [-63.0, -49.0, -35.0, -21.0, -7.0, 7.0, 22.0, 37.0, 51.0, 65.0]:
		spots.append([x, -1])
	for x in [-66.0, -36.0, -15.0, 4.0, 34.0, 48.0, 64.0]:
		spots.append([x, 1])
	for sp in spots:
		if true:
			var xx: float = sp[0]
			var side: int = sp[1]
			var z: float = side * (ROAD_HW + 0.7)
			kit(g, "light-curved", Vector3(xx, 0, z), 0.0 if side == 1 else 180.0, 9.0, {}, ROADS)
			var head := Vector3(xx, 5.4, z - side * 1.5)
			var led := i % 3 == 2  # the city is halfway through swapping sodium for LED
			var lamp_col := Color("dfe8ff") if led else Color("ffa04a")
			part(g, box(Vector3(0.5, 0.08, 0.8)), head + Vector3(0, -0.12, 0), glow(Color("eef3ff") if led else Color("ffb35c"), 6.0))
			var l := OmniLight3D.new()
			l.position = head + Vector3(0, -0.4, 0)
			l.light_color = lamp_col
			l.light_energy = 1.5 if led else 1.9
			l.omni_range = 12.0
			l.omni_attenuation = 1.4
			l.shadow_enabled = i % 3 == 0
			l.light_volumetric_fog_energy = 1.4
			g.add_child(l)
			i += 1
	# quay lamps (cool white)
	for x in [-56.0, -36.0, -14.0, 8.0, 32.0, 56.0]:
		part(g, cyl(0.08, 4.2), Vector3(x, 2.1, WATER_Z - 0.6), mat(Color("2c2c36"), 0.4, ""))
		part(g, sphere(0.25), Vector3(x, 4.3, WATER_Z - 0.6), glow(Color("cfe0ff"), 5.0))
		var ql := OmniLight3D.new()
		ql.position = Vector3(x, 4.0, WATER_Z - 0.8)
		ql.light_color = Color("b9ccff")
		ql.light_energy = 1.8
		ql.omni_range = 10.0
		g.add_child(ql)


func _moon() -> void:
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("8fa4ff")
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 60.0
	moon.light_volumetric_fog_energy = 0.4
	add_child(moon)
	moon.basis = Basis.looking_at(Vector3(-0.4, -0.7, 0.55).normalized())
	part(self, sphere(9.0), Vector3(120, 140, 420), glow(Color("dfe6ff"), 3.0))


# ================= Props =================

func _street_props() -> void:
	var g := group("Props")
	# trees in planters along both sidewalks
	var grate := mat(Color("26232e"), 0.6, "")
	for spec in [[-58.0, -1], [-35.0, -1], [7.0, -1], [37.0, -1], [63.0, -1], [-36.0, 1], [2.0, 1], [46.0, 1], [64.0, 1]]:
		var tp := Vector3(spec[0], 0, spec[1] * (ROAD_HW + 1.0))
		_street_tree(g, tp)
		part(g, box(Vector3(1.3, 0.14, 1.3)), tp + Vector3(0, 0.07, 0), grate)
		solid(Vector3(0.5, 3.0, 0.5), tp + Vector3(0, 1.5, 0))
	# benches
	kit(g, "detail-bench", Vector3(-21.0, 0, -(ROAD_HW + 3.2)), 0, 3.2, {}, RETRO)
	kit(g, "detail-bench", Vector3(8.0, 0, ROAD_HW + 3.2), 180, 3.2, {}, RETRO)
	# Dutch bike racks with bikes
	for spec in [[-19.0, -1], [-9.5, -1], [33.5, -1], [-12.0, 1], [48.0, 1]]:
		for i in 3:
			_bike(g, Vector3(spec[0] + i * 0.7, 0, spec[1] * (ROAD_HW + 1.1)), 90.0 + _rng.randf_range(-6, 6), Color.from_hsv(_rng.randf(), 0.5, 0.5))
	# bus stop on the south side
	var bus := Vector3(30.0, 0, ROAD_HW + 2.4)
	part(g, box(Vector3(4.0, 0.08, 1.6)), bus + Vector3(0, 2.4, 0.3), mat(Color("2c2c36"), 0.5, ""))
	part(g, box(Vector3(4.0, 2.3, 0.04)), bus + Vector3(0, 1.2, 1.05), _glass())
	part(g, box(Vector3(1.2, 1.8, 0.08)), bus + Vector3(-1.4, 1.1, 1.0), glow(Color("e6e0ff"), 0.8))
	text3d(g, "STUDIO GRIND\nOUT NOW?", bus + Vector3(-1.4, 1.3, 0.95), Color("1a1426"), 0.0035, Vector3(0, 180, 0), 0.0)
	part(g, cyl(0.05, 2.8), bus + Vector3(2.4, 1.4, -0.2), mat(Color("8a8a98"), 0.4, ""))
	part(g, box(Vector3(0.6, 0.6, 0.04)), bus + Vector3(2.4, 2.7, -0.2), mat(Color("e8c547"), 0.6, ""))
	text3d(g, "4", bus + Vector3(2.4, 2.7, -0.23), Color("1a1426"), 0.006, Vector3(0, 180, 0), 0.0)
	solid(Vector3(4.0, 2.4, 0.2), bus + Vector3(0, 1.2, 1.05))
	# road works closing both ends of the street (the edge of the playable area)
	for end in [X_MIN, X_MAX]:
		for z in range(-9, 10, 2):
			kit(g, "construction-barrier", Vector3(end, 0, z), 90, 7.0, {}, ROADS)
		kit(g, "construction-light", Vector3(end, 0, -ROAD_HW - 1.0), 90, 7.0, {}, ROADS)
		kit(g, "construction-light", Vector3(end, 0, ROAD_HW + 1.0), 90, 7.0, {}, ROADS)
		for i in 5:
			kit(g, "construction-cone", Vector3(end - signf(end) * 2.0, 0, -4.0 + i * 2.0), 0, 6.0, {}, ROADS)
		var wl := OmniLight3D.new()
		wl.position = Vector3(end, 1.6, 0)
		wl.light_color = Color("ff8a1f")
		wl.light_energy = 1.4
		wl.omni_range = 7.0
		g.add_child(wl)


## A Dutch street tree in late autumn: a tapered trunk, a few branches and a loose, faceted crown
## (olive and rust clumps) instead of the voxel Kenney tree.
func _street_tree(g: Node3D, tp: Vector3) -> void:
	var t := Node3D.new()
	t.position = tp
	t.rotation.y = _rng.randf() * TAU
	g.add_child(t)
	var bark := _bark_mat()
	var trunk := cyl(0.19, 3.4, 0.13)
	trunk.radial_segments = 7
	part(t, trunk, Vector3(0, 1.7, 0), bark)
	for k in 3:
		var a := k * TAU / 3.0 + _rng.randf_range(-0.3, 0.3)
		var br := cyl(0.09, 1.8, 0.05)
		br.radial_segments = 5
		var dir := Vector3(cos(a), 0, sin(a))
		part(t, br, Vector3(0, 3.6, 0) + dir * 0.45, bark, Vector3(rad_to_deg(sin(a)) * 0.6, 0, -rad_to_deg(cos(a)) * 0.6))
	var leaves := [_leaf_mat(0), _leaf_mat(1), _leaf_mat(2)]
	for k in 7:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(0.3, 1.3)
		var c := sphere(_rng.randf_range(0.9, 1.5))
		c.radial_segments = 7
		c.rings = 4
		var mi := part(t, c, Vector3(cos(a) * r, _rng.randf_range(4.2, 5.6), sin(a) * r), leaves[k % 3])
		mi.scale = Vector3(1.0, _rng.randf_range(0.7, 0.9), 1.0)


var _bark: StandardMaterial3D
var _leaves := {}


func _bark_mat() -> StandardMaterial3D:
	if _bark == null:
		_bark = mat(Color("3a332d"), 0.95, "")
	return _bark


func _leaf_mat(i: int) -> StandardMaterial3D:
	if not _leaves.has(i):
		var c: Color = [Color("4a5f2c"), Color("6b6a2a"), Color("7a5a24")][i]
		var m := mat(c, 0.95, "")
		m.backlight_enabled = true
		m.backlight = Color(0.12, 0.1, 0.04)
		_leaves[i] = m
	return _leaves[i]


func _bike(parent: Node3D, pos: Vector3, rot_y: float, color: Color) -> void:
	var b := Node3D.new()
	b.position = pos
	b.rotation_degrees.y = rot_y
	parent.add_child(b)
	var tyre := mat(Color("141318"), 0.9, "")
	var frame := mat(color, 0.4, "")
	for zz in [-0.52, 0.52]:
		var t := TorusMesh.new()
		t.inner_radius = 0.29
		t.outer_radius = 0.34
		part(b, t, Vector3(0, 0.34, zz), tyre, Vector3(0, 0, 90))
	part(b, cyl(0.025, 0.95), Vector3(0, 0.55, 0), frame, Vector3(90, 0, 0))
	part(b, cyl(0.025, 0.5), Vector3(0, 0.52, -0.25), frame, Vector3(50, 0, 0))
	part(b, cyl(0.025, 0.45), Vector3(0, 0.6, 0.42), frame, Vector3(-20, 0, 0))
	part(b, box(Vector3(0.12, 0.04, 0.24)), Vector3(0, 0.82, -0.32), tyre)  # saddle
	part(b, cyl(0.02, 0.55), Vector3(0, 0.88, 0.48), frame, Vector3(0, 0, 90))  # handlebar
	# you bump into it, and you can jump on it
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.5, 0.8, 1.5)
	shape.shape = bs
	shape.position = Vector3(0, 0.4, 0)
	body.add_child(shape)
	b.add_child(body)


# ================= Cars =================

func _car(model: String, pos: Vector3, rot_y: float, driving := false) -> Node3D:
	var c := kit(self, model, pos, rot_y, CAR_SCALE, {"colormap": _car_mat}, CARS)
	# head + tail lights
	var sz: Vector3 = c.get_meta("size")
	var lights := Node3D.new()
	c.add_child(lights)
	lights.scale = Vector3.ONE / CAR_SCALE
	var brake := glow(Color("ff2020"), 0.8 if driving else 0.0)
	var head := glow(Color("fff2d0"), 3.0) if driving else mat(Color("cfd2dc"), 0.2, "")
	for sx in [-0.55, 0.55]:
		part(lights, box(Vector3(0.3, 0.12, 0.05)), Vector3(sx * sz.x / 1.6, sz.y * 0.32, -sz.z / 2.0 - 0.02), brake)
		part(lights, box(Vector3(0.3, 0.12, 0.05)), Vector3(sx * sz.x / 1.6, sz.y * 0.3, sz.z / 2.0 + 0.02), head)
	c.set_meta("brake", brake)
	if driving:
		var hl := SpotLight3D.new()
		lights.add_child(hl)
		hl.position = Vector3(0, sz.y * 0.3, sz.z / 2.0 + 0.2)
		hl.rotation_degrees = Vector3(-7, 180, 0)
		hl.light_color = Color("fff0d6")
		hl.light_energy = 5.0
		hl.spot_range = 20.0
		hl.spot_angle = 28.0
		hl.light_volumetric_fog_energy = 1.0
		var tl := OmniLight3D.new()
		lights.add_child(tl)
		tl.position = Vector3(0, sz.y * 0.3, -sz.z / 2.0 - 0.4)
		tl.light_color = Color("ff2a1a")
		tl.light_energy = 0.6
		tl.omni_range = 3.5
		c.set_meta("tail", tl)
	return c


func _parked_cars() -> void:
	var models := ["sedan", "taxi", "suv", "hatchback-sports", "van", "sedan-sports", "suv-luxury", "delivery"]
	var spots := [[-60.0, -1], [-51.5, -1], [-24.0, -1], [-5.0, -1], [40.0, -1], [52.0, -1],
		[-30.0, 1], [30.0, 1], [52.0, 1], [42.0, 1], [60.0, 1]]  # none at the tram platform (-22..6) or the bus bay (8..28)
	for i in spots.size():
		var x: float = spots[i][0]
		var side: int = spots[i][1]
		var model: String = models[i % models.size()]
		var c := _car(model, Vector3(x, 0, side * 4.7), 90.0 if side == 1 else -90.0)
		var sz: Vector3 = c.get_meta("size")
		var b := solid(Vector3(sz.z, sz.y, sz.x), Vector3(x, sz.y / 2.0, side * 4.7), "car", "Taxi  (off duty, locked)" if model == "taxi" else "Car  (locked)")
		b.set_meta("car", c)
	# police car parked by the casino (watching you)
	var p := _car("police", Vector3(-38.5, 0, 4.7), 90.0)
	var ps: Vector3 = p.get_meta("size")
	var pb := solid(Vector3(ps.z, ps.y, ps.x), Vector3(-38.5, ps.y / 2.0, 4.7), "police_car", "Police car")
	pb.set_meta("car", p)


func _traffic() -> void:
	var models := ["taxi", "sedan", "suv", "van", "hatchback-sports"]
	for i in 4:
		var dir := 1 if i % 2 == 0 else -1
		var lane := 1.7 if dir == 1 else -1.7  # the Netherlands: drive on the right
		var x := _rng.randf_range(-140, 140)
		var c := _car(models[i % models.size()], Vector3(x, 0, lane), 90.0 if dir == 1 else -90.0, true)
		var entry := {"node": c, "dir": dir, "lane": lane, "speed": _rng.randf_range(8.0, 11.0), "cur": 9.0, "len": 4.6, "hw": 1.0}
		_car_body(c, entry)
		cars.append(entry)


## A moving car is solid too (you can't walk through it). E on it: the driver isn't amused.
func _car_body(c: Node3D, entry: Dictionary) -> void:
	var sz: Vector3 = c.get_meta("size")
	var holder := Node3D.new()
	holder.scale = Vector3.ONE / CAR_SCALE  # the kit pivot is scaled; the body gets world metres
	c.add_child(holder)
	var b := StaticBody3D.new()
	b.name = "Body"
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(sz.x * 0.96, sz.y, sz.z * 0.96)
	col.shape = sh
	col.position = Vector3(0, sz.y / 2.0, 0)
	b.add_child(col)
	b.set_meta("interact", "traffic_car")
	b.set_meta("label", "Car")
	b.set_meta("entry", entry)
	b.set_meta("builder", self)
	holder.add_child(b)
	entry.body = b


func _drive(delta: float) -> void:
	var ppos := to_local(player.global_position) if player and is_instance_valid(player) else Vector3(9999, 0, 9999)
	# vehicles never drive onto the sidewalk, and you can't block the tram you're sitting in
	var on_road := absf(ppos.z) < ROAD_HW - 0.15 and player != null and str(player.get("pose")) == ""
	for c in cars:
		var n: Node3D = c.node
		var svc: bool = c.has("line")
		if svc and c.state == "away":
			_service_wait(c)
			continue
		if svc and c.state == "dwell":
			_service_dwell(c, delta)
			continue
		var half: float = c.len / 2.0
		var cz: float = n.position.z
		# you're in front of it or next to it on its lane: it stops (and honks after a moment)
		var ahead: float = (ppos.x - n.position.x) * c.dir
		var reckless: bool = bool(c.get("reckless", false))
		var by_player := not reckless and on_road and absf(ppos.z - cz) < float(c.get("hw", 1.0)) + 0.9 and ahead > -half - 0.4 and ahead < half + 6.0
		var blocked := by_player
		c.honk_t = float(c.get("honk_t", 0.0)) + delta if by_player else minf(float(c.get("honk_t", 0.0)), 0.0)
		if float(c.honk_t) > 1.5:
			c.honk_t = -3.0
			_honk(c)
		# brake for the car / tram / bus in front on the same lane
		for o in cars:
			if o == c or o.dir != c.dir or str(o.get("state", "")) == "away":
				continue
			if absf((o.node as Node3D).position.z - cz) > 1.6:
				continue
			var gap: float = ((o.node as Node3D).position.x - n.position.x) * c.dir
			if gap > 0.0 and gap < half + o.len / 2.0 + 3.0:
				blocked = true
		# red light at the junction: stop before the line (a reckless driver sails through)
		if _signal_state != 0 and not reckless:
			var stop_x: float = CROSS_X - 7.5 if c.dir == 1 else CROSS_X + 7.5
			var to_line: float = (stop_x - n.position.x) * c.dir - half
			if to_line > -0.5 and to_line < 14.0:
				blocked = true
		if svc and bool(c.get("rider", false)) and c.state != "approach":
			blocked = false  # you're on board: it drives on (no waiting for the light or a car in front)
		if reckless and not svc:
			_reckless_tick(c, ppos, on_road, half, cz, delta)
		var target: float = 0.0 if blocked else c.speed
		if svc:
			target = _service_drive(c, target)
		c.cur = move_toward(c.cur, target, (18.0 if blocked else 5.0) * delta)
		n.position.x += c.dir * c.cur * delta
		if svc:
			_service_lateral(c, delta)
			if c.state == "depart" and (n.position.x - float(c.stop_x)) * c.dir > float(c.hide_after):
				_service_hide(c)
			continue
		var bm: StandardMaterial3D = n.get_meta("brake")
		var braking: bool = c.cur < c.speed * 0.6
		bm.emission_energy_multiplier = 4.0 if braking else 0.8
		if n.has_meta("tail"):
			var tl: OmniLight3D = n.get_meta("tail")
			tl.light_energy = 2.2 if braking else 0.6
		if n.position.x * c.dir > 150.0:
			n.position.x = -150.0 * c.dir
			var wild := _rng.randf() < RECKLESS_CHANCE
			c.reckless = wild
			c.speed = _rng.randf_range(15.0, 19.0) if wild else _rng.randf_range(8.0, 11.0)
	for c in cars:
		if c.has("crowd"):
			_crowd_tick(c, delta)
	if not _alarms.is_empty():
		_tick_alarms(delta)


## The aggressive driver: leans on the horn and flashes its lights when you're on the road ahead, and doesn't stop.
## Touch it at speed and you fly (player_hit).
func _reckless_tick(c: Dictionary, ppos: Vector3, on_road: bool, half: float, cz: float, delta: float) -> void:
	var n: Node3D = c.node
	var dx: float = ppos.x - n.position.x
	var ahead: float = dx * c.dir
	c.hit_cd = maxf(float(c.get("hit_cd", 0.0)) - delta, 0.0)
	if on_road and absf(ppos.z - cz) < 2.2 and ahead > 0.0 and ahead < 32.0:
		c.warn_t = float(c.get("warn_t", 0.0)) + delta
		if float(c.warn_t) > 0.9:
			c.warn_t = 0.0
			_honk(c)
	if on_road and float(c.hit_cd) <= 0.0 and float(c.cur) > 5.0 and absf(dx) < half + 0.75 and absf(ppos.z - cz) < float(c.get("hw", 1.0)) + 0.7:
		c.hit_cd = 2.0
		player_hit.emit(c)


## Second go at a locked car: the alarm goes off for a while, its lights flash, people look round.
func car_alarm(car: Node3D, seconds := 10.0) -> void:
	var a: AudioStreamPlayer3D = car.get_meta("alarm") if car.has_meta("alarm") else null
	if a == null:
		a = AudioStreamPlayer3D.new()
		a.stream = AmbienceSynth.alarm()
		a.unit_size = 14.0
		a.position = Vector3(0, 0.8, 0)
		car.add_child(a)
		car.set_meta("alarm", a)
	if a.is_inside_tree():
		a.play()
	car.set_meta("alarm_left", seconds)
	var pos := car.global_position
	var people: Array = pedestrians.duplicate()
	people.append_array(commuters)
	for p: NPC in people:
		if p.visible and p.global_position.distance_to(pos) < 16.0:
			p.face(pos)
			p.react("", StreetTalk._pick(["Ey! That's not your car!", "Yo, hands off!", "I'm calling the cops, man.", "Seriously? Right in front of everyone?"]), 3.0)
	_alarms.append(car)


var _alarms: Array[Node3D] = []


func _tick_alarms(delta: float) -> void:
	for car in _alarms.duplicate():
		var left: float = float(car.get_meta("alarm_left", 0.0)) - delta
		car.set_meta("alarm_left", left)
		var bm: StandardMaterial3D = car.get_meta("brake")
		bm.emission_energy_multiplier = 6.0 if fmod(left, 0.6) > 0.3 else 0.0
		if left <= 0.0:
			bm.emission_energy_multiplier = 0.0
			(car.get_meta("alarm") as AudioStreamPlayer3D).stop()
			_alarms.erase(car)


func _honk(c: Dictionary) -> void:
	var n: Node3D = c.node
	if not n.is_inside_tree() or not n.visible:
		return
	if c.has("bell"):
		(c.bell as AudioStreamPlayer3D).play()
		return
	var h: AudioStreamPlayer3D = n.get_meta("horn") if n.has_meta("horn") else null
	if h == null:
		h = AudioStreamPlayer3D.new()
		h.stream = AmbienceSynth.horn()
		h.unit_size = 10.0
		n.add_child(h)
		n.set_meta("horn", h)
	h.play()


# ================= Shops: opening hours (REALISM R4) =================

func _shop_reg(id: String) -> Dictionary:
	if not _shop_state.has(id):
		_shop_state[id] = {"shutter": null, "lights": [], "mats": []}
	return _shop_state[id]


func is_open(id: String, minutes: int) -> bool:
	return minutes < int(HOURS.get(id, 99999))


func closing_text(id: String) -> String:
	var m := int(HOURS.get(id, 99999)) % (24 * 60)
	return "%02d:%02d" % [m / 60, m % 60]


## Shutters down, lights off for closed shops.
func update_hours(minutes: int) -> void:
	for id in _shop_state.keys():
		var open := is_open(id, minutes)
		if _open.get(id, null) == open:
			continue
		_open[id] = open
		var st: Dictionary = _shop_state[id]
		if st.shutter:
			(st.shutter as Node3D).visible = not open
		for l in st.lights:
			(l as Light3D).visible = open
		for m in st.mats:
			(m as StandardMaterial3D).emission_energy_multiplier = (0.07 if open else 0.0)
	_update_boards()
	if police:
		police.roster(_now())
	if nico:
		var here := minutes >= Loan.OPEN and minutes < Loan.CLOSE
		nico.visible = here
		nico.body.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED
		for c in nico.body.get_children():
			(c as CollisionShape3D).disabled = not here


# ================= Weather & ambience (REALISM R5) =================

func apply_weather(w: String) -> void:
	weather = w
	if not _rain:
		_build_rain()
		_build_ambience()
	var raining := w == "rain"
	_rain.emitting = raining
	_rain.visible = raining
	set_rain(1.0 if raining else 0.0)
	set_wetness(1.0 if raining else (0.75 if w == "mist" else 0.45))
	city_env.volumetric_fog_density = 0.028 if w == "mist" else (0.011 if raining else 0.007)
	city_env.fog_density = 0.9 if w == "mist" else (0.72 if raining else 0.55)
	_amb_rain.volume_db = -6.0 if raining else -80.0
	# fewer people out in the rain, and the ones who are out hurry
	for i in pedestrians.size():
		var p := pedestrians[i]
		var smoker := str(p.data.get("persona", "")) == "smoker"
		p.visible = not raining or i % 2 == 0 or smoker
		p.walk_anim = "run" if raining and not smoker else "walk"
		p.speed = (2.4 if raining else 1.15) if not smoker else 0.0


func set_audio_active(on: bool) -> void:
	if not _amb_city:
		return
	for p in [_amb_city, _amb_rain, _amb_water]:
		if on and not p.playing:
			p.play()
		elif not on:
			p.stop()


func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.name = "Rain"
	_rain.amount = 3500
	_rain.lifetime = 1.1
	_rain.local_coords = false
	_rain.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 1, 22)
	pm.direction = Vector3(0.08, -1, 0.04)
	pm.spread = 2.0
	pm.initial_velocity_min = 15.0
	pm.initial_velocity_max = 19.0
	pm.gravity = Vector3(0, -2, 0)
	_rain.process_material = pm
	var drop := BoxMesh.new()
	drop.size = Vector3(0.012, 0.5, 0.012)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(0.75, 0.8, 0.9, 0.28)
	drop.material = dm
	_rain.draw_pass_1 = drop
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain)


func _build_ambience() -> void:
	_amb_city = AudioStreamPlayer.new()
	_amb_city.stream = AmbienceSynth.city()
	_amb_city.volume_db = -14.0
	add_child(_amb_city)
	_amb_rain = AudioStreamPlayer.new()
	_amb_rain.stream = AmbienceSynth.rain()
	_amb_rain.volume_db = -80.0
	add_child(_amb_rain)
	_amb_water = AudioStreamPlayer3D.new()
	_amb_water.stream = AmbienceSynth.water()
	_amb_water.position = Vector3(CROSS_X, 0.5, WATER_Z)
	_amb_water.unit_size = 10.0
	_amb_water.volume_db = -4.0
	add_child(_amb_water)


# ================= Tram, rails, overhead wires, traffic lights (REALISM R4) =================

func _tram_lines() -> void:
	var g := group("TramLines")
	var rail := mat(Color("8d8f96"), 0.25, "")
	rail.metallic = 0.8
	for lane in [-1.7, 1.7]:
		for off in [-0.72, 0.72]:
			part(g, box(Vector3(300, 0.025, 0.08)), Vector3(0, 0.035, lane + off), rail)
		var wire := part(g, cyl(0.015, 300), Vector3(0, 6.3, lane), mat(Color("222228"), 0.5, ""), Vector3(0, 0, 90))
		wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# span wires from facade to facade every 25 m
	for x in range(-62, 70, 25):
		var span := part(g, cyl(0.012, LINE * 2.0), Vector3(x, 6.6, 0), mat(Color("222228"), 0.5, ""), Vector3(90, 0, 0))
		span.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ================= Public transport on the street (docs/CITY_LIFE_MASTERPROMPT.md §4) =================

var police: PolicePatrol  # officers on foot in this place (docs/CITY_LIFE_MASTERPROMPT.md §6)
var nico: NPC  # the loan shark by the casino (S3)
var services := {}  # line -> its vehicle at this stop (the entries are in `cars` too): tram4, bus38
var bus38: Dictionary
var boards: Array = []  # [{mesh, line, footer}] departure displays, refreshed every game minute


func _now() -> float:
	return game.now() if game else 22.0 * 60.0


## Articulated low-floor tram (3 hollow sections) on line 4. It runs on the timetable: it comes in from the west,
## stops at `stop_x`, opens the doors on the platform side and drives off east. You get in through an open door.
func _tram(stop_x := -8.0) -> Dictionary:
	var t := Node3D.new()
	t.name = "Tram"
	add_child(t)
	var body := mat(Color("c9ccd2"), 0.35, "")
	body.metallic = 0.35
	var stripe := mat(Color("d6302a"), 0.45, "")
	var doors: Array = []
	for seg in 3:
		var holder := Node3D.new()
		holder.position = Vector3(0, 0, -9.4 + seg * 9.4)
		t.add_child(holder)
		var car := carriage(holder, 9.0, 2.5, 2.3, 0.42, body, stripe, [0.0])
		doors.append_array(car.doors)
		if seg < 2:
			part(t, box(Vector3(2.3, 2.5, 0.42)), Vector3(0, 1.62, -9.4 + seg * 9.4 + 4.7), mat(Color("15161a"), 0.9, "fabric"))  # bellows
	# cabs with destination signs and lights
	var dest := "4  " + Timetable.heading("tram4", station_id).to_upper()
	for e in [-1.0, 1.0]:
		var cz: float = e * 14.15
		part(t, box(Vector3(2.5, 1.0, 0.5)), Vector3(0, 0.95, cz), body)
		part(t, box(Vector3(2.4, 1.2, 0.08)), Vector3(0, 2.0, cz + e * 0.1), mat(Color("0b0d10"), 0.05, ""), Vector3(e * -12.0, 0, 0))
		part(t, box(Vector3(1.6, 0.26, 0.05)), Vector3(0, 2.6, cz + e * 0.18), mat(Color("0a0a0a"), 0.6, ""))
		text3d(t, dest, Vector3(0, 2.6, cz + e * 0.22), Color("ffb547"), 0.0034, Vector3(0, 0 if e > 0 else 180, 0), 3.0)
		for hx in [-0.85, 0.85]:
			part(t, sphere(0.09), Vector3(hx, 0.85, cz + e * 0.27), glow(Color("fff3dc") if e > 0 else Color("ff2a1a"), 4.0))
	part(t, box(Vector3(0.1, 0.9, 1.2)), Vector3(0, 3.35, 0), mat(Color("444"), 0.4, ""), Vector3(25, 0, 0))  # pantograph
	part(t, box(Vector3(1.4, 0.06, 0.1)), Vector3(0, 3.8, 0.2), mat(Color("444"), 0.4, ""))
	t.rotation_degrees.y = 90.0
	t.position = Vector3(stop_x - 90.0, 0, 1.7)
	var hl := SpotLight3D.new()
	t.add_child(hl)
	hl.position = Vector3(0, 0.9, 14.5)
	hl.rotation_degrees = Vector3(-6, 180, 0)
	hl.light_color = Color("fff3dc")
	hl.light_energy = 5.0
	hl.spot_range = 22.0
	hl.spot_angle = 30.0
	var bell := AudioStreamPlayer3D.new()
	bell.stream = AmbienceSynth.tram_bell()
	bell.unit_size = 12.0
	t.add_child(bell)
	var chime := AudioStreamPlayer3D.new()
	chime.stream = AmbienceSynth.chime()
	chime.unit_size = 6.0
	chime.position = Vector3(-1.2, 1.5, 0)
	t.add_child(chime)
	RoomBuilder.set_doors(doors, 0.0)
	var entry := {"node": t, "kind": "tram", "line": "tram4", "name": "Tram 4", "dir": 1, "lane": 1.7, "speed": 7.5, "cur": 0.0,
		"len": 28.5, "hw": 1.25, "bell": bell, "chime": chime, "stop_x": stop_x, "state": "away", "dwell": 0.0, "dwell_time": 12.0,
		"doors": doors, "door_side": -1.0, "door_f": 0.0, "approach_dist": 90.0, "hide_after": 100.0,
		"depart_s": 14.0, "served": -9999.0, "slot": -1.0, "seat": Vector3(0.95, 0.42, -3.2),
		"corridor": ROAD_HW + 0.6, "door_out": Vector3(0, 0, 0.35), "exit_z": 4.6}
	entry.hull = _hull(t, Vector3(2.5, 3.3, 28.4), entry)
	entry.door_bodies = _door_bodies(t, doors, 1.25, 0.42, entry, {})
	_service_hide(entry)
	cars.append(entry)
	services["tram4"] = entry
	return entry


## Bus 38 (night bus N38 after 01:30): a 12 m low-floor bus on the westbound lane. Near the stop it pulls in
## to the kerb. You board at the front (the driver checks you in); the middle door is for getting off.
func _bus(stop_x: float) -> Dictionary:
	var b := Node3D.new()
	b.name = "Bus38"
	add_child(b)
	var body := mat(Color("e6e9eb"), 0.35, "")
	body.metallic = 0.25
	var stripe := mat(Color("1d8f7a"), 0.45, "")
	var car := carriage(b, 11.6, 2.55, 2.45, 0.38, body, stripe, [-0.6, 4.3])
	var doors: Array = car.doors
	var dark := mat(Color("0b0d10"), 0.05, "")
	part(b, box(Vector3(2.45, 1.45, 0.06)), Vector3(0, 1.72, 5.84), dark)  # windscreen
	part(b, box(Vector3(2.55, 0.6, 0.14)), Vector3(0, 0.62, 5.86), body)  # front apron
	part(b, box(Vector3(1.9, 0.26, 0.05)), Vector3(0, 2.62, 5.88), mat(Color("0a0a0a"), 0.6, ""))
	var sign := text3d(b, "38", Vector3(0, 2.62, 5.92), Color("ffb547"), 0.0026, Vector3.ZERO, 3.0)
	part(b, box(Vector3(2.2, 0.9, 0.06)), Vector3(0, 1.9, -5.84), dark)  # rear window
	for hx in [-0.95, 0.95]:
		part(b, sphere(0.1), Vector3(hx, 0.78, 5.93), glow(Color("fff3dc"), 4.0))
		part(b, box(Vector3(0.22, 0.34, 0.05)), Vector3(hx, 0.95, -5.86), glow(Color("ff2a1a"), 2.5))
	part(b, box(Vector3(2.0, 0.3, 3.2)), Vector3(0, 2.98, -2.2), body)  # air-con pod
	var wheel := mat(Color("121214"), 0.8, "")
	for wz in [3.7, -3.5]:
		for wx in [-1.2, 1.2]:
			part(b, cyl(0.48, 0.3), Vector3(wx, 0.48, wz), wheel, Vector3(0, 0, 90))
	for side in [-1.0, 1.0]:
		text3d(b, "38", Vector3(side * 1.32, 2.12, 1.9), Color("1d8f7a"), 0.006, Vector3(0, side * 90.0, 0), 0.0)
	var hl := SpotLight3D.new()
	b.add_child(hl)
	hl.position = Vector3(0, 0.8, 6.0)
	hl.rotation_degrees = Vector3(-6, 180, 0)
	hl.light_color = Color("fff3dc")
	hl.light_energy = 5.0
	hl.spot_range = 22.0
	hl.spot_angle = 30.0
	var chime := AudioStreamPlayer3D.new()
	chime.stream = AmbienceSynth.chime()
	chime.unit_size = 6.0
	chime.position = Vector3(-1.1, 1.5, 4.3)
	b.add_child(chime)
	# the driver, sitting behind the windscreen
	var driver := NPC.new()
	driver.name = "Driver"
	b.add_child(driver)
	driver.setup({"model": "casual_male", "recolor": {"Red_Dark": Color("24364f")}, "voice_hz": 105.0, "accessory": "", "name": "", "interact": "bus_driver"})
	driver.position = Vector3(0.72, -0.06, 4.75)
	b.rotation_degrees.y = -90.0
	b.position = Vector3(stop_x + 100.0, 0, -1.7)
	RoomBuilder.set_doors(doors, 0.0)
	var entry := {"node": b, "kind": "bus", "line": "bus38", "name": "Bus 38", "dir": -1, "lane": -1.7, "kerb": -(ROAD_HW - 1.6),
		"speed": 9.0, "cur": 0.0, "len": 11.8, "hw": 1.28, "chime": chime, "stop_x": stop_x, "state": "away", "dwell": 0.0,
		"dwell_time": 12.0, "doors": doors, "door_side": -1.0, "door_f": 0.0, "approach_dist": 100.0,
		"hide_after": 100.0, "depart_s": 13.0, "served": -9999.0, "slot": -1.0, "sign": sign, "driver": driver,
		"seat": Vector3(0.95, 0.38, -2.6), "corridor": -(ROAD_HW + 0.6), "door_out": Vector3(0, 0, -0.35), "exit_z": -(ROAD_HW + 0.8)}
	entry.hull = _hull(b, Vector3(2.55, 3.1, 11.7), entry)
	entry.door_bodies = _door_bodies(b, doors, 1.28, 0.38, entry, {4.3: "board", -0.6: "exit"})
	_service_hide(entry)
	cars.append(entry)
	services["bus38"] = entry
	bus38 = entry
	return entry


## The vehicle body you can't walk through. E on it says what to do ("wait for the doors").
func _hull(vehicle: Node3D, size: Vector3, entry: Dictionary) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "Hull"
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	col.position = Vector3(0, size.y / 2.0, 0)
	b.add_child(col)
	b.collision_layer = 0
	b.set_meta("interact", "vehicle_hull")
	b.set_meta("label", "%s (doors closed)" % entry.name)
	b.set_meta("entry", entry)
	b.set_meta("builder", self)
	vehicle.add_child(b)
	return b


## One thin interaction slab outside each door on the kerb side, only solid while that door is open.
## `roles` maps a door's position along the vehicle to "board" / "exit" (default: both ways).
func _door_bodies(vehicle: Node3D, doors: Array, hw: float, floor_y: float, entry: Dictionary, roles: Dictionary) -> Array:
	var out: Array = []
	var side: float = entry.door_side
	for d in doors:
		if float(d[3]) != side:
			continue
		# the door's position in the vehicle's own space (carriages sit in holders)
		var xf := Transform3D.IDENTITY
		var n: Node = (d[0] as Node3D).get_parent()
		while n != null and n != vehicle:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := StaticBody3D.new()
		b.name = "Door"
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.3, 2.1, 1.3)
		col.shape = sh
		b.add_child(col)
		b.position = xf * Vector3(side * (hw + 0.22), floor_y + 1.05, float(d[2]))
		b.collision_layer = 0
		var role: String = roles.get(float(d[2]), "both")
		b.set_meta("interact", "vehicle_door")
		b.set_meta("role", role)
		b.set_meta("label", "Exit only. Board at the front" if role == "exit" else "Step in  (%s)" % entry.name)
		b.set_meta("entry", entry)
		b.set_meta("builder", self)
		vehicle.add_child(b)
		out.append(b)
	return out


## Where the player stands after getting off (the platform / kerb next to the nearest exit door), in this builder's space.
func exit_point(entry: Dictionary) -> Vector3:
	var n: Node3D = entry.node
	var best := Vector3(float(entry.stop_x), 0.05, float(entry.exit_z))
	var bd := INF
	for b in entry.door_bodies:
		if str((b as Node3D).get_meta("role", "both")) == "board":
			continue
		var p := (n.transform * (b as Node3D).transform).origin
		var d := absf(p.x - float(entry.stop_x))
		if d < bd:
			bd = d
			best = Vector3(p.x, 0.05, float(entry.exit_z))
	return best


## Places at the railing where you can fish (E with a rod). `water` = where the bobber lands (local).
func _fishing_spots(xs: Array, stand_z: float, water_z: float) -> void:
	for x in xs:
		var b := solid(Vector3(2.4, 1.0, 0.6), Vector3(x, 0.5, stand_z + 0.6), "fish", "Fish here")
		b.set_meta("stand", Vector3(x, 0.05, stand_z))
		b.set_meta("water", Vector3(x, -1.12, water_z))
		b.set_meta("builder", self)
		fish_spots.append(b)


## Tram stop shelter ("abri") with the line number and a live departure display.
func _tram_shelter(x: float, side: int, stop_name: String) -> void:
	_shelter(x, side, stop_name, "4", Color("d6302a"), "tram4")
	_tram_platform(x)


## Bus stop on the north side: shelter, "38 / N38" plate, yellow kerb line and BUS on the road.
func _bus_stop(x: float, stop_name: String) -> void:
	var board_x: float = x - 3.8
	_shelter(board_x, -1, stop_name, "38", Color("1d8f7a"), "bus38")
	var g := group("BusBay", Vector3(x, 0, 0))
	var yellow := mat(Color("e0b43a"), 0.45, "")
	_paint(g, Vector3(18.0, 0.004, 0.14), Vector3(0, 0.024, -(ROAD_HW - 3.0)), yellow)
	var t := text3d(g, "BUS", Vector3(-1.0, 0.03, -(ROAD_HW - 1.6)), Color("e8e8e8"), 0.02, Vector3(-90, 0, 0), 0.0)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _shelter(x: float, side: int, stop_name: String, number: String, num_col: Color, line: String) -> Node3D:
	var g := Node3D.new()
	g.name = "Stop_" + line
	g.position = Vector3(x, 0, side * (ROAD_HW + 1.6))
	add_child(g)
	var frame := mat(Color("2b2d33"), 0.35, "")
	frame.metallic = 0.6
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.8, 0.9, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	var back := side * 1.1
	part(g, box(Vector3(4.2, 2.3, 0.04)), Vector3(0, 1.25, back), glass)
	for ex in [-2.1, 2.1]:
		part(g, box(Vector3(0.08, 2.5, 1.2)), Vector3(ex, 1.25, back * 0.5), frame)
	part(g, box(Vector3(4.5, 0.1, 1.5)), Vector3(0, 2.5, back * 0.5), frame)
	part(g, box(Vector3(4.3, 0.06, 1.3)), Vector3(0, 2.44, back * 0.5), glow(Color("e8f0ff"), 1.2))
	part(g, box(Vector3(2.6, 0.08, 0.4)), Vector3(0, 0.5, back * 0.75), mat(Color("6b6f78"), 0.5, ""))
	# advertising light box on one end + stop pole with the line number
	part(g, box(Vector3(0.12, 1.7, 1.1)), Vector3(2.25, 1.2, back * 0.5), glow(Color("ffe8c8"), 0.9))
	part(g, cyl(0.05, 3.0), Vector3(-2.6, 1.5, 0), frame)
	part(g, box(Vector3(0.6, 0.6, 0.06)), Vector3(-2.6, 2.75, 0), mat(Color("f4f4f4"), 0.5, ""))
	var face := Vector3(0, 180 if side > 0 else 0, 0)  # towards the road
	text3d(g, number, Vector3(-2.6, 2.75, -0.04 * side), num_col, 0.01 if number.length() < 2 else 0.0075, face, 0.0)
	text3d(g, number, Vector3(-2.6, 2.75, 0.04 * side), num_col, 0.01 if number.length() < 2 else 0.0075, face + Vector3(0, 180, 0), 0.0)
	text3d(g, stop_name.to_upper(), Vector3(0, 2.62, back * 0.5 - side * 0.76), Color("f4f4f4"), 0.0028, face, 1.0)
	# departure display hanging under the roof, facing the road
	var fz := back * 0.5 - side * 0.66
	part(g, box(Vector3(3.7, 0.36, 0.05)), Vector3(0, 2.2, fz), mat(Color("060608"), 0.5, ""))
	var main_t := text3d(g, "", Vector3(0, 2.27, fz - side * 0.03), Color("ffb547"), 0.0021, face, 2.2)
	var foot := text3d(g, "", Vector3(0, 2.12, fz - side * 0.03), Color("d98a2b"), 0.0012, face, 1.6)
	boards.append({"mesh": main_t, "line": line, "footer": false})
	boards.append({"mesh": foot, "line": line, "footer": true})
	solid(Vector3(4.2, 2.3, 0.2), g.position + Vector3(0, 1.15, back))
	solid(Vector3(2.6, 0.5, 0.4), g.position + Vector3(0, 0.25, back * 0.75))  # the bench: jump on it
	for ex in [-2.1, 2.1]:
		solid(Vector3(0.1, 2.5, 1.2), g.position + Vector3(ex, 1.25, back * 0.5))
	solid(Vector3(4.5, 0.12, 1.5), g.position + Vector3(0, 2.5, back * 0.5))  # the roof
	return g


## The kerb at the tram stop is a raised platform up to the track: no parking, yellow edge, tactile strip.
func _tram_platform(stop_x: float) -> void:
	var g := group("TramPlatform", Vector3(stop_x, 0, 0))
	var z0 := 1.7 + 1.5  # just clear of the tram's side
	var w := ROAD_HW - z0
	part(g, box(Vector3(29.0, 0.12, w)), Vector3(0, 0.06, z0 + w / 2.0), pbr("PavingStones128", 2.4, Color(0.74, 0.73, 0.76), 0.35, 0.7))
	part(g, box(Vector3(29.0, 0.16, 0.2)), Vector3(0, 0.08, z0 + 0.1), pbr("Concrete034", 2.0, Color(0.7, 0.7, 0.72), 0.0, 0.4, 0.5))
	part(g, box(Vector3(29.0, 0.006, 0.12)), Vector3(0, 0.125, z0 + 0.32), mat(Color("e3c02e"), 0.5, ""))
	part(g, box(Vector3(29.0, 0.008, 0.36)), Vector3(0, 0.125, z0 + 0.7), mat(Color("b9b8b4"), 0.8, ""))


## Refresh every departure display in this place (every game minute + when you arrive).
func _update_boards() -> void:
	var now := _now()
	for b in boards:
		var txt: String = Timetable.board_footer(b.line, station_id) if b.footer else Timetable.board_line(b.line, station_id, now)
		var tm := (b.mesh as MeshInstance3D).mesh as TextMesh
		if tm.text != txt:
			tm.text = txt


# ---------- the vehicle at the stop: away → approach → dwell → depart → away ----------

func _service_wait(c: Dictionary) -> void:
	var now := _now()
	var nxt := Timetable.next_arrival(c.line, station_id, maxf(now - 0.5, float(c.served) + 1.0))
	if nxt >= 0.0 and nxt - now <= run_in_time(c, float(c.approach_dist)):
		_service_spawn(c, nxt, run_in_dist(c, nxt - now))


## Seconds a vehicle needs to cover the last `d` metres to its stop: cruise, then the brake curve
## v = √(2·1.4·d) that `_service_drive` follows.
static func run_in_time(c: Dictionary, d: float) -> float:
	var v: float = c.speed
	var d_b := v * v / 2.8
	if d <= d_b:
		return 2.0 * sqrt(d) / sqrt(2.8)
	return (d - d_b) / v + 2.0 * sqrt(d_b) / sqrt(2.8)


## The inverse: how far out it has to be to stop in `tau` seconds (so it arrives on time).
static func run_in_dist(c: Dictionary, tau: float) -> float:
	var v: float = c.speed
	var d_b := v * v / 2.8
	var t_b := 2.0 * sqrt(d_b) / sqrt(2.8)
	if tau <= t_b:
		return pow(maxf(tau, 0.0) * sqrt(2.8) / 2.0, 2.0)
	return minf(d_b + (tau - t_b) * v, float(c.approach_dist))


## Put the vehicle `dist` metres before its stop, running in for arrival `slot`.
func _service_spawn(c: Dictionary, slot: float, dist: float) -> void:
	var n: Node3D = c.node
	n.position = Vector3(float(c.stop_x) - c.dir * dist, 0, c.lane)
	n.rotation = Vector3(0, deg_to_rad(90.0 * c.dir), 0)
	c.cur = c.speed
	c.state = "approach"
	c.slot = slot
	c.door_f = 0.0
	RoomBuilder.set_doors(c.doors, 0.0)
	if c.has("sign"):
		var tm := (c.sign as MeshInstance3D).mesh as TextMesh
		tm.text = "%s  %s" % [Timetable.label(c.line, slot), Timetable.heading(c.line, station_id).to_upper()]
	_service_show(c, true)


func _service_show(c: Dictionary, on: bool) -> void:
	(c.node as Node3D).visible = on
	(c.hull as StaticBody3D).collision_layer = 1 if on else 0
	(c.hull as StaticBody3D).set_meta("label", "%s (doors closed)" % c.name)
	for b in c.door_bodies:
		(b as StaticBody3D).collision_layer = 0


func _service_hide(c: Dictionary) -> void:
	c.state = "away"
	c.cur = 0.0
	c.dwell = 0.0
	c.door_f = 0.0
	RoomBuilder.set_doors(c.doors, 0.0)
	_service_show(c, false)


func _service_drive(c: Dictionary, target: float) -> float:
	if c.state != "approach":
		return target
	var n: Node3D = c.node
	var to_stop: float = (float(c.stop_x) - n.position.x) * c.dir
	if to_stop < 0.3:
		n.position.x = c.stop_x
		c.cur = 0.0
		c.state = "dwell"
		c.dwell = c.dwell_time
		c.served = c.slot
		(c.hull as StaticBody3D).set_meta("label", "%s · step in at an open door" % c.name)
		if n.is_inside_tree():
			(c.chime as AudioStreamPlayer3D).play()
		_crowd_arrive(c)
		return 0.0
	if to_stop < 42.0:
		return minf(target, maxf(sqrt(2.0 * 1.4 * to_stop), 0.7))
	return target


func _service_dwell(c: Dictionary, delta: float) -> void:
	c.dwell = float(c.dwell) - delta
	var was := float(c.door_f)
	c.door_f = move_toward(was, 1.0 if float(c.dwell) > 1.4 else 0.0, delta * 1.5)
	RoomBuilder.set_doors(c.doors, c.door_f, c.door_side)
	if was == 0.0 and float(c.door_f) > 0.0:
		_vehicle_fx(c, AmbienceSynth.pssht())
	var open: bool = float(c.door_f) > 0.6 and float(c.dwell) > 1.6
	for b in c.door_bodies:
		(b as StaticBody3D).collision_layer = 1 if open else 0
	if float(c.dwell) <= 0.0:
		c.door_f = 0.0
		RoomBuilder.set_doors(c.doors, 0.0)
		c.state = "depart"
		c.cur = 0.0
		(c.hull as StaticBody3D).set_meta("label", "%s (doors closed)" % c.name)


## The bus pulls in to the kerb near its stop and back out after it.
func _service_lateral(c: Dictionary, delta: float) -> void:
	if not c.has("kerb"):
		return
	var n: Node3D = c.node
	var to_stop: float = (float(c.stop_x) - n.position.x) * c.dir
	var want: float = c.kerb if c.state == "approach" and to_stop < 40.0 else c.lane
	var z0 := n.position.z
	n.position.z = move_toward(z0, want, 0.32 * float(c.cur) * delta)
	var lat := (n.position.z - z0) / maxf(delta, 0.0001)
	if float(c.cur) > 0.2:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(c.dir * float(c.cur), lat), clampf(8.0 * delta, 0.0, 1.0))


func _vehicle_fx(c: Dictionary, stream: AudioStream) -> void:
	var n: Node3D = c.node
	if not n.is_inside_tree():
		return
	var p: AudioStreamPlayer3D = n.get_meta("fx") if n.has_meta("fx") else null
	if p == null:
		p = AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.position = Vector3(-1.2, 1.4, 0)
		n.add_child(p)
		n.set_meta("fx", p)
	p.stream = stream
	p.play()


## You arrive here (or the place wakes up again): put every vehicle where the timetable says it is right now.
## There is no extra train for the player: if the tram left two minutes ago, you wait for the next one.
func sync_services(now: float) -> void:
	for line in services:
		var c: Dictionary = services[line]
		var n: Node3D = c.node
		var prev := Timetable.prev_arrival(line, station_id, now)
		var nxt := Timetable.next_arrival(line, station_id, now + 0.001)
		var dwell: float = c.dwell_time
		if prev >= 0.0 and now - prev < dwell - 1.6:
			_service_spawn(c, prev, 0.0)
			c.state = "dwell"
			c.cur = 0.0
			c.dwell = dwell - (now - prev)
			c.served = prev
			c.door_f = 1.0
			RoomBuilder.set_doors(c.doors, 1.0, c.door_side)
			if c.has("kerb"):
				n.position.z = c.kerb
			(c.hull as StaticBody3D).set_meta("label", "%s · step in at an open door" % c.name)
		elif nxt >= 0.0 and nxt - now <= run_in_time(c, float(c.approach_dist)):
			_service_spawn(c, nxt, run_in_dist(c, nxt - now))
		elif prev >= 0.0 and now - prev < dwell + float(c.depart_s):
			_service_spawn(c, prev, 0.0)
			c.state = "depart"
			c.served = prev
			n.position.x = float(c.stop_x) + c.dir * clampf(now - prev - dwell, 0.0, float(c.depart_s)) * float(c.speed) * 0.6
			c.cur = float(c.speed) * 0.8
		else:
			_service_hide(c)
			c.served = prev if prev >= 0.0 else -9999.0
	_update_boards()


## Metro entrance pavilion: glass box with an escalator going down and a big "M" on a pole.
func _metro_entrance(pos: Vector3, rot_y: float, station: String) -> StaticBody3D:
	var g := Node3D.new()
	g.name = "MetroEntrance"
	g.position = pos
	g.rotation_degrees.y = rot_y
	add_child(g)
	var frame := mat(Color("26282e"), 0.35, "")
	frame.metallic = 0.6
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.75, 0.85, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	# glass walls on 3 sides, open front (+Z)
	part(g, box(Vector3(3.4, 2.8, 0.04)), Vector3(0, 1.4, -1.6), glass)
	for ex in [-1.7, 1.7]:
		part(g, box(Vector3(0.04, 2.8, 3.2)), Vector3(ex, 1.4, 0), glass)
		part(g, box(Vector3(0.1, 2.9, 0.1)), Vector3(ex, 1.45, 1.6), frame)
		part(g, box(Vector3(0.1, 2.9, 0.1)), Vector3(ex, 1.45, -1.6), frame)
	part(g, box(Vector3(3.7, 0.18, 3.5)), Vector3(0, 2.92, 0), frame)
	part(g, box(Vector3(3.2, 0.04, 3.0)), Vector3(0, 2.82, 0), glow(Color("f2f5ff"), 1.4))
	# escalator disappearing into the floor + dark stairwell
	part(g, box(Vector3(2.6, 0.04, 2.6)), Vector3(0, 0.03, -0.2), mat(Color("0b0b0e"), 0.9, ""))
	part(g, box(Vector3(1.1, 0.08, 2.6)), Vector3(-0.6, 0.06, -0.2), mat(Color("6c7078"), 0.3, ""), Vector3(-14, 0, 0))
	part(g, box(Vector3(1.1, 0.08, 2.6)), Vector3(0.6, 0.06, -0.2), mat(Color("6c7078"), 0.3, ""), Vector3(-14, 0, 0))
	for hx in [-1.2, 0.0, 1.2]:
		part(g, box(Vector3(0.08, 0.06, 2.6)), Vector3(hx, 0.95, -0.2), glow(Color("9fd0ff"), 1.5), Vector3(-14, 0, 0))
	# "M" pole
	part(g, cyl(0.07, 4.2), Vector3(2.3, 2.1, 1.5), frame)
	part(g, box(Vector3(0.9, 0.9, 0.12)), Vector3(2.3, 4.3, 1.5), glow(Color("e3261c"), 2.2))
	text3d(g, "M", Vector3(2.3, 4.28, 1.57), Color.WHITE, 0.012, Vector3.ZERO, 2.0)
	text3d(g, "M", Vector3(2.3, 4.28, 1.43), Color.WHITE, 0.012, Vector3(0, 180, 0), 2.0)
	text3d(g, "METRO  " + station.to_upper(), Vector3(0, 3.12, 1.76), Color.WHITE, 0.003, Vector3.ZERO, 1.5)
	# next train / "closed" display over the opening
	part(g, box(Vector3(3.0, 0.26, 0.04)), Vector3(0, 2.62, 1.66), mat(Color("060608"), 0.5, ""))
	boards.append({"mesh": text3d(g, "", Vector3(0, 2.62, 1.69), Color("ffb547"), 0.0017, Vector3.ZERO, 2.2), "line": "metro", "footer": false})
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.4, 0.4)
	l.light_color = Color("e8eeff")
	l.light_energy = 1.4
	l.omni_range = 6.0
	g.add_child(l)
	var body := solid(Vector3(2.8, 2.6, 2.0), Vector3.ZERO, "metro_in", "Metro %s  (go down)" % station)
	remove_child(body)
	g.add_child(body)
	body.position = Vector3(0, 1.3, -0.4)
	for ex in [-1.7, 1.7]:
		var w := solid(Vector3(0.1, 2.8, 3.2), Vector3.ZERO)
		remove_child(w)
		g.add_child(w)
		w.position = Vector3(ex, 1.4, 0)
	return body


func _traffic_lights() -> void:
	var g := group("TrafficLights")
	var pole := mat(Color("3a3d44"), 0.4, "")
	# east-bound lane is on the south half (z > 0), west-bound on the north half
	for spec in [[CROSS_X - 7.5, ROAD_HW + 0.6, 90.0], [CROSS_X + 7.5, -(ROAD_HW + 0.6), -90.0]]:
		var p := Node3D.new()
		p.position = Vector3(spec[0], 0, spec[1])
		p.rotation_degrees.y = spec[2] + 180.0
		g.add_child(p)
		part(p, cyl(0.08, 3.4), Vector3(0, 1.7, 0), pole)
		part(p, box(Vector3(0.38, 1.1, 0.28)), Vector3(0, 3.0, 0), mat(Color("17181c"), 0.6, ""))
		var mats := []
		for k in 3:
			var c: Color = [Color("39ff7a"), Color("ffb020"), Color("ff2a2a")][k]
			var m := glow(c, 0.0)
			part(p, sphere(0.1), Vector3(0, 3.3 - k * 0.3, 0.15), m)
			mats.append(m)
		_signal_lamps.append(mats)
		# stop line
		part(g, box(Vector3(0.4, 0.02, ROAD_HW - 0.2)), Vector3(spec[0], 0.036, signf(spec[1]) * (ROAD_HW - 0.2) / 2.0), mat(Color("b9b7c2"), 0.45, ""))
	_apply_signal()


func _tick_signals(delta: float) -> void:
	_signal_t += delta
	var durations := [22.0, 3.0, 16.0]
	if _signal_t >= durations[_signal_state]:
		_signal_t = 0.0
		_signal_state = (_signal_state + 1) % 3
		_apply_signal()


func _apply_signal() -> void:
	for mats in _signal_lamps:
		for k in 3:
			(mats[k] as StandardMaterial3D).emission_energy_multiplier = 6.0 if k == _signal_state else 0.0


# ================= Life on the street =================

func _smokers() -> void:
	for i in 2:
		var n := NPC.new()
		n.name = "Smoker%d" % i
		add_child(n)
		n.setup({"model": ["worker_male", "casual_female"][i], "recolor": {}, "voice_hz": [115.0, 220.0][i], "accessory": "", "name": ["Rachid", "Nienke"][i], "persona": "smoker"})
		n.position = Vector3(4.6 + i * 1.1, 0, -(ROAD_HW + 2.6))
		n.rotation.y = deg_to_rad(-60.0 + i * 140.0)
		var ember := part(n, sphere(0.018), Vector3(0.22, 1.32, 0.18), glow(Color("ff6a1a"), 6.0))
		ember.name = "Ember"
		pedestrians.append(n)


## People recognise you once you have a name in the scene.
func _greet() -> void:
	if not game or not player or game.reputation + Style.drip(game) < 10:
		return
	for p in pedestrians:
		if not p.visible or _greeted.has(p.name):
			continue
		if p.global_position.distance_to(player.global_position) < 3.2:
			_greeted[p.name] = true
			var lines := ["Yo! You're the producer from Kade 17, right?", "Bro, that last track is on my playlist.", "Kade 17! When are you dropping again?", "My cousin says you made that beat. Respect."]
			if Style.drip(game) >= 6:
				lines += ["Nice fit, bro. Where'd you get that?", "Look at you. Dressed like you already went platinum."]
			if game.reputation < 10:
				lines = ["Nice fit, bro. Where'd you get that?", "Ey, fresh fade. Who cut that?", "You look like you make music or something."]
			p.say(lines[randi() % lines.size()], 3.5)


# ================= Reactions to the player =================

## People notice what you do: bump into them, stare, sneak up behind them, lie on the street.
func _reactions(dt: float) -> void:
	if not player or not is_instance_valid(player):
		return
	var pp: Vector3 = player.global_position
	var cam: Camera3D = player.camera
	var fwd := -cam.global_transform.basis.z
	var hspeed := Vector2(player.velocity.x, player.velocity.z).length()
	var people: Array = pedestrians.duplicate()
	people.append_array(commuters)
	if _bouncer:
		people.append(_bouncer)
	for p: NPC in people:
		if not p.visible:
			continue
		var to_p := p.global_position - pp
		var d := to_p.length()
		if d > 9.0:
			_stare.erase(p.name)
			continue
		# bumped into
		if d < 0.85 and hspeed > 1.0 and p.can_react("bump", 5.0):
			p.face(pp)
			p.react("hit", StreetTalk._pick(StreetTalk.BUMP), 2.2)
			continue
		# lying on the street
		if player.posture == 2 and d < 3.5 and p.can_react("prone", 30.0):
			p.face(pp)
			p.react("interact", StreetTalk._pick(StreetTalk.PRONE), 4.0)
			continue
		# sneaking up behind them
		if player.posture == 1 and d < 2.2:
			var their_fwd := Vector3(sin(p.rotation.y), 0, cos(p.rotation.y))
			if their_fwd.dot(-to_p.normalized()) < -0.3 and p.can_react("sneak", 25.0):
				p.face(pp)
				p.react("", StreetTalk._pick(StreetTalk.SNEAK), 3.0)
				continue
		# staring at them
		var eye := (p.global_position + Vector3(0, 1.5, 0) - cam.global_position).normalized()
		if fwd.dot(eye) > 0.993 and d < 8.0:
			_stare[p.name] = float(_stare.get(p.name, 0.0)) + dt
			if _stare[p.name] > 2.5 and p.can_react("stare", 20.0):
				_stare[p.name] = 0.0
				p.face(pp)
				p.react("", StreetTalk._pick(StreetTalk.STARE), 3.0)
		else:
			_stare.erase(p.name)


## The two smokers talk to each other.
func _smoker_chat() -> void:
	var smokers: Array[NPC] = []
	for p in pedestrians:
		if str(p.data.get("persona", "")) == "smoker" and p.visible:
			smokers.append(p)
	if smokers.size() < 2 or smokers[0].is_busy():
		return
	var pair: Array = StreetTalk.SMOKER_CHAT[_chat_i % StreetTalk.SMOKER_CHAT.size()]
	_chat_i += 1
	smokers[0].say(pair[0], 3.2)
	get_tree().create_timer(3.4).timeout.connect(func():
		if is_instance_valid(smokers[1]) and not smokers[1].is_busy():
			smokers[1].say(pair[1], 3.2))


# ================= Animals, steam, props, seats =================

func _wildlife() -> void:
	cat = StreetCat.new()
	cat.name = "Cat"
	add_child(cat)
	cat.build()
	cat.player = player
	cat.spots = [Vector3(5.0, 0, -8.6), Vector3(-3.0, 0, -8.8), Vector3(CROSS_X - 8.0, 0, 18.0), Vector3(9.0, 0, -7.6)]
	cat.position = cat.spots[0]
	for spec in [[Vector3(-12.0, 0, 37.0), 7, 1.6], [Vector3(30.0, 0, 37.5), 6, 1.4], [Vector3(26.0, 0, 8.6), 5, 1.0]]:
		var f := PigeonFlock.new()
		add_child(f)
		f.position = spec[0]
		f.build(spec[1], spec[2])
		flocks.append(f)


func set_player(p: Node3D) -> void:
	player = p
	if cat:
		cat.player = p
	for f in flocks:
		f.player = p


## Steam rising from the manholes on a cold night.
func _steam() -> void:
	var qm := QuadMesh.new()
	qm.size = Vector2(1.4, 1.4)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.8, 0.8, 0.85, 0.09)
	m.roughness = 1.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = gt
	qm.material = m
	for x in [-22.0, 12.0]:
		var s := GPUParticles3D.new()
		s.amount = 10
		s.lifetime = 4.5
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 12.0
		pm.initial_velocity_min = 0.4
		pm.initial_velocity_max = 0.8
		pm.gravity = Vector3(0.15, 0.05, 0)
		pm.scale_min = 0.6
		pm.scale_max = 1.6
		s.process_material = pm
		s.draw_pass_1 = qm
		s.position = Vector3(x, 0.1, 0.9)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)


## Things lying around that you can pick up and throw.
func _loose_props() -> void:
	var cols := [Color("c8ff3d"), Color("d42a2a"), Color("2a6ad4"), Color("e8e8e8")]
	var spots := [Vector3(-20.0, 0.2, -9.1), Vector3(3.8, 0.2, -9.2), Vector3(7.5, 0.2, 9.3), Vector3(-48.0, 0.2, 8.9),
		Vector3(CROSS_X - 8.6, 0.2, 20.0), Vector3(-30.0, 0.2, 38.6), Vector3(29.0, 0.2, 9.4)]
	for i in spots.size():
		var b: RigidBody3D = Props.bottle() if i % 3 == 2 else Props.can(cols[i % cols.size()])
		b.position = spots[i]
		b.rotation = Vector3(deg_to_rad(90.0) if i % 2 == 0 else 0.0, randf() * TAU, 0)
		add_child(b)
	var ball := Props.ball()
	ball.position = Vector3(CROSS_X + 3.0, 0.3, 30.0)
	add_child(ball)
	for i in 2:
		var c := Props.cone()
		c.position = Vector3(X_MAX - 3.0, 0.4, -3.0 + i * 6.0)
		add_child(c)


## Benches you can sit on: [position, yaw the player faces].
func _seats() -> void:
	var specs := [[Vector3(-21.0, 0, -(ROAD_HW + 3.2)), PI], [Vector3(8.0, 0, ROAD_HW + 3.2), 0.0]]
	for x in [-50.0, -30.0, 0.0, 34.0, 52.0]:
		specs.append([Vector3(x, 0, WATER_Z - 1.4), PI])
	for sp in specs:
		var b := solid(Vector3(1.8, 0.5, 0.6), sp[0] + Vector3(0, 0.25, 0), "seat", "Sit down")
		b.set_meta("yaw", sp[1])
		seats.append(b)


# ================= Pedestrians =================

func _pedestrians() -> void:
	var looks := [
		{"model": "casual_female", "recolor": {}, "voice_hz": 230.0, "name": "Sanne", "persona": "student"},
		{"model": "worker_male", "recolor": {}, "voice_hz": 120.0, "name": "Kees", "persona": "nightshift"},
		{"model": "suit_female", "recolor": {}, "voice_hz": 210.0, "name": "Fatima", "persona": "business"},
		{"model": "casual_male", "recolor": {"LightBlue": Color("2e5e3a")}, "voice_hz": 130.0, "name": "Jordy", "persona": "local"},
		{"model": "hoodie_male", "recolor": {"Purple": Color("6b2020")}, "voice_hz": 140.0, "name": "Mo", "persona": "student"},
		{"model": "worker_female", "recolor": {}, "voice_hz": 220.0, "name": "Ilse", "persona": "nightshift"},
	]
	var routes := [
		[Vector3(-64, 0, -8.6), Vector3(-2, 0, -8.6)],
		[Vector3(60, 0, -9.4), Vector3(10, 0, -9.4)],  # behind the bus shelter, in front of the shops
		[Vector3(-60, 0, 9.4), Vector3(-6, 0, 9.4)],  # behind the tram shelter
		[Vector3(64, 0, 8.4), Vector3(45, 0, 8.4)],
		[Vector3(-60, 0, 37.0), Vector3(60, 0, 37.0)],
		[Vector3(CROSS_X + 7.0, 0, 11.0), Vector3(CROSS_X + 7.0, 0, 33.0)],
	]
	for i in looks.size():
		var d: Dictionary = looks[i]
		d["accessory"] = ""
		var p := NPC.new()
		p.name = "Pedestrian%d" % i
		add_child(p)
		p.setup(d)
		p.speed = _rng.randf_range(1.0, 1.35)
		var r: Array = routes[i]
		var start: Vector3 = r[0].lerp(r[1], _rng.randf())
		p.position = start
		pedestrians.append(p)
		_walk_loop(p, r, _rng.randf() < 0.5)


func _police_patrol(place: String, route_list: Array, spots: Array) -> void:
	police = PolicePatrol.new()
	police.name = "Police"
	add_child(police)
	police.setup(self, place, route_list, spots)


func _walk_loop(p: NPC, route: Array, forward: bool) -> void:
	var target: Vector3 = route[1] if forward else route[0]
	var pts: Array[Vector3] = [target]
	p.walk_path(pts)
	p.arrived.connect(func(): _walk_loop(p, route, not forward), CONNECT_ONE_SHOT)


# ================= Invisible walls =================

func _bounds_walls() -> void:
	solid(Vector3(1, 10, 60), Vector3(X_MIN - 0.5, 5, 10))
	solid(Vector3(1, 10, 60), Vector3(X_MAX + 0.5, 5, 10))
	solid(Vector3(160, 10, 1), Vector3(0, 5, -LINE - 0.5))  # behind north sidewalk
	# south building line, open at the side street
	var left_w := (CROSS_X - 5.0 - 4.0) - X_MIN
	solid(Vector3(left_w, 10, 1), Vector3(X_MIN + left_w / 2.0, 5, LINE + 0.5))
	var right_w := X_MAX - (CROSS_X + 9.0)
	solid(Vector3(right_w, 10, 1), Vector3(X_MAX - right_w / 2.0, 5, LINE + 0.5))
	# side street walls up to the quay
	for sx in [CROSS_X - 9.5, CROSS_X + 9.5]:
		solid(Vector3(1, 10, QUAY_Z - LINE), Vector3(sx, 5, (QUAY_Z + LINE) / 2.0))
	# quay row front + river railing
	var ql := (CROSS_X - 9.0) - X_MIN
	solid(Vector3(ql, 10, 1), Vector3(X_MIN + ql / 2.0, 5, QUAY_Z - 0.5))
	var qr := X_MAX - (CROSS_X + 9.0)
	solid(Vector3(qr, 10, 1), Vector3(X_MAX - qr / 2.0, 5, QUAY_Z - 0.5))
	solid(Vector3(160, 4, 1), Vector3(0, 2, WATER_Z + 0.3))
	solid(Vector3(1, 10, WATER_Z - QUAY_Z + 2), Vector3(X_MIN - 0.5, 5, (QUAY_Z + WATER_Z) / 2.0))
	solid(Vector3(1, 10, WATER_Z - QUAY_Z + 2), Vector3(X_MAX + 0.5, 5, (QUAY_Z + WATER_Z) / 2.0))
