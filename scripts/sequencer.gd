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
signal take_done(rec: Dictionary)  # a vocal take reached the end of its range
signal take_aborted  # stopped (or crashed) mid-take
signal fx_changed  # an insert effect, a preset or a pack changed
signal tune_changed  # PitchFix touched (also by undo/redo and loading)
signal mic_changed(active: bool, result: Dictionary)  # a mic recording started, or stopped with {ok, region, msg}

const MIC_BUS := "Mic"
const MIC_INPUT_LATENCY := 0.04  # seconds the interface adds on top of the output latency
const MIC_MAX_SECONDS := 60.0

const TRACKS: Array[String] = ["Kick", "Snare", "Hi-hat", "Clap", "808"]
const BASS := 4  # index of the 808 track
const STEPS := 16
const PATTERNS := 8  # clip slots: each region plays one layer of a slot (linked = same slot)
const PATTERN_NAMES := ["A", "B", "C", "D", "E", "F", "G", "H"]
const ROLL_ROWS := 25  # piano roll: two octaves, C to C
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
const FX_INSERT := 4  # first insert slot (EQ, compressor, delay ... chosen per track), after lo-cut, reverb, pan, drive
const FX_DRIVE := 3  # distortion, used on the 808 track ("drive" in the track header data)

var bpm := 140.0
var swing := 0.0  # 0..0.6, delays every second 16th (of the clip you edit; every clip has its own)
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
var _bass_token := 0
var _key_tokens: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var _muted := {}
var _solo := {}  # mixer strips
var _solo_tracks := {}  # track headers

# LOOPR 3 F3: vocal playback, recording, count-in and metronome
var metronome := false
var count_in := 0  # steps of count-in left before the song starts
var rec := {}  # the take being recorded: {start_bar, bars, take, render, pos}
var _vocal: AudioStreamPlayer
var _sound: AudioStreamPlayer  # the Sounds track
var _sound_region := -1
var _sound_on := false
var _preview: AudioStreamPlayer
var mic_fake := PackedFloat32Array()  # tests: what the "microphone" hears (empty = the real one)
var _mic := {}  # a mic recording in progress: {tick, fx}
var _mic_player: AudioStreamPlayer
var _vocal_on := false
var _vocal_region := -1
var _vocal_render := {}
var _click: AudioStreamPlayer
var _click_hi: AudioStreamWAV
var _click_lo: AudioStreamWAV


func _ready() -> void:
	_setup_buses()
	_vocal = AudioStreamPlayer.new()
	_vocal.bus = "Vocal"
	add_child(_vocal)
	_sound = AudioStreamPlayer.new()
	_sound.bus = "Sounds"
	add_child(_sound)
	_preview = AudioStreamPlayer.new()
	_preview.bus = "Sounds"
	add_child(_preview)
	_click = AudioStreamPlayer.new()
	_click.volume_db = -4.0
	add_child(_click)
	_click_hi = VoiceSynth.click(true)
	_click_lo = VoiceSynth.click(false)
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
	for name in TRACKS + ["Keys", "Beat", "Vocal", "Sounds"]:
		levels[name] = 0.0
	_bind(0)
	load_default_pattern()
	project = DawProject.from_v06(patterns, [], current_pattern)
	Takes.set_tune(project.tune)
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
	_upgrade_clip(d)
	return d


## LOOPR 3 F2 clip fields (older patterns get them with defaults): per-clip swing, per-row mute/volume/pitch
## (Beat Editor), note length + velocity ("step:semi" -> value) and 808 length + per-note glide.
static func _upgrade_clip(d: Dictionary) -> void:
	if not d.has("swing"):
		d.swing = 0.0
	for k in ["row_mute", "row_vol", "row_pitch"]:
		if not d.has(k):
			var a: Array = []
			for t in 5:
				a.append(false if k == "row_mute" else (1.0 if k == "row_vol" else 0))
			d[k] = a
	if not d.has("note_len"):
		d.note_len = {}
	if not d.has("note_vel"):
		d.note_vel = {}
	if not d.has("bass_len"):
		var bl: Array = []
		bl.resize(16)
		bl.fill(0)  # 0 = let it ring until the next 808
		d.bass_len = bl
	if not d.has("bass_glide"):
		var bg: Array = []
		bg.resize(16)
		bg.fill(false)
		d.bass_glide = bg


func _bind(i: int) -> void:
	current_pattern = i
	var d: Dictionary = patterns[i]
	_upgrade_clip(d)
	swing = float(d.swing)
	pattern = d.pattern
	velocity = d.velocity
	rolls = d.rolls
	melody = d.melody
	bass = d.bass


func _setup_buses() -> void:
	# "Beat" is the drum group of the Beat track: kick, snare, hat and clap send into it
	for track_name in ["Beat"] + TRACKS + ["Keys", "Vocal", "Sounds"]:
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
			if track_name == "Vocal":  # a bit of room on the voice by default
				(AudioServer.get_bus_effect(idx, FX_REVERB) as AudioEffectReverb).room_size = 0.35
				set_reverb(idx, 0.18)
		if AudioServer.get_bus_effect_count(idx) == 3:
			var dist := AudioEffectDistortion.new()
			dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
			dist.drive = 0.0
			AudioServer.add_bus_effect(idx, dist, FX_DRIVE)
			AudioServer.set_bus_effect_enabled(idx, FX_DRIVE, false)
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
	var d: Dictionary = patterns[current_pattern]
	for k in ["swing", "row_mute", "row_vol", "row_pitch", "note_len", "note_vel", "bass_len", "bass_glide"]:
		d.erase(k)
	_upgrade_clip(d)
	swing = 0.0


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
	patterns[current_pattern].swing = swing
	dirty = true


