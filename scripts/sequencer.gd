class_name Sequencer
extends Node
## LOOPR audio core.
## - 4 patterns (A–D). Each pattern: 16 drum steps per track with velocity and rolls,
##   a 16-step melody (piano roll) and a pitched 808 lane.
## - LOOPR 3 timeline (DawProject): Beat, Keys and 808 tracks with regions that play the patterns.
##   SONG mode plays the timeline from the playhead (with cycle); LOOP mode repeats the pattern you edit.
## - One undo/redo history for patterns and timeline (snapshots).
## - Swing, 808 glide, undo, one audio bus per track with low cut, reverb and pan.
## - A deterministic level model drives the meters and the clip warning (also used by the judge).

signal step_changed(step: int)
signal timeline_changed
signal play_state_changed(is_playing: bool)
signal pattern_changed
signal pattern_selected(index: int)

const TRACKS: Array[String] = ["Kick", "Snare", "Hi-hat", "Clap", "808"]
const BASS := 4  # index of the 808 track
const STEPS := 16
const PATTERNS := 4
const PATTERN_NAMES := ["A", "B", "C", "D"]
const LAYER_BUS := {"beat": "Beat", "instrument": "Keys", "bass": "808"}
const DRUM_BUSES := ["Kick", "Snare", "Hi-hat", "Clap"]
const NOTE_RANGE := 13  # one octave + top note
const NOTE_NAMES := ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B", "C"]
const MINOR := [0, 2, 3, 5, 7, 8, 10, 12]
const DEFAULT_VEL := 0.8
const GHOST_VEL := 0.5  # below this a hit counts as a ghost note
const BASS_DEFAULT := 8  # G#1: the 808's natural pitch
const MAX_ROLL := 4
const MAX_UNDO := 40

# Level model: peak amplitude of one hit at default velocity and fader 1.0.
const AMP := {"Kick": 0.40, "Snare": 0.30, "Hi-hat": 0.10, "Clap": 0.22, "808": 0.36}
const KEYS_AMP := 0.15

# Effect slots on every track bus.
const FX_LOCUT := 0
const FX_REVERB := 1
const FX_PAN := 2

var bpm := 140.0
var swing := 0.0  # 0..0.6, delays every second 16th
var glide := false  # 808 slides between notes
var playing := false
var song_mode := true  # SONG = play the timeline, LOOP = repeat the pattern you edit

var patterns: Array = []  # Array of pattern dicts
var current_pattern := 0
# References into patterns[current_pattern] (what the UI and the judge read):
var pattern: Array = []  # [track][step] -> bool
var velocity: Array = []  # [track][step] -> 0.1..1.0
var rolls: Array = []  # [track][step] -> 1..4 hits inside the step
var melody: Array = []  # [step] -> Array of semitones
var bass: Array = []  # [step] -> 808 semitone (0 = C1 .. 12 = C2)

var project: DawProject  # the timeline (LOOPR 3)
var play_step := -1  # global step on the timeline while playing in SONG mode
var start_step := 0  # where play starts (the playhead when stopped)
var instrument := "keys"
var kit_id := "default"
var current_step := -1
var dirty := false  # unsaved changes (for the pc-crash event)

# Live meters (0..1+, 1.0 = 0 dBFS)
var levels := {}
var master_level := 0.0
var clip_timer := 0.0

var _saved := {}
var _undo: Array = []
var _redo: Array = []
var _acc := 0.0
var _pending: Array = []  # [[seconds_left, Callable]]
var _players: Array[AudioStreamPlayer] = []
var _keys: Array[AudioStreamPlayer] = []
var _key_rr := 0
var _last_bass := -1
var _muted := {}
var _solo := {}  # mixer strips
var _solo_tracks := {}  # track headers


