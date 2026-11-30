class_name Takes
extends RefCounted
## LOOPR 3 F3: vocal takes and comping (docs/LOOPR_DAW_MASTERPROMPT.md §6.4, §7).
## A take is a recipe: the rapper, a seed and a score per bar (the beat under that bar, judged, plus how the
## rapper performed). The audio is rendered from the recipe on demand, so saves stay small and a take sounds
## the same every time. A take clip (on the Vocal track) holds the takes and the comp: per bar, which take plays.

## Syllables on these 16ths, per style.
const FLOWS := {
	"Boom bap": [0, 2, 3, 4, 6, 8, 10, 11, 12, 14],
	"Emo / autotune": [0, 3, 6, 8, 11, 14],
	"Drill": [0, 1, 3, 4, 6, 7, 9, 10, 12, 13, 15],
	"Rage": [0, 1, 2, 4, 5, 6, 8, 9, 10, 12, 13, 14],
}
const RATE := VoiceSynth.RATE
const PEAK_HOP := 256  # samples per waveform peak
const THUMP_PENALTY := 15  # a neighbour bang in a bar
const FUMBLE := -12  # a performance this bad = the rapper fumbled the bar
const MAX_BARS := 8
## PitchFix. The beats are in C minor (Judge, SCALE LOCK): that is the key the rapper means to sing in.
const BEAT_ROOT := 0
const SCALES := {
	"minor": [0, 2, 3, 5, 7, 8, 10], "major": [0, 2, 4, 5, 7, 9, 11],
	"pentatonic": [0, 3, 5, 7, 10], "chromatic": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
}
const BEAT_SCALE := "minor"
const WANTS_TUNE := 80  # an autotune rapper wants PitchFix at least this strong
const CENTS_OK := 10.0  # the mean miss (cents) that costs nothing
const MAX_PITCH_PEN := 12
const AUTOTUNE_PEN := 6

static var _cache := {}  # render key -> {buf, stream, peaks}
static var _thump := PackedFloat32Array()
static var locked := false  # PitchFix needs the Tune pack (Sequencer.apply_mix keeps this in step)
static var tune: Dictionary = {}  # the project's PitchFix settings (set by Sequencer.set_tune / restore)
static var _syl := {}  # take key -> syllable list
static var _sylbuf := {}  # pitched syllable samples