## PitchFix settings (undoable). The vocal renders pick them up through Takes.set_tune.
func set_tune(key: String, value: Variant) -> void:
	edit(func():
		project.tune[key] = value
		Takes.set_tune(project.tune)
		for c in project.clips.values():
			for t in c.takes:
				Takes.refresh(t)
		return true)
	tune_changed.emit()


func set_glide(on: bool) -> void:
	glide = on
	dirty = true
	pattern_changed.emit()


# ---------- Melody (piano roll) ----------

func set_note(step: int, semitone: int, on: bool) -> void:
	var notes: Array = melody[step]
	var key := "%d:%d" % [step, semitone]
	if on and not semitone in notes:
		notes.append(semitone)
	elif not on:
		notes.erase(semitone)
		patterns[current_pattern].note_len.erase(key)
		patterns[current_pattern].note_vel.erase(key)
	dirty = true
	pattern_changed.emit()


## Piano roll: how many steps a note lasts (1..16) and how hard it plays (0.1..1).
func set_note_len(step: int, semitone: int, steps: int) -> void:
	if has_note(step, semitone):
		var room := STEPS - step
		for s1 in range(step + 1, STEPS):
			if has_note(s1, semitone):
				room = s1 - step  # same pitch again later: stop before it
				break
		patterns[current_pattern].note_len["%d:%d" % [step, semitone]] = clampi(steps, 1, room)
		dirty = true
		pattern_changed.emit()


func note_len(step: int, semitone: int) -> int:
	return int(patterns[current_pattern].note_len.get("%d:%d" % [step, semitone], 1))


func set_note_vel(step: int, semitone: int, v: float) -> void:
	if has_note(step, semitone):
		patterns[current_pattern].note_vel["%d:%d" % [step, semitone]] = clampf(v, 0.1, 1.0)
		dirty = true
		pattern_changed.emit()


func note_vel(step: int, semitone: int) -> float:
	return float(patterns[current_pattern].note_vel.get("%d:%d" % [step, semitone], DEFAULT_VEL))


## The note (head step) that covers `step` at this pitch, or -1.
func note_at(step: int, semitone: int) -> int:
	for s0 in range(step, -1, -1):
		if has_note(s0, semitone):
			return s0 if s0 + note_len(s0, semitone) > step else -1
	return -1


## 808 note length in steps (0 = ring until the next 808) and slide into this note.
func set_bass_len(step: int, steps: int) -> void:
	var room := STEPS - step
	for s1 in range(step + 1, STEPS):
		if pattern[BASS][s1]:
			room = s1 - step  # mono: the next 808 cuts it anyway
			break
	patterns[current_pattern].bass_len[step] = clampi(steps, 0, room)
	dirty = true
	pattern_changed.emit()


func set_bass_glide(step: int, on: bool) -> void:
	patterns[current_pattern].bass_glide[step] = on
	dirty = true
	pattern_changed.emit()


## The 808 note (head step) that covers `step` at this pitch, or -1 (mono: the next note cuts it).
func bass_at(step: int, semitone: int) -> int:
	for s0 in range(step, -1, -1):
		if pattern[BASS][s0]:
			if bass[s0] != semitone:
				return -1
			var l := int(patterns[current_pattern].bass_len[s0])
			return s0 if l > 0 and s0 + l > step or s0 == step else -1
	return -1


## Beat Editor row settings (per clip): mute, volume (0..1.5), pitch (-12..12 semitones).
func set_row(track: int, key: String, value: Variant) -> void:
	patterns[current_pattern][key][track] = value
	dirty = true
	pattern_changed.emit()


func row(track: int, key: String) -> Variant:
	return patterns[current_pattern][key][track]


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
			if not posmod(int(semi), 12) in scale:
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
		patterns[current_pattern].bass_len[step] = 0
		patterns[current_pattern].bass_glide[step] = false
	dirty = true
	pattern_changed.emit()


## 808 notes that slide in (per-note glide).
func slide_count() -> int:
	var n := 0
	for s0 in STEPS:
		if pattern[BASS][s0] and patterns[current_pattern].bass_glide[s0]:
			n += 1
	return n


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


func preview_note(semitone: int, vel := DEFAULT_VEL, dur := 0.0) -> void:
	var i := _key_rr
	var k := _keys[i]
	_key_rr = (_key_rr + 1) % _keys.size()
	k.pitch_scale = pow(2.0, semitone / 12.0)
	k.volume_db = linear_to_db(maxf(vel, 0.001) / DEFAULT_VEL)
	k.play()
	_key_tokens[i] += 1
	if dur > 0.0:
		var tok: int = _key_tokens[i]
		_schedule(dur, func(): if _key_tokens[i] == tok: k.stop())  # note length: cut it at the end
	_meter("Keys", KEYS_AMP * vel / DEFAULT_VEL)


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
	Takes.locked = not pitchfix_unlocked()
	_solo_tracks.clear()
	for t in project.tracks:
		var idx := AudioServer.get_bus_index(str(t.bus))
		if idx < 0:
			continue
		set_volume(idx, float(t.volume))
		set_pan(idx, float(t.pan))
		_set_drive(idx, float(t.get("drive", 0.0)))
		_sync_fx(idx, t.get("fx", []))
		_muted[idx] = bool(t.mute)
		if t.solo:
			_solo_tracks[idx] = true
	_apply_mutes()


func _set_drive(idx: int, amount: float) -> void:
	if AudioServer.get_bus_effect_count(idx) <= FX_DRIVE:
		return
	var dist := AudioServer.get_bus_effect(idx, FX_DRIVE) as AudioEffectDistortion
	if dist:
		dist.drive = clampf(amount, 0.0, 0.95)
		dist.post_gain = -9.0 * amount  # louder, not much hotter
	AudioServer.set_bus_effect_enabled(idx, FX_DRIVE, amount > 0.01)