func _ready() -> void:
	_setup_buses()
	for i in TRACKS.size():
		var p := AudioStreamPlayer.new()
		p.bus = TRACKS[i]
		p.max_polyphony = 6
		add_child(p)
		_players.append(p)
	set_kit("default")
	for i in 8:
		var k := AudioStreamPlayer.new()
		k.bus = "Keys"
		add_child(k)
		_keys.append(k)
	set_instrument("keys")
	for i in PATTERNS:
		patterns.append(_empty_pattern())
	for name in TRACKS + ["Keys", "Beat"]:
		levels[name] = 0.0
	_bind(0)
	load_default_pattern()
	project = DawProject.from_v06(patterns, [], current_pattern)
	apply_mix()
	_undo.clear()
	_redo.clear()
	save_snapshot()


func _empty_pattern() -> Dictionary:
	var d := {"pattern": [], "velocity": [], "rolls": [], "melody": [], "bass": []}
	for t in TRACKS.size():
		var on: Array = []
		on.resize(STEPS)
		on.fill(false)
		var vel: Array = []
		vel.resize(STEPS)
		vel.fill(DEFAULT_VEL)
		var rl: Array = []
		rl.resize(STEPS)
		rl.fill(1)
		d.pattern.append(on)
		d.velocity.append(vel)
		d.rolls.append(rl)
	for s in STEPS:
		d.melody.append([])
		d.bass.append(BASS_DEFAULT)
	return d


func _bind(i: int) -> void:
	current_pattern = i
	var d: Dictionary = patterns[i]
	pattern = d.pattern
	velocity = d.velocity
	rolls = d.rolls
	melody = d.melody
	bass = d.bass


func _setup_buses() -> void:
	# "Beat" is the drum group of the Beat track: kick, snare, hat and clap send into it
	for track_name in ["Beat"] + TRACKS + ["Keys"]:
		var idx := AudioServer.get_bus_index(track_name)
		if idx == -1:
			idx = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, track_name)
		AudioServer.set_bus_send(idx, "Beat" if track_name in DRUM_BUSES else "Master")
		if AudioServer.get_bus_effect_count(idx) == 0:
			var hp := AudioEffectHighPassFilter.new()
			hp.cutoff_hz = 180.0
			AudioServer.add_bus_effect(idx, hp, FX_LOCUT)
			AudioServer.set_bus_effect_enabled(idx, FX_LOCUT, false)
			var rev := AudioEffectReverb.new()
			rev.room_size = 0.6
			rev.damping = 0.4
			rev.wet = 0.0
			rev.dry = 1.0
			AudioServer.add_bus_effect(idx, rev, FX_REVERB)
			AudioServer.set_bus_effect_enabled(idx, FX_REVERB, false)
			AudioServer.add_bus_effect(idx, AudioEffectPanner.new(), FX_PAN)
	# Protect ears and speakers: the meters still show when you'd clip.
	if AudioServer.get_bus_effect_count(0) == 0 and ClassDB.class_exists("AudioEffectHardLimiter"):
		var lim: AudioEffect = ClassDB.instantiate("AudioEffectHardLimiter")
		AudioServer.add_bus_effect(0, lim)


# ---------- Patterns ----------

func select_pattern(i: int) -> void:
	_bind(clampi(i, 0, PATTERNS - 1))
	pattern_selected.emit(current_pattern)
	pattern_changed.emit()


## Copy the current pattern into the next one and switch to it (to build a variation).
func clone_to_next() -> int:
	var dst := (current_pattern + 1) % PATTERNS
	checkpoint()
	patterns[dst] = patterns[current_pattern].duplicate(true)
	dirty = true
	select_pattern(dst)
	return dst



func load_default_pattern() -> void:
	checkpoint()
	_clear_current()
	for s in [0, 7, 10]:
		pattern[0][s] = true
	for s in [4, 12]:
		pattern[1][s] = true
	for s in range(0, STEPS, 2):
		pattern[2][s] = true
	pattern[2][11] = true
	velocity[2][11] = 0.45
	pattern[3][12] = true
	for s in [0, 10]:
		pattern[4][s] = true
	dirty = true
	pattern_changed.emit()


