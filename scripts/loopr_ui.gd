class_name LooprUI
extends Control
## LOOPR: the in-game DAW.
## LOOPR 3: the Studio View (tracks + regions on a timeline) on top, editors in a dock below:
## Beat Pad (paint, velocity, rolls) · Piano Roll (melody + 808 lane) · Mixer.
## F2: every clip is edited in the dock: pads + per-row mute/volume/pitch, note lengths, a velocity lane,
## a mono 808 with per-note slides, and linked clips (edit once, every copy follows) with Make Unique.
## F3: the Vocal track. RECORD (R) = one bar count-in, then the rapper raps over the timeline; the take lands
## on the Vocal track and in the Takes tab, where you comp the best bar of every take.

signal close_requested
signal record_pressed
signal finish_pressed

const VERSION := "3"
const BG := Color("120f1c")
const PANEL := Color("1c1730")
const PANEL_LIGHT := Color("2a2347")
const STEP_OFF_A := Color("2b2540")
const STEP_OFF_B := Color("221d35")
const ACCENT := Color("a855f7")
const TEXT := Color("e9e4ff")
const TEXT_DIM := Color("8f86b3")
const OK := Color("22c55e")
const WARN := Color("facc15")
const BAD := Color("ef4444")
## Beat Pad sounds; the 808 row uses the 808 track colour of the Studio View (one colour per track, §15)
const TRACK_COLORS: Array[Color] = [
	Color("f43f5e"), Color("fb923c"), Color("e879f9"), Color("a3e635"), Color("f5b52e"),
]
const KEYS_COLOR := Color("22d3ee")  # = the Keys track
const NOTE_COLOR := KEYS_COLOR
const PAT_COLORS: Array[Color] = [Color("a855f7"), Color("22d3ee"), Color("f59e0b"), Color("f43f5e"),
	Color("a3e635"), Color("e879f9"), Color("38bdf8"), Color("fb923c")]
const PAD_KEYS := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T]  # play the Beat Pad rows live
const SCALE := [0, 2, 3, 5, 7, 8, 10]  # C minor, for chords
const TOOL_TIPS := {
	"draw": "Click or drag to paint hits. Right-click (or drag) erases. Click a track name to hear it.",
	"vel": "VELOCITY: click or drag inside a step to set how hard it hits. Low = ghost note.",
	"roll": "ROLL: click a step to cycle 1–4 hits inside it (hi-hat rolls). Right-click resets.",
}
const ROLL_TIPS := {
	"melody": "Click = note · drag right = longer · click its start = delete · right-click = erase · ↑↓ transpose · lit rows = C minor",
	"808": "Mono: a new 808 cuts the last · drag right = length · ↗ GLIDE (or Shift+click) = slide in · ↑↓ transpose",
}
const TAKES_TIP := "Click a bar of a take to use it in the comp · click a take's name = use all of it · the comp is what FINISH releases"
const MIXER_TIP := "Meter in the red = clipping. Rappers hear it. REVERB = space, LO-CUT = less mud, PAN = left/right."

var seq: Sequencer
var game: GameState
var session: Session

var rack: LooprGrid
var roll: LooprGrid
var studio: StudioView
var redo_btn: Button
var vel_lane: LooprGrid
var tool := "draw"
var lane := "melody"  # piano roll lane: "melody" | "808"
var roll_tool := "note"  # 808 lane: "note" | "glide"
var chord := false
var scale_lock := false

var kit_opt: OptionButton
var inst_opt: OptionButton
var save_btn: Button
var play_button: Button
var mode_btn: Button
var undo_btn: Button
var bpm_box: SpinBox
var swing_slider: HSlider
var swing_label: Label
var click_btn: Button
var takes_grid: LooprGrid
var _takes_title: Label
var _fix_btn: Button
var _fix_key: Label
var _fix_scale: Button
var _fix_strength: HSlider
var _fix_speed: HSlider
var _fix_info: Label
var _fx_track := 3  # the project track the FX tab edits (index into project.tracks; starts on Vocal)
var _fx_box: VBoxContainer
var _sound_box: VBoxContainer
var _mic_btn: Button
var _sound_note := ""  # last thing the Sounds tab has to say (a recording, an import, a refusal)
var _comp_label: Label
var _takes_notes: VBoxContainer
var _takes_empty: Label
var _best_btn: Button
var glide_btn: Button
var peak_label: Label
var song_label: Label
var tool_tip: Label
var tabs: TabContainer
var _pat_btns: Array[Button] = []
var _tool_btns := {}
var _lane_btns := {}
var _strips: Array = []  # [{bus, meter, key, fader, pan, verb, locut, mute, solo, db}]
var _crash: Control
var _edit_label: Label
var _unique_btn: Button
var _row_ui: Array = []  # [{mute, vol, pitch_label}] per Beat Pad row
var _pads: Array[Button] = []
var _hats_btn: Button
var _chord_btn: Button
var _lock_btn: Button
var _roll_tool_btns := {}
var _drive_box: HBoxContainer
var _drive: HSlider
var _roll_tip: Label  # the hint in the dock header (same label as tool_tip)
var _roll_scroll: ScrollContainer
var _drag_head := -1  # piano roll: the note being lengthened
var _drag_semis: Array[int] = []
var _del_on_release := false
var _rng := RandomNumberGenerator.new()
var _syncing := false
var _paint_on := true
var _paint_roll := 2
var _sync_t := 0.0

var _sess_bar: PanelContainer
var _sess_name: Label
var _sess_brief: Label
var _sess_chips: HFlowContainer
var _chips_sig := ""
var _sess_takes: Label
var _sess_last: Label
var _rec_btn: Button
var _fin_btn: Button


func setup(sequencer: Sequencer) -> void:
	seq = sequencer
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", _box(BG, 0))
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	root.add_child(_build_top_bar())
	root.add_child(_build_session_bar())
	root.add_child(_build_pattern_bar())

	studio = StudioView.new()
	studio.custom_minimum_size = Vector2(0, StudioView.RULER_H + 4 * StudioView.ROW_H + 30)
	studio.setup(seq)
	studio.open_editor.connect(_open_editor)
	root.add_child(studio)
	root.add_child(_build_edit_bar())

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_stylebox_override("panel", _box(PANEL, 10))
	tabs.add_theme_color_override("font_selected_color", TEXT)
	tabs.add_theme_color_override("font_unselected_color", TEXT_DIM)
	tabs.add_theme_font_size_override("font_size", 18)
	root.add_child(tabs)

	# the dock: editors scroll inside it so the timeline always stays visible
	for page in [["Beat Pad", _build_channel_rack()], ["Piano Roll", _build_piano_roll()], ["Takes", _build_takes()], ["Mixer", _build_mixer()], ["FX", _build_fx()], ["Sounds", _build_sounds()]]:
		var sc := ScrollContainer.new()
		sc.name = page[0]
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		(page[1] as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(page[1])
		tabs.add_child(sc)
	_build_crash_overlay()
	tabs.tab_changed.connect(func(_t):
		_update_edit_bar()
		_update_hint())

	seq.step_changed.connect(_on_step_changed)
	seq.play_state_changed.connect(_on_play_state_changed)
	seq.pattern_changed.connect(refresh_grid)
	seq.pattern_selected.connect(func(_i):
		refresh_grid()
		_scroll_to_notes.call_deferred())
	refresh_grid()


# ---------- Top bar ----------

func _build_top_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)

	var logo := Label.new()
	logo.text = "LOOPR"
	logo.add_theme_font_size_override("font_size", 34)
	logo.add_theme_color_override("font_color", ACCENT)
	bar.add_child(logo)
	var sub := _dim(VERSION)
	bar.add_child(sub)
	bar.add_child(_gap(8))

	play_button = _button("PLAY", ACCENT)
	play_button.custom_minimum_size = Vector2(100, 44)
	play_button.pressed.connect(func(): seq.toggle_play())
	bar.add_child(play_button)

	mode_btn = _button("LOOP", PANEL_LIGHT)
	mode_btn.custom_minimum_size = Vector2(90, 44)
	mode_btn.tooltip_text = "LOOP repeats the pattern you edit. SONG plays your arrangement."
	mode_btn.pressed.connect(func():
		seq.set_song_mode(not seq.song_mode)
		refresh_grid())
	bar.add_child(mode_btn)

	bar.add_child(_dim("BPM"))
	bpm_box = SpinBox.new()
	bpm_box.min_value = 60
	bpm_box.max_value = 200
	bpm_box.value = seq.bpm
	bpm_box.custom_minimum_size = Vector2(100, 44)
	bpm_box.value_changed.connect(func(v: float):
		if not _syncing:
			seq.bpm = v)
	bar.add_child(bpm_box)

	bar.add_child(_dim("SWING"))
	swing_slider = HSlider.new()
	swing_slider.min_value = 0.0
	swing_slider.max_value = 0.6
	swing_slider.step = 0.01
	swing_slider.custom_minimum_size = Vector2(140, 44)
	swing_slider.focus_mode = Control.FOCUS_NONE
	swing_slider.value_changed.connect(func(v: float):
		swing_label.text = "%d%%" % int(round(v * 100))
		if not _syncing:
			seq.set_swing(v))
	bar.add_child(swing_slider)
	swing_label = _dim("0%")
	swing_label.custom_minimum_size.x = 40
	bar.add_child(swing_label)
	click_btn = _button("♩ CLICK", PANEL_LIGHT)
	click_btn.custom_minimum_size = Vector2(90, 44)
	click_btn.toggle_mode = true
	click_btn.tooltip_text = "Metronome while playing (takes always get one bar of count-in)."
	click_btn.toggled.connect(func(on: bool):
		seq.metronome = on
		click_btn.add_theme_stylebox_override("normal", _box(ACCENT if on else PANEL_LIGHT, 8)))
	bar.add_child(click_btn)

	undo_btn = _button("UNDO", PANEL_LIGHT)
	undo_btn.custom_minimum_size = Vector2(80, 44)
	undo_btn.tooltip_text = "Ctrl+Z"
	undo_btn.pressed.connect(func(): seq.undo())
	bar.add_child(undo_btn)
	redo_btn = _button("REDO", PANEL_LIGHT)
	redo_btn.custom_minimum_size = Vector2(80, 44)
	redo_btn.tooltip_text = "Ctrl+Shift+Z / Ctrl+Y"
	redo_btn.pressed.connect(func(): seq.redo())
	bar.add_child(redo_btn)

	save_btn = _button("SAVE", Color("1f9e6e"))
	save_btn.custom_minimum_size = Vector2(100, 44)
	save_btn.pressed.connect(func():
		seq.save_snapshot()
		refresh_grid())
	bar.add_child(save_btn)

	var hint := _dim("[SPACE] play · [CTRL+S] save · [ESC] leave · clock ×¼")
	hint.add_theme_font_size_override("font_size", 13)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.clip_text = true
	bar.add_child(hint)
	return bar


