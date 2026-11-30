class_name PolicePatrol
extends Node3D
## Police on foot in one place (a child of its CityBuilder, so positions are in that builder's space).
## Duos walk their routes on the roster's clock, look at what you do, stop you, chase you if you run,
## and check other people on the street too (docs/CITY_LIFE_MASTERPROMPT.md §6). Rules live in Police.
##
## patrol → (heat ≥ stop_at) hail: "Hey, you!" → they walk up → stop (main shows the menu) → resolve()
##            hail / stop → you run → chase → caught (arrest) or lost (search, then patrol again)

signal stop_reached(officer: NPC, reasons: Array)
signal caught(reasons: Array)
signal escaped
signal noticed(text: String)

const LOOKS := [
	{"model": "business_male", "recolor": {"Suit": Color("17213b"), "Tie": Color("17213b"), "White": Color("a9bfe0")}, "voice_hz": 128.0},
	{"model": "suit_female", "recolor": {"Black": Color("17213b"), "White": Color("a9bfe0")}, "voice_hz": 205.0},
]
const POOL := 4  # two duos at most per place
const WALK := 1.2
const HURRY := 2.1

var builder: CityBuilder
var place := ""
var main: Node  # main.gd: player, game, transit
var routes: Array = []  # per duo: a polyline [Vector3] walked back and forth
var hotspots: Array = []  # where a duo stops for a look around
var officers: Array[NPC] = []
var duos: Array = []  # {a, b, route, i, dir, mode: walk|pause|check, pause, ped, phase, t}
var heat := 0.0  # how suspicious they are of you here (0..100)
var reasons: Array = []  # what they saw you do (Police.OFFENSES / CONTINUOUS keys)
var state := "patrol"  # patrol | hail | stop | chase | search
var lead: NPC  # the officer who is dealing with you
var seen := false
var lost_t := 0.0
var last_seen := Vector3.ZERO
var search_t := 0.0
var enabled := true
var _sense_t := 0.0
var _still_t := 0.0
var _bump_t := 0.0
var _shout_t := 0.0
var _check_t := 10.0
var _hail_min := 99.0
var _left_at := -1.0
var _sphere := SphereShape3D.new()


func setup(b: CityBuilder, place_id: String, route_list: Array, spots: Array) -> void:
	builder = b
	place = place_id
	routes = route_list
	hotspots = spots
	_sphere.radius = 0.3
	for i in POOL:
		var n := NPC.new()
		n.name = "Officer%d" % i
		add_child(n)
		var d: Dictionary = (LOOKS[i % LOOKS.size()] as Dictionary).duplicate(true)
		d["accessory"] = "politie"
		d["name"] = "Officer " + str(Police.NAMES[(i + absi(hash(place_id))) % Police.NAMES.size()])
		d["persona"] = "police"
		d["interact"] = "officer"
		n.setup(d)
		n.speed = 0.0
		_show(n, false)
		officers.append(n)


# ================= Roster =================

## Who's on duty here right now (every game minute and when you arrive).
func roster(now: float) -> void:
	var want := mini(Police.duos(place, now), mini(routes.size(), POOL / 2))
	if state != "patrol" and state != "search":
		want = maxi(want, duos.size())  # nobody walks off in the middle of dealing with you
	while duos.size() > want:
		var d: Dictionary = duos.pop_back()
		_show(d.a, false)
		_show(d.b, false)
	while duos.size() < want:
		var k := duos.size()
		var d := {"a": officers[k * 2], "b": officers[k * 2 + 1], "route": routes[k], "i": 0, "dir": 1, "mode": "walk", "pause": 0.0, "ped": null, "phase": "", "t": 0.0}
		_place_on_route(d)
		_show(d.a, true)
		_show(d.b, true)
		duos.append(d)
	var dark := Police.hour(now) >= 19 or Police.hour(now) < 7
	for o in officers:
		(o.get_meta("flashlight") as SpotLight3D).visible = dark


func active() -> Array[NPC]:
	var out: Array[NPC] = []
	for d in duos:
		out.append(d.a)
		out.append(d.b)
	return out


func _show(n: NPC, on: bool) -> void:
	n.visible = on
	n.body.collision_layer = 1 if on else 0