# ---------- LOOPR 3 F4b: insert effects per track + presets ----------

## A preset is a chain of [type, knob, knob, knob]. It needs every effect type in it to be unlocked (packs, see Shop).
const FX_PRESETS := {
	"Trap Vox": {"track": "vocal", "chain": [["eq", 0.28, 0.5, 0.68], ["comp", 0.6, 0.45, 0.8], ["delay", 0.0, 0.3, 0.22], ["reverb", 0.4, 0.3, 0.5]]},
	"Clean Vox": {"track": "vocal", "chain": [["eq", 0.35, 0.5, 0.6], ["comp", 0.4, 0.4, 0.7]]},
	"Boom Bap Drums": {"track": "beat", "chain": [["eq", 0.6, 0.45, 0.4], ["comp", 0.55, 0.4, 0.6]]},
	"Drill 808": {"track": "bass", "chain": [["sat", 0.5, 0.45, 0.35], ["eq", 0.62, 0.4, 0.3], ["comp", 0.5, 0.4, 0.6]]},
	"Dark Pad": {"track": "instrument", "chain": [["chorus", 0.4, 0.5, 0.5], ["delay", 1.0, 0.4, 0.2], ["reverb", 0.8, 0.5, 0.6]]},
}
const FX_NAMES := {"eq": "EQ", "comp": "Compressor", "reverb": "Reverb", "delay": "Delay", "sat": "Saturation", "chorus": "Chorus"}
const FX_KNOBS := {
	"eq": ["LOW", "MID", "HIGH"], "comp": ["AMOUNT", "MAKEUP", "MIX"], "reverb": ["SIZE", "WET", "DAMP"],
	"delay": ["TIME", "FEEDBACK", "WET"], "sat": ["DRIVE", "LEVEL", "TONE"], "chorus": ["WIDTH", "WET", "DEPTH"],
}
var owned_fn := Callable()  # returns the upgrades the player owns (set by main); without it everything is unlocked
var _fx_sig := {}  # bus index -> types of the insert chain currently built
var _packs_sig := ""


func owned() -> Array:
	if owned_fn.is_valid():
		return owned_fn.call()
	return Shop.ITEMS.filter(func(it): return bool(it.get("pack", false))).map(func(it): return it.id)


func fx_unlocked(type: String) -> bool:
	return Shop.fx_unlocked(type, owned())


func pitchfix_unlocked() -> bool:
	return Shop.PITCHFIX_PACK in owned()


## Presets for a track type that the owned packs allow.
func fx_presets_for(track_type: String) -> Array:
	var out: Array = []
	for name in FX_PRESETS.keys():
		var pr: Dictionary = FX_PRESETS[name]
		if str(pr.track) == track_type and (pr.chain as Array).all(func(c): return fx_unlocked(str(c[0]))):
			out.append(name)
	return out


## Call when the player's upgrades may have changed (a pack was bought): re-sync the buses and the UI.
func refresh_packs() -> void:
	var sig := str(owned())
	if sig != _packs_sig:
		_packs_sig = sig
		apply_mix()
		fx_changed.emit()


func set_fx_type(track_id: int, slot: int, type: String) -> void:
	edit(func():
		var t := project.track(track_id)
		if t.is_empty() or slot < 0 or slot >= DawProject.FX_SLOTS or (type != "" and not (type in DawProject.FX_TYPES and fx_unlocked(type))):
			return false
		t.fx[slot] = {"type": type, "on": true, "p": [0.5, 0.5, 0.5]}
		apply_mix()
		return true)
	fx_changed.emit()


func set_fx_on(track_id: int, slot: int, on: bool) -> void:
	edit(func():
		project.track(track_id).fx[slot].on = on
		apply_mix()
		return true)
	fx_changed.emit()


## Knobs move the sound live (no undo step per nudge, like the faders).
func set_fx_param(track_id: int, slot: int, knob: int, v: float) -> void:
	var t := project.track(track_id)
	if t.is_empty():
		return
	t.fx[slot].p[knob] = clampf(v, 0.0, 1.0)
	dirty = true
	apply_mix()


func apply_fx_preset(track_id: int, preset_name: String) -> bool:
	var t := project.track(track_id)
	if t.is_empty() or not preset_name in fx_presets_for(str(t.type)):
		return false
	edit(func():
		var fx: Array = DawProject.empty_fx()
		var chain: Array = FX_PRESETS[preset_name].chain
		for i in mini(chain.size(), DawProject.FX_SLOTS):
			fx[i] = {"type": chain[i][0], "on": true, "p": [chain[i][1], chain[i][2], chain[i][3]]}
		t.fx = fx
		apply_mix()
		return true)
	fx_changed.emit()
	return true


func _sync_fx(idx: int, fx: Array) -> void:
	var want: Array = fx.filter(func(s): return str(s.type) != "" and fx_unlocked(str(s.type)))
	var sig: Array = want.map(func(s): return str(s.type))
	var n := AudioServer.get_bus_effect_count(idx)
	if n < FX_INSERT:
		return
	if _fx_sig.get(idx, []) != sig or n != FX_INSERT + want.size():
		while AudioServer.get_bus_effect_count(idx) > FX_INSERT:
			AudioServer.remove_bus_effect(idx, AudioServer.get_bus_effect_count(idx) - 1)
		for s in want:
			AudioServer.add_bus_effect(idx, _fx_make(str(s.type)))
		_fx_sig[idx] = sig
	for i in want.size():
		_fx_set(AudioServer.get_bus_effect(idx, FX_INSERT + i), str(want[i].type), want[i].p)
		AudioServer.set_bus_effect_enabled(idx, FX_INSERT + i, bool(want[i].on))


