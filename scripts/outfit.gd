class_name Outfit
extends RefCounted
## Silhouettes (docs/STAKES_MASTERPROMPT.md K2): clothes and props built from simple shapes on the bones, so every
## rapper reads in silhouette: a long canvas jacket, a puffer, an XL hoodie, chunky sneakers, a crossbody bag...
## A rapper's pieces are in their data block: "fit": [{"piece": "jacket", "color": ..., ...}, ...].
## Bone frames (holder in metres): Torso/Chest/Neck/Head = +X their left, +Y up, +Z forward; arm bones = +Y down the
## arm; Foot = +Y towards the toes, −Z up.

const PIECES := ["jacket", "puffer", "hoodie", "shoes", "boots", "bag", "handbag", "phone", "shades", "gloves", "spikes", "chains"]


static func build(n: NPC, fit: Array) -> void:
	for f in fit:
		var d: Dictionary = f
		match str(d.get("piece", "")):
			"jacket":
				_jacket(n, d)
			"puffer":
				_puffer(n, d)
			"hoodie":
				_hoodie(n, d)
			"shoes":
				_shoes(n, d, false)
			"boots":
				_shoes(n, d, true)
			"bag":
				_bag(n, d)
			"handbag":
				_handbag(n, d)
			"phone":
				_phone(n, d)
			"shades":
				_shades(n, d)
			"gloves":
				_gloves(n, d)
			"spikes":
				_spikes(n, d)
			"chains":
				_chains(n, d)


static func _cloth(c: Color, rough := 0.88) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 3
	return c