func clear() -> void:
	checkpoint()
	_clear_current()
	dirty = true
	pattern_changed.emit()


func _clear_current() -> void:
	for t in TRACKS.size():
		pattern[t].fill(false)
		velocity[t].fill(DEFAULT_VEL)
		rolls[t].fill(1)
	for s in STEPS:
		melody[s].clear()
		bass[s] = BASS_DEFAULT


func toggle(track: int, step: int) -> bool:
	set_step(track, step, not pattern[track][step])
	return pattern[track][step]


func set_step(track: int, step: int, on: bool) -> void:
	pattern[track][step] = on
	if not on:
		velocity[track][step] = DEFAULT_VEL
		rolls[track][step] = 1
	dirty = true
	pattern_changed.emit()


func set_velocity(track: int, step: int, v: float) -> void:
	velocity[track][step] = clampf(v, 0.1, 1.0)
	if not pattern[track][step]:
		pattern[track][step] = true
	dirty = true
	pattern_changed.emit()


## Cycles 1 → 2 → 3 → 4 → 1 hits inside one step (hi-hat rolls).
func cycle_roll(track: int, step: int) -> int:
	var r: int = rolls[track][step] % MAX_ROLL + 1
	rolls[track][step] = r
	pattern[track][step] = true
	dirty = true
	pattern_changed.emit()
	return r


func set_roll(track: int, step: int, r: int) -> void:
	rolls[track][step] = clampi(r, 1, MAX_ROLL)
	pattern[track][step] = true
	dirty = true
	pattern_changed.emit()


func set_swing(v: float) -> void:
	swing = clampf(v, 0.0, 0.6)
	dirty = true


func set_glide(on: bool) -> void:
	glide = on
	dirty = true
	pattern_changed.emit()


# ---------- Melody (piano roll) ----------

func set_note(step: int, semitone: int, on: bool) -> void:
	var notes: Array = melody[step]
	if on and not semitone in notes:
		notes.append(semitone)
	elif not on:
		notes.erase(semitone)
	dirty = true
	pattern_changed.emit()


func has_note(step: int, semitone: int) -> bool:
	return semitone in melody[step]


func note_count() -> int:
	var n := 0
	for st in melody:
		n += st.size()
	return n


func off_scale_notes(scale: Array) -> int:
	var n := 0
	for st in melody:
		for semi in st:
			if not semi in scale:
				n += 1
	return n


## 808 lane: one note per step. Placing a note also triggers the 808 on that step.
func set_bass(step: int, semitone: int, on: bool) -> void:
	if on:
		bass[step] = semitone
		pattern[BASS][step] = true
	else:
		pattern[BASS][step] = false
		bass[step] = BASS_DEFAULT
	dirty = true
	pattern_changed.emit()


func has_bass(step: int, semitone: int) -> bool:
	return pattern[BASS][step] and bass[step] == semitone


func bass_pitches() -> int:
	var seen := {}
	for s in STEPS:
		if pattern[BASS][s]:
			seen[bass[s]] = true
	return seen.size()


func ghost_notes(track: int) -> int:
	var n := 0
	for s in STEPS:
		if pattern[track][s] and velocity[track][s] < GHOST_VEL:
			n += 1
	return n


func roll_count(track: int) -> int:
	var n := 0
	for s in STEPS:
		if pattern[track][s] and rolls[track][s] > 1:
			n += 1
	return n


func preview_note(semitone: int) -> void:
	var k := _keys[_key_rr]
	_key_rr = (_key_rr + 1) % _keys.size()
	k.pitch_scale = pow(2.0, semitone / 12.0)
	k.play()
	_meter("Keys", KEYS_AMP)


func preview_bass(semitone: int) -> void:
	var p := _players[BASS]
	p.stop()
	p.pitch_scale = _bass_scale(semitone)
	p.volume_db = 0.0
	p.play()


