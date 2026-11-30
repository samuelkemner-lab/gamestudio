class_name Session
extends Node
## One studio session: rapper arrives → you cook a beat → record takes → rating → payout.
## LOOPR 3 F3: a take is recorded in LOOPR on the Vocal track (count-in, then the song plays under it), judged per
## bar against the beat under it, and kept: retakes over the same bars join that clip and you comp them.

signal state_changed(state: int)
signal take_judged(result: Dictionary)
signal finished(summary: Dictionary)

enum State { IDLE, ARRIVING, WAITING, RECORDING, REVIEW, LEAVING }

const DOOR := Vector3(-1.2, 0, 2.2)
const PATH_IN: Array[Vector3] = [Vector3(-0.9, 0, 1.4), Vector3(0.25, 0, 0.55), Vector3(0.95, 0, -0.45), Vector3(1.45, 0, -1.12)]
const MIC := Vector3(1.4, 0, -2.2)

var state := State.IDLE
var rapper := {}
var npc: NPC
var takes_left := 0
var takes_done := 0
var best := {}  # the composite of the active take clip (what FINISH releases)
var last := {}  # the take you just recorded
var active_clip := -1  # the take clip you just recorded into (Takes tab)
var clips: Array = []  # every take clip of this session (a verse and a hook = two clips)
var facets_last := {}  # what the last take checked {facet_id: passed} (✓ / ✗ in the brief)
var easy_mode := true
var hype := 0  # bonus points on the next take (you hyped the rapper up)
var drink_given := false
var hot := false  # booked by answering their call: +15% pay

var _world: Node3D
var _seq: Sequencer
var _gs: GameState
var _wait_timer := 0.0
var _waits := 0  # "wait" lines since they got here or since the last take: two = they're getting annoyed


func setup(world: Node3D, seq: Sequencer, gs: GameState) -> void:
	_world = world
	_seq = seq
	_gs = gs
	_seq.take_done.connect(_on_take_done)
	_seq.take_aborted.connect(_on_take_aborted)


func is_active() -> bool:
	return state != State.IDLE


func can_book(r: Dictionary) -> bool:
	return state == State.IDLE and unlocked(r) and not r.id in _gs.booked_today and not Rival.is_gone(_gs, str(r.id))


func unlocked(r: Dictionary) -> bool:
	return _gs.street_cred >= int(r.get("min_cred", 0)) and _gs.reputation >= int(r.get("min_rep", 0))


func book(r: Dictionary) -> void:
	if not can_book(r):
		return
	rapper = r
	hot = false
	_gs.booked_today.append(r.id)
	takes_left = int(r.patience)
	if int(_gs.buffs.get("chill", 0)) > 0:
		takes_left += 1  # a chill studio: one extra take before they lose it
		_gs.buffs.chill = 0
	if int(_gs.room_stats().vibe) >= 12:
		takes_left += 1  # the room feels like a real studio: they're more patient
	takes_left += Bond.extra_takes(_gs, r.id)  # they trust you: more patience
	takes_done = 0
	hype = 0
	drink_given = false
	best = {}
	last = {}
	active_clip = -1
	clips = []
	facets_last = {}
	Taste.on_book(_gs, r, easy_mode)
	npc = NPC.new()
	npc.name = "Rapper"
	_world.add_child(npc)
	npc.setup(r)
	npc.voice.bus = "Vocal"
	npc.global_position = DOOR
	npc.walk_path(PATH_IN)
	npc.arrived.connect(_on_arrived, CONNECT_ONE_SHOT)
	_set_state(State.ARRIVING)


## What they say about the beat. The exact taste is in the chips under it (Taste.brief), learned by doing.
func brief() -> String:
	if rapper.is_empty():
		return ""
	return str(rapper.vibe)


## Can a take start now? (rapper in the booth, patience left, Vocal track armed, not already recording)
func can_record() -> bool:
	return (state == State.WAITING or state == State.REVIEW) and takes_left > 0 and bool(_seq.project.track_of_type("vocal").get("arm", true))


func record_take() -> bool:
	if not can_record():
		return false
	var rng := _seq.take_range()
	_fill_empty_range(int(rng.start_bar), int(rng.bars))
	takes_left -= 1
	takes_done += 1
	var seed := hash("%s:%d:%d:%d" % [rapper.id, _gs.day, takes_done, int(rng.start_bar)])
	var take := Takes.make(_seq, rapper, int(rng.start_bar), int(rng.bars), seed, _gs.upgrades, hype)
	hype = 0
	npc.face(MIC)
	npc.say(rapper.lines.recording, 2.5)
	npc.set_rapping(true)
	_set_state(State.RECORDING)
	_seq.start_take(int(rng.start_bar), int(rng.bars), take)
	return true