# ---------- Pattern bar ----------

func _build_pattern_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.add_child(_dim("PATTERN"))
	for i in Sequencer.PATTERNS:
		var b := _button(Sequencer.PATTERN_NAMES[i], PANEL_LIGHT)
		b.custom_minimum_size = Vector2(52, 38)
		b.add_theme_color_override("font_color", PAT_COLORS[i])
		b.pressed.connect(seq.select_pattern.bind(i))
		bar.add_child(b)
		_pat_btns.append(b)
	var clone := _button("CLONE →", PANEL_LIGHT)
	clone.custom_minimum_size = Vector2(100, 38)
	clone.tooltip_text = "Copy this pattern into the next slot to build a variation."
	clone.pressed.connect(func(): seq.clone_to_next())
	bar.add_child(clone)
	bar.add_child(_gap(10))
	var clear_btn := _button("CLEAR", PANEL_LIGHT)
	clear_btn.custom_minimum_size = Vector2(80, 38)
	clear_btn.pressed.connect(func(): seq.clear())
	bar.add_child(clear_btn)
	var demo := _button("DEMO", PANEL_LIGHT)
	demo.custom_minimum_size = Vector2(80, 38)
	demo.pressed.connect(func(): seq.load_default_pattern())
	bar.add_child(demo)
	bar.add_child(_gap(10))
	song_label = Label.new()
	song_label.add_theme_font_size_override("font_size", 14)
	song_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(song_label)
	bar.add_child(_spacer())
	peak_label = Label.new()
	peak_label.add_theme_font_size_override("font_size", 16)
	peak_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(peak_label)
	return bar


# ---------- Dock header: which clip you edit, linked copies, Make Unique ----------

func _build_edit_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	_edit_label = Label.new()
	_edit_label.add_theme_font_size_override("font_size", 15)
	_edit_label.add_theme_color_override("font_color", TEXT)
	_edit_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_edit_label)
	_unique_btn = _button("MAKE UNIQUE  [U]", PANEL_LIGHT)
	_unique_btn.custom_minimum_size = Vector2(170, 32)
	_unique_btn.tooltip_text = "Give this region its own copy of the clip: edits stop showing in the other copies."
	_unique_btn.pressed.connect(func():
		var rid := _unique_target()
		if rid >= 0:
			seq.make_unique(rid)
			studio.open_region = rid
		refresh_grid())
	bar.add_child(_unique_btn)
	tool_tip = _dim("")
	tool_tip.add_theme_font_size_override("font_size", 13)
	tool_tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tool_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tool_tip.clip_text = true
	tool_tip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_roll_tip = tool_tip
	bar.add_child(tool_tip)
	return bar


func _update_hint() -> void:
	if tool_tip == null or tabs == null:
		return
	match tabs.current_tab:
		0:
			tool_tip.text = TOOL_TIPS[tool] + "  ·  [Q W E R T] pads"
		1:
			tool_tip.text = ROLL_TIPS[lane]
		2:
			tool_tip.text = TAKES_TIP
		_:
			tool_tip.text = MIXER_TIP


## The layer the dock edits right now: "beat" | "instrument" | "bass" ("" = mixer).
func editing_layer() -> String:
	match tabs.current_tab:
		0:
			return "beat"
		1:
			return "instrument" if lane == "melody" else "bass"
		2:
			return "vocal"
	return ""


## The region Make Unique acts on: the one you opened, else the selected one (same clip + layer), else -1.
func _unique_target() -> int:
	var layer := editing_layer()
	if layer == "":
		return -1
	for rid in [studio.open_region] + studio.selected:
		var r := seq.project.region(int(rid))
		if r.is_empty() or int(r.pattern) != (takes_clip() if layer == "vocal" else seq.current_pattern):
			continue
		if str(seq.project.track_of_region(int(rid)).type) == layer:
			return int(rid)
	return -1


func _update_edit_bar() -> void:
	if _edit_label == null:
		return
	var layer := editing_layer()
	if layer == "":
		_edit_label.text = "MIXER  ·  one strip per sound, the Beat track fader moves all drums"
		_unique_btn.visible = false
		return
	if layer == "vocal":
		var tc := takes_clip()
		var vn := seq.linked_count("vocal", tc) if tc >= 0 else 0
		_edit_label.text = "EDITING  Vocal · takes" + ("  ·  linked ×%d" % vn if vn > 1 else "")
		_edit_label.add_theme_color_override("font_color", TEXT)
		_unique_btn.visible = vn > 1
		_unique_btn.disabled = _unique_target() < 0
		return
	var names := {"beat": "Beat", "instrument": "Keys", "bass": "808"}
	var clip: String = Sequencer.PATTERN_NAMES[seq.current_pattern]
	var n := seq.linked_count(layer, seq.current_pattern)
	var where := "not on the timeline yet"
	if n == 1:
		where = "1 region"
	elif n > 1:
		where = "linked ×%d" % n
	_edit_label.text = "EDITING  %s · clip %s  ·  %s" % [names[layer], clip, where]
	_edit_label.tooltip_text = "Linked: this clip is on the timeline %d times, an edit shows in every copy." % n if n > 1 else ""
	_edit_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_edit_label.add_theme_color_override("font_color", PAT_COLORS[seq.current_pattern].lightened(0.3) if n > 1 else TEXT)
	_unique_btn.visible = n > 1
	_unique_btn.disabled = _unique_target() < 0
	_unique_btn.tooltip_text = "Give this region its own copy of the clip." if not _unique_btn.disabled else "Double-click the region you want to change on its own first."


# ---------- Options (kits / instruments from the shop) ----------

func _option() -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.custom_minimum_size = Vector2(120, 38)
	o.add_theme_stylebox_override("normal", _box(PANEL_LIGHT, 8))
	o.add_theme_stylebox_override("hover", _box(PANEL_LIGHT.lightened(0.1), 8))
	o.add_theme_stylebox_override("pressed", _box(PANEL_LIGHT.darkened(0.1), 8))
	o.add_theme_color_override("font_color", TEXT)
	return o


func bind_game(gs: GameState) -> void:
	game = gs
	gs.changed.connect(refresh_options)
	refresh_options()


func refresh_options() -> void:
	_syncing = true
	var ups: Array = game.upgrades if game else []
	kit_opt.clear()
	for k in Shop.kits_owned(ups):
		kit_opt.add_item(k.capitalize())
		kit_opt.set_item_metadata(kit_opt.item_count - 1, k)
		if k == seq.kit_id:
			kit_opt.select(kit_opt.item_count - 1)
	inst_opt.clear()
	for k in Shop.instruments_owned(ups):
		inst_opt.add_item(k.capitalize())
		inst_opt.set_item_metadata(inst_opt.item_count - 1, k)
		if k == seq.instrument:
			inst_opt.select(inst_opt.item_count - 1)
	_syncing = false


# ---------- Session bar (rapper brief + record) ----------