func _bass_scale(semitone: int) -> float:
	return pow(2.0, (semitone - BASS_DEFAULT) / 12.0)


func set_instrument(id: String) -> void:
	instrument = id
	var s := DrumSynth.instrument(id)
	for k in _keys:
		k.stream = s


func set_kit(id: String) -> void:
	kit_id = id
	var streams := DrumSynth.kit(id)
	for i in TRACKS.size():
		_players[i].stream = streams[i]


# ---------- Timeline (LOOPR 3) ----------

## Change the timeline as one undoable step. `fn` edits `project`; no-op edits leave no undo entry.
func edit(fn: Callable) -> Variant:
	var before := snapshot()
	var res = fn.call()
	if project.to_dict() == before.project:
		return res
	_undo.append(before)
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()
	_redo.clear()
	dirty = true
	timeline_changed.emit()
	pattern_changed.emit()
	return res


## Song end in steps (0 = empty timeline).
func song_steps() -> int:
	return int(ceil(float(project.end_tick()) / DawProject.TPS))


## How "finished" the song is: filled bars and how many different patterns it uses.
func arrangement() -> Dictionary:
	return project.arrangement(patterns)


## Where the playhead is, in ticks (smooth while playing).
func playhead_tick() -> float:
	if playing and song_mode and play_step >= 0:
		return play_step * DawProject.TPS + clampf(_acc / step_length(), 0.0, 1.0) * DawProject.TPS
	return start_step * DawProject.TPS


## Click in the ruler: move the playhead (keeps playing from there).
func seek(tick: int) -> void:
	start_step = clampi(tick / DawProject.TPS, 0, DawProject.MAX_BARS * DawProject.STEPS_PER_BAR - 1)
	if playing and song_mode:
		play_step = start_step - 1
		_acc = step_length()
	timeline_changed.emit()


## Track header: volume / pan / mute / solo, stored in the project and pushed to the buses.
func set_track_mix(track_id: int, key: String, value: Variant) -> void:
	var t := project.track(track_id)
	if t.is_empty():
		return
	t[key] = value
	dirty = true
	apply_mix()
	timeline_changed.emit()


func apply_mix() -> void:
	_solo_tracks.clear()
	for t in project.tracks:
		var idx := AudioServer.get_bus_index(str(t.bus))
		if idx < 0:
			continue
		set_volume(idx, float(t.volume))
		set_pan(idx, float(t.pan))
		_muted[idx] = bool(t.mute)
		if t.solo:
			_solo_tracks[idx] = true
	_apply_mutes()


func set_song_mode(on: bool) -> void:
	song_mode = on
	if playing:
		play()


# ---------- Undo / save / crash ----------

func snapshot() -> Dictionary:
	return {
		"version": DawProject.VERSION, "patterns": patterns.duplicate(true), "current": current_pattern,
		"project": project.to_dict() if project else {},
		"bpm": bpm, "swing": swing, "glide": glide,
		# legacy keys (tests / older saves read these)
		"pattern": pattern.duplicate(true), "melody": melody.duplicate(true),
	}


func restore(snap: Dictionary) -> void:
	if snap.has("patterns"):
		patterns = snap.patterns.duplicate(true)
		swing = snap.get("swing", 0.0)
		glide = snap.get("glide", false)
		_bind(int(snap.get("current", 0)))
		if snap.has("project") and not (snap.project as Dictionary).is_empty():
			if project == null:
				project = DawProject.create()
			project.load_dict(snap.project)
		else:
			# a v0.6 snapshot: the 8-bar playlist becomes regions (one-time migration)
			project = DawProject.from_v06(patterns, snap.get("playlist", []), current_pattern)
		apply_mix()
	else:
		_bind(current_pattern)
		for t in TRACKS.size():
			for s in STEPS:
				pattern[t][s] = snap.pattern[t][s]
		for s in STEPS:
			melody[s] = snap.melody[s].duplicate()
	bpm = snap.bpm
	pattern_selected.emit(current_pattern)
	timeline_changed.emit()
	pattern_changed.emit()


