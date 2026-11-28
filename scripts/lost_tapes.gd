class_name LostTapes
extends RefCounted
## Twelve lost cassette tapes hidden around the city: in corners, behind dumpsters, at the ends of quays.
## Each one pays a little and tells a bit of the city's music history. All twelve: the Dusty drum kit for free
## (or cash if you already own it). Found ones are saved in GameState.records.tapes.

const SPOTS := [
	{"id": "zk_alley", "area": "zuidkade", "pos": Vector3(12.4, 0.0, 18.0), "name": "Side Street Sessions '94"},
	{"id": "zk_quay_w", "area": "zuidkade", "pos": Vector3(-67.4, 0.0, 38.4), "name": "Maas Dust vol. 1"},
	{"id": "zk_east", "area": "zuidkade", "pos": Vector3(68.4, 0.0, -9.2), "name": "Kade 17 Demo (unlabeled)"},
	{"id": "zk_cafe", "area": "zuidkade", "pos": Vector3(-3.5, 0.0, 34.6), "name": "Terrace Tapes"},
	{"id": "cs_plaza", "area": "centraal", "pos": Vector3(-54.4, 0.0, -22.0), "name": "Night Train Dubs"},
	{"id": "cs_hall", "area": "centraal", "pos": Vector3(30.0, 0.0, -23.2), "name": "Platform 4 Freestyle"},
	{"id": "cs_east", "area": "centraal", "pos": Vector3(54.4, 0.0, 9.2), "name": "Taxi Rank Riddims"},
	{"id": "mk_west", "area": "markt", "pos": Vector3(-54.4, 0.0, -9.2), "name": "Market Day Breaks"},
	{"id": "mk_stall", "area": "markt", "pos": Vector3(22.0, 0.0, -8.1), "name": "Under The Stall"},
	{"id": "mk_east", "area": "markt", "pos": Vector3(54.4, 0.0, 9.2), "name": "Kapsalon Soul"},
	{"id": "hv_quay", "area": "haven", "pos": Vector3(-54.4, 0.0, 15.0), "name": "Harbour Lights (B-side)"},
	{"id": "hv_club", "area": "haven", "pos": Vector3(40.0, 0.0, -9.2), "name": "De Kraan Live, 1999"},
]
const MONEY := 10
const SET_MONEY := 100
const SET_REP := 3

## Spot id -> StaticBody3D (the pick-up), for tests and for hiding found tapes.
static var bodies := {}


static func spot(id: String) -> Dictionary:
	for s in SPOTS:
		if s.id == id:
			return s
	return {}


static func found(gs: GameState) -> Array:
	return gs.records.get("tapes", [])


## Place the tapes of one area in its builder (skipping the ones you already found).
static func build(b: RoomBuilder, area: String, gs: GameState) -> void:
	var shell := b.mat(Color("16161a"), 0.35, "")
	for s in SPOTS:
		if s.area != area or s.id in found(gs):
			continue
		var body := StaticBody3D.new()
		body.position = s.pos
		body.rotation.y = float(hash(s.id) % 360) * PI / 180.0
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.36, 0.14, 0.3)
		col.shape = shape
		col.position.y = 0.07
		body.add_child(col)
		body.set_meta("interact", "tape")
		body.set_meta("label", "Lost tape")
		body.set_meta("tape", s.id)
		b.add_child(body)
		# the cassette: dark shell, glowing orange label, two reels
		b.part(body, b.box(Vector3(0.2, 0.03, 0.13)), Vector3(0, 0.13, 0), shell)
		b.part(body, b.box(Vector3(0.15, 0.004, 0.06)), Vector3(0, 0.147, -0.01), b.glow(Color("ff9a3d"), 1.6))
		for rx in [-0.045, 0.045]:
			b.part(body, b.cyl(0.018, 0.006), Vector3(rx, 0.15, 0.03), b.glow(Color("fff1d6"), 0.8))
		bodies[s.id] = body


## Pick one up. Returns {name, count, total, money, set_done, kit}.
static func collect(gs: GameState, id: String) -> Dictionary:
	var s := spot(id)
	var list := found(gs)
	if s.is_empty() or id in list:
		return {}
	list.append(id)
	gs.records.tapes = list
	var money := MONEY
	var res := {"name": s.name, "count": list.size(), "total": SPOTS.size(), "set_done": false, "kit": false}
	if list.size() == SPOTS.size():
		res.set_done = true
		if not "kit_dusty" in gs.upgrades:
			gs.upgrades.append("kit_dusty")
			res.kit = true
		else:
			money += SET_MONEY
		gs.reputation += SET_REP
	res.money = money
	gs.add_xp(10)
	gs.add(money, 0, 0)
	gs.track("tape")
	var body: Node3D = bodies.get(id, null)
	if body and is_instance_valid(body):
		body.queue_free()
	bodies.erase(id)
	return res