func _build_session_bar() -> Control:
	_sess_bar = PanelContainer.new()
	_sess_bar.add_theme_stylebox_override("panel", _box(PANEL_LIGHT, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_sess_bar.add_child(row)
	var who := VBoxContainer.new()
	who.custom_minimum_size.x = 200
	_sess_name = Label.new()
	_sess_name.add_theme_font_size_override("font_size", 20)
	_sess_name.add_theme_color_override("font_color", TEXT)
	who.add_child(_sess_name)
	_sess_takes = Label.new()
	_sess_takes.add_theme_color_override("font_color", Color("ff3d7f"))
	who.add_child(_sess_takes)
	row.add_child(who)
	var brief_col := VBoxContainer.new()
	brief_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brief_col.add_theme_constant_override("separation", 4)
	_sess_brief = Label.new()
	_sess_brief.clip_text = true
	_sess_brief.add_theme_color_override("font_color", Color("d8cffa"))
	_sess_brief.add_theme_font_size_override("font_size", 14)
	brief_col.add_child(_sess_brief)
	_sess_chips = HFlowContainer.new()
	_sess_chips.add_theme_constant_override("h_separation", 5)
	_sess_chips.add_theme_constant_override("v_separation", 4)
	brief_col.add_child(_sess_chips)
	row.add_child(brief_col)
	_sess_last = Label.new()
	_sess_last.add_theme_font_size_override("font_size", 22)
	_sess_last.add_theme_color_override("font_color", Color("f2c14e"))
	_sess_last.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_sess_last)
	_rec_btn = _button("●  RECORD  [R]", Color("ef4444"))
	_rec_btn.custom_minimum_size = Vector2(170, 46)
	_rec_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rec_btn.tooltip_text = "One bar count-in, then the rapper raps over the cycle range (or 4 bars from the playhead)."
	_rec_btn.pressed.connect(func(): record_pressed.emit())
	row.add_child(_rec_btn)
	_fin_btn = _button("✓  FINISH", Color("1f9e6e"))
	_fin_btn.custom_minimum_size = Vector2(130, 46)
	_fin_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fin_btn.add_theme_stylebox_override("disabled", _box(Color("1f9e6e").darkened(0.6), 8))
	_fin_btn.tooltip_text = "Release the comp (Takes tab). A full song on the timeline = more streams."
	_fin_btn.pressed.connect(func(): finish_pressed.emit())
	row.add_child(_fin_btn)
	_sess_bar.visible = false
	return _sess_bar


func bind_session(s: Session) -> void:
	session = s
	s.state_changed.connect(func(_st): update_session())
	s.take_judged.connect(func(_r):
		for r in seq.project.track_of_type("vocal").regions:
			if int(r.pattern) == session.active_clip:
				studio.open_region = int(r.id)  # the Takes tab follows the take you just recorded
		update_session()
		refresh_grid())
	update_session()


func update_session() -> void:
	if session == null:
		return
	var active := session.state in [Session.State.WAITING, Session.State.RECORDING, Session.State.REVIEW, Session.State.ARRIVING]
	_sess_bar.visible = active
	if not active:
		return
	var r := session.rapper
	_sess_name.text = "%s  ·  %s" % [r.name, r.style]
	_sess_takes.text = "patience  " + "♥".repeat(session.takes_left) + "♡".repeat(maxi(int(r.patience) - session.takes_left, 0))
	if game:
		_sess_takes.text += "\nyou know %d/%d" % [Taste.known_count(game, r), Taste.facets(r).size()]
	_sess_brief.text = session.brief()
	_update_chips()
	_sess_last.text = ("COMP " + UIKit.stars(int(session.best.stars))) if not session.best.is_empty() else ""
	var st := session.state
	_rec_btn.disabled = not session.can_record()
	var rng := seq.take_range()
	var where := "bars %d–%d" % [int(rng.start_bar) + 1, int(rng.start_bar) + int(rng.bars)]
	if st == Session.State.RECORDING:
		_rec_btn.text = "●  COUNT-IN…" if seq.count_in > 0 else "●  RECORDING…"
	else:
		_rec_btn.text = ("●  RECORD  [R]" if session.takes_done == 0 else "●  RETAKE  [R]")
	_rec_btn.tooltip_text = "Records %s (cycle on = the cycle range). One bar count-in first." % where
	if not bool(seq.project.track_of_type("vocal").get("arm", true)):
		_rec_btn.tooltip_text = "Arm the Vocal track first (● in its header)."
	_fin_btn.disabled = st != Session.State.REVIEW or session.best.is_empty()


## The brief as chips: ??? = still to discover, grey = a hint, white = exact; ✓ / ✗ = what the last take said.
## Gold chips = what they expect from the release at your bond level.
func _update_chips() -> void:
	if game == null or session == null or session.rapper.is_empty():
		return
	var chips := Taste.brief(game, session.rapper, session.facets_last)
	var asks := Asks.evaluate(game, session.rapper, seq)
	var sig := str(chips) + str(asks)
	if sig == _chips_sig:
		return
	_chips_sig = sig
	for c in _sess_chips.get_children():
		c.queue_free()
	for a in asks:
		_sess_chips.add_child(_chip(("✓ " if a.ok else "✗ ") + "EXPECTS " + str(a.kind).to_upper(), Color("3a2c10"), Color("f2c14e"), str(a.line) + "\n" + str(a.text), WARN))
	# what still needs work gets a chip each; what's right and what's unknown are folded into one chip each
	var good: Array = []
	var unknown := 0
	for ch in chips:
		if int(ch.ok) == 1:
			good.append(str(ch.text))
			continue
		if int(ch.state) == 0:
			unknown += 1
			continue
		var fg := Color("fca5a5") if int(ch.ok) == 0 else (TEXT_DIM if int(ch.state) < 2 else TEXT)
		var tip := "A hint. A take tells you exactly." if int(ch.state) == 1 else "You know this one."
		_sess_chips.add_child(_chip(("✗ " if int(ch.ok) == 0 else "") + str(ch.text), PANEL, fg, tip))
	if not good.is_empty():
		_sess_chips.add_child(_chip("✓ %d right" % good.size(), Color("12301f"), Color("86efac"), "\n".join(good)))
	if unknown > 0:
		_sess_chips.add_child(_chip("??? %d to discover" % unknown, Color("1d1830"), TEXT_DIM, "Record a take: they react to what they hear, and you remember it."))


func _chip(text: String, bg: Color, fg: Color, tip: String, border := Color(0, 0, 0, 0)) -> Control:
	var p := PanelContainer.new()
	var sb := _box(bg, 6)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	if border.a > 0.0:
		sb.border_color = border
		sb.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", sb)
	p.tooltip_text = tip
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", fg)
	p.add_child(l)
	return p


# ---------- Channel rack ----------

func _build_channel_rack() -> Control:
	var wrap := _page_margin(20)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	wrap.add_child(col)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	tools.add_child(_dim("TOOL"))
	for t in [["draw", "✎ DRAW"], ["vel", "▮ VELOCITY"], ["roll", "≡ ROLL"]]:
		var b := _button(t[1], PANEL_LIGHT)
		b.custom_minimum_size = Vector2(120, 38)
		b.pressed.connect(set_tool.bind(t[0]))
		tools.add_child(b)
		_tool_btns[t[0]] = b
	tools.add_child(_gap(16))
	tools.add_child(_dim("KIT"))
	kit_opt = _option()
	kit_opt.item_selected.connect(func(i: int):
		if not _syncing:
			seq.set_kit(kit_opt.get_item_metadata(i)))
	tools.add_child(kit_opt)
	tools.add_child(_gap(16))
	_hats_btn = _button("🎲 RANDOM HATS", PANEL_LIGHT)
	_hats_btn.custom_minimum_size = Vector2(160, 38)
	_hats_btn.tooltip_text = "Easy only: a fresh hi-hat line to start from."
	_hats_btn.pressed.connect(func():
		_rng.randomize()
		seq.random_hats(_rng))
	tools.add_child(_hats_btn)
	col.add_child(tools)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	col.add_child(body)
	body.add_child(_build_row_controls())

	rack = LooprGrid.new()
	rack.label_w = 120
	rack.configure(Sequencer.TRACKS.size(), Sequencer.STEPS, Vector2(62, 46))
	rack.row_info = func(r: int) -> Dictionary:
		return {"name": Sequencer.TRACKS[r], "color": TRACK_COLORS[r], "base": PANEL_LIGHT}
	rack.cell_info = _rack_cell
	rack.header_text = func(c: int) -> String: return str(c + 1) if c % 4 == 0 else ""
	rack.stroke_started.connect(func(_r, _c, _b): seq.checkpoint())
	rack.cell_pressed.connect(_on_rack_pressed)
	rack.cell_dragged.connect(_on_rack_dragged)
	rack.label_pressed.connect(func(r: int): seq.preview(r))
	body.add_child(rack)

	set_tool("draw")
	return wrap


## Per row (in this clip): a pad you can hit (Q W E R T), mute, volume and pitch ±12.
func _build_row_controls() -> Control:
	var colw := VBoxContainer.new()
	colw.add_theme_constant_override("separation", 3)
	var head := Label.new()
	head.text = "PAD   M      VOL         PITCH"
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", TEXT_DIM)
	head.custom_minimum_size.y = 17
	colw.add_child(head)
	for r in Sequencer.TRACKS.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.custom_minimum_size.y = 46
		var pad := _button(OS.get_keycode_string(PAD_KEYS[r]), TRACK_COLORS[r].darkened(0.45))
		pad.custom_minimum_size = Vector2(46, 46)
		pad.tooltip_text = "Hit %s (key %s). While playing it records on the nearest step." % [Sequencer.TRACKS[r], OS.get_keycode_string(PAD_KEYS[r])]
		pad.pressed.connect(play_pad.bind(r))
		row.add_child(pad)
		_pads.append(pad)
		var m := _button("M", PANEL_LIGHT)
		m.toggle_mode = true
		m.custom_minimum_size = Vector2(40, 46)
		m.tooltip_text = "Mute %s in this clip" % Sequencer.TRACKS[r]
		m.toggled.connect(func(on: bool):
			if not _syncing:
				seq.checkpoint()
				seq.set_row(r, "row_mute", on))
		row.add_child(m)
		var v := HSlider.new()
		v.min_value = 0.0
		v.max_value = 1.5
		v.step = 0.05
		v.custom_minimum_size = Vector2(80, 46)
		v.focus_mode = Control.FOCUS_NONE
		v.tooltip_text = "%s volume in this clip" % Sequencer.TRACKS[r]
		v.drag_started.connect(func(): seq.checkpoint())
		v.value_changed.connect(func(x: float):
			if not _syncing:
				seq.set_row(r, "row_vol", x))
		row.add_child(v)
		var minus := _button("−", PANEL_LIGHT)
		minus.custom_minimum_size = Vector2(28, 46)
		minus.pressed.connect(_nudge_pitch.bind(r, -1))
		row.add_child(minus)
		var pl := Label.new()
		pl.custom_minimum_size = Vector2(38, 46)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pl.add_theme_font_size_override("font_size", 14)
		pl.add_theme_color_override("font_color", TEXT)
		row.add_child(pl)
		var plus := _button("+", PANEL_LIGHT)
		plus.custom_minimum_size = Vector2(28, 46)
		plus.pressed.connect(_nudge_pitch.bind(r, 1))
		row.add_child(plus)
		colw.add_child(row)
		_row_ui.append({"mute": m, "vol": v, "pitch": pl})
	return colw


func _nudge_pitch(r: int, d: int) -> void:
	var p := clampi(int(seq.row(r, "row_pitch")) + d, -12, 12)
	if p == int(seq.row(r, "row_pitch")):
		return
	seq.checkpoint()
	seq.set_row(r, "row_pitch", p)
	seq.preview(r, p)


## A pad hit (button or Q W E R T): you hear it, and while the clip plays it lands on the nearest step.
func play_pad(r: int) -> void:
	seq.preview(r, int(seq.row(r, "row_pitch")))
	var st := seq.live_step()
	if st >= 0 and not seq.pattern[r][st]:
		seq.checkpoint()
		seq.set_step(r, st, true)
	if r < _pads.size():
		var pad := _pads[r]
		pad.modulate = Color(2.0, 2.0, 2.0)
		create_tween().tween_property(pad, "modulate", Color.WHITE, 0.18)


func _sync_rows() -> void:
	_syncing = true
	for r in _row_ui.size():
		var u: Dictionary = _row_ui[r]
		(u.mute as Button).set_pressed_no_signal(bool(seq.row(r, "row_mute")))
		(u.mute as Button).add_theme_stylebox_override("normal", _box(BAD.darkened(0.3) if seq.row(r, "row_mute") else PANEL_LIGHT, 8))
		(u.vol as HSlider).set_value_no_signal(float(seq.row(r, "row_vol")))
		var p := int(seq.row(r, "row_pitch"))
		(u.pitch as Label).text = ("+%d" % p) if p > 0 else str(p)
	_syncing = false


func set_tool(t: String) -> void:
	tool = t
	for k in _tool_btns.keys():
		var b: Button = _tool_btns[k]
		b.add_theme_stylebox_override("normal", _box(ACCENT if k == t else PANEL_LIGHT, 8))
	_update_hint()
	if rack:
		rack.queue_redraw()


func _rack_cell(r: int, c: int) -> Dictionary:
	var on: bool = seq.pattern[r][c]
	var vel: float = seq.velocity[r][c]
	var rl: int = seq.rolls[r][c]
	var show_vel := tool == "vel" or absf(vel - Sequencer.DEFAULT_VEL) > 0.01
	var col := TRACK_COLORS[r] if not seq.row(r, "row_mute") else TRACK_COLORS[r].darkened(0.6)
	return {
		"on": on,
		"color": col,
		"base": STEP_OFF_A if (c / 4) % 2 == 0 else STEP_OFF_B,
		"fill": vel if show_vel else 1.0,
		"text": ("×%d" % rl) if on and rl > 1 else "",
	}


func _on_rack_pressed(r: int, c: int, button: int, frac: Vector2) -> void:
	match tool:
		"draw":
			if button == MOUSE_BUTTON_LEFT:
				_paint_on = not seq.pattern[r][c]
			else:
				_paint_on = false
			seq.set_step(r, c, _paint_on)
			if _paint_on and not seq.playing:
				seq.preview(r)
		"vel":
			if button == MOUSE_BUTTON_LEFT:
				seq.set_velocity(r, c, 1.0 - frac.y)
			elif seq.pattern[r][c]:
				seq.set_velocity(r, c, Sequencer.DEFAULT_VEL)
		"roll":
			if button == MOUSE_BUTTON_LEFT:
				_paint_roll = seq.cycle_roll(r, c)
			else:
				_paint_roll = 1
				if seq.pattern[r][c]:
					seq.set_roll(r, c, 1)


func _on_rack_dragged(r: int, c: int, _button: int, frac: Vector2) -> void:
	match tool:
		"draw":
			if rack.is_new_cell(r, c) and seq.pattern[r][c] != _paint_on:
				seq.set_step(r, c, _paint_on)
		"vel":
			if seq.pattern[r][c] or rack.is_new_cell(r, c):
				seq.set_velocity(r, c, 1.0 - frac.y)
		"roll":
			if rack.is_new_cell(r, c) and (seq.pattern[r][c] or _paint_roll > 1):
				seq.set_roll(r, c, _paint_roll)


# ---------- Piano roll ----------

func _build_piano_roll() -> Control:
	var wrap := _page_margin(16)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	wrap.add_child(col)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	tools.add_child(_dim("LANE"))
	for l in [["melody", "MELODY"], ["808", "808"]]:
		var b := _button(l[1], PANEL_LIGHT)
		b.custom_minimum_size = Vector2(100, 38)
		b.pressed.connect(set_lane.bind(l[0]))
		tools.add_child(b)
		_lane_btns[l[0]] = b
	tools.add_child(_gap(12))
	# melody tools
	inst_opt = _option()
	inst_opt.tooltip_text = "Instrument"
	inst_opt.item_selected.connect(func(i: int):
		if not _syncing:
			seq.set_instrument(inst_opt.get_item_metadata(i))
			seq.preview_note(12))
	tools.add_child(inst_opt)
	_chord_btn = _button("CHORD: OFF", PANEL_LIGHT)
	_chord_btn.custom_minimum_size = Vector2(130, 38)
	_chord_btn.tooltip_text = "Click a root note: a full C minor chord (root, third, fifth) lands at once."
	_chord_btn.pressed.connect(func():
		chord = not chord
		refresh_grid())
	tools.add_child(_chord_btn)
	_lock_btn = _button("SCALE LOCK: OFF", PANEL_LIGHT)
	_lock_btn.custom_minimum_size = Vector2(170, 38)
	_lock_btn.tooltip_text = "Easy only: notes outside C minor can't be placed."
	_lock_btn.pressed.connect(func():
		scale_lock = not scale_lock
		refresh_grid())
	tools.add_child(_lock_btn)
	# 808 tools
	for t in [["note", "✎ NOTE"], ["glide", "↗ GLIDE"]]:
		var b := _button(t[1], PANEL_LIGHT)
		b.custom_minimum_size = Vector2(110, 38)
		b.pressed.connect(func():
			roll_tool = t[0]
			refresh_grid())
		tools.add_child(b)
		_roll_tool_btns[t[0]] = b
	glide_btn = _button("GLIDE ALL: OFF", PANEL_LIGHT)
	glide_btn.custom_minimum_size = Vector2(150, 38)
	glide_btn.tooltip_text = "Slide every 808 into the next note (drill / rage)."
	glide_btn.pressed.connect(func():
		seq.checkpoint()
		seq.set_glide(not seq.glide))
	tools.add_child(glide_btn)
	_drive_box = HBoxContainer.new()
	_drive_box.add_theme_constant_override("separation", 6)
	_drive_box.add_child(_dim("DRIVE"))
	_drive = HSlider.new()
	_drive.min_value = 0.0
	_drive.max_value = 0.9
	_drive.step = 0.05
	_drive.custom_minimum_size = Vector2(120, 38)
	_drive.focus_mode = Control.FOCUS_NONE
	_drive.tooltip_text = "808 distortion (on the 808 track): grit that cuts through on phone speakers."
	_drive.drag_started.connect(func(): seq.checkpoint())
	_drive.value_changed.connect(func(v: float):
		if not _syncing:
			seq.set_track_mix(int(seq.project.track_of_type("bass").id), "drive", v))
	_drive_box.add_child(_drive)
	tools.add_child(_drive_box)
	var clr := _button("CLEAR LANE", PANEL_LIGHT)
	clr.custom_minimum_size = Vector2(120, 38)
	clr.pressed.connect(_clear_lane)
	tools.add_child(clr)
	col.add_child(tools)

	roll = LooprGrid.new()
	roll.label_w = 80
	roll.header_h = 16
	roll.radius = 4
	roll.gap = 2
	roll.row_info = _roll_row
	roll.cell_info = _roll_cell
	roll.header_text = func(c: int) -> String: return str(c + 1) if c % 4 == 0 else ""
	roll.stroke_started.connect(func(_r, _c, _b): seq.checkpoint())
	roll.cell_pressed.connect(_on_roll_pressed)
	roll.cell_dragged.connect(_on_roll_dragged)
	roll.stroke_ended.connect(_on_roll_released)
	roll.label_pressed.connect(func(r: int): _preview_lane(_row_note(r)))
	_roll_scroll = ScrollContainer.new()
	_roll_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roll_scroll.custom_minimum_size.y = 196
	_roll_scroll.add_child(roll)
	col.add_child(_roll_scroll)

	# velocity lane: bars per step, drag them up/down
	vel_lane = LooprGrid.new()
	vel_lane.label_w = 80
	vel_lane.header_h = 0
	vel_lane.radius = 3
	vel_lane.gap = 2
	vel_lane.configure(1, Sequencer.STEPS, Vector2(76, 42))
	vel_lane.row_info = func(_r: int) -> Dictionary: return {"name": "VEL", "color": TEXT_DIM, "base": PANEL_LIGHT}
	vel_lane.cell_info = _vel_cell
	vel_lane.stroke_started.connect(func(_r, _c, _b): seq.checkpoint())
	vel_lane.cell_pressed.connect(_on_vel)
	vel_lane.cell_dragged.connect(_on_vel)
	col.add_child(vel_lane)

	set_lane("melody")
	return wrap


func set_lane(l: String) -> void:
	lane = l
	for k in _lane_btns.keys():
		var b: Button = _lane_btns[k]
		b.add_theme_stylebox_override("normal", _box(ACCENT if k == l else PANEL_LIGHT, 8))
	var mel := l == "melody"
	inst_opt.visible = mel
	_chord_btn.visible = mel
	_lock_btn.visible = mel
	for k in _roll_tool_btns.keys():
		(_roll_tool_btns[k] as Button).visible = not mel
	glide_btn.visible = not mel
	_drive_box.visible = not mel
	_update_hint()
	roll.configure(Sequencer.ROLL_ROWS if mel else Sequencer.NOTE_RANGE, Sequencer.STEPS, Vector2(76, 22))
	_scroll_to_notes.call_deferred()
	_update_edit_bar()
	roll.queue_redraw()
	vel_lane.queue_redraw()


## Scroll the roll so the clip's notes are in view (middle of the range when it's empty).
func _scroll_to_notes() -> void:
	if _roll_scroll == null:
		return
	await get_tree().process_frame  # the scroll range follows the new row count one frame later
	var lo := 99
	var hi := -1
	for st in Sequencer.STEPS:
		if lane == "melody":
			for n in seq.melody[st]:
				lo = mini(lo, int(n))
				hi = maxi(hi, int(n))
		elif seq.pattern[Sequencer.BASS][st]:
			lo = mini(lo, int(seq.bass[st]))
			hi = maxi(hi, int(seq.bass[st]))
	var mid := (lo + hi) * 0.5 if hi >= 0 else (12.0 if lane == "melody" else 6.0)
	var rows := Sequencer.ROLL_ROWS if lane == "melody" else Sequencer.NOTE_RANGE
	var y := roll.header_h + (rows - 1 - mid + 0.5) * (roll.cell.y + roll.gap)
	_roll_scroll.scroll_vertical = int(maxf(y - _roll_scroll.size.y * 0.5, 0.0))


## Pitch of a piano roll row: melody = two octaves (0..24), 808 = one octave (0..12).
func _row_note(r: int) -> int:
	return (Sequencer.ROLL_ROWS if lane == "melody" else Sequencer.NOTE_RANGE) - 1 - r


func _in_scale(n: int) -> bool:
	return posmod(n, 12) in Sequencer.MINOR


func _roll_row(r: int) -> Dictionary:
	var n := _row_note(r)
	var black: bool = str(Sequencer.NOTE_NAMES[n % 12]).ends_with("#")
	var octave := (4 + n / 12) if lane == "melody" else (2 if n == 12 else 1)
	return {
		"name": "%s%d" % [Sequencer.NOTE_NAMES[n % 12], octave],
		"color": TEXT if _in_scale(n) or not scale_lock else TEXT_DIM,
		"base": Color("3a2f5c") if _in_scale(n) else (Color("14111f") if black else PANEL_LIGHT),
	}


func _roll_cell(r: int, c: int) -> Dictionary:
	var n := _row_note(r)
	var black: bool = str(Sequencer.NOTE_NAMES[n % 12]).ends_with("#")
	var base := Color("2b2346") if _in_scale(n) else (Color("15121f") if black else Color("1f1a30"))
	if (c / 4) % 2 == 1:
		base = base.darkened(0.15)
	if lane == "melody":
		var head := seq.note_at(c, n)
		if head < 0:
			return {"on": false, "base": base}
		var v := seq.note_vel(head, n)
		var col := NOTE_COLOR.lerp(Color.WHITE, 0.25 * (v - Sequencer.DEFAULT_VEL) / 0.2) if v > Sequencer.DEFAULT_VEL else NOTE_COLOR.darkened(0.5 * (1.0 - v / Sequencer.DEFAULT_VEL))
		var tail := col.darkened(0.3)  # opaque, so the bridges between steps don't show seams
		return {
			"on": true, "base": base, "color": col if head == c else tail,
			"join": head + seq.note_len(head, n) - 1 > c, "join_color": tail,
		}
	var bh := seq.bass_at(c, n)
	if bh >= 0:
		var bc := TRACK_COLORS[Sequencer.BASS]  # the 808 track colour
		var blen := int(seq.patterns[seq.current_pattern].bass_len[bh])
		return {
			"on": true, "base": base, "color": bc if bh == c else bc.darkened(0.3),
			"join": blen > 0 and bh + blen - 1 > c, "join_color": bc.darkened(0.3),
			"text": "↗" if bh == c and seq.patterns[seq.current_pattern].bass_glide[bh] else "",
		}
	var ghost := seq.has_note(c, n)  # the melody shows faintly behind the 808 lane
	return {"on": ghost, "base": base, "color": Color(NOTE_COLOR, 0.25)}


func _vel_cell(_r: int, c: int) -> Dictionary:
	var base := STEP_OFF_A if (c / 4) % 2 == 0 else STEP_OFF_B
	if lane == "melody":
		var heads: Array = seq.melody[c]
		if heads.is_empty():
			return {"on": false, "base": base}
		var v := 0.0
		for n in heads:
			v = maxf(v, seq.note_vel(c, int(n)))
		return {"on": true, "base": base, "color": NOTE_COLOR, "fill": v}
	if not seq.pattern[Sequencer.BASS][c]:
		return {"on": false, "base": base}
	return {"on": true, "base": base, "color": TRACK_COLORS[Sequencer.BASS], "fill": float(seq.velocity[Sequencer.BASS][c])}


func _on_vel(_r: int, c: int, _button: int, frac: Vector2) -> void:
	var v := clampf(1.0 - frac.y, 0.1, 1.0)
	if lane == "melody":
		for n in seq.melody[c]:
			seq.set_note_vel(c, int(n), v)
	elif seq.pattern[Sequencer.BASS][c]:
		seq.set_velocity(Sequencer.BASS, c, v)
	roll.queue_redraw()


func _preview_lane(n: int) -> void:
	if lane == "melody":
		seq.preview_note(n)
	else:
		seq.preview_bass(n)


## Root + the next two notes of C minor (a triad that fits the key), or a plain minor triad off the key.
func _chord_notes(n: int) -> Array[int]:
	var out: Array[int] = [n]
	var pc := posmod(n, 12)
	var i := SCALE.find(pc)
	if i < 0:
		out.append_array([n + 3, n + 7])
	else:
		for k in [2, 4]:
			var j: int = i + k
			out.append(n - pc + SCALE[j % SCALE.size()] + 12 * (j / SCALE.size()))
	var fit: Array[int] = []
	for x in out:
		if x < Sequencer.ROLL_ROWS:
			fit.append(x)
	return fit


func _on_roll_pressed(r: int, c: int, button: int, _frac: Vector2) -> void:
	var n := _row_note(r)
	_drag_head = -1
	_drag_semis.clear()
	_del_on_release = false
	_paint_on = button == MOUSE_BUTTON_LEFT
	if not _paint_on:
		_erase_at(c, n)
		return
	if lane == "808" and (roll_tool == "glide" or Input.is_key_pressed(KEY_SHIFT)):
		var gh := seq.bass_at(c, n)
		if gh >= 0:
			seq.set_bass_glide(gh, not seq.patterns[seq.current_pattern].bass_glide[gh])
		return
	var head := seq.note_at(c, n) if lane == "melody" else seq.bass_at(c, n)
	if head >= 0:
		# grab an existing note: drag = change its length, a plain click on its start = delete it
		_drag_head = head
		_drag_semis.assign([n])
		_del_on_release = head == c
		return
	if lane == "melody":
		var notes: Array[int] = [n]
		if chord:
			notes = _chord_notes(n)
		if scale_lock and _easy() and not _in_scale(n):
			_roll_tip.text = "SCALE LOCK: %s isn't in C minor. Pick a lit row." % Sequencer.NOTE_NAMES[n % 12]
			return
		for x in notes:
			seq.set_note(c, x, true)
		_drag_semis.assign(notes)
		if not seq.playing:
			for x in notes:
				seq.preview_note(x)
	else:
		seq.set_bass(c, n, true)
		_drag_semis.assign([n])
		if not seq.playing:
			seq.preview_bass(n)
	_drag_head = c


func _on_roll_dragged(r: int, c: int, _button: int, _frac: Vector2) -> void:
	if not roll.is_new_cell(r, c):
		return
	if not _paint_on:
		_erase_at(c, _row_note(r))
		return
	if _drag_head < 0:
		return
	_del_on_release = false
	var l := maxi(c - _drag_head + 1, 1)
	if lane == "melody":
		for x in _drag_semis:
			seq.set_note_len(_drag_head, x, l)
	else:
		seq.set_bass_len(_drag_head, l)


func _on_roll_released(_r: int, _c: int, _button: int) -> void:
	if _del_on_release and _drag_head >= 0:
		for x in _drag_semis:
			if lane == "melody":
				seq.set_note(_drag_head, x, false)
			else:
				seq.set_bass(_drag_head, x, false)
	_del_on_release = false
	_drag_head = -1


func _erase_at(c: int, n: int) -> void:
	if lane == "melody":
		var h := seq.note_at(c, n)
		if h >= 0:
			seq.set_note(h, n, false)
	else:
		var bh := seq.bass_at(c, n)
		if bh >= 0:
			seq.set_bass(bh, n, false)


func _easy() -> bool:
	return session == null or session.easy_mode


func _clear_lane() -> void:
	seq.checkpoint()
	for st in Sequencer.STEPS:
		if lane == "melody":
			for n in (seq.melody[st] as Array).duplicate():
				seq.set_note(st, int(n), false)
		elif seq.pattern[Sequencer.BASS][st]:
			seq.set_bass(st, seq.bass[st], false)


## Keys while LOOPR is open (main forwards them before the Studio View): pads and transpose.
func handle_key(ev: InputEventKey) -> bool:
	if ev.ctrl_pressed or ev.alt_pressed or ev.meta_pressed:
		return false
	if ev.physical_keycode == KEY_R and session != null and session.can_record():
		record_pressed.emit()  # with a rapper in the booth, R records (otherwise it's the clap pad)
		return true
	var pad := PAD_KEYS.find(ev.physical_keycode)
	if pad >= 0:
		play_pad(pad)
		return true
	if tabs.current_tab == 1 and ev.physical_keycode in [KEY_UP, KEY_DOWN]:
		var semis := (12 if ev.shift_pressed else 1) * (1 if ev.physical_keycode == KEY_UP else -1)
		if not seq.transpose(lane, semis):
			_roll_tip.text = "Can't go further: a note would leave the roll."
		return true
	return false


## Double-click on a region (or Enter): its pattern opens in the right dock editor.
func _open_editor(type: String) -> void:
	match type:
		"beat":
			tabs.current_tab = 0
		"instrument":
			tabs.current_tab = 1
			set_lane("melody")
		"bass":
			tabs.current_tab = 1
			set_lane("808")
		"vocal":
			tabs.current_tab = 2
		"sound":
			tabs.current_tab = 5
	_scroll_to_notes.call_deferred()
	refresh_grid()


# ---------- Takes (comping) ----------

func _build_takes() -> Control:
	var wrap := _page_margin(16)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	wrap.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_takes_title = Label.new()
	_takes_title.add_theme_font_size_override("font_size", 16)
	_takes_title.add_theme_color_override("font_color", TEXT)
	_takes_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_takes_title)
	_best_btn = _button("★ BEST OF EACH BAR", PANEL_LIGHT)
	_best_btn.custom_minimum_size = Vector2(190, 36)
	_best_btn.tooltip_text = "Comp automatically: every bar from the take that scored highest there."
	_best_btn.pressed.connect(func(): _set_comp(-1, -1))
	head.add_child(_best_btn)
	head.add_child(_spacer())
	_comp_label = Label.new()
	_comp_label.add_theme_font_size_override("font_size", 18)
	_comp_label.add_theme_color_override("font_color", Color("f2c14e"))
	_comp_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_comp_label)
	col.add_child(head)
	col.add_child(_build_pitchfix())
	_takes_empty = _dim("No takes yet. Book a rapper (TAB → phone), set the cycle over the bars to rap on (or put the playhead there) and hit ● RECORD  [R].")
	_takes_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_takes_empty)
	takes_grid = LooprGrid.new()
	takes_grid.label_w = 230
	takes_grid.header_h = 18
	takes_grid.group = 0
	takes_grid.configure(1, 4, Vector2(150, 34))
	takes_grid.row_info = _take_row
	takes_grid.cell_info = _take_cell
	takes_grid.header_text = func(c: int) -> String:
		var tc := seq.project.clip(takes_clip())
		return "Bar %d" % (int(tc.get("start_bar", 0)) + c + 1)
	takes_grid.cell_pressed.connect(func(r: int, c: int, button: int, _f: Vector2):
		if button == MOUSE_BUTTON_LEFT:
			_set_comp(r, c))
	takes_grid.label_pressed.connect(func(r: int): _set_comp(r, -1))
	col.add_child(takes_grid)
	_takes_notes = VBoxContainer.new()
	_takes_notes.add_theme_constant_override("separation", 2)
	col.add_child(_takes_notes)
	return wrap