func _place_on_route(d: Dictionary) -> void:
	var r: Array = d.route
	var seg := randi() % maxi(r.size() - 1, 1)
	var p: Vector3 = (r[seg] as Vector3).lerp(r[mini(seg + 1, r.size() - 1)], randf())
	(d.a as NPC).position = p
	(d.b as NPC).position = p + Vector3(0.9, 0, -0.3)
	d.i = mini(seg + 1, r.size() - 1)
	d.dir = 1
	d.mode = "walk"


## You walked in (from the metro, a tram, home): they're on their rounds; the heat cooled while you were gone.
func on_enter(now: float) -> void:
	if _left_at >= 0.0:
		heat = maxf(heat - 2.0 * (now - _left_at), 0.0)
	_left_at = -1.0
	state = "patrol"
	lead = null
	roster(now)


## You left this place. Halfway through a chase that counts as getting away.
func on_leave(now: float) -> void:
	_left_at = now
	if state == "hail" or state == "chase":
		_escape()
	state = "patrol"


# ================= Per frame =================

func _process(delta: float) -> void:
	if not enabled or main == null or duos.is_empty():
		return
	var now: float = main.game.now()
	var md := Police.mood(now)
	_bump_t -= delta
	_sense_t -= delta
	if _sense_t <= 0.0:
		_sense_t = 0.2
		_sense(0.2, now, md)
	match state:
		"patrol", "search":
			_patrol(delta, now, md)
			if state == "search":
				search_t -= delta
				if search_t <= 0.0:
					state = "patrol"
		"hail":
			_hail_update(delta, md)
		"stop":
			for o in active():
				o.face(main.player.global_position)
				o.play("idle")
		"chase":
			_chase(delta, md)


## Do they see you, and what are you doing while they look?
func _sense(dt: float, now: float, md: Dictionary) -> void:
	var p = main.player
	if p == null:
		return
	# seated in a vehicle / on a bench, or inside a shop or the studio app: they don't watch you
	var away: bool = main.transit.is_riding() or str(p.pose) != "" or main.city_ui.visible or main.loopr.visible
	seen = false if away else sees_player(md)
	if not seen:
		if state == "patrol":
			heat = maxf(heat - 3.0 * dt, 0.0)
		_still_t = 0.0
		return
	last_seen = to_local(p.global_position)
	var gs: GameState = main.game
	var mult: float = float(md.gain) * (1.0 + clampf(float(gs.street_cred), 0.0, 100.0) / 100.0)
	var pp := to_local(p.global_position)
	var near := _nearest(p.global_position)
	var near_d := near.position.distance_to(pp) if near else 99.0
	var moving: bool = Vector2(p.velocity.x, p.velocity.z).length() > 0.4
	var add := 0.0
	if p.riding and Vitals.drunk_level(gs) > 0.3:
		_note("drunk_step")
		heat = 100.0
	if p.sprinting and moving:
		add += _cont("sprint", dt)
	if Vitals.drunk_level(gs) > 0.3:
		add += _cont("drunk", dt)
	if Vitals.has(gs, "high"):
		add += _cont("high", dt)
	if p.posture == 2:
		add += _cont("prone", dt)
	if p.posture == 1 and near and near_d < 3.0:
		var fwd := Vector3(sin(near.rotation.y), 0, cos(near.rotation.y))
		if fwd.dot((pp - near.position).normalized()) < -0.3:
			add += _cont("sneak", dt)
	var h := Police.hour(now)
	if h >= 1 and h < 6 and not moving and near_d < 6.0:
		_still_t += dt
		if _still_t > 5.0:
			add += _cont("loiter", dt)
	else:
		_still_t = 0.0
	if near and near_d < 0.85 and moving and _bump_t <= 0.0:
		_bump_t = 5.0
		near.face(p.global_position)
		near.say("Hé! Watch it.", 2.0)
		_note("bump")
		add += float(Police.OFFENSES.bump.heat)
	heat = clampf(heat + add * mult, 0.0, 100.0)
	if (state == "patrol" or state == "search") and heat >= float(md.stop_at):
		_start_hail(now)


func _cont(kind: String, dt: float) -> float:
	_note(kind)
	return float(Police.CONTINUOUS[kind].rate) * dt


