class_name Taste
extends RefCounted
## What a rapper wants, split into facets you discover instead of a brief that gives the answers away.
## A facet is unknown ("???"), hinted ("slow, head-nod tempo") or exact ("84–96 BPM").
## Knowledge per rapper: GameState.known[rid][facet] = 1 (hint) or 2 (exact). How you learn:
##   Easy: at booking every facet is hinted and the two that matter most are exact. Pro: you start blind.
##   A take: what you got right becomes exact (✓). Of what you got wrong, they spell out their three biggest
##   complaints (exact, ✗) and only grumble about the rest (a hint): a retake teaches you the next ones.
##   Bond: Regular = you know every hint, Homie = you know everything (you remember what they like).
## The facet ids are the ones Judge.evaluate() reports, so a take can teach you exactly what it checked.

const HINT := 1
const EXACT := 2
const NAMES := {"Kick": "kick", "Snare": "snare", "Hi-hat": "hi-hat", "Clap": "clap", "808": "808", "Keys": "melody"}


## Every facet of a rapper's taste, most important first: [{id, hint, exact, weight}].
static func facets(r: Dictionary) -> Array:
	var out: Array = []
	var lo: float = r.bpm[0]
	var hi: float = r.bpm[1]
	out.append({"id": "bpm", "weight": 20, "hint": _tempo_word((lo + hi) / 2.0), "exact": "%d–%d BPM" % [lo, hi]})
	for track in r.signature.keys():
		var steps: Array = r.signature[track]
		out.append({"id": "sig:" + track, "weight": 15, "hint": "a %s on special steps" % NAMES[track],
			"exact": "%s on step %s" % [NAMES[track], " + ".join(steps.map(func(x): return str(int(x) + 1)))]})
	var mel: Dictionary = r.get("melody", {"notes": [0, 16]})
	var nmin: int = mel.notes[0]
	var nmax: int = mel.notes[1]
	if nmin > 0 or nmax < 16:
		var hint := "no melody needed" if nmin == 0 else ("a busy melody" if nmin >= 6 else "a melody")
		var exact := ("melody: max %d notes" % nmax) if nmin == 0 else "melody: %d–%d notes" % [nmin, nmax]
		out.append({"id": "melody", "weight": 15, "hint": hint, "exact": exact})
	if str(mel.get("scale", "")) == "minor":
		out.append({"id": "scale", "weight": 8, "hint": "dark, sad notes", "exact": "C minor (the lit rows)"})
	for track in r.wants.keys():
		var mn: int = r.wants[track][0]
		var mx: int = r.wants[track][1]
		var h := "no %s at all" % NAMES[track] if mx == 0 else ("lots of %s" % NAMES[track] if mn >= 6 else "some %s" % NAMES[track])
		var e := "no %s" % NAMES[track] if mx == 0 else "%s: %d–%d hits" % [NAMES[track], mn, mx]
		out.append({"id": "hits:" + track, "weight": 6, "hint": h, "exact": e})
	var feel: Dictionary = r.get("feel", {})
	if feel.has("swing"):
		out.append({"id": "swing", "weight": 5, "hint": "it has to swing",
			"exact": "swing %d–%d%%" % [int(feel.swing[0] * 100), int(feel.swing[1] * 100)]})
	for track in feel.get("ghost", {}).keys():
		out.append({"id": "ghost:" + track, "weight": 5, "hint": "soft ghost %ss" % NAMES[track],
			"exact": "%d+ ghost %s (low velocity)" % [int(feel.ghost[track]), NAMES[track]]})
	for track in feel.get("rolls", {}).keys():
		out.append({"id": "rolls:" + track, "weight": 5, "hint": "%s rolls" % NAMES[track],
			"exact": "%d+ %s roll(s)" % [int(feel.rolls[track]), NAMES[track]]})
	if feel.has("bass_notes"):
		out.append({"id": "bass_notes", "weight": 5, "hint": "an 808 that moves", "exact": "808 on %d+ notes" % int(feel.bass_notes)})
	if feel.get("glide", false):
		out.append({"id": "glide", "weight": 5, "hint": "sliding 808s", "exact": "808 GLIDE (or ↗ on notes)"})
	for track in r.mix.keys():
		var wishes: Array = r.mix[track] if r.mix[track] is Array else [r.mix[track]]
		for w in wishes:
			out.append({"id": "mix:%s:%s" % [track, w], "weight": 4, "hint": _mix_hint(NAMES[track], str(w)), "exact": _mix_exact(NAMES[track], str(w))})
	if str(r.get("kit", "default")) != "default":
		out.append({"id": "kit", "weight": 3, "hint": "has a favourite drum kit", "exact": "%s kit (bonus)" % str(r.kit).capitalize()})
	if mel.has("instrument"):
		out.append({"id": "instrument", "weight": 3, "hint": "has a favourite sound", "exact": "%s sound (bonus)" % str(mel.instrument).capitalize()})
	out.sort_custom(func(a, b): return int(a.weight) > int(b.weight))
	return out