# ---------- FX tab (F4b): four insert slots per track + presets ----------

func _build_fx() -> Control:
	var wrap := _page_margin(16)
	_fx_box = VBoxContainer.new()
	_fx_box.add_theme_constant_override("separation", 8)
	wrap.add_child(_fx_box)
	seq.fx_changed.connect(_sync_fx_tab)
	_sync_fx_tab.call_deferred()
	return wrap


func _sync_fx_tab() -> void:
	if _fx_box == null or not is_inside_tree():
		return
	for n in _fx_box.get_children():
		n.queue_free()
	var tracks: Array = seq.project.tracks
	_fx_track = clampi(_fx_track, 0, tracks.size() - 1)
	var t: Dictionary = tracks[_fx_track]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	for i in tracks.size():
		var b := _button(str(tracks[i].name).to_upper(), ACCENT if i == _fx_track else PANEL_LIGHT)
		b.custom_minimum_size = Vector2(90, 36)
		b.pressed.connect(func():
			_fx_track = i
			_sync_fx_tab())
		head.add_child(b)
	_fx_box.add_child(head)
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 8)
	presets.add_child(_dim("PRESETS"))
	var any := false
	for name in Sequencer.FX_PRESETS.keys():
		if str(Sequencer.FX_PRESETS[name].track) != str(t.type):
			continue
		any = true
		var ok: bool = name in seq.fx_presets_for(str(t.type))
		var pb := _button(name if ok else "🔒 " + name, PANEL_LIGHT)
		pb.custom_minimum_size = Vector2(150, 34)
		pb.disabled = not ok
		pb.tooltip_text = "Unlocks with the effects it uses (packs in the Gear app or Wax & Wires)." if not ok else "Sets the whole chain."
		pb.pressed.connect(func(): seq.apply_fx_preset(int(t.id), name))
		presets.add_child(pb)
	if not any:
		presets.add_child(_dim("No presets for this track yet."))
	_fx_box.add_child(presets)
	for slot in DawProject.FX_SLOTS:
		_fx_box.add_child(_fx_slot_row(t, slot))


