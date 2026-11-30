class_name DawProject
extends RefCounted
## LOOPR 3 project model (docs/LOOPR_DAW_MASTERPROMPT.md §4), separate from the UI.
## Time is in ticks: 12 per 16th step, 192 per 4/4 bar. Tracks hold regions; a region plays a clip on a loop.
## F1: a clip is one of the four patterns (A–D) in the Sequencer, seen through the track type:
##   beat = kick/snare/hat/clap, instrument = the melody, bass = the 808 lane. Same pattern = linked regions.
## F3: the Vocal track. Its regions point at a take clip in `clips` ({bars, start_bar, takes, comp}); a take is a
##   recipe (rapper, seed, per-bar scores) and the audio is rendered from it (scripts/daw/takes.gd).
## Everything is plain dictionaries so the whole project round-trips through JSON (undo, saves).

const VERSION := 3
const TPS := 12  # ticks per step (a 16th): rolls ×2 ×3 ×4 ×6 and triplets fit
const STEPS_PER_BAR := 16
const TPB := 192  # ticks per bar
const MAX_BARS := 32
const MIN_LEN := 12  # a region is at least one step long
const SNAP := {"bar": 192, "beat": 48, "step": 12, "off": 1}
## Track colours (§12) by index.
const COLORS: Array[Color] = [Color("f43f5e"), Color("e879f9"), Color("a3e635"), Color("f5b52e"),
	Color("22d3ee"), Color("4f8ff7"), Color("a855f7"), Color("fb923c")]
const TRACK_DEFS := [
	{"type": "beat", "name": "Beat", "color": 0, "bus": "Beat", "icon": "drum"},
	{"type": "instrument", "name": "Keys", "color": 4, "bus": "Keys", "icon": "keys"},
	{"type": "bass", "name": "808", "color": 3, "bus": "808", "icon": "wave"},
	{"type": "vocal", "name": "Vocal", "color": 6, "bus": "Vocal", "icon": "mic"},
	{"type": "sound", "name": "Sounds", "color": 7, "bus": "Sounds", "icon": "wave"},
]
## Tracks whose regions do not point at a pattern slot: vocal = a take clip, sound = a sample id.
const AUDIO_TYPES := ["vocal", "sound"]

var length_bars := 16
var cycle := {"on": false, "start": 0, "end": 4 * TPB}
var snap := "beat"
var tracks: Array = []
var next_id := 1
var clips := {}  # vocal take clips by id (String keys, JSON-safe)
var samples := {}  # Sounds track: sample metadata by id (String keys, JSON-safe)
## PitchFix (pitch correction on the Vocal track): key, strength 0–100, retune speed 0 (hard snap) – 100 (natural glide).
const FX_SLOTS := 4
const FX_TYPES := ["eq", "comp", "reverb", "delay", "sat", "chorus"]
const DEFAULT_TUNE := {"on": false, "root": 0, "scale": "minor", "strength": 80, "speed": 15}
var tune: Dictionary = DEFAULT_TUNE.duplicate()


static func create() -> DawProject:
	var p := DawProject.new()
	for d in TRACK_DEFS:
		p.tracks.append(p._new_track(d))
	return p


func _new_track(d: Dictionary) -> Dictionary:
	return {"id": _new_id(), "type": d.type, "name": d.name, "color": d.color, "bus": d.bus, "icon": d.icon,
		"volume": 1.0, "pan": 0.0, "mute": false, "solo": false, "arm": d.type == "vocal", "regions": [], "fx": empty_fx()}


## Four insert slots per track ("" = empty): type, bypass state and three 0–1 knobs.
static func empty_fx() -> Array:
	var out: Array = []
	for i in FX_SLOTS:
		out.append({"type": "", "on": true, "p": [0.5, 0.5, 0.5]})
	return out


func _new_id() -> int:
	next_id += 1
	return next_id - 1


# ---------- serialisation ----------

func to_dict() -> Dictionary:
	return {"version": VERSION, "length_bars": length_bars, "cycle": cycle.duplicate(), "snap": snap,
		"tracks": tracks.duplicate(true), "next_id": next_id, "clips": clips.duplicate(true), "tune": tune.duplicate(), "samples": samples.duplicate(true)}