static func _tempo_word(bpm: float) -> String:
	if bpm < 90:
		return "slow, head-nod tempo"
	if bpm < 115:
		return "mid-tempo, bouncy"
	if bpm < 135:
		return "upbeat tempo"
	if bpm < 150:
		return "fast tempo"
	return "really fast"


static func _mix_hint(name: String, wish: String) -> String:
	match wish:
		"loud":
			return "%s up front" % name
		"quiet":
			return "%s in the back" % name
		"off":
			return "no %s in the mix" % name
		"wet":
			return "%s with space" % name
		"dry":
			return "%s dry" % name
		"dirty":
			return "a dirty, distorted 808"
	return name


static func _mix_exact(name: String, wish: String) -> String:
	match wish:
		"loud":
			return "%s volume 95%%+" % name
		"quiet":
			return "%s volume 80%% or less" % name
		"off":
			return "%s muted or off" % name
		"wet":
			return "%s reverb 20%%+" % name
		"dry":
			return "%s: no reverb" % name
		"dirty":
			return "808 DRIVE 30%+"
	return name


static func know(gs: GameState, rid: String, fid: String) -> int:
	return int((gs.known.get(rid, {}) as Dictionary).get(fid, 0))


## Learn a facet (never forgets: a hint can become exact, not the other way round). True if it's news.
static func reveal(gs: GameState, rid: String, fid: String, how: int) -> bool:
	if not gs.known.has(rid):
		gs.known[rid] = {}
	if know(gs, rid, fid) >= how:
		return false
	gs.known[rid][fid] = how
	return true


## Booking: what you already know from your bond, plus the Easy-mode head start.
static func on_book(gs: GameState, r: Dictionary, easy: bool) -> void:
	var lv := Bond.level(gs, str(r.id))
	var all := facets(r)
	for i in all.size():
		var how := 0
		if lv >= 2:
			how = EXACT  # Homie: you remember everything they like
		elif lv >= 1 or easy:
			how = HINT
		if easy and i < 2:
			how = EXACT  # Easy: the two that matter most, spelled out
		if how > 0:
			reveal(gs, str(r.id), str(all[i].id), how)


## After a take. Returns how many facets you just learned something about.
static func on_take(gs: GameState, rid: String, results: Dictionary) -> int:
	var n := 0
	var complaints := 0
	for f in facets(Rappers.by_id(rid)):  # most important first
		if not results.has(f.id):
			continue
		var how := EXACT
		if not bool(results[f.id]):
			complaints += 1
			how = EXACT if complaints <= 3 else HINT
		if reveal(gs, rid, str(f.id), how):
			n += 1
	return n


## The brief as chips: [{text, state: 0 unknown / 1 hint / 2 exact, ok: -1 not checked / 0 missed / 1 right}].
static func brief(gs: GameState, r: Dictionary, last: Dictionary) -> Array:
	var out: Array = []
	for f in facets(r):
		var k := know(gs, str(r.id), str(f.id))
		var text := "???" if k == 0 else (str(f.hint) if k == HINT else str(f.exact))
		var ok := -1
		if last.has(f.id):
			ok = 1 if bool(last[f.id]) else 0
		out.append({"text": text, "state": k, "ok": ok})
	return out


static func known_count(gs: GameState, r: Dictionary) -> int:
	var n := 0
	for f in facets(r):
		if know(gs, str(r.id), str(f.id)) == EXACT:
			n += 1
	return n