# ---------- Sounds (samples, recording, import) ----------

func _build_sounds() -> Control:
	var wrap := _page_margin(16)
	_sound_box = VBoxContainer.new()
	_sound_box.add_theme_constant_override("separation", 10)
	wrap.add_child(_sound_box)
	seq.fx_changed.connect(_sync_sounds)
	seq.timeline_changed.connect(_sync_sounds)
	seq.mic_changed.connect(_on_mic_changed)
	_sync_sounds.call_deferred()
	_hook_drop.call_deferred()
	return wrap


func _hook_drop() -> void:
	if is_inside_tree():
		get_tree().root.files_dropped.connect(_on_files_dropped)


## Files dragged onto the window while LOOPR is open: each lands on the Sounds track, one after the other, from the playhead.
func _on_files_dropped(files: PackedStringArray) -> void:
	if not is_visible_in_tree():
		return
	var tick := int(seq.playhead_tick())
	var notes: Array = []
	for f in files:
		var res := seq.import_file(f, tick)
		if bool(res.ok):
			tick += int(seq.project.region(int(res.region)).length)
			notes.append("%s added (not cleared!)" % f.get_file())
		else:
			notes.append(str(res.msg))
	tabs.current_tab = 5
	_sound_note = "  ·  ".join(notes)
	_sync_sounds()