## A first take on an empty stretch of the timeline: put the clip you're working on under it, so what you
## heard in LOOP is what the rapper hears (and what gets judged). One undo step.
func _fill_empty_range(start_bar: int, bars: int) -> void:
	var p := _seq.project
	var a := start_bar * DawProject.TPB
	var e := a + bars * DawProject.TPB
	for t in p.tracks:
		if t.type in DawProject.AUDIO_TYPES:
			continue
		for r in t.regions:
			if int(r.start) < e and DawProject.end_of(r) > a:
				return
	var cur := _seq.current_pattern
	_seq.edit(func():
		for t in p.tracks:
			if not (t.type in DawProject.AUDIO_TYPES) and not DawProject.layer_empty(_seq.patterns[cur], str(t.type)):
				p.add_region(int(t.id), a, e - a, cur)
		return true)


## The neighbour bangs on the wall: if it happens mid-take, it's in the take (−1 star, and you hear it).
func on_bang() -> void:
	if state == State.RECORDING and _seq.recording() and int(_seq.rec.pos) >= 0:
		(_seq.rec.take.thumps as Array).append(int(_seq.rec.pos))


func _on_take_done(r: Dictionary) -> void:
	if state != State.RECORDING:
		return
	npc.set_rapping(false)
	active_clip = int(_seq.edit(func(): return Takes.commit(_seq.project, r, easy_mode)))
	if not active_clip in clips:
		clips.append(active_clip)
	var c := _seq.project.clip(active_clip)
	last = Takes.result(c.takes[-1])
	facets_last = c.takes[-1].get("facets", {})
	last.learned = Taste.on_take(_gs, str(rapper.id), facets_last)
	refresh_best()
	var stars: int = last.stars
	if stars >= 4:
		npc.say(rapper.lines.great, 4.5)
		npc.play("yes")
		npc.set_mood("hyped", 5.0)
	elif stars == 3:
		npc.say(rapper.lines.ok, 4.5)
		npc.set_mood("neutral")
	else:
		npc.say(rapper.lines.bad, 4.5)
		npc.play("no")
		npc.set_mood("annoyed")
	_waits = 0
	if takes_left <= 1 and int(best.get("stars", 0)) <= 2:
		npc.set_mood("angry")  # one take left and still nothing: you can see it on their face
	take_judged.emit(last)
	if takes_left <= 0 and int(best.get("stars", 0)) <= 2:
		_storm_out()
	else:
		_set_state(State.REVIEW)


## Stopped (or the pc crashed) mid-take: nothing is kept, the patience is gone.
func _on_take_aborted() -> void:
	if state != State.RECORDING:
		return
	npc.set_rapping(false)
	npc.say("Yo, why'd you stop? I was in the zone.", 3.5)
	npc.set_mood("annoyed", 4.0)
	if takes_left <= 0 and int(best.get("stars", 0)) <= 2:
		_storm_out()
	else:
		_set_state(State.REVIEW if not best.is_empty() else State.WAITING)


## What FINISH releases: the comps of this session's clips that are still on the Vocal track, judged together
## (weighted by bars). Called again after you change a comp in the Takes tab or delete a vocal region.
func refresh_best() -> void:
	var p := _seq.project
	var on_track := {}
	for r in p.track_of_type("vocal").regions:
		on_track[int(r.pattern)] = true
	var parts: Array = []
	for cid in clips:
		if on_track.has(int(cid)) and not p.clip(int(cid)).is_empty():
			parts.append(p.clip(int(cid)))
	best = Takes.combine(parts)


## Accept the best take: get paid, release the track.
var free_roll := -1.0  # tests force the Freedom dice; < 0 = random