## Call once before a user edit (a click or a drag) so CTRL+Z can take it back.
func checkpoint() -> void:
	_undo.append(snapshot())
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()
	_redo.clear()


func can_undo() -> bool:
	return not _undo.is_empty()


func undo() -> bool:
	if _undo.is_empty():
		return false
	_redo.append(snapshot())
	restore(_undo.pop_back())
	dirty = true
	pattern_changed.emit()
	return true


func can_redo() -> bool:
	return not _redo.is_empty()


## Ctrl+Shift+Z / Ctrl+Y: take back an undo.
func redo() -> bool:
	if _redo.is_empty():
		return false
	_undo.append(snapshot())
	restore(_redo.pop_back())
	dirty = true
	pattern_changed.emit()
	return true


func save_snapshot() -> void:
	_saved = snapshot()
	dirty = false
	pattern_changed.emit()


func restore_saved() -> void:
	if not _saved.is_empty():
		restore(_saved)
	_undo.clear()
	_redo.clear()
	dirty = false
	pattern_changed.emit()


# ---------- Transport ----------

func step_length() -> float:
	return 60.0 / bpm / 4.0


func play() -> void:
	playing = true
	_acc = 0.0
	_pending.clear()
	current_step = -1
	play_step = start_step - 1
	if project.cycle.on and (start_step * DawProject.TPS < int(project.cycle.start) or start_step * DawProject.TPS >= int(project.cycle.end)):
		play_step = int(project.cycle.start) / DawProject.TPS - 1
	_last_bass = -1
	_advance()
	play_state_changed.emit(true)


func stop() -> void:
	playing = false
	_pending.clear()
	current_step = -1
	play_step = -1  # like BandLab: stop jumps back to where you started
	step_changed.emit(-1)
	play_state_changed.emit(false)


func toggle_play() -> void:
	if playing:
		stop()
	else:
		play()


func preview(track: int) -> void:
	if track == BASS:
		preview_bass(BASS_DEFAULT)
		return
	_players[track].volume_db = 0.0
	_players[track].play()
	_meter(TRACKS[track], AMP[TRACKS[track]])


## The pattern the Beat track is playing right now (for the step highlight in the Beat Pad).
func playing_pattern() -> int:
	if song_mode and play_step >= 0:
		var src := project.source_at(project.track_of_type("beat"), play_step * DawProject.TPS)
		return int(src.get("pattern", -1))
	return current_pattern


func _process(delta: float) -> void:
	# meters fall back
	var fall := exp(-delta * 7.0)
	for k in levels.keys():
		levels[k] *= fall
	master_level *= fall
	clip_timer = maxf(clip_timer - delta, 0.0)
	if not playing:
		return
	var i := _pending.size() - 1
	while i >= 0:
		_pending[i][0] -= delta
		if _pending[i][0] <= 0.0:
			var cb: Callable = _pending[i][1]
			_pending.remove_at(i)
			cb.call()
		i -= 1
	_acc += delta
	var len := step_length()
	while _acc >= len:
		_acc -= len
		_advance()


func _advance() -> void:
	if not song_mode:
		current_step = (current_step + 1) % STEPS
		_trigger_step(current_pattern, current_step)
		step_changed.emit(current_step)
		return
	play_step += 1
	var tps := DawProject.TPS
	if project.cycle.on and int(project.cycle.end) > int(project.cycle.start):
		if play_step * tps >= int(project.cycle.end) or play_step * tps < int(project.cycle.start):
			play_step = int(project.cycle.start) / tps
	else:
		var end := maxi(song_steps(), STEPS)
		if play_step >= end:
			play_step = 0
	current_step = play_step % STEPS
	var peak := 0.0
	var swing_off := swing * step_length() * 0.66 if play_step % 2 == 1 else 0.0
	for t in project.tracks:
		var src := project.source_at(t, play_step * tps)
		if src.is_empty():
			continue
		_trigger_layer(str(t.type), int(src.pattern), int(src.step), swing_off)
		peak += layer_peak(str(t.type), int(src.pattern), int(src.step))
	peak *= 0.0 if AudioServer.is_bus_mute(0) else get_volume(0)
	_schedule(swing_off, func():
		master_level = maxf(master_level, peak)
		if peak > 1.0:
			clip_timer = 1.2)
	step_changed.emit(current_step)