func _on_mic_changed(active: bool, result: Dictionary) -> void:
	if not active:
		_sound_note = str(result.get("msg", "")) if not bool(result.get("ok", false)) else "Recorded on the Sounds track. Your own voice over a rapper costs bond."
		_sync_sounds()


func _toggle_mic() -> void:
	if seq.recording_mic():
		seq.stop_mic()
		return
	if seq.start_mic():
		tabs.current_tab = 5
		_sync_sounds()


func _sync_sounds() -> void:
	if _sound_box == null or not is_inside_tree():
		return
	for n in _sound_box.get_children():
		n.queue_free()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_mic_btn = _button("● REC MIC", PANEL_LIGHT)
	_mic_btn.custom_minimum_size = Vector2(150, 36)
	_mic_btn.disabled = not seq.mic_available() or seq.recording()
	_mic_btn.tooltip_text = "Record over the beat from the playhead. Stop = it lands on the Sounds track." if seq.mic_available() else "No microphone found."
	_mic_btn.pressed.connect(_toggle_mic)
	top.add_child(_mic_btn)
	top.add_child(_dim("▶ hear it   ·   + drop it at the playhead   ·   drag a WAV, OGG or MP3 onto the window   ·   anything goes (but it can cost you)"))
	_sound_box.add_child(top)
	if _sound_note != "":
		var note := _dim(_sound_note)
		note.add_theme_color_override("font_color", WARN)
		_sound_box.add_child(note)
	_update_mic_button()
	var owned := seq.owned()
	for cat in Samples.CATS:
		var head := _dim(cat.to_upper())
		_sound_box.add_child(head)
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 6)
		for key in Samples.keys():
			var info: Dictionary = Samples.BUILTIN[key]
			if str(info.cat) != cat:
				continue
			flow.add_child(_sound_chip(key, str(info.name), Samples.unlocked(str(key), owned), str(info.pack)))
		_sound_box.add_child(flow)
	var mine: Array = []
	for k in seq.project.samples.keys():
		if str(seq.project.samples[k].get("src", "")) != "builtin":
			mine.append(seq.project.samples[k])
	_sound_box.add_child(_dim("MY SOUNDS"))
	var mine_flow := HFlowContainer.new()
	mine_flow.add_theme_constant_override("h_separation", 8)
	for m in mine:
		mine_flow.add_child(_user_chip(m))
	if mine.is_empty():
		mine_flow.add_child(_dim("Nothing yet. Record with the mic or drag a sound file into the game window."))
	_sound_box.add_child(mine_flow)


func _update_mic_button() -> void:
	if _mic_btn == null or not is_instance_valid(_mic_btn):
		return
	if seq.recording_mic():
		_mic_btn.text = "■ STOP  %.1fs" % seq.mic_seconds()
		_mic_btn.disabled = false
	else:
		_mic_btn.text = "● REC MIC"