static func _ring(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 14
	t.ring_segments = 8
	return t


## Sleeves on both arms: upper and lower arm, `long` = down over the hands (XL hoodie).
static func _sleeves(n: NPC, m: Material, r_up: float, r_low: float, long := false) -> void:
	for side in ["L", "R"]:
		n._part(n._holder("UpperArm." + side), _capsule(r_up, 0.25), Vector3(0, 0.095, 0), m)
		var low_h := 0.34 if long else 0.26
		n._part(n._holder("LowerArm." + side), _capsule(r_low, low_h), Vector3(0, low_h * 0.5 - 0.02, 0), m)


## A jacket: body + sleeves. length "hip" (to the belt) or "long" (over the hips); stripes = racing bands on the
## sleeves and down the front; buttons = a cardigan; collar = a turned-up collar.
static func _jacket(n: NPC, d: Dictionary) -> void:
	var m := _cloth(d.get("color", Color("6b5a3b")))
	var torso := n._holder("Torso")
	var chest := n._holder("Chest")
	var long := str(d.get("length", "hip")) == "long"
	var w := float(d.get("width", 0.4))
	var bot := -0.22 if long else -0.12
	var front := _body(n, m, w, bot)
	var fc := front.x + 0.002
	var ft := front.y + 0.002
	var dark := _cloth(Color(d.get("color", Color("6b5a3b"))).darkened(0.45))
	n._part(torso, n._box(Vector3(0.012, 0.3 - bot, 0.004)), Vector3(0, (0.3 + bot) * 0.5, ft), dark)  # the zip / the opening
	n._part(chest, n._box(Vector3(0.012, 0.2, 0.004)), Vector3(0, 0.06, fc), dark)
	if d.has("collar"):
		var cm := _cloth(d.collar)
		n._part(chest, n._box(Vector3(0.2, 0.06, 0.05)), Vector3(0, 0.2, -0.09), cm)
		for side in [-1.0, 1.0]:
			n._part(chest, n._box(Vector3(0.07, 0.06, 0.16)), Vector3(0.085 * side, 0.2, 0.0), cm, Vector3(0, 0, 12 * side))
	if d.has("stripes"):
		var sm := _cloth(d.stripes, 0.6)
		for side in ["L", "R"]:
			for y in [0.06, 0.13]:
				n._part(n._holder("UpperArm." + side), _ring(0.06, 0.073), Vector3(0, y, 0), sm)
		for x in [-0.05, 0.05]:
			n._part(chest, n._box(Vector3(0.025, 0.2, 0.004)), Vector3(x, 0.06, fc + 0.001), sm)
			n._part(torso, n._box(Vector3(0.025, 0.3 - bot, 0.004)), Vector3(x, (0.3 + bot) * 0.5, ft + 0.001), sm)
	if d.get("buttons", false):
		var bm := _cloth(Color("e9e1cf"), 0.4)
		for i in 5:
			var b := SphereMesh.new()
			b.radius = 0.012
			b.height = 0.024
			n._part(torso, b, Vector3(0.02, 0.24 - i * 0.08, ft + 0.004), bm)


## The body of a jacket or hoodie: a rounded shell over the chest (wide at the shoulders), one over the belly down
## to `bot`, shoulder caps and sleeves.
static func _body(n: NPC, m: Material, w: float, bot: float, long_sleeves := false) -> Vector2:
	var chest := n._holder("Chest")
	var torso := n._holder("Torso")
	var fem := str(n.data.get("model", "")) in Faces.FEMALE  # the bust sits further forward
	var dz := 0.018 if fem else 0.0
	n._part(chest, _prism(0.92), Vector3(0, 0.06, -0.005 + dz), m, Vector3.ZERO, Vector3(w + 0.02, 0.22, 0.265 + dz * 2.2))
	n._part(torso, _prism(1.0), Vector3(0, (0.3 + bot) * 0.5, -0.004 + dz * 0.6), m, Vector3.ZERO, Vector3(w - 0.015, 0.3 - bot, 0.25 + dz * 1.4))
	for side in ["L", "R"]:
		var cap := SphereMesh.new()
		cap.radius = 0.075
		cap.height = 0.15
		cap.radial_segments = 10
		cap.rings = 5
		n._part(n._holder("UpperArm." + side), cap, Vector3(0, 0.02, 0), m)
	_sleeves(n, m, 0.064, 0.056, long_sleeves)
	# where the front surface is (chest, belly): for zips, stripes, buttons and pockets
	return Vector2(-0.005 + dz + (0.265 + dz * 2.2) * 0.5, -0.004 + dz * 0.6 + (0.25 + dz * 1.4) * 0.5)


## A rounded prism (12 sides), 1×1×1, narrower at the bottom by `taper`. Scaled per use.
static func _prism(taper: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5 * taper
	c.height = 1.0
	c.radial_segments = 12
	c.rings = 1
	return c


## A puffer: fat rings stacked up the body, a ring collar and puffy sleeves.
static func _puffer(n: NPC, d: Dictionary) -> void:
	var m := _cloth(d.get("color", Color("141419")), 0.55)
	var torso := n._holder("Torso")
	var chest := n._holder("Chest")
	for y in [-0.08, 0.04, 0.155]:
		n._part(torso, _ring(0.1, 0.25), Vector3(0, y, 0.0), m, Vector3.ZERO, Vector3(1, 1.1, 0.78))
	n._part(chest, _ring(0.11, 0.25), Vector3(0, 0.05, -0.005), m, Vector3.ZERO, Vector3(1, 1.15, 0.8))
	n._part(chest, _ring(0.06, 0.13), Vector3(0, 0.15, -0.01), m, Vector3.ZERO, Vector3(1, 1.4, 1))  # collar
	_sleeves(n, m, 0.078, 0.07)
	for side in ["L", "R"]:
		n._part(n._holder("LowerArm." + side), _ring(0.06, 0.09), Vector3(0, 0.13, 0), m)


## An XL hoodie: long sleeves over the hands, a front pocket and the hood bunched up behind the neck.
static func _hoodie(n: NPC, d: Dictionary) -> void:
	var m := _cloth(d.get("color", Color("1e1c26")))
	var torso := n._holder("Torso")
	var chest := n._holder("Chest")
	var front := _body(n, m, 0.42, -0.16, true)
	n._part(torso, n._box(Vector3(0.2, 0.1, 0.02)), Vector3(0, -0.04, front.y), _cloth(Color(d.get("color", Color("1e1c26"))).lightened(0.08)))
	var hood := SphereMesh.new()
	hood.radius = 0.12
	hood.height = 0.16
	hood.radial_segments = 10
	hood.rings = 5
	n._part(chest, hood, Vector3(0, 0.19, -0.1), m, Vector3.ZERO, Vector3(1.15, 1, 0.8))
	var cord := _cloth(Color("e8e4ee"), 0.6)
	for x in [-0.035, 0.035]:
		n._part(chest, n._box(Vector3(0.008, 0.1, 0.008)), Vector3(x, 0.1, front.x + 0.005), cord)


## Chunky sneakers (or work boots) over the feet.
static func _shoes(n: NPC, d: Dictionary, boots: bool) -> void:
	var up := _cloth(d.get("color", Color("f2f0ea")), 0.7)
	var sole := _cloth(d.get("sole", Color("f8f8f4") if not boots else Color("3a2a1c")), 0.8)
	var s := float(d.get("size", 1.0))
	for side in ["L", "R"]:
		var foot := n._holder("Foot." + side)
		var h := 0.12 if boots else 0.085
		n._part(foot, n._box(Vector3(0.115 * s, 0.24 * s, h)), Vector3(0, 0.06, -0.004 - h * 0.5), up)
		n._part(foot, n._box(Vector3(0.122 * s, 0.245 * s, 0.03)), Vector3(0, 0.06, 0.004), sole)
		if d.has("accent"):
			n._part(foot, n._box(Vector3(0.124 * s, 0.1, 0.03)), Vector3(0, 0.0, -0.05), _cloth(d.accent, 0.6))


## A crossbody bag: a strap across the chest and a pouch on the hip.
static func _bag(n: NPC, d: Dictionary) -> void:
	var m := _cloth(d.get("color", Color("121215")), 0.6)
	var chest := n._holder("Chest")
	n._part(chest, n._box(Vector3(0.035, 0.42, 0.012)), Vector3(0.0, -0.02, 0.152), m, Vector3(0, 0, 38))
	n._part(chest, n._box(Vector3(0.035, 0.2, 0.012)), Vector3(0.0, 0.0, -0.152), m, Vector3(0, 0, -38))
	var torso := n._holder("Torso")
	n._part(torso, n._box(Vector3(0.17, 0.1, 0.065)), Vector3(-0.12, -0.04, 0.16), m)
	n._part(torso, n._box(Vector3(0.12, 0.012, 0.004)), Vector3(-0.12, -0.02, 0.194), _cloth(Color("9a9aa4"), 0.3))


## A handbag hanging from the left forearm.
static func _handbag(n: NPC, d: Dictionary) -> void:
	var m := _cloth(d.get("color", Color("5a3b2e")), 0.5)
	var arm := n._holder("LowerArm.L")
	n._part(arm, n._box(Vector3(0.07, 0.14, 0.19)), Vector3(0.0, 0.1, 0.0), m)
	n._part(arm, _ring(0.05, 0.062), Vector3(0, 0.03, 0.0), m, Vector3(90, 0, 0))


## A phone in the left hand, screen lit.
static func _phone(n: NPC, _d: Dictionary) -> void:
	var hand := n._holder("Wrist.L")
	n._part(hand, n._box(Vector3(0.075, 0.15, 0.012)), Vector3(0, 0.1, 0.035), n._mat(Color("101014"), 0.3))
	n._part(hand, n._box(Vector3(0.065, 0.13, 0.002)), Vector3(0, 0.1, 0.0425), n._glow(Color("8fb6ff")))


## Sunglasses: black wraparounds (or gold rims with a tint).
static func _shades(n: NPC, d: Dictionary) -> void:
	var head := n._holder("Head")
	var frame := n._mat(d.get("frame", Color("0c0c0f")), 0.25, 0.4 if d.has("frame") else 0.0)
	var lens := n._mat(d.get("lens", Color("08080c")), 0.08, 0.6)
	for side in [-1.0, 1.0]:
		n._part(head, n._box(Vector3(0.068, 0.04, 0.012)), Vector3(0.039 * side, 0.098, 0.122), lens, Vector3(0, -8 * side, 0))
		n._part(head, n._box(Vector3(0.006, 0.012, 0.11)), Vector3(0.088 * side, 0.104, 0.07), frame)
	n._part(head, n._box(Vector3(0.17, 0.01, 0.014)), Vector3(0, 0.12, 0.122), frame)


static func _gloves(n: NPC, d: Dictionary) -> void:
	var m := _cloth(d.get("color", Color("0e0e11")), 0.7)
	for side in ["L", "R"]:
		n._part(n._holder("Wrist." + side), n._box(Vector3(0.095, 0.12, 0.05)), Vector3(0, 0.055, 0.0), m)


## A spiked choker.
static func _spikes(n: NPC, d: Dictionary) -> void:
	var neck := n._holder("Neck")
	var m := n._mat(Color("16151b"), 0.5)
	var metal := n._mat(d.get("color", Color("d8dde6")), 0.2, 0.85)
	n._part(neck, _ring(0.05, 0.068), Vector3(0, 0.04, 0.005), m, Vector3.ZERO, Vector3(1, 1, 0.95))
	for i in 7:
		var a := deg_to_rad(-70.0 + i * 23.0)
		var c := n._cyl(0.012, 0.035, 0.0)
		n._part(neck, c, Vector3(sin(a) * 0.072, 0.04, cos(a) * 0.07), metal, Vector3(90, rad_to_deg(a), 0))


## Chains hanging from the belt, on their right.
static func _chains(n: NPC, d: Dictionary) -> void:
	var torso := n._holder("Torso")
	var metal := n._mat(d.get("color", Color("d8dde6")), 0.2, 0.85)
	for i in 2:
		var t := _ring(0.085 + i * 0.03, 0.093 + i * 0.03)
		n._part(torso, t, Vector3(-0.13, -0.14 - i * 0.02, 0.05), metal, Vector3(0, 0, 90), Vector3(1, 1, 0.55))