func load_dict(d: Dictionary) -> void:
	length_bars = int(d.get("length_bars", 16))
	var c: Dictionary = d.get("cycle", cycle)
	cycle = {"on": bool(c.get("on", false)), "start": int(c.get("start", 0)), "end": int(c.get("end", 4 * TPB))}
	snap = str(d.get("snap", "beat"))
	var tn: Dictionary = d.get("tune", {})
	tune = {"on": bool(tn.get("on", false)), "root": posmod(int(tn.get("root", 0)), 12), "scale": str(tn.get("scale", "minor")),
		"strength": clampi(int(tn.get("strength", 80)), 0, 100), "speed": clampi(int(tn.get("speed", 15)), 0, 100)}
	tracks = (d.get("tracks", []) as Array).duplicate(true)
	next_id = int(d.get("next_id", 1))
	# JSON turns ints into floats: make ticks ints again
	for t in tracks:
		t.id = int(t.id)
		t.color = int(t.color)
		for r in t.regions:
			for k in ["id", "start", "length", "src_len", "offset", "pattern"]:
				r[k] = int(r[k])
	for t in tracks:
		var fx: Array = t.get("fx", [])
		var clean: Array = empty_fx()
		for i in mini(fx.size(), FX_SLOTS):
			var ty := str(fx[i].get("type", ""))
			clean[i] = {"type": ty if ty in FX_TYPES else "", "on": bool(fx[i].get("on", true)),
				"p": (fx[i].get("p", [0.5, 0.5, 0.5]) as Array).map(func(x): return clampf(float(x), 0.0, 1.0))}
		t.fx = clean
	samples = {}
	var sd: Dictionary = d.get("samples", {})
	for k in sd.keys():
		var sm: Dictionary = (sd[k] as Dictionary).duplicate(true)
		sm.id = int(sm.get("id", int(k)))
		sm.dur = float(sm.get("dur", 1.0))
		sm.cleared = bool(sm.get("cleared", true))
		samples[str(sm.id)] = sm
	# saves from before F3 have no Vocal track (and from before Sounds, no Sounds track)
	for td in TRACK_DEFS:
		if track_of_type(str(td.type)).is_empty():
			tracks.append(_new_track(td))
	clips = {}
	var cd: Dictionary = d.get("clips", {})
	for k in cd.keys():
		var tc: Dictionary = (cd[k] as Dictionary).duplicate(true)
		for key in ["id", "bars", "start_bar"]:
			tc[key] = int(tc.get(key, 0))
		tc.comp = (tc.get("comp", []) as Array).map(func(x): return int(x))
		for tk in tc.takes:
			for key in ["id", "n", "seed", "score", "stars"]:
				tk[key] = int(tk.get(key, 0))
			for b in tk.bars:
				for key in ["score", "beat", "delta"]:
					b[key] = int(b.get(key, 0))
			tk.thumps = (tk.get("thumps", []) as Array).map(func(x): return int(x))
		clips[str(tc.id)] = tc


## v0.6 → v3: patterns + the 8-bar playlist become regions on the Beat, Keys and 808 tracks.
static func from_v06(patterns: Array, playlist: Array, current: int) -> DawProject:
	var p := DawProject.create()
	var bars: Array = playlist.duplicate()
	var any := false
	for b in bars:
		if int(b) >= 0:
			any = true
	if not any:
		# no arrangement yet: the pattern you were working on, 4 bars
		bars = [current, current, current, current]
	for t in p.tracks:
		var b := 0
		while b < bars.size():
			var pat := int(bars[b])
			if pat < 0 or pat >= patterns.size() or layer_empty(patterns[pat], str(t.type)):
				b += 1
				continue
			var run := 1
			while b + run < bars.size() and int(bars[b + run]) == pat:
				run += 1
			p._insert(t, b * TPB, run * TPB, pat)
			b += run
	return p


## Is this layer of a pattern silent? (beat = drums 0–3, bass = the 808 row, instrument = the melody)
## A new, empty take clip (Vocal track) of `bars` bars, recorded from `start_bar`.
func new_clip(bars: int, start_bar: int) -> int:
	var id := _new_id()
	clips[str(id)] = {"id": id, "bars": bars, "start_bar": start_bar, "takes": [], "comp": []}
	return id


## A sample registered in this project ({id, key, name, src builtin/mic/import, dur seconds, cleared}); region.pattern = its id.
func sample(id: int) -> Dictionary:
	return samples.get(str(id), {})