func _sound_chip(key: String, label: String, ok: bool, pack: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var play := _button(("▶ " if ok else "🔒 ") + label, PANEL_LIGHT)
	play.custom_minimum_size = Vector2(130, 34)
	play.disabled = not ok
	if not ok:
		play.tooltip_text = "Part of the %s (Gear app or Wax & Wires)." % str(Shop.item(pack).get("name", "pack"))
	play.pressed.connect(func(): seq.preview_sample(Samples.builtin(key)))
	row.add_child(play)
	var add := _button("+", ACCENT)
	add.custom_minimum_size = Vector2(34, 34)
	add.disabled = not ok
	add.tooltip_text = "Drop on the Sounds track at the playhead"
	add.pressed.connect(func(): seq.add_sound({"src": "builtin", "key": key, "name": label, "dur": float(Samples.builtin(key).dur), "cleared": true}, int(seq.playhead_tick())))
	row.add_child(add)
	return row


func _user_chip(m: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var play := _button("▶ " + str(m.name) + ("" if bool(m.get("cleared", true)) else " ⚠"), PANEL_LIGHT)
	play.custom_minimum_size = Vector2(150, 34)
	play.tooltip_text = "Uncleared: you did not make this. It can get taken down." if not bool(m.get("cleared", true)) else "Your own recording"
	play.pressed.connect(func(): seq.preview_sample(Samples.audio(int(m.id), m)))
	row.add_child(play)
	var add := _button("+", ACCENT)
	add.custom_minimum_size = Vector2(34, 34)
	add.pressed.connect(func(): seq.add_sound(m, int(seq.playhead_tick())))
	row.add_child(add)
	return row


func _fx_slot_row(t: Dictionary, slot: int) -> Control:
	var s: Dictionary = t.fx[slot]
	var type := str(s.type)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var num := _dim("%d" % (slot + 1))
	num.custom_minimum_size.x = 18
	row.add_child(num)
	var pick := MenuButton.new()
	pick.text = (str(Sequencer.FX_NAMES[type]) if type != "" else "— empty —") + " ▾"
	pick.custom_minimum_size = Vector2(170, 36)
	pick.flat = false
	var pm := pick.get_popup()
	pm.add_item("— empty —", 100)
	for i in DawProject.FX_TYPES.size():
		var ty: String = DawProject.FX_TYPES[i]
		var open: bool = seq.fx_unlocked(ty)
		pm.add_item(str(Sequencer.FX_NAMES[ty]) + ("" if open else "  🔒"), i)
		pm.set_item_disabled(pm.get_item_index(i), not open)
	pm.id_pressed.connect(func(id: int): seq.set_fx_type(int(t.id), slot, "" if id == 100 else str(DawProject.FX_TYPES[id])))
	row.add_child(pick)
	if type != "" and seq.fx_unlocked(type):
		var on := _button("⏻", ACCENT if bool(s.on) else PANEL_LIGHT)
		on.custom_minimum_size = Vector2(40, 36)
		on.tooltip_text = "Bypass"
		on.pressed.connect(func(): seq.set_fx_on(int(t.id), slot, not bool(s.on)))
		row.add_child(on)
		var names: Array = Sequencer.FX_KNOBS[type]
		for k in 3:
			row.add_child(_dim(str(names[k])))
			var sl := HSlider.new()
			sl.min_value = 0.0
			sl.max_value = 1.0
			sl.step = 0.01
			sl.value = float(s.p[k])
			sl.custom_minimum_size = Vector2(130, 36)
			sl.focus_mode = Control.FOCUS_NONE
			sl.value_changed.connect(func(v: float): seq.set_fx_param(int(t.id), slot, k, v))
			row.add_child(sl)
	elif type != "":
		row.add_child(_dim("🔒 pack needed"))
	return row


const NOTE_LETTERS := ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]


## PitchFix: pitch correction on the vocal. Key + strength + retune speed; at 100 / hard snap it is the T-Pain sound.
func _build_pitchfix() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_fix_btn = _button("PITCHFIX: OFF", PANEL_LIGHT)
	_fix_btn.custom_minimum_size = Vector2(150, 36)
	_fix_btn.tooltip_text = "Pitch correction on the vocal: snaps every note to the key you pick."
	_fix_btn.pressed.connect(func(): seq.set_tune("on", not bool(seq.project.tune.on)))
	row.add_child(_fix_btn)
	row.add_child(_dim("KEY"))
	var down := _button("◀", PANEL_LIGHT)
	down.custom_minimum_size = Vector2(32, 36)
	down.pressed.connect(func(): seq.set_tune("root", posmod(int(seq.project.tune.root) - 1, 12)))
	row.add_child(down)
	_fix_key = Label.new()
	_fix_key.custom_minimum_size.x = 34
	_fix_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fix_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fix_key.add_theme_color_override("font_color", TEXT)
	row.add_child(_fix_key)
	var up := _button("▶", PANEL_LIGHT)
	up.custom_minimum_size = Vector2(32, 36)
	up.pressed.connect(func(): seq.set_tune("root", posmod(int(seq.project.tune.root) + 1, 12)))
	row.add_child(up)
	_fix_scale = _button("minor", PANEL_LIGHT)
	_fix_scale.custom_minimum_size = Vector2(110, 36)
	_fix_scale.pressed.connect(func():
		var names: Array = Takes.SCALES.keys()
		seq.set_tune("scale", names[(names.find(str(seq.project.tune.scale)) + 1) % names.size()]))
	row.add_child(_fix_scale)
	row.add_child(_dim("STRENGTH"))
	_fix_strength = _tune_slider(100, "strength")
	row.add_child(_fix_strength)
	row.add_child(_dim("SPEED"))
	_fix_speed = _tune_slider(100, "speed")
	_fix_speed.tooltip_text = "Left = hard snap (robot). Right = natural glide between notes."
	row.add_child(_fix_speed)
	_fix_info = _dim("")
	row.add_child(_fix_info)
	seq.tune_changed.connect(_sync_pitchfix)
	seq.fx_changed.connect(_sync_pitchfix)
	_sync_pitchfix()
	return row


func _tune_slider(max_v: int, key: String) -> HSlider:
	var sl := HSlider.new()
	sl.min_value = 0
	sl.max_value = max_v
	sl.step = 1
	sl.custom_minimum_size = Vector2(110, 36)
	sl.focus_mode = Control.FOCUS_NONE
	sl.value_changed.connect(func(v: float):
		if not _syncing and int(v) != int(seq.project.tune.get(key, -1)):
			seq.set_tune(key, int(v)))
	return sl


func _sync_pitchfix() -> void:
	if _fix_btn == null:
		return
	var t: Dictionary = seq.project.tune
	_syncing = true
	_fix_btn.text = "PITCHFIX: ON" if bool(t.on) else "PITCHFIX: OFF"
	_fix_btn.add_theme_stylebox_override("normal", _box(ACCENT if bool(t.on) else PANEL_LIGHT, 8))
	_fix_key.text = NOTE_LETTERS[int(t.root)]
	_fix_scale.text = str(t.scale)
	_fix_strength.value = int(t.strength)
	_fix_speed.value = int(t.speed)
	_syncing = false
	var open := seq.pitchfix_unlocked()
	for c in [_fix_btn, _fix_scale, _fix_strength, _fix_speed]:
		c.set("disabled" if c is Button else "editable", not open if c is Button else open)
	if not open:
		_fix_btn.text = "🔒 PITCHFIX"
		_fix_info.text = "Buy the Tune pack (€150) in the Gear app or at Wax & Wires."
		_refresh_takes()
		return
	_fix_info.text = ("Beats are in C minor." if _easy() else "") + ("  Robot." if bool(t.on) and int(t.strength) >= 90 and int(t.speed) <= 10 else "")
	if session != null:
		session.refresh_best()
		update_session()
	_refresh_takes()


## The take clip the Takes tab shows: the vocal region you opened (or just recorded), else the session's, else the last one.
func takes_clip() -> int:
	var p := seq.project
	var r := p.region(studio.open_region)
	if not r.is_empty() and str(p.track_of_region(studio.open_region).type) == "vocal" and not p.clip(int(r.pattern)).is_empty():
		return int(r.pattern)
	if session != null and session.active_clip >= 0 and not p.clip(session.active_clip).is_empty():
		return session.active_clip
	var regs: Array = p.track_of_type("vocal").get("regions", [])
	return int(regs[-1].pattern) if not regs.is_empty() else -1


func _take_row(r: int) -> Dictionary:
	var c := seq.project.clip(takes_clip())
	if c.is_empty() or r >= c.takes.size():
		return {"name": "", "color": TEXT_DIM, "base": PANEL_LIGHT}
	var tk: Dictionary = c.takes[r]
	return {"name": "Take %d  %s  · %s" % [int(tk.n), "★".repeat(int(tk.stars)), str(tk.label)], "color": TEXT, "base": PANEL_LIGHT}


func _take_cell(r: int, col: int) -> Dictionary:
	var c := seq.project.clip(takes_clip())
	if c.is_empty() or r >= c.takes.size():
		return {"on": false, "base": STEP_OFF_A}
	var tk: Dictionary = c.takes[r]
	var sc := Takes.bar_score(tk, col)
	var hue := Color("ef4444").lerp(Color("facc15"), clampf((sc - 30) / 35.0, 0.0, 1.0))
	if sc >= 65:
		hue = Color("facc15").lerp(Color("22c55e"), clampf((sc - 65) / 25.0, 0.0, 1.0))
	var chosen: bool = col < c.comp.size() and int(c.comp[col]) == r
	var bang := false
	for th in tk.thumps:
		bang = bang or int(th) / Sequencer.STEPS == col
	return {
		"on": true, "base": STEP_OFF_A, "color": hue if chosen else hue.darkened(0.7),
		"text": "%d%s%s" % [sc, "  ✓" if chosen else "", "  BANG" if bang else ""],
		"text_color": Color(0.05, 0.03, 0.1) if chosen else Color(1, 1, 1, 0.6),
	}


## Comp: take `r` for bar `col` (col -1 = the whole take, r -1 = best of each bar). One undo step.
func _set_comp(r: int, col: int) -> void:
	var c := seq.project.clip(takes_clip())
	if c.is_empty() or (c.takes as Array).is_empty() or seq.recording():
		return
	seq.edit(func():
		if r < 0:
			c.comp = Takes.best_comp(c)
		elif col < 0:
			var all: Array = []
			for b in int(c.bars):
				all.append(r)
			c.comp = all
		else:
			c.comp[col] = r
		return true)
	if session != null:
		session.refresh_best()
		update_session()
	refresh_grid()


func _refresh_takes() -> void:
	if takes_grid == null:
		return
	var c := seq.project.clip(takes_clip())
	var has := not c.is_empty() and not (c.takes as Array).is_empty()
	_takes_empty.visible = not has
	takes_grid.visible = has
	_best_btn.visible = has
	for n in _takes_notes.get_children():
		n.queue_free()
	if not has:
		_takes_title.text = "TAKES"
		_comp_label.text = ""
		return
	if takes_grid.rows != c.takes.size() or takes_grid.cols != int(c.bars):
		takes_grid.configure(c.takes.size(), int(c.bars), Vector2(150, 34))
	takes_grid.queue_redraw()
	var who := str(Rappers.by_id(str(c.takes[0].rapper)).get("name", "Vocal"))
	_takes_title.text = "TAKES  ·  %s  ·  bars %d–%d" % [who, int(c.start_bar) + 1, int(c.start_bar) + int(c.bars)]
	var comp := Takes.composite(c)
	_comp_label.text = "COMP  %s  %d pts" % ["★".repeat(int(comp.stars)) + "☆".repeat(5 - int(comp.stars)), int(comp.score)]
	for note in comp.notes:
		var b := Button.new()
		b.flat = true
		b.text = "▸ " + str(note)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_color", TEXT_DIM)
		b.add_theme_color_override("font_hover_color", TEXT)
		b.tooltip_text = "Click: playhead to that bar"
		var bar_n := str(note).get_slice(":", 0).get_slice(" ", 1).get_slice("–", 0).get_slice(",", 0)
		b.pressed.connect(func(): seq.seek(maxi(int(bar_n) - 1, 0) * DawProject.TPB))
		_takes_notes.add_child(b)


# ---------- Mixer ----------

func _build_mixer() -> Control:
	var wrap := _page_margin(18)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	wrap.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	for t in Sequencer.TRACKS.size():
		row.add_child(_channel_strip(Sequencer.TRACKS[t], seq.bus_index(t), TRACK_COLORS[t], Sequencer.TRACKS[t]))
	row.add_child(_channel_strip("Keys", AudioServer.get_bus_index("Keys"), KEYS_COLOR, "Keys"))
	row.add_child(_channel_strip("MASTER", 0, ACCENT, ""))
	return wrap


func _channel_strip(title: String, bus_idx: int, color: Color, level_key: String) -> Control:
	var is_master := level_key == ""
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(PANEL_LIGHT, 10))
	panel.custom_minimum_size = Vector2(176 if is_master else 158, 0)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)

	var name := Label.new()
	name.text = title
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.add_theme_color_override("font_color", color)
	name.add_theme_font_size_override("font_size", 17)
	col.add_child(name)

	var mid := HBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 10)
	col.add_child(mid)
	var meter := LooprMeter.new()
	meter.custom_minimum_size = Vector2(22 if is_master else 16, 360)
	mid.add_child(meter)
	var fader := VSlider.new()
	fader.min_value = 0.0
	fader.max_value = 1.25
	fader.step = 0.01
	fader.value = seq.get_volume(bus_idx)
	fader.custom_minimum_size = Vector2(36, 360)
	fader.focus_mode = Control.FOCUS_NONE
	mid.add_child(fader)

	var db_label := _dim(_db_text(fader.value))
	db_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(db_label)
	fader.value_changed.connect(func(v: float):
		db_label.text = _db_text(v)
		if not _syncing:
			seq.set_volume(bus_idx, v))

	var strip := {"bus": bus_idx, "meter": meter, "key": level_key, "fader": fader, "db": db_label}
	if not is_master:
		var pan_l := _dim("PAN  C")
		pan_l.add_theme_font_size_override("font_size", 12)
		col.add_child(pan_l)
		var pan := HSlider.new()
		pan.min_value = -1.0
		pan.max_value = 1.0
		pan.step = 0.05
		pan.focus_mode = Control.FOCUS_NONE
		pan.value_changed.connect(func(v: float):
			pan_l.text = "PAN  " + ("C" if absf(v) < 0.03 else ("L%d" % int(-v * 100) if v < 0 else "R%d" % int(v * 100)))
			if not _syncing:
				seq.set_pan(bus_idx, v))
		col.add_child(pan)
		var verb_l := _dim("REVERB  0%")
		verb_l.add_theme_font_size_override("font_size", 12)
		col.add_child(verb_l)
		var verb := HSlider.new()
		verb.min_value = 0.0
		verb.max_value = 0.6
		verb.step = 0.01
		verb.focus_mode = Control.FOCUS_NONE
		verb.value_changed.connect(func(v: float):
			verb_l.text = "REVERB  %d%%" % int(round(v * 100))
			if not _syncing:
				seq.set_reverb(bus_idx, v))
		col.add_child(verb)
		var locut := _button("LO-CUT", BG)
		locut.toggle_mode = true
		locut.add_theme_stylebox_override("pressed", _box(Color("0ea5e9"), 6))
		locut.toggled.connect(func(on: bool):
			if not _syncing:
				seq.set_locut(bus_idx, on))
		col.add_child(locut)
		strip.merge({"pan": pan, "verb": verb, "locut": locut})
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	col.add_child(btns)
	var mute := _button("MUTE", BG)
	mute.toggle_mode = true
	mute.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mute.add_theme_stylebox_override("pressed", _box(BAD, 6))
	mute.toggled.connect(func(on: bool):
		if not _syncing:
			seq.set_mute(bus_idx, on))
	btns.add_child(mute)
	strip["mute"] = mute
	if not is_master:
		var solo := _button("SOLO", BG)
		solo.toggle_mode = true
		solo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		solo.add_theme_stylebox_override("pressed", _box(WARN.darkened(0.2), 6))
		solo.toggled.connect(func(on: bool):
			if not _syncing:
				seq.set_solo(bus_idx, on))
		btns.add_child(solo)
		strip["solo"] = solo
	_strips.append(strip)
	return panel