func _fx_make(type: String) -> AudioEffect:
	match type:
		"eq":
			return AudioEffectEQ6.new()
		"comp":
			return AudioEffectCompressor.new()
		"reverb":
			return AudioEffectReverb.new()
		"delay":
			return AudioEffectDelay.new()
		"sat":
			var d := AudioEffectDistortion.new()
			d.mode = AudioEffectDistortion.MODE_OVERDRIVE
			return d
		_:
			return AudioEffectChorus.new()


func _fx_set(e: AudioEffect, type: String, p: Array) -> void:
	var a := float(p[0])
	var b := float(p[1])
	var c := float(p[2])
	match type:
		"eq":
			var q := e as AudioEffectEQ6
			var gains := [(a - 0.5) * 24.0, (a - 0.5) * 24.0, (b - 0.5) * 24.0, (b - 0.5) * 24.0, (c - 0.5) * 24.0, (c - 0.5) * 24.0]
			for i in 6:
				q.set_band_gain_db(i, gains[i])
		"comp":
			var q := e as AudioEffectCompressor
			q.threshold = -6.0 - a * 30.0
			q.ratio = 1.5 + a * 6.5
			q.gain = b * 12.0
			q.mix = clampf(0.4 + c * 0.6, 0.0, 1.0)
		"reverb":
			var q := e as AudioEffectReverb
			q.room_size = a
			q.damping = c
			q.wet = b * 0.7
			q.dry = 1.0
		"delay":
			var q := e as AudioEffectDelay
			var beat_ms := 60000.0 / bpm
			q.tap1_active = true
			q.tap1_delay_ms = beat_ms * [0.5, 1.0, 0.75][mini(int(a * 2.999), 2)]
			q.tap1_level_db = linear_to_db(maxf(c * 0.8, 0.001))
			q.tap2_active = false
			q.feedback_active = true
			q.feedback_level_db = linear_to_db(maxf(b * 0.7, 0.001))
			q.dry = 1.0
		"sat":
			var q := e as AudioEffectDistortion
			q.drive = a * 0.9
			q.keep_hf_hz = lerpf(800.0, 16000.0, c)
			q.post_gain = -a * 8.0 + (b - 0.5) * 12.0
		_:
			var q := e as AudioEffectChorus
			q.voice_count = 2
			for v in 2:
				q.set_voice_delay_ms(v, 14.0 + v * 8.0)
				q.set_voice_rate_hz(v, 0.3 + a * 1.8 + v * 0.2)
				q.set_voice_depth_ms(v, 1.0 + c * 6.0)
				q.set_voice_level_db(v, -6.0)
				q.set_voice_pan(v, -0.6 + v * 1.2)
			q.wet = b * 0.8
			q.dry = 1.0


# ---------- Clips: linked vs unique (LOOPR 3 F2) ----------

const LAYER_TYPES := ["beat", "instrument", "bass"]


## How many regions on that layer's track play this clip slot (2+ = linked: an edit shows in all of them).
func linked_count(layer: String, p: int) -> int:
	var t := project.track_of_type(layer)
	var n := 0
	for r in t.get("regions", []):
		if int(r.pattern) == p:
			n += 1
	return n


## A clip slot with nothing in `layer` and no region on that track, or -1. Fully unused slots come first.
func free_slot(layer: String) -> int:
	var fallback := -1
	for i in PATTERNS:
		if linked_count(layer, i) > 0 or not DawProject.layer_empty(patterns[i], layer):
			continue
		var unused := true
		for other in LAYER_TYPES:
			if linked_count(other, i) > 0 or not DawProject.layer_empty(patterns[i], other):
				unused = false
		if unused:
			return i
		if fallback < 0:
			fallback = i
	return fallback


## Studio View "Make Unique": the region gets its own copy of its clip, so edits stop showing in the copies.
## Returns the new clip slot (or -1: not linked / no free slot). One undo step.
func make_unique(rid: int) -> int:
	var t := project.track_of_region(rid)
	var r := project.region(rid)
	if t.is_empty() or r.is_empty():
		return -1
	var layer := str(t.type)
	var src := int(r.pattern)
	if linked_count(layer, src) < 2:
		return -1
	if layer == "vocal":  # takes: copy the clip (takes + comp) under a new id
		var c := project.clip(src)
		if c.is_empty():
			return -1
		return int(edit(func():
			var nid := project.new_clip(int(c.bars), int(c.start_bar))
			var copy := project.clip(nid)
			copy.takes = (c.takes as Array).duplicate(true)
			copy.comp = (c.comp as Array).duplicate()
			r.pattern = nid
			return nid))
	var dst := free_slot(layer)
	if dst < 0:
		return -1
	edit(func():
		_copy_layer(src, dst, layer)
		r.pattern = dst)
	select_pattern(dst)
	return dst


func _copy_layer(src: int, dst: int, layer: String) -> void:
	var a: Dictionary = patterns[src]
	var b: Dictionary = patterns[dst]
	var fresh := true
	for other in LAYER_TYPES:
		if other != layer and not DawProject.layer_empty(b, other):
			fresh = false
	if fresh:
		b.swing = a.swing  # an unused slot takes the feel along; a shared one keeps its own
	if layer == "instrument":
		b.melody = a.melody.duplicate(true)
		b.note_len = a.note_len.duplicate()
		b.note_vel = a.note_vel.duplicate()
	else:
		for t in ([BASS] if layer == "bass" else [0, 1, 2, 3]):
			b.pattern[t] = a.pattern[t].duplicate()
			b.velocity[t] = a.velocity[t].duplicate()
			b.rolls[t] = a.rolls[t].duplicate()
			for k in ["row_mute", "row_vol", "row_pitch"]:
				b[k][t] = a[k][t]
		if layer == "bass":
			b.bass = a.bass.duplicate()
			b.bass_len = a.bass_len.duplicate()
			b.bass_glide = a.bass_glide.duplicate()
	if dst == current_pattern:
		_bind(dst)