func _note(kind: String) -> void:
	if not kind in reasons:
		reasons.append(kind)


## Line of sight from any officer's eyes to yours: within range, in front of them (all round once they're
## onto you), and nothing solid in between. Walls, cars, trams and people block the view.
func sees_player(md: Dictionary) -> bool:
	var p = main.player
	var space := get_world_3d().direct_space_state
	var eye: Vector3 = p.camera.global_position
	var ex := _excludes()
	for o in active():
		var oe := o.global_position + Vector3(0, 1.6, 0)
		var to := eye - oe
		var d := to.length()
		if d > float(md.sight):
			continue
		if state == "patrol" and d > 2.0:
			var fwd := Vector3(sin(o.global_rotation.y), 0, cos(o.global_rotation.y))
			if fwd.dot(Vector3(to.x, 0, to.z).normalized()) < 0.5:
				continue  # behind them (120° view)
		var q := PhysicsRayQueryParameters3D.create(oe, eye)
		q.exclude = ex
		if space.intersect_ray(q).is_empty():
			return true
	return false


func _excludes() -> Array[RID]:
	var ex: Array[RID] = [main.player.get_rid()]
	for o in officers:
		ex.append(o.body.get_rid())
	return ex


## Something you did once (main.report_offense): only counts if they see it, or hear it (a car alarm).
func report(kind: String, where: Vector3) -> void:
	if not enabled or duos.is_empty() or main == null or not Police.OFFENSES.has(kind):
		return
	var o: Dictionary = Police.OFFENSES[kind]
	var now: float = main.game.now()
	var md := Police.mood(now)
	var heard := false
	if o.has("hear"):
		for n in active():
			if n.global_position.distance_to(where) < float(o.hear):
				heard = true
	var saw := sees_player(md)
	if not saw and not heard:
		return
	heat = minf(heat + Police.gain(float(o.heat), now, main.game.street_cred), 100.0)
	_note(kind)
	var n := _nearest(where)
	if n:
		n.face(where)
	if (state == "patrol" or state == "search") and heat >= float(md.stop_at):
		_start_hail(now)
	elif state == "patrol" or state == "search":
		if n:
			n.say("Hey! What was that?" if saw else "Did you hear that? Let's take a look.", 2.5)
		last_seen = to_local(where)
		state = "search"  # they come and have a look (their speech bubble says so; no toast over yours)
		search_t = 15.0


# ================= Walking the beat =================

func _patrol(delta: float, now: float, md: Dictionary) -> void:
	_check_t -= delta
	for d in duos:
		match str(d.mode):
			"walk":
				var tgt: Vector3 = last_seen if state == "search" else d.route[d.i]
				if _walk_duo(d, tgt, HURRY if state == "search" else WALK, delta):
					if state == "search":
						d.mode = "pause"
						d.pause = 3.0
					else:
						var here: Vector3 = d.route[d.i]
						_advance(d)
						for h in hotspots:
							if (h as Vector3).distance_to(here) < 3.0:
								d.mode = "pause"
								d.pause = randf_range(4.0, 8.0)
			"pause":
				d.pause = float(d.pause) - delta
				(d.a as NPC).play("idle")
				(d.b as NPC).play("idle")
				if randf() < delta * 0.5:
					(d.a as NPC).rotation.y += randf_range(-1.2, 1.2)  # look around
				if float(d.pause) <= 0.0:
					d.mode = "walk"
			"check":
				_check_update(d, delta, now)
	if _check_t <= 0.0 and state == "patrol":
		_check_t = randf_range(14.0, 24.0)
		if randf() < float(md.checks):
			start_check(duos[randi() % duos.size()], now)


func _advance(d: Dictionary) -> void:
	var r: Array = d.route
	var nxt: int = int(d.i) + int(d.dir)
	if nxt < 0 or nxt >= r.size():
		d.dir = -int(d.dir)
		nxt = int(d.i) + int(d.dir)
	d.i = clampi(nxt, 0, r.size() - 1)