## Judge every bar of the range against what plays under it, then add the rapper's performance (seeded).
static func make(seq: Sequencer, rapper: Dictionary, start_bar: int, bars: int, seed: int, upgrades: Array, hype := 0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var sigma := 4.0 if "mic_pro" in upgrades else 7.0  # a good mic: a steadier take
	var out: Array = []
	var facets := {}  # a facet passes the take when it passes in every bar that has a beat
	for b in bars:
		var pat := seq.bar_pattern(start_bar + b)
		var res: Dictionary = {"score": 0, "notes": ["No beat under this bar."]}
		if not pat.is_empty():
			res = seq.evaluate_with(pat, func(): return Judge.evaluate(seq, rapper, upgrades))
			for fid in res.facets.keys():
				facets[fid] = bool(facets.get(fid, true)) and bool(res.facets[fid])
		var delta := int(round(clampf(rng.randfn(0.0, sigma), -22.0, 12.0)))
		out.append({
			"score": clampi(int(res.score) + delta + hype, 0, 100), "beat": int(res.score), "delta": delta,
			"notes": (res.notes as Array).slice(0, 3),
		})
	var take := {"id": 0, "n": 0, "rapper": str(rapper.id), "seed": seed, "bars": out, "thumps": [], "facets": facets,
		"cents": 20.0 if "mic_pro" in upgrades else 32.0,
		"voice": float(rapper.get("voice_hz", 140.0)), "style": str(rapper.get("style", "Boom bap")),
		"score": 0, "stars": 1, "label": ""}
	refresh(take)
	return take


## Recompute a take's score, stars and performance label (after a neighbour bang, or after loading).
static func refresh(take: Dictionary) -> void:
	var sum := 0
	var dsum := 0
	var fumbled := false
	for b in take.bars.size():
		sum += bar_score(take, b)
		dsum += int(take.bars[b].delta)
		fumbled = fumbled or int(take.bars[b].delta) <= FUMBLE
	var n := maxi(take.bars.size(), 1)
	take.score = int(round(float(sum) / n))
	take.stars = maxi(Judge.stars_for(int(take.score)) - (1 if not (take.thumps as Array).is_empty() else 0), 1)
	var avg := float(dsum) / n
	take.label = "on fire" if avg >= 5.0 else ("off-beat" if fumbled else ("tired" if avg <= -6.0 else "solid"))


static func bar_score(take: Dictionary, b: int) -> int:
	var s := int(take.bars[b].score) - pitch_pen(take, b)
	for th in take.thumps:
		if int(th) / Sequencer.STEPS == b:
			s -= THUMP_PENALTY
			break
	return clampi(s, 0, 100)


static func _thumped(take: Dictionary, b: int) -> bool:
	for th in take.thumps:
		if int(th) / Sequencer.STEPS == b:
			return true
	return false


## Per bar, the take with the highest score.
static func best_comp(c: Dictionary) -> Array:
	var comp: Array = []
	for b in int(c.bars):
		var best := 0
		for i in c.takes.size():
			if bar_score(c.takes[i], b) > bar_score(c.takes[best], b):
				best = i
		comp.append(best)
	return comp


## Store a finished take in the project: a retake over the same bars joins that clip (comping), otherwise a new
## clip + region on the Vocal track. Easy: the comp picks the best bar of every take; Pro: the new take plays.
static func commit(p: DawProject, rec: Dictionary, easy: bool) -> int:
	var vt := p.track_of_type("vocal")
	var start := int(rec.start_bar) * DawProject.TPB
	var length := int(rec.bars) * DawProject.TPB
	var cid := -1
	for r in vt.regions:
		if int(r.start) == start and int(r.length) == length and int(r.offset) == 0 and int(r.src_len) == length:
			var found := p.clip(int(r.pattern))
			if not found.is_empty() and int(found.bars) == int(rec.bars):
				cid = int(r.pattern)
	if cid < 0:
		cid = p.new_clip(int(rec.bars), int(rec.start_bar))
		p._insert(vt, start, length, cid, {"src_len": length})
	var c := p.clip(cid)
	var take: Dictionary = (rec.take as Dictionary).duplicate(true)
	take.id = p.new_take_id()
	take.n = c.takes.size() + 1
	refresh(take)
	c.takes.append(take)
	if easy:
		c.comp = best_comp(c)
	else:
		var all: Array = []
		for b in int(c.bars):
			all.append(c.takes.size() - 1)
		c.comp = all
	return cid


## The clip as it would be released: the comp's bars, judged together. Notes point at bars ("Bars 1–2: ...").
static func composite(c: Dictionary, start_bar := -1) -> Dictionary:
	if c.is_empty() or (c.takes as Array).is_empty():
		return {}
	var first := int(c.start_bar) if start_bar < 0 else start_bar
	var sum := 0
	var thump := false
	var by_note := {}  # note -> [bar numbers]
	for b in int(c.bars):
		var ti := clampi(int(c.comp[b]) if b < c.comp.size() else 0, 0, c.takes.size() - 1)
		var tk: Dictionary = c.takes[ti]
		sum += bar_score(tk, b)
		var bar_notes: Array = (tk.bars[b].notes as Array).duplicate()
		if int(tk.bars[b].delta) <= FUMBLE:
			bar_notes.push_front("Fumbled bar: comp it from another take.")
		var pn := pitch_note(tk, b)
		if pn != "":
			bar_notes.push_front(pn)
		if _thumped(tk, b):
			thump = true
			bar_notes.push_front("The neighbour banged on the wall mid-take (−1 star).")
		for note in bar_notes:
			if not by_note.has(note):
				by_note[note] = []
			by_note[note].append(first + b + 1)
	var score := int(round(float(sum) / maxi(int(c.bars), 1)))
	var keys := by_note.keys()
	keys.sort_custom(func(x, y): return (by_note[x] as Array).size() > (by_note[y] as Array).size())
	var notes: Array[String] = []
	for k in keys.slice(0, 5):
		notes.append("%s: %s" % [bars_text(by_note[k]), k])
	return {"score": score, "stars": maxi(Judge.stars_for(score) - (1 if thump else 0), 1), "notes": notes,
		"clipping": false, "takes": c.takes.size()}


## Several clips released as one song (a verse + a hook): their comps, weighted by bars.
static func combine(parts: Array) -> Dictionary:
	if parts.is_empty():
		return {}
	if parts.size() == 1:
		return composite(parts[0])
	var sum := 0.0
	var bars := 0
	var penalty := 0
	var notes: Array[String] = []
	for c in parts:
		var r := composite(c)
		if r.is_empty():
			continue
		sum += float(r.score) * int(c.bars)
		bars += int(c.bars)
		penalty = maxi(penalty, Judge.stars_for(int(r.score)) - int(r.stars))  # a bang anywhere = −1 star
		for n in r.notes:
			if notes.size() < 5:
				notes.append(n)
	if bars == 0:
		return {}
	var score := int(round(sum / bars))
	return {"score": score, "stars": maxi(Judge.stars_for(score) - penalty, 1), "notes": notes, "clipping": false, "takes": parts.size()}


## Result for one take on its own (the rapper's verdict right after recording).
static func result(take: Dictionary) -> Dictionary:
	return {"score": int(take.score), "stars": int(take.stars), "label": str(take.label), "n": int(take.n), "notes": []}


## "Bar 3", "Bars 1–4", "Bars 1, 3".
static func bars_text(bars: Array) -> String:
	if bars.size() == 1:
		return "Bar %d" % int(bars[0])
	var contiguous := int(bars[-1]) - int(bars[0]) == bars.size() - 1
	if contiguous:
		return "Bars %d–%d" % [int(bars[0]), int(bars[-1])]
	return "Bars " + ", ".join(bars.map(func(x): return str(x)))


# ---------- audio ----------

## Render a take at a tempo: syllables on the rapper's flow, sloppier when they performed worse, plus bangs.
static func render(take: Dictionary, bars: int, bpm: float) -> Dictionary:
	var key := ("t%d@%.2f#%s" % [int(take.id), bpm, str(take.thumps)] if int(take.id) > 0 else "s%d@%.2f#%s" % [int(take.seed), bpm, str(take.thumps)]) + _tune_key()
	if _cache.has(key):
		return _cache[key]
	var step := 60.0 / bpm / 4.0
	var buf := PackedFloat32Array()
	buf.resize(int(ceil((bars * Sequencer.STEPS * step + 0.4) * RATE)))
	var prev := -1.0  # the pitch the last syllable ended on (a slow retune glides from it)
	var prev_at := -99
	for sy in syllables(take, bars):
		if bool(sy.skip):
			continue
		var out := _tuned(float(sy.midi))
		var from := out if prev < 0.0 or int(sy.at) - prev_at > 4 else prev
		prev = out
		prev_at = int(sy.at)
		_mix(buf, _pitched(int(sy.vowel), from, out), int(maxf(int(sy.at) * step + float(sy.jit), 0.0) * RATE), float(sy.gain))
	if _thump.is_empty():
		_thump = VoiceSynth.thump_samples()
	for th in take.thumps:
		_mix(buf, _thump, int(int(th) * step * RATE), 1.0)
	return _store(key, buf)


## The comp as one stream: per bar the samples of the chosen take (short crossfade where the take changes).
static func comp_render(c: Dictionary, bpm: float) -> Dictionary:
	var ids: Array = (c.takes as Array).map(func(t): return "%d%s" % [int(t.id), str(t.thumps)])
	var key := "c%d@%.2f#%s#%s%s" % [int(c.id), bpm, str(c.comp), str(ids), _tune_key()]
	if _cache.has(key):
		return _cache[key]
	var bars := int(c.bars)
	var bar_n := int(round(Sequencer.STEPS * 60.0 / bpm / 4.0 * RATE))
	var renders: Array = (c.takes as Array).map(func(t): return render(t, bars, bpm))
	var total: int = (renders[0].buf as PackedFloat32Array).size()
	var buf := PackedFloat32Array()
	buf.resize(total)
	for b in bars:
		var ti := clampi(int(c.comp[b]) if b < c.comp.size() else 0, 0, renders.size() - 1)
		var src: PackedFloat32Array = renders[ti].buf
		var a := b * bar_n
		var e := total if b == bars - 1 else mini((b + 1) * bar_n, total)
		for i in range(a, e):
			buf[i] = src[i]
		if b > 0 and ti != clampi(int(c.comp[b - 1]), 0, renders.size() - 1):
			var prev: PackedFloat32Array = renders[clampi(int(c.comp[b - 1]), 0, renders.size() - 1)].buf
			for i in range(mini(128, e - a)):  # tiny crossfade: no click at the seam
				var f := float(i) / 128.0
				buf[a + i] = prev[a + i] * (1.0 - f) + src[a + i] * f
	return _store(key, buf)


static func _store(key: String, buf: PackedFloat32Array) -> Dictionary:
	if _cache.size() > 48:
		_cache.clear()
	var out := {"buf": buf, "stream": VoiceSynth.to_wav(buf), "peaks": peaks(buf)}
	_cache[key] = out
	return out


static func peaks(buf: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(ceil(float(buf.size()) / PEAK_HOP)))
	for i in out.size():
		var m := 0.0
		for k in range(i * PEAK_HOP, mini((i + 1) * PEAK_HOP, buf.size())):
			m = maxf(m, absf(buf[k]))
		out[i] = m
	return out


## Peak level at a time (seconds) in a render, for the meters.
static func level_at(r: Dictionary, seconds: float) -> float:
	var pk: PackedFloat32Array = r.peaks
	var i := int(seconds * RATE / PEAK_HOP)
	return pk[i] if i >= 0 and i < pk.size() else 0.0


static func _mix(buf: PackedFloat32Array, src: PackedFloat32Array, at: int, gain: float) -> void:
	var n := mini(src.size(), buf.size() - at)
	for i in n:
		buf[at + i] = clampf(buf[at + i] + src[i] * gain, -1.0, 1.0)


# ---------- PitchFix ----------

static func set_tune(t: Dictionary) -> void:
	tune = t.duplicate()


static func _tune_key() -> String:
	return "" if not _on() else "~%d%s%d.%d" % [int(tune.get("root", 0)), str(tune.get("scale", "minor")), int(tune.get("strength", 80)), int(tune.get("speed", 15))]


static func _on() -> bool:
	return not locked and bool(tune.get("on", false)) and int(tune.get("strength", 0)) > 0


static func midi_of(hz: float) -> float:
	return 69.0 + 12.0 * log(hz / 440.0) / log(2.0)


static func hz_of(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## The note of a scale nearest to a (fractional) midi pitch.
static func nearest_note(midi: float, root: int, scale: String) -> float:
	var steps: Array = SCALES.get(scale, SCALES["minor"])
	var best := roundf(midi)
	var best_d := 99.0
	for m in range(int(floor(midi)) - 7, int(floor(midi)) + 9):
		if posmod(m - root, 12) in steps and absf(m - midi) < best_d:
			best_d = absf(m - midi)
			best = float(m)
	return best


## What PitchFix does to a pitch: pull it towards the nearest note of the chosen key (strength 0–100).
static func _tuned(midi: float) -> float:
	if not _on():
		return midi
	var target := nearest_note(midi, int(tune.get("root", 0)), str(tune.get("scale", "minor")))
	return midi + (target - midi) * float(tune.get("strength", 80)) / 100.0


## The rapper's syllables for a take: when, which vowel, and the pitch they actually sang (midi, fractional).
## The intended notes belong to the beat's key (C minor); the performance misses them by `cents`, more in a bad bar.
static func syllables(take: Dictionary, bars: int) -> Array:
	var key := "%d|%d|%d|%s|%s" % [int(take.seed), bars, int(take.voice), str(take.style), str(take.rapper)]
	var deltas: Array = []
	for b in bars:
		deltas.append(int(take.bars[b].delta) if b < take.bars.size() else 0)
	key += str(deltas) + "|%.1f" % float(take.get("cents", 32.0))
	if _syl.has(key):
		return _syl[key]
	var flow: Array = Rappers.by_id(str(take.rapper)).get("flow", FLOWS.get(str(take.style), FLOWS["Boom bap"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(take.seed) * 31 + 7
	var melodic := str(take.style) == "Emo / autotune"
	var steps: Array = SCALES[BEAT_SCALE]
	var home := nearest_note(midi_of(float(take.voice)), BEAT_ROOT, BEAT_SCALE)
	var base_i := 0  # index in the scale, counted from `home`
	var out: Array = []
	var deg := 0
	for b in bars:
		var delta: int = deltas[b]
		var jit := 0.045 if delta <= FUMBLE else (0.02 if delta < 0 else 0.006)
		var sigma := float(take.get("cents", 32.0)) * (1.7 if delta <= FUMBLE else (1.25 if delta < 0 else (0.7 if delta >= 5 else 1.0)))
		for st in flow:
			var skip := delta <= FUMBLE and rng.randf() < 0.2
			var vowel := rng.randi() % VoiceSynth.VOWELS.size()
			var t_jit := rng.randf_range(-jit, jit)
			var gain := 0.5 + 0.15 * rng.randf()
			deg = clampi(deg + rng.randi_range(-2, 2), -3, 5) if melodic else (rng.randi_range(-1, 1) if rng.randf() < 0.3 else 0)
			var intended := _scale_walk(home, steps, deg)
			out.append({"bar": b, "at": b * Sequencer.STEPS + int(st), "vowel": vowel, "jit": t_jit, "gain": gain, "skip": skip,
				"want": intended, "midi": intended + rng.randfn(0.0, sigma) / 100.0})
	_syl[key] = out
	return out


## `deg` scale steps up or down from a note of the scale.
static func _scale_walk(home: float, steps: Array, deg: int) -> float:
	var i := steps.find(posmod(int(home) - BEAT_ROOT, 12))
	var j := i + deg
	return home + float(steps[posmod(j, steps.size())] - steps[i]) + 12.0 * floorf(float(j) / steps.size())


## Mean miss (cents) against the note the rapper meant (a note of the beat's key) after PitchFix, for one bar.
## PitchFix in the wrong key, or too weak, or on a note that was sung too far off: it lands next to the wrong note.
static func bar_cents(take: Dictionary, b: int) -> float:
	var sum := 0.0
	var n := 0
	for sy in syllables(take, take.bars.size()):
		if int(sy.bar) != b or bool(sy.skip):
			continue
		var m := _tuned(float(sy.midi))
		sum += absf(m - float(sy.want)) * 100.0
		n += 1
	return sum / n if n > 0 else 0.0


## Points lost for a pitch that doesn't sit in the beat's key, plus an autotune rapper's wish for a strong PitchFix.
static func pitch_pen(take: Dictionary, b: int) -> int:
	var pen := _miss_pen(bar_cents(take, b))
	if wants_tune(take) and not (_on() and int(tune.get("strength", 0)) >= WANTS_TUNE):
		pen += AUTOTUNE_PEN
	return pen


static func _miss_pen(cents: float) -> int:
	return clampi(int(round((cents - CENTS_OK) / 3.0)), 0, MAX_PITCH_PEN)


static func wants_tune(take: Dictionary) -> bool:
	return str(take.get("style", "")) == "Emo / autotune"


static func pitch_note(take: Dictionary, b: int) -> String:
	if wants_tune(take) and not (_on() and int(tune.get("strength", 0)) >= WANTS_TUNE):
		if locked:
			return "No autotune?! Get PitchFix (the Tune pack, Gear app). I'm not singing this naked."
		return "Autotune! Put PitchFix on max (80+), I'm not singing this naked."
	if _miss_pen(bar_cents(take, b)) >= 4:
		if _on():
			return "PitchFix is in the wrong key: the beat is in C minor."
		return "Pitchy: turn on PitchFix (the beat is in C minor)."
	return ""


## One pitched syllable (cached): starts on `from` and slides to `to` (midi); a fast retune = a hard snap.
static func _pitched(vowel: int, from: float, to: float) -> PackedFloat32Array:
	var f := roundf(from * 20.0) / 20.0  # 5-cent steps: nobody hears it, the cache does
	var t := roundf(to * 20.0) / 20.0
	var ramp := 0.0
	if _on():
		ramp = clampf(float(tune.get("speed", 15)) / 100.0, 0.0, 1.0) * 0.9
	var vib := 1.0 - (0.9 * float(tune.get("strength", 0)) / 100.0 if _on() else 0.0)
	var key := "%d|%.2f|%.2f|%.2f|%.2f" % [vowel, f, t, ramp, vib]
	if not _sylbuf.has(key):
		if _sylbuf.size() > 900:
			_sylbuf.clear()
		_sylbuf[key] = VoiceSynth.syllable_pitched(VoiceSynth.VOWELS.keys()[vowel], hz_of(f), hz_of(t), ramp, 0.11, vib)
	return _sylbuf[key]