# ---------- Editor helpers (LOOPR 3 F2) ----------

## Move every note of a lane up/down. Refuses (false) when a note would leave the range.
func transpose(lane: String, semis: int) -> bool:
	if semis == 0:
		return false
	if lane == "melody":
		for st in melody:
			for n in st:
				if int(n) + semis < 0 or int(n) + semis >= ROLL_ROWS:
					return false
		checkpoint()
		var d: Dictionary = patterns[current_pattern]
		var nl := {}
		var nv := {}
		for s0 in STEPS:
			var moved: Array = []
			for n in melody[s0]:
				var key := "%d:%d" % [s0, int(n)]
				var nk := "%d:%d" % [s0, int(n) + semis]
				moved.append(int(n) + semis)
				if d.note_len.has(key):
					nl[nk] = d.note_len[key]
				if d.note_vel.has(key):
					nv[nk] = d.note_vel[key]
			melody[s0].assign(moved)
		d.note_len = nl
		d.note_vel = nv
	else:
		for s0 in STEPS:
			if pattern[BASS][s0] and (bass[s0] + semis < 0 or bass[s0] + semis >= NOTE_RANGE):
				return false
		checkpoint()
		for s0 in STEPS:
			if pattern[BASS][s0]:
				bass[s0] += semis
	dirty = true
	pattern_changed.emit()
	return true


## Easy-mode helper: a fresh hi-hat line (8ths, a few 16ths, ghost hits and one roll).
func random_hats(rng: RandomNumberGenerator) -> void:
	checkpoint()
	var hat := 2
	for s0 in STEPS:
		var on := s0 % 2 == 0 or rng.randf() < 0.3
		pattern[hat][s0] = on
		velocity[hat][s0] = DEFAULT_VEL if s0 % 4 == 0 else (GHOST_VEL * 0.8 if rng.randf() < 0.4 else 0.65)
		rolls[hat][s0] = 1
	var roll_at: int = [6, 7, 14, 15][rng.randi() % 4]
	pattern[hat][roll_at] = true
	rolls[hat][roll_at] = 2 + rng.randi() % 2
	dirty = true
	pattern_changed.emit()


## Live pad playing: the step of the clip you edit that is closest to the playhead, or -1 when that clip
## isn't playing right now.
func live_step() -> int:
	if not playing or current_step < 0 or playing_pattern() != current_pattern:
		return -1
	var late := _acc > step_length() * 0.5
	if song_mode:
		var tick := (play_step + (1 if late else 0)) * DawProject.TPS
		var src := project.source_at(project.track_of_type("beat"), tick)
		return int(src.step) if int(src.get("pattern", -1)) == current_pattern else -1
	return (current_step + (1 if late else 0)) % STEPS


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
		while patterns.size() < PATTERNS:
			patterns.append(_empty_pattern())
		for d in patterns:
			if not d.has("swing"):
				d.swing = float(snap.get("swing", 0.0))  # v0.6 had one global swing
			_upgrade_clip(d)
		glide = snap.get("glide", false)
		_bind(int(snap.get("current", 0)))
		if snap.has("project") and not (snap.project as Dictionary).is_empty():
			if project == null:
				project = DawProject.create()
			project.load_dict(snap.project)
		else:
			# a v0.6 snapshot: the 8-bar playlist becomes regions (one-time migration)
			project = DawProject.from_v06(patterns, snap.get("playlist", []), current_pattern)
		Takes.set_tune(project.tune)
		apply_mix()
		tune_changed.emit()
		fx_changed.emit()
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
	if rec.is_empty() and project.cycle.on and (start_step * DawProject.TPS < int(project.cycle.start) or start_step * DawProject.TPS >= int(project.cycle.end)):
		play_step = int(project.cycle.start) / DawProject.TPS - 1
	_last_bass = -1
	_advance()
	play_state_changed.emit(true)


func stop() -> void:
	if not _mic.is_empty():
		stop_mic(false)
	playing = false
	_pending.clear()
	count_in = 0
	_vocal.stop()
	_vocal_on = false
	_vocal_region = -1
	if not rec.is_empty():
		rec = {}
		take_aborted.emit()
	current_step = -1
	play_step = -1  # like BandLab: stop jumps back to where you started
	step_changed.emit(-1)
	play_state_changed.emit(false)


func toggle_play() -> void:
	if playing:
		stop()
	else:
		play()


func preview(track: int, pitch := 0) -> void:
	if track == BASS:
		preview_bass(BASS_DEFAULT + pitch)
		return
	_players[track].volume_db = 0.0
	_players[track].pitch_scale = pow(2.0, pitch / 12.0)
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
	if count_in > 0:
		if count_in % 4 == 0:
			_tick_click(count_in == STEPS)
		count_in -= 1
		step_changed.emit(-1)
		return
	play_step += 1
	var tps := DawProject.TPS
	if not rec.is_empty():
		if play_step >= (int(rec.start_bar) + int(rec.bars)) * STEPS:
			_finish_take()
			return
	elif project.cycle.on and int(project.cycle.end) > int(project.cycle.start):
		if play_step * tps >= int(project.cycle.end) or play_step * tps < int(project.cycle.start):
			play_step = int(project.cycle.start) / tps
	else:
		var end := maxi(song_steps(), STEPS)
		if play_step >= end:
			play_step = 0
	current_step = play_step % STEPS
	var peak := 0.0
	var odd := play_step % 2 == 1
	if metronome and play_step % 4 == 0:
		_tick_click(play_step % STEPS == 0)
	_vocal_step(play_step)
	_sound_step(play_step)
	for t in project.tracks:
		if t.type in DawProject.AUDIO_TYPES:
			continue
		var src := project.source_at(t, play_step * tps)
		if src.is_empty():
			continue
		_trigger_layer(str(t.type), int(src.pattern), int(src.step), odd)
		peak += layer_peak(str(t.type), int(src.pattern), int(src.step))
	peak *= 0.0 if AudioServer.is_bus_mute(0) else get_volume(0)
	_schedule(0.0, func():
		master_level = maxf(master_level, peak)
		if peak > 1.0:
			clip_timer = 1.2)
	step_changed.emit(current_step)