## Move the duo: A walks to `tgt`, B keeps to A's right, a step behind. True when A is there.
func _walk_duo(d: Dictionary, tgt: Vector3, speed: float, delta: float) -> bool:
	var a: NPC = d.a
	var b: NPC = d.b
	var arrived := _step(a, tgt, speed, delta)
	var fwd := Vector3(sin(a.rotation.y), 0, cos(a.rotation.y))
	var right := Vector3(fwd.z, 0, -fwd.x)
	var slot := a.position - right * 0.9 - fwd * 0.25
	_step(b, slot, speed * (1.35 if b.position.distance_to(slot) > 0.6 else 1.0), delta)
	if b.position.distance_to(slot) < 0.2:
		b.rotation.y = a.rotation.y
	return arrived


## One step for one officer (no physics: the beat is on open sidewalks). True when there.
func _step(n: NPC, tgt: Vector3, speed: float, delta: float) -> bool:
	var to := tgt - n.position
	to.y = 0.0
	if to.length() < 0.15:
		n.play("idle")
		return true
	var dir := to.normalized()
	n.position += dir * minf(speed * delta, to.length())
	n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), clampf(8.0 * delta, 0.0, 1.0))
	n.play("run" if speed > 3.0 else "walk")
	return false


## Running after someone: same step, but they steer around walls, cars and people.
func _run(n: NPC, tgt: Vector3, speed: float, delta: float) -> void:
	var to := tgt - n.position
	to.y = 0.0
	if to.length() < 0.3:
		return
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _sphere
	q.exclude = _excludes()
	var base := to.normalized()
	for ang in [0.0, 0.8, -0.8, 1.55, -1.55]:
		var dir := base.rotated(Vector3.UP, ang)
		var step := dir * minf(speed * delta, to.length())
		q.transform = Transform3D(Basis(), global_transform * (n.position + Vector3(0, 0.9, 0)))
		q.motion = global_basis * step
		var r := space.cast_motion(q)
		if r.is_empty() or r[0] >= 0.99:
			n.position += step
			n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), clampf(10.0 * delta, 0.0, 1.0))
			n.play("run")
			return
	n.play("idle")


# ================= Checking other people =================

## The duo walks up to someone on the street and checks them (more often, and harsher, late at night).
func start_check(d: Dictionary, now: float) -> bool:
	if d.mode == "check":
		return false
	var people: Array = builder.pedestrians.duplicate()
	people.append_array(builder.commuters)
	var best: NPC = null
	for p: NPC in people:
		if p.visible and not p.is_busy() and p.position.distance_to((d.a as NPC).position) < 16.0:
			if best == null or p.position.distance_to((d.a as NPC).position) < best.position.distance_to((d.a as NPC).position):
				best = p
	if best == null:
		return false
	d.mode = "check"
	d.ped = best
	d.phase = "go"
	d.t = 0.0
	d.now = now
	best.pause_route(14.0)
	return true


func _check_update(d: Dictionary, delta: float, now: float) -> void:
	var a: NPC = d.a
	var ped: NPC = d.ped
	if ped == null or not is_instance_valid(ped) or not ped.visible:
		d.mode = "walk"
		return
	match str(d.phase):
		"go":
			var away := a.position - ped.position
			away.y = 0.0
			var tgt := ped.position + (away.normalized() if away.length() > 0.01 else Vector3(0, 0, 1)) * 1.3
			if _walk_duo(d, tgt, HURRY, delta):
				d.phase = "talk"
				d.t = 0.0
				ped.pause_route(10.0)
				ped.face(a.global_position)
				a.face(ped.global_position)
				(d.b as NPC).face(ped.global_position)
				var smoker: bool = str(ped.data.get("persona", "")) == "smoker"
				a.say(Police.pick(Police.LINES.move_along) if smoker and Police.mood_at(now) != "calm" else Police.line("check", now), 3.5)
		"talk":
			d.t = float(d.t) + delta
			if float(d.t) > 2.8 and float(d.t) - delta <= 2.8:
				var persona := str(ped.data.get("persona", "local"))
				var pool: Array = Police.LINES.check_reply.get(persona, Police.LINES.check_reply.local)
				if Police.mood_at(now) == "hard" and randf() < 0.5:
					pool = Police.LINES.check_reply.hard
				ped.say(Police.pick(pool), 3.0)
			if float(d.t) > 6.0 and float(d.t) - delta <= 6.0:
				a.say("Alright. Have a good night." if Police.mood_at(now) == "calm" else "Go on. And stay out of trouble.", 2.5)
			if float(d.t) > 8.5:
				d.mode = "walk"
				d.ped = null