func finish() -> Dictionary:
	refresh_best()
	if state != State.REVIEW or best.is_empty():
		return {}
	var stars: int = best.stars
	# what they expect at your bond level: a missed ask costs a star, a met one pays 15% more
	var asks := Asks.evaluate(_gs, rapper, _seq)
	var met := 0
	for a in asks:
		if a.ok:
			met += 1
		else:
			stars = maxi(stars - 1, 1)
	# the Sounds track: memes on their bars, uncleared samples, your mic over theirs (and the odd viral hit)
	var free := Freedom.evaluate(_seq.project, rapper, randf() if free_roll < 0.0 else free_roll)
	if int(free.points) <= -16:
		stars = maxi(stars - 2, 1)
	elif int(free.points) <= -8:
		stars = maxi(stars - 1, 1)
	var rw := Judge.reward(rapper, stars, _gs.upgrades)
	var bonus := Furniture.pay_mult(_gs.room_stats()) + (Style.pay_mult(_gs) - 1.0) + (0.15 if hot else 0.0) + Bond.pay_bonus(_gs, rapper.id) + met * Asks.PAY_PER_ASK
	rw.money = int(round(rw.money * bonus))
	if hot:
		_gs.stats.hot_sessions = int(_gs.stats.get("hot_sessions", 0)) + 1
	rw.money = int(rw.money) - int(free.fine)
	Bond.on_release(_gs, rapper.id, stars, hot)
	if int(free.bond) != 0:
		Bond.add(_gs, rapper.id, int(free.bond))
	Rival.on_session(_gs, str(rapper.id), stars, false)
	hot = false
	_gs.add_xp(stars * 20)
	_gs.add(rw.money, int(rw.rep) + int(free.rep), int(rw.cred) + int(free.cred))
	var song: bool = _seq.arrangement().song
	_gs.record_track(rapper.id, stars, best.score, song)
	if free.viral and not _gs.tracks.is_empty():
		_gs.tracks[_gs.tracks.size() - 1]["viral_until"] = _gs.day + Freedom.VIRAL_NIGHTS
	var buff_text := ""
	if str(rapper.get("reward_buff", "")) == "gift" and stars >= 3:
		_gs.buffs.gift = true  # Oma Riet calms the building down
		_gs.noise = 0.0
		buff_text = "%s puts in a good word with the neighbours: noise rises slower tonight." % rapper.name
	npc.say(rapper.lines.pay, 3.5)
	npc.set_mood("happy" if stars >= 3 else "neutral")
	var summary := {
		"rapper": rapper, "stars": stars, "score": best.score, "notes": best.notes,
		"money": rw.money, "tip": rw.tip, "rep": rw.rep, "cred": rw.cred, "stormed_out": false,
		"takes": takes_done, "song": song, "buff_text": buff_text, "asks": asks, "freedom": free,
	}
	_leave()
	finished.emit(summary)
	return summary


func _storm_out() -> void:
	npc.say(rapper.lines.angry, 4.0)
	npc.set_mood("angry")
	_gs.add(0, -2, 0)
	Bond.add(_gs, rapper.id, -5)
	Rival.on_session(_gs, str(rapper.id), 0, true)
	var summary := {
		"rapper": rapper, "stars": int(best.get("stars", 1)), "score": int(best.get("score", 0)), "notes": best.get("notes", []),
		"money": 0, "tip": 0, "rep": -2, "cred": 0, "stormed_out": true, "takes": takes_done,
	}
	_leave()
	finished.emit(summary)


func _leave() -> void:
	_set_state(State.LEAVING)
	var back: Array[Vector3] = []
	for i in range(PATH_IN.size() - 2, -1, -1):
		back.append(PATH_IN[i])
	back.append(DOOR)
	var leaving := npc
	get_tree().create_timer(1.6).timeout.connect(func():
		if is_instance_valid(leaving):
			leaving.walk_path(back)
			leaving.arrived.connect(func():
				leaving.queue_free()
				if npc == leaving:
					npc = null
					rapper = {}
					_set_state(State.IDLE), CONNECT_ONE_SHOT))


func _on_arrived() -> void:
	npc.face(MIC + Vector3(-1.6, 0, 1.2))  # half-turn towards the desk
	npc.say(rapper.lines.hello, 4.5)
	npc.play("wave")
	npc.set_mood("happy", 4.5)
	_waits = 0
	_wait_timer = 25.0
	_set_state(State.WAITING)


func _process(delta: float) -> void:
	if state == State.WAITING:
		_wait_timer -= delta
		if _wait_timer <= 0.0:
			_wait_timer = 30.0
			npc.say(rapper.lines.wait, 3.5)
			_waits += 1
			if _waits >= 2:
				npc.set_mood("annoyed")  # nearly a minute of nothing: the face says it before they do


func _set_state(s: int) -> void:
	state = s
	state_changed.emit(s)