func _tick_click(accent: bool) -> void:
	_click.stream = _click_hi if accent else _click_lo
	_click.play()


## The Vocal track at a step: the take being recorded, or the comp of the clip under the playhead.
func _vocal_step(ps: int) -> void:
	if not rec.is_empty():
		var local := ps - int(rec.start_bar) * STEPS
		rec.pos = local
		if local == 0:
			_play_vocal(rec.render, 0.0)
		_meter("Vocal", Takes.level_at(rec.render, local * step_length()) * 0.6)
		return
	var src := project.source_at(project.track_of_type("vocal"), ps * DawProject.TPS)
	var c := project.clip(int(src.get("pattern", -1))) if not src.is_empty() else {}
	if c.is_empty() or (c.takes as Array).is_empty():
		if _vocal_on:
			_vocal.stop()
			_vocal_on = false
			_vocal_region = -1
		return
	var r := Takes.comp_render(c, bpm)
	var at := int(src.step) * step_length()
	var fresh: bool = not _vocal_on or int(src.region) != _vocal_region or _vocal_render.get("stream") != r.stream
	if fresh or (int(src.step) % STEPS == 0 and absf(_vocal.get_playback_position() - at) > 0.04):
		_play_vocal(r, at)
		_vocal_region = int(src.region)
	_meter("Vocal", Takes.level_at(r, at) * 0.6)


## The Sounds track at a step: play the sample under the playhead, looped by its region.
func _sound_step(ps: int) -> void:
	var src := project.source_at(project.track_of_type("sound"), ps * DawProject.TPS)
	var meta := project.sample(int(src.get("pattern", -1))) if not src.is_empty() else {}
	var a := Samples.audio(int(meta.get("id", -1)), meta) if not meta.is_empty() else {}
	if a.is_empty():
		if _sound_on:
			_sound.stop()
			_sound_on = false
			_sound_region = -1
		return
	var at := float(int(src.step)) * step_length()
	if at >= float(a.dur):
		return
	if not _sound_on or int(src.region) != _sound_region or int(src.step) == 0:
		_sound.stream = a.stream
		_sound.play(at)
		_sound_on = true
		_sound_region = int(src.region)
	_meter("Sounds", Samples.level_at(a, at) * 0.6)


## Hear a sample without touching the timeline (Sounds tab).
func preview_sample(a: Dictionary) -> void:
	if a.is_empty():
		return
	_preview.stream = a.stream
	_preview.play()


## Put a sample on the Sounds track at a tick (one undo step). Returns the region id or -1.
## A sample that is already in the project (it has an id) is reused. New audio comes along as `buf` (mic, WAV)
## or `file` {ext, bytes} (OGG/MP3) and is stored under the new id.
func add_sound(meta: Dictionary, tick: int, buf := PackedFloat32Array(), file := {}) -> int:
	var dur := float(Samples.builtin(str(meta.key)).dur) if str(meta.get("src", "")) == "builtin" else float(meta.get("dur", 0.0))
	if dur <= 0.0:
		return -1
	var tid := int(project.track_of_type("sound").id)
	var res = edit(func():
		var id := int(meta.get("id", -1))
		if project.sample(id).is_empty():
			id = project.add_sample(meta)
			if not buf.is_empty():
				Samples.store(id, buf)
			elif not file.is_empty():
				Samples.store_bytes(id, str(file.ext), file.bytes)
		var ticks := maxi(int(ceil(dur / step_length() * DawProject.TPS)), DawProject.MIN_LEN)
		var rid := project.add_region(tid, project.snap_tick(tick, "step"), ticks, id)
		var r := project.region(rid)
		if not r.is_empty():
			r.src_len = ticks
			r.name = str(meta.get("name", ""))
		return rid)
	return int(res) if res != null else -1


# ---------- your own sound: mic and files ----------

func mic_available() -> bool:
	return not mic_fake.is_empty() or (bool(ProjectSettings.get_setting("audio/driver/enable_input", false)) and AudioServer.get_input_device_list().size() > 0)


func recording_mic() -> bool:
	return not _mic.is_empty()


## Seconds of mic recorded so far (for the button).
func mic_seconds() -> float:
	return 0.0 if _mic.is_empty() else float(Time.get_ticks_msec() - int(_mic.t0)) / 1000.0


## Record the mic over the beat: the transport starts from the playhead and the recording lands there. False = no mic or busy.
func start_mic() -> bool:
	if not _mic.is_empty() or not rec.is_empty() or not mic_available():
		return false
	var fx: AudioEffectRecord = null
	if mic_fake.is_empty():
		fx = _mic_effect()
		_mic_player.play()
		fx.set_recording_active(true)
	song_mode = true
	if not playing:
		play()
	_mic = {"tick": (play_step if play_step >= 0 else start_step) * DawProject.TPS, "fx": fx, "t0": Time.get_ticks_msec()}
	mic_changed.emit(true, {})
	return true