# ================= Dealing with you =================

func _start_hail(now: float) -> void:
	state = "hail"
	lead = _nearest(main.player.global_position)
	if lead == null:
		state = "patrol"
		return
	_hail_min = 99.0
	for d in duos:
		if d.mode == "check":
			d.mode = "walk"
			d.ped = null
	lead.face(main.player.global_position)
	lead.say(Police.line("hail", now), 3.0)
	for o in active():
		o.set_mood("annoyed" if Police.mood_at(now) == "calm" else "angry", 12.0)
	noticed.emit("The police want a word.")


func _hail_update(delta: float, md: Dictionary) -> void:
	var pp := to_local(main.player.global_position)
	var d := Vector2(lead.position.x - pp.x, lead.position.z - pp.z).length()
	_hail_min = minf(_hail_min, d)
	if d < 1.7:
		state = "stop"
		for o in active():
			o.face(main.player.global_position)
		stop_reached.emit(lead, reasons.duplicate())
		return
	if d > 11.0 or (main.player.sprinting and d > _hail_min + 4.0):
		start_chase()
		return
	_run(lead, pp, HURRY, delta)
	for o in active():
		if o != lead:
			_run(o, lead.position - (pp - lead.position).normalized() * 1.2, HURRY * 1.1, delta)
	if not seen and lost_t >= 0.0:
		lost_t += delta
		if lost_t > float(md.lose):
			_escape()
	else:
		lost_t = 0.0


## main.gd tells us how the stop went: "done" (checked, fined or warned), "walk" (they let you go), "run".
func resolve(result: String) -> void:
	match result:
		"done":
			heat = 0.0
			reasons.clear()
			state = "patrol"
			for o in active():
				o.set_mood("")
		"walk":
			heat = minf(heat, float(Police.mood(main.game.now()).stop_at) * 0.7)
			state = "patrol"
		"run":
			start_chase()
	for d in duos:
		d.mode = "pause"
		d.pause = 2.5


func start_chase() -> void:
	state = "chase"
	lost_t = 0.0
	_shout_t = 3.0
	if lead == null:
		lead = _nearest(main.player.global_position)
	_note("run")
	for o in active():
		o.set_mood("angry", 30.0)
	if lead:
		lead.say(Police.pick(Police.LINES.chase), 2.5)
	noticed.emit("RUN. Break their line of sight.")


func _chase(delta: float, md: Dictionary) -> void:
	if main.transit.is_riding():
		_escape()  # the doors closed in their faces
		return
	var pp := to_local(main.player.global_position)
	lost_t = 0.0 if seen else lost_t + delta
	_shout_t -= delta
	if _shout_t <= 0.0 and seen and lead:
		_shout_t = 3.0
		lead.say(Police.pick(Police.LINES.chase), 2.0)
	var target := pp if seen else last_seen
	var i := 0
	for o in active():
		_run(o, target + Vector3(0.6 * (i % 2) - 0.3, 0, 0), float(md.run), delta)
		i += 1
		if seen and Vector2(o.position.x - pp.x, o.position.z - pp.z).length() < 1.2:
			state = "stop"
			caught.emit(reasons.duplicate())
			return
	var nd := 99.0
	for o in active():
		nd = minf(nd, o.position.distance_to(pp))
	if lost_t >= float(md.lose) and nd > 10.0:
		_escape()


func _escape() -> void:
	state = "search"
	search_t = 20.0
	heat = float(Police.mood(main.game.now()).stop_at) * 0.8  # they know your face for a while
	if lead:
		lead.say(Police.pick(Police.LINES.lost), 2.5)
	for o in active():
		o.set_mood("annoyed", 8.0)
	lead = null
	escaped.emit()


## After an arrest (or when the night is over): forget about you here.
func reset() -> void:
	heat = 0.0
	reasons.clear()
	state = "patrol"
	lead = null


func _nearest(where: Vector3) -> NPC:
	var best: NPC = null
	for o in active():
		if best == null or o.global_position.distance_to(where) < best.global_position.distance_to(where):
			best = o
	return best