func _trigger_step(p: int, s: int) -> void:
	var offset := swing * step_length() * 0.66 if s % 2 == 1 else 0.0
	for layer in ["beat", "bass", "instrument"]:
		_trigger_layer(layer, p, s, offset)
	var peak := step_peak(p, s)
	_schedule(offset, func():
		master_level = maxf(master_level, peak)
		if peak > 1.0:
			clip_timer = 1.2)


## One layer of a pattern step: beat = kick/snare/hat/clap, bass = the 808 row, instrument = the melody.
func _trigger_layer(layer: String, p: int, s: int, offset: float) -> void:
	var d: Dictionary = patterns[p]
	var len := step_length()
	if layer == "instrument":
		for semi in d.melody[s]:
			_schedule(offset, preview_note.bind(int(semi)))
		return
	var rows := [BASS] if layer == "bass" else [0, 1, 2, 3]
	for t in rows:
		if not d.pattern[t][s]:
			continue
		var vel: float = d.velocity[t][s]
		var n: int = d.rolls[t][s]
		for k in n:
			var at: float = offset + k * len / n
			var v := vel * (1.0 if k == 0 else 0.85)
			if t == BASS:
				_schedule(at, _hit_bass.bind(int(d.bass[s]), v))
			else:
				_schedule(at, _hit.bind(t, v))


func _schedule(at: float, cb: Callable) -> void:
	if at <= 0.0005:
		cb.call()
	else:
		_pending.append([at, cb])


func _hit(t: int, vel: float) -> void:
	var p := _players[t]
	p.volume_db = linear_to_db(vel / DEFAULT_VEL)
	p.play()
	_meter(TRACKS[t], AMP[TRACKS[t]] * vel / DEFAULT_VEL)


func _hit_bass(semi: int, vel: float) -> void:
	var p := _players[BASS]
	p.stop()  # 808 choke: a new note cuts the tail
	p.volume_db = linear_to_db(vel / DEFAULT_VEL)
	var target := _bass_scale(semi)
	if glide and _last_bass >= 0 and _last_bass != semi:
		p.pitch_scale = _bass_scale(_last_bass)
		var tw := create_tween()
		tw.tween_property(p, "pitch_scale", target, minf(step_length() * 0.9, 0.12))
	else:
		p.pitch_scale = target
	p.play()
	_last_bass = semi
	_meter("808", AMP["808"] * vel / DEFAULT_VEL)


func _meter(bus_name: String, amp: float) -> void:
	levels[bus_name] = maxf(levels.get(bus_name, 0.0), amp * _gain(bus_name))


# ---------- Level model (meters, clip warning, judge) ----------