## Stop the mic and put what it heard on the Sounds track where it started (latency-corrected).
## Returns {ok, region, msg}; `msg` is for the player when nothing came out.
func stop_mic(stop_transport := true) -> Dictionary:
	if _mic.is_empty():
		return {"ok": false, "region": -1, "msg": ""}
	var m := _mic
	_mic = {}
	var buf := PackedFloat32Array()
	if m.fx != null:
		var fx: AudioEffectRecord = m.fx
		fx.set_recording_active(false)
		_mic_player.stop()
		buf = Samples.from_recording(fx.get_recording())
	else:
		buf = mic_fake
	if playing and stop_transport:
		stop()
	var lag := 0.0 if m.fx == null else AudioServer.get_output_latency() + MIC_INPUT_LATENCY
	buf = Samples.trim_start(buf, lag)
	if buf.size() > int(MIC_MAX_SECONDS * Samples.RATE):
		buf.resize(int(MIC_MAX_SECONDS * Samples.RATE))
	if Samples.peak(buf) < 0.01:
		var quiet := {"ok": false, "region": -1, "msg": "The mic heard nothing. Check your input device."}
		mic_changed.emit(false, quiet)
		return quiet
	var n := 1
	for k in project.samples:
		if str(project.samples[k].get("src", "")) == "mic":
			n += 1
	var meta := {"src": "mic", "name": "Mic %d" % n, "dur": float(buf.size()) / Samples.RATE, "cleared": true}
	var rid := add_sound(meta, int(m.tick), buf)
	var done := {"ok": rid > 0, "region": rid, "msg": ""}
	mic_changed.emit(false, done)
	return done


## A file dropped on the window: WAV (read here), OGG or MP3 (played as is). It is not yours, so `cleared` is false.
## Returns {ok, region, msg}.
func import_file(path: String, tick: int) -> Dictionary:
	var ext := path.get_extension().to_lower()
	var base := path.get_file()
	if ext not in Samples.IMPORT_EXT:
		return {"ok": false, "region": -1, "msg": "%s: LOOPR plays WAV, OGG and MP3." % base}
	if not FileAccess.file_exists(path) or FileAccess.get_file_as_bytes(path).size() > Samples.MAX_IMPORT_BYTES:
		return {"ok": false, "region": -1, "msg": "%s is missing or too big (max 25 MB)." % base}
	var bytes := FileAccess.get_file_as_bytes(path)
	var meta := {"src": "import", "name": base.get_basename().left(24), "cleared": false}
	var rid := -1
	if ext == "wav":
		var buf := Samples.parse_wav(bytes)
		if buf.is_empty():
			return {"ok": false, "region": -1, "msg": "%s is not a WAV LOOPR can read (PCM only)." % base}
		if float(buf.size()) / Samples.RATE > Samples.MAX_IMPORT_SECONDS:
			return {"ok": false, "region": -1, "msg": "%s is longer than %d s." % [base, int(Samples.MAX_IMPORT_SECONDS)]}
		meta.dur = float(buf.size()) / Samples.RATE
		rid = add_sound(meta, tick, buf)
	else:
		var tmp := "user://_import_check.%s" % ext
		var f := FileAccess.open(tmp, FileAccess.WRITE)
		if f == null:
			return {"ok": false, "region": -1, "msg": "Could not read %s." % base}
		f.store_buffer(bytes)
		f.close()
		var st := Samples.load_compressed(tmp)
		DirAccess.remove_absolute(tmp)
		if st == null or st.get_length() <= 0.0:
			return {"ok": false, "region": -1, "msg": "%s is not a file LOOPR can play." % base}
		if st.get_length() > Samples.MAX_IMPORT_SECONDS:
			return {"ok": false, "region": -1, "msg": "%s is longer than %d s." % [base, int(Samples.MAX_IMPORT_SECONDS)]}
		meta.dur = st.get_length()
		meta.ext = ext
		rid = add_sound(meta, tick, PackedFloat32Array(), {"ext": ext, "bytes": bytes})
	return {"ok": rid > 0, "region": rid, "msg": "" if rid > 0 else "Could not add %s." % base}


## The Mic bus (muted: you hear yourself through the room, not through the game) with its recorder.
func _mic_effect() -> AudioEffectRecord:
	var idx := AudioServer.get_bus_index(MIC_BUS)
	if idx == -1:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, MIC_BUS)
		AudioServer.set_bus_mute(idx, true)
		var fx := AudioEffectRecord.new()
		fx.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(idx, fx)
	if _mic_player == null:
		_mic_player = AudioStreamPlayer.new()
		_mic_player.stream = AudioStreamMicrophone.new()
		_mic_player.bus = MIC_BUS
		add_child(_mic_player)
	return AudioServer.get_bus_effect(idx, 0) as AudioEffectRecord


func _play_vocal(r: Dictionary, at: float) -> void:
	_vocal_render = r
	_vocal.stream = r.stream
	_vocal.play(at)
	_vocal_on = true


## The bars a take covers: the cycle range when cycle is on (max 8 bars), else 4 bars from the playhead's bar.
func take_range() -> Dictionary:
	var tpb := DawProject.TPB
	if project.cycle.on and int(project.cycle.end) > int(project.cycle.start):
		var a := int(project.cycle.start) / tpb
		var b := int(ceil(float(project.cycle.end) / tpb))
		return {"start_bar": a, "bars": clampi(b - a, 1, Takes.MAX_BARS)}
	return {"start_bar": mini(start_step / STEPS, DawProject.MAX_BARS - 4), "bars": 4}


## Record a vocal take: one bar of count-in, then the song plays from `start_bar` while the take runs.
func start_take(start_bar: int, bars: int, take: Dictionary) -> void:
	stop()
	song_mode = true
	start_step = start_bar * STEPS
	rec = {"start_bar": start_bar, "bars": bars, "take": take, "render": Takes.render(take, bars, bpm), "pos": -1}
	count_in = STEPS
	play()


func _finish_take() -> void:
	var done := rec
	rec = {}
	stop()
	take_done.emit(done)


func recording() -> bool:
	return not rec.is_empty()