## Register a sample (a built-in key is registered once). Returns its id.
func add_sample(meta: Dictionary) -> int:
	if str(meta.get("src", "")) == "builtin":
		for k in samples.keys():
			if str(samples[k].get("key", "")) == str(meta.key):
				return int(samples[k].id)
	var id := _new_id()
	var m := meta.duplicate(true)
	m.id = id
	samples[str(id)] = m
	return id


func clip(id: int) -> Dictionary:
	return clips.get(str(id), {})


func new_take_id() -> int:
	return _new_id()


static func layer_empty(pat: Dictionary, type: String) -> bool:
	match type:
		"beat":
			for row in 4:
				if true in pat.pattern[row]:
					return false
		"bass":
			return not (true in pat.pattern[4])
		"instrument":
			for st in pat.melody:
				if not (st as Array).is_empty():
					return false
	return true


# ---------- lookup ----------

func track(id: int) -> Dictionary:
	for t in tracks:
		if int(t.id) == id:
			return t
	return {}


func track_of_type(type: String) -> Dictionary:
	for t in tracks:
		if t.type == type:
			return t
	return {}


func track_of_region(rid: int) -> Dictionary:
	for t in tracks:
		for r in t.regions:
			if int(r.id) == rid:
				return t
	return {}


func region(rid: int) -> Dictionary:
	for t in tracks:
		for r in t.regions:
			if int(r.id) == rid:
				return r
	return {}


static func end_of(r: Dictionary) -> int:
	return int(r.start) + int(r.length)


## Last tick that has a region (0 = empty project).
func end_tick() -> int:
	var e := 0
	for t in tracks:
		for r in t.regions:
			e = maxi(e, end_of(r))
	return e


## What sounds on a track at a tick: {pattern, step} or {} for silence.
func source_at(t: Dictionary, tick: int) -> Dictionary:
	for r in t.regions:
		if r.get("muted", false):
			continue
		if tick >= int(r.start) and tick < end_of(r):
			var local := posmod(tick - int(r.start) + int(r.offset), int(r.src_len))
			return {"pattern": int(r.pattern), "step": local / TPS, "region": int(r.id)}
	return {}


func snap_tick(tick: int, mode := "") -> int:
	var g: int = SNAP.get(mode if mode != "" else snap, 48)
	return int(round(float(tick) / g)) * g


# ---------- edits (the UI wraps these in an undo checkpoint) ----------

func _insert(t: Dictionary, start: int, length: int, pattern: int, extra := {}) -> int:
	start = clampi(start, 0, MAX_BARS * TPB - MIN_LEN)
	length = clampi(length, MIN_LEN, MAX_BARS * TPB - start)
	var r := {"start": start, "length": length, "src_len": TPB, "offset": 0, "pattern": pattern, "name": "", "muted": false}
	r.merge(extra, true)
	r.id = _new_id()
	t.regions.append(r)
	_resolve(t, int(r.id))
	_sort(t)
	return int(r.id)


## New region (double-click in an empty lane): one bar of `pattern`.
func add_region(track_id: int, start: int, length: int, pattern: int) -> int:
	var t := track(track_id)
	if t.is_empty():
		return -1
	return _insert(t, start, length, pattern)


## Drag a region (optionally onto another track of the same type). Overlapped regions underneath get cut.
func move_region(rid: int, start: int, track_id := -1) -> bool:
	var from := track_of_region(rid)
	if from.is_empty():
		return false
	var to := from if track_id < 0 else track(track_id)
	if to.is_empty() or to.type != from.type:
		return false
	var r := region(rid)
	r.start = clampi(start, 0, MAX_BARS * TPB - int(r.length))
	if to != from:
		from.regions.erase(r)
		to.regions.append(r)
	_resolve(to, rid)
	_sort(to)
	return true


## Alt+drag: a linked copy (same clip) at a new place. Returns the new id.
func copy_region(rid: int, start: int, track_id := -1) -> int:
	var from := track_of_region(rid)
	if from.is_empty():
		return -1
	var to := from if track_id < 0 else track(track_id)
	if to.is_empty() or to.type != from.type:
		return -1
	var r := region(rid)
	return _insert(to, start, int(r.length), int(r.pattern), {"src_len": r.src_len, "offset": r.offset, "name": r.name, "muted": r.muted})