func _gain(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0 or AudioServer.is_bus_mute(idx):
		return 0.0
	var g := get_volume(idx)
	if bus_name in DRUM_BUSES:
		g *= _gain("Beat")  # through the Beat track's fader
	return g


## Estimated peak (1.0 = 0 dBFS) of one step of a pattern, after faders and master.
func step_peak(p: int, s: int) -> float:
	var sum := 0.0
	for layer in ["beat", "bass", "instrument"]:
		sum += layer_peak(layer, p, s)
	return sum * (0.0 if AudioServer.is_bus_mute(0) else get_volume(0))


## Peak of one layer of a pattern step (before the master fader).
func layer_peak(layer: String, p: int, s: int) -> float:
	var d: Dictionary = patterns[p]
	if layer == "instrument":
		var n: int = d.melody[s].size()
		return KEYS_AMP * (1.0 + 0.5 * (n - 1)) * _gain("Keys") if n > 0 else 0.0
	var sum := 0.0
	for t in ([BASS] if layer == "bass" else [0, 1, 2, 3]):
		if d.pattern[t][s]:
			sum += AMP[TRACKS[t]] * float(d.velocity[t][s]) / DEFAULT_VEL * _gain(TRACKS[t])
	return sum


func peak_estimate(p: int = -1) -> float:
	if p < 0:
		p = current_pattern
	var m := 0.0
	for s in STEPS:
		m = maxf(m, step_peak(p, s))
	return m


func peak_db(p: int = -1) -> float:
	var v := peak_estimate(p)
	return -80.0 if v <= 0.0001 else linear_to_db(v)


# ---------- Mixer ----------

func bus_index(track: int) -> int:
	return AudioServer.get_bus_index(TRACKS[track])


func set_volume(bus_idx: int, linear: float) -> void:
	AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(linear, 0.0001)))


func get_volume(bus_idx: int) -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(bus_idx))


func set_mute(bus_idx: int, muted: bool) -> void:
	_muted[bus_idx] = muted
	_apply_mutes()


func is_muted(bus_idx: int) -> bool:
	return bool(_muted.get(bus_idx, false))


## Solo: only soloed channels sound (master is never affected).
func set_solo(bus_idx: int, on: bool) -> void:
	if on:
		_solo[bus_idx] = true
	else:
		_solo.erase(bus_idx)
	_apply_mutes()


func is_solo(bus_idx: int) -> bool:
	return _solo.has(bus_idx)


func _apply_mutes() -> void:
	AudioServer.set_bus_mute(0, is_muted(0))
	var solos := _solo.duplicate()
	solos.merge(_solo_tracks)
	var beat := AudioServer.get_bus_index("Beat")
	for name in ["Beat"] + TRACKS + ["Keys"]:
		var idx := AudioServer.get_bus_index(name)
		var heard := solos.is_empty() or solos.has(idx)
		if name in DRUM_BUSES and solos.has(beat):
			heard = true  # the Beat track is soloed: all its drums play
		if name == "Beat" and DRUM_BUSES.any(func(n): return solos.has(AudioServer.get_bus_index(n))):
			heard = true  # a single drum is soloed: its group must stay open
		AudioServer.set_bus_mute(idx, is_muted(idx) or not heard)


func set_pan(bus_idx: int, pan: float) -> void:
	var fx := AudioServer.get_bus_effect(bus_idx, FX_PAN) as AudioEffectPanner
	if fx:
		fx.pan = clampf(pan, -1.0, 1.0)


func get_pan(bus_idx: int) -> float:
	var fx := AudioServer.get_bus_effect(bus_idx, FX_PAN) as AudioEffectPanner
	return fx.pan if fx else 0.0


## Reverb send, 0..0.6.
func set_reverb(bus_idx: int, wet: float) -> void:
	var fx := AudioServer.get_bus_effect(bus_idx, FX_REVERB) as AudioEffectReverb
	if fx:
		fx.wet = clampf(wet, 0.0, 0.6)
		AudioServer.set_bus_effect_enabled(bus_idx, FX_REVERB, fx.wet > 0.001)


func get_reverb(bus_idx: int) -> float:
	var fx := AudioServer.get_bus_effect(bus_idx, FX_REVERB) as AudioEffectReverb
	if fx == null or not AudioServer.is_bus_effect_enabled(bus_idx, FX_REVERB):
		return 0.0
	return fx.wet


func set_locut(bus_idx: int, on: bool) -> void:
	AudioServer.set_bus_effect_enabled(bus_idx, FX_LOCUT, on)


func get_locut(bus_idx: int) -> bool:
	return AudioServer.get_bus_effect_count(bus_idx) > FX_LOCUT and AudioServer.is_bus_effect_enabled(bus_idx, FX_LOCUT)