# ---------- what plays in a bar (the judge per bar) ----------

## One pattern with everything that sounds in `bar` on the Beat, Keys and 808 tracks ({} = silence).
func bar_pattern(bar: int) -> Dictionary:
	var d := _empty_pattern()
	var any := false
	var solo := false
	for t in project.tracks:
		solo = solo or bool(t.solo)
	for t in project.tracks:
		var layer := str(t.type)
		if layer in DawProject.AUDIO_TYPES or t.mute or (solo and not t.solo):
			continue
		var first := true
		for s0 in STEPS:
			var src := project.source_at(t, (bar * STEPS + s0) * DawProject.TPS)
			if src.is_empty() or int(src.pattern) >= patterns.size():
				continue
			var p: Dictionary = patterns[int(src.pattern)]
			var ss := int(src.step) % STEPS
			if layer == "instrument":
				for n in p.melody[ss]:
					d.melody[s0].append(n)
					var key := "%d:%d" % [ss, int(n)]
					if p.note_len.has(key):
						d.note_len["%d:%d" % [s0, int(n)]] = p.note_len[key]
					if p.note_vel.has(key):
						d.note_vel["%d:%d" % [s0, int(n)]] = p.note_vel[key]
					any = true
				continue
			var rows := [BASS] if layer == "bass" else [0, 1, 2, 3]
			for row in rows:
				if first:
					d.row_vol[row] = p.row_vol[row]
					d.row_pitch[row] = p.row_pitch[row]
				if p.pattern[row][ss] and not p.row_mute[row]:
					d.pattern[row][s0] = true
					d.velocity[row][s0] = p.velocity[row][ss]
					d.rolls[row][s0] = p.rolls[row][ss]
					any = true
			if layer == "bass":
				d.bass[s0] = p.bass[ss]
				d.bass_len[s0] = p.bass_len[ss]
				d.bass_glide[s0] = p.bass_glide[ss]
			elif first:
				d.swing = p.swing
			first = false
	return d if any else {}


## Run `fn` (the judge) with `pat` bound as the current pattern, then put everything back.
func evaluate_with(pat: Dictionary, fn: Callable) -> Variant:
	var keep := current_pattern
	patterns.append(pat)
	_bind(patterns.size() - 1)
	var res = fn.call()
	patterns.pop_back()
	_bind(keep)
	return res


func _trigger_step(p: int, s: int) -> void:
	for layer in ["beat", "bass", "instrument"]:
		_trigger_layer(layer, p, s, s % 2 == 1)
	var peak := step_peak(p, s)
	_schedule(0.0, func():
		master_level = maxf(master_level, peak)
		if peak > 1.0:
			clip_timer = 1.2)


## One layer of a pattern step: beat = kick/snare/hat/clap, bass = the 808 row, instrument = the melody.
func _trigger_layer(layer: String, p: int, s: int, odd: bool) -> void:
	var d: Dictionary = patterns[p]
	var len := step_length()
	var offset := float(d.get("swing", 0.0)) * len * 0.66 if odd else 0.0
	if layer == "instrument":
		for semi in d.melody[s]:
			var key := "%d:%d" % [s, int(semi)]
			var dur := float(d.note_len.get(key, 1)) * len
			_schedule(offset, preview_note.bind(int(semi), float(d.note_vel.get(key, DEFAULT_VEL)), dur))
		return
	var rows := [BASS] if layer == "bass" else [0, 1, 2, 3]
	for t in rows:
		if not d.pattern[t][s] or d.row_mute[t]:
			continue
		var vel: float = d.velocity[t][s]
		var n: int = d.rolls[t][s]
		for k in n:
			var at: float = offset + k * len / n
			var v := vel * (1.0 if k == 0 else 0.85) * float(d.row_vol[t])
			if t == BASS:
				var bl := int(d.bass_len[s])
				_schedule(at, _hit_bass.bind(int(d.bass[s]) + int(d.row_pitch[t]), v, bool(d.bass_glide[s]), bl * len if bl > 0 else 0.0))
			else:
				_schedule(at, _hit.bind(t, v, int(d.row_pitch[t])))


func _schedule(at: float, cb: Callable) -> void:
	if at <= 0.0005:
		cb.call()
	else:
		_pending.append([at, cb])


func _hit(t: int, vel: float, pitch := 0) -> void:
	var p := _players[t]
	p.volume_db = linear_to_db(maxf(vel, 0.001) / DEFAULT_VEL)
	p.pitch_scale = pow(2.0, pitch / 12.0)
	p.play()
	_meter(TRACKS[t], AMP[TRACKS[t]] * vel / DEFAULT_VEL)


func _hit_bass(semi: int, vel: float, slide := false, dur := 0.0) -> void:
	var p := _players[BASS]
	p.stop()  # 808 choke (mono): a new note cuts the tail
	p.volume_db = linear_to_db(maxf(vel, 0.001) / DEFAULT_VEL)
	_bass_token += 1
	if dur > 0.0:
		var tok := _bass_token
		_schedule(dur, func(): if _bass_token == tok: p.stop())
	var target := _bass_scale(semi)
	if (glide or slide) and _last_bass >= 0 and _last_bass != semi:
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
	_upgrade_clip(d)
	if layer == "instrument":
		var n: int = d.melody[s].size()
		return KEYS_AMP * (1.0 + 0.5 * (n - 1)) * _gain("Keys") if n > 0 else 0.0
	var sum := 0.0
	for t in ([BASS] if layer == "bass" else [0, 1, 2, 3]):
		if d.pattern[t][s] and not d.row_mute[t]:
			sum += AMP[TRACKS[t]] * float(d.velocity[t][s]) / DEFAULT_VEL * float(d.row_vol[t]) * _gain(TRACKS[t])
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