## Drag the left edge: the region starts later (or earlier) and its content shifts with it.
func trim_left(rid: int, tick: int) -> bool:
	var r := region(rid)
	if r.is_empty():
		return false
	var end := end_of(r)
	var ns := clampi(tick, 0, end - MIN_LEN)
	var delta := ns - int(r.start)
	r.offset = posmod(int(r.offset) + delta, int(r.src_len))
	r.start = ns
	r.length = end - ns
	var t := track_of_region(rid)
	_resolve(t, rid)
	_sort(t)
	return delta != 0


## Drag the right edge: shorter, or longer up to one pass of the clip (use loop_to for repeats).
func trim_right(rid: int, tick: int) -> bool:
	var r := region(rid)
	if r.is_empty():
		return false
	var limit := maxi(int(r.length), int(r.src_len) - int(r.offset))
	var nl := clampi(tick - int(r.start), MIN_LEN, limit)
	var changed := nl != int(r.length)
	r.length = nl
	_resolve(track_of_region(rid), rid)
	return changed


## Drag the top-right corner: repeat the clip up to `tick`.
func loop_to(rid: int, tick: int) -> bool:
	var r := region(rid)
	if r.is_empty():
		return false
	var nl := clampi(tick - int(r.start), MIN_LEN, MAX_BARS * TPB - int(r.start))
	var changed := nl != int(r.length)
	r.length = nl
	_resolve(track_of_region(rid), rid)
	return changed


## Cut a region in two at `tick`. Returns the id of the right half (-1 if the tick isn't inside).
func split_region(rid: int, tick: int) -> int:
	var r := region(rid)
	if r.is_empty() or tick <= int(r.start) or tick >= end_of(r):
		return -1
	var t := track_of_region(rid)
	var right := r.duplicate()
	right.id = _new_id()
	right.start = tick
	right.length = end_of(r) - tick
	right.offset = posmod(int(r.offset) + tick - int(r.start), int(r.src_len))
	r.length = tick - int(r.start)
	t.regions.append(right)
	_sort(t)
	return int(right.id)


## Ctrl+D: a linked copy right after the region.
func duplicate_region(rid: int) -> int:
	var r := region(rid)
	if r.is_empty():
		return -1
	return copy_region(rid, end_of(r))


func delete_region(rid: int) -> bool:
	var t := track_of_region(rid)
	if t.is_empty():
		return false
	t.regions.erase(region(rid))
	return true


func set_region_muted(rid: int, on: bool) -> bool:
	var r := region(rid)
	if r.is_empty() or bool(r.muted) == on:
		return false
	r.muted = on
	return true


## The region on top wins: whatever it overlaps on the same track gets cut, split or removed (like BandLab).
func _resolve(t: Dictionary, keep_id: int) -> void:
	var keep := region(keep_id)
	if keep.is_empty():
		return
	var ks := int(keep.start)
	var ke := end_of(keep)
	for r in t.regions.duplicate():
		if int(r.id) == keep_id:
			continue
		var rs := int(r.start)
		var re := end_of(r)
		if re <= ks or rs >= ke:
			continue
		if rs >= ks and re <= ke:
			t.regions.erase(r)
		elif rs < ks and re > ke:
			var tail: Dictionary = r.duplicate()
			tail.id = _new_id()
			tail.start = ke
			tail.length = re - ke
			tail.offset = posmod(int(r.offset) + ke - rs, int(r.src_len))
			r.length = ks - rs
			t.regions.append(tail)
		elif rs < ks:
			r.length = ks - rs
		else:
			r.offset = posmod(int(r.offset) + ke - rs, int(r.src_len))
			r.start = ke
			r.length = re - ke


func _sort(t: Dictionary) -> void:
	t.regions.sort_custom(func(a, b): return int(a.start) < int(b.start))


# ---------- the song as a whole (judge, streams) ----------

## Filled bars on the Beat track and how many different patterns the song uses.
func arrangement(patterns: Array) -> Dictionary:
	var bars := {}
	var used := {}
	for t in tracks:
		if t.type in AUDIO_TYPES:
			continue
		for r in t.regions:
			if r.get("muted", false) or int(r.pattern) >= patterns.size() or layer_empty(patterns[int(r.pattern)], str(t.type)):
				continue
			used[int(r.pattern)] = true
			if t.type == "beat":
				for b in range(int(r.start) / TPB, int(ceil(float(end_of(r)) / TPB))):
					bars[b] = true
	return {"bars": bars.size(), "patterns": used.size(), "song": bars.size() >= 4 and used.size() >= 2}