func _db_text(linear: float) -> String:
	if linear <= 0.001:
		return "-inf dB"
	return "%+.1f dB" % linear_to_db(linear)


## Keep every control in step with the sequencer (the room monitor mirrors this UI).
func _sync_mixer() -> void:
	_syncing = true
	for s in _strips:
		var b: int = s.bus
		s.fader.set_value_no_signal(seq.get_volume(b))
		s.db.text = _db_text(s.fader.value)
		s.mute.set_pressed_no_signal(seq.is_muted(b))
		if s.has("pan"):
			s.pan.value = seq.get_pan(b)
			s.verb.value = seq.get_reverb(b)
			s.locut.set_pressed_no_signal(seq.get_locut(b))
			s.solo.set_pressed_no_signal(seq.is_solo(b))
	if absf(swing_slider.value - seq.swing) > 0.001:
		swing_slider.value = seq.swing
	if bpm_box and absf(bpm_box.value - seq.bpm) > 0.1:
		bpm_box.set_value_no_signal(seq.bpm)
	_syncing = false
	_update_peak()


func _update_peak() -> void:
	var db := seq.peak_db()
	if db > 0.0:
		peak_label.text = "CLIPPING  +%.1f dB" % db
		peak_label.add_theme_color_override("font_color", BAD)
	elif db > -3.0:
		peak_label.text = "PEAK  %.1f dB  (hot)" % db
		peak_label.add_theme_color_override("font_color", WARN)
	else:
		peak_label.text = "PEAK  %.1f dB" % db if db > -79.0 else "PEAK  -inf"
		peak_label.add_theme_color_override("font_color", OK)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for s in _strips:
		if s.key == "":
			s.meter.push(seq.master_level, seq.clip_timer > 0.0, delta)
		else:
			s.meter.push(seq.levels.get(s.key, 0.0), false, delta)
	_sync_t -= delta
	if seq.recording_mic():
		_update_mic_button()
	if _sync_t <= 0.0:
		_sync_t = 0.2
		_sync_mixer()
		if session != null and session.state == Session.State.RECORDING:
			update_session()  # COUNT-IN… → RECORDING…


# ---------- Refresh ----------

func refresh_grid() -> void:
	if rack == null:
		return
	rack.queue_redraw()
	roll.queue_redraw()
	studio.queue_redraw()
	for i in _pat_btns.size():
		var b := _pat_btns[i]
		var sel := i == seq.current_pattern
		b.add_theme_stylebox_override("normal", _box(PAT_COLORS[i].darkened(0.35) if sel else PANEL_LIGHT, 8))
		b.add_theme_color_override("font_color", TEXT if sel else PAT_COLORS[i])
	mode_btn.text = "SONG" if seq.song_mode else "LOOP"
	mode_btn.add_theme_stylebox_override("normal", _box(Color("0e7490") if seq.song_mode else PANEL_LIGHT, 8))
	glide_btn.text = "GLIDE ALL: ON" if seq.glide else "GLIDE ALL: OFF"
	glide_btn.add_theme_stylebox_override("normal", _box(TRACK_COLORS[Sequencer.BASS].darkened(0.3) if seq.glide else PANEL_LIGHT, 8))
	vel_lane.queue_redraw()
	_chord_btn.text = "CHORD: ON" if chord else "CHORD: OFF"
	_chord_btn.add_theme_stylebox_override("normal", _box(ACCENT if chord else PANEL_LIGHT, 8))
	var easy := _easy()
	if not easy:
		scale_lock = false
	_lock_btn.disabled = not easy
	_lock_btn.text = "SCALE LOCK: ON" if scale_lock else ("SCALE LOCK: OFF" if easy else "SCALE LOCK (Easy)")
	_lock_btn.add_theme_stylebox_override("normal", _box(ACCENT if scale_lock else PANEL_LIGHT, 8))
	_hats_btn.visible = easy
	for k in _roll_tool_btns.keys():
		(_roll_tool_btns[k] as Button).add_theme_stylebox_override("normal", _box(ACCENT if k == roll_tool else PANEL_LIGHT, 8))
	_syncing = true
	_drive.set_value_no_signal(float(seq.project.track_of_type("bass").get("drive", 0.0)))
	_syncing = false
	_sync_rows()
	_refresh_takes()
	_update_edit_bar()
	if session != null and not session.clips.is_empty() and session.state == Session.State.REVIEW:
		session.refresh_best()  # a vocal region deleted or a comp changed: the release changes too
		update_session()
	elif session != null and session.is_active():
		_update_chips()  # the asks are checked live against the timeline
	undo_btn.disabled = not seq.can_undo()
	redo_btn.disabled = not seq.can_redo()
	var a := seq.arrangement()
	if a.song:
		song_label.text = "%d bars · %d patterns  →  FULL SONG (×1.5 streams)" % [a.bars, a.patterns]
		song_label.add_theme_color_override("font_color", OK)
	else:
		song_label.text = "%d bars · %d patterns  ·  full song = 4+ bars, 2+ patterns" % [a.bars, a.patterns]
		song_label.add_theme_color_override("font_color", TEXT_DIM)
	if save_btn:
		save_btn.text = "SAVE  ●" if seq.dirty else "SAVED"
	_sync_mixer()


func _on_step_changed(step: int) -> void:
	var here := step >= 0 and seq.playing_pattern() == seq.current_pattern
	rack.set_playhead(step if here else -1)
	roll.set_playhead(step if here else -1)
	vel_lane.set_playhead(step if here else -1)


func _on_play_state_changed(is_playing: bool) -> void:
	play_button.text = "STOP" if is_playing else "PLAY"


# ---------- PC crash ----------

func _build_crash_overlay() -> void:
	_crash = PanelContainer.new()
	_crash.add_theme_stylebox_override("panel", _box(Color("1f3fbf"), 0))
	_crash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	_crash.add_child(c)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	c.add_child(col)
	for line in [[":(", 120], ["LOOPR.exe has stopped responding", 34], ["Your unsaved changes are gone. Your laptop is older than you.", 20], ["Tip: press SAVE (or Ctrl+S) every now and then.", 20]]:
		var lb := Label.new()
		lb.text = line[0]
		lb.add_theme_font_size_override("font_size", line[1])
		lb.add_theme_color_override("font_color", Color.WHITE)
		col.add_child(lb)
	var ok := _button("REBOOT", Color("15309a"))
	ok.custom_minimum_size = Vector2(180, 48)
	ok.pressed.connect(func(): _crash.visible = false)
	col.add_child(ok)
	_crash.visible = false
	add_child(_crash)


func show_crash() -> void:
	_crash.visible = true


# ---------- Helpers ----------

func _page_margin(m: int) -> MarginContainer:
	var wrap := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		wrap.add_theme_constant_override("margin_" + side, m)
	return wrap


func _box(color: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _box(color, 8))
	b.add_theme_stylebox_override("hover", _box(color.lightened(0.15), 8))
	b.add_theme_stylebox_override("pressed", _box(color.darkened(0.2), 8))
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.add_theme_stylebox_override("disabled", _box(color.darkened(0.6), 8))
	return b


func _dim(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", TEXT_DIM)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


func _gap(w: int = 10) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	return c
