class_name StudioView
extends Control
## LOOPR 3 Studio View (docs/LOOPR_DAW_MASTERPROMPT.md §3, §5, §12): track headers on the left, a ruler with
## cycle bar and playhead on top, and the tracks as lanes with coloured regions (title bar + mini preview).
## Regions: click = select, drag = move (Alt = linked copy), edges = trim, top-right corner = loop,
## double-click = open in the editor (empty lane: new 1-bar region), right-click = menu.
## Keys (via handle_key): Delete, Ctrl+D duplicate, S split at playhead, M mute, Enter open, C cycle, Z zoom to fit.
## Every edit goes through Sequencer.edit(), so one gesture = one undo step.

signal open_editor(type: String)

const HEAD_W := 320.0
const RULER_H := 34.0
const ROW_H := 66.0
const METER_W := 4.0
const TITLE_H := 20.0
const EDGE := 7.0
const BG := Color("14111d")
const PANEL := Color("1c1828")
const LINE := Color("2a2440")
const LANE_A := Color("17141f")
const LANE_B := Color("1a1724")
const TEXT := Color("e9e4ff")
const DIM := Color("8f86b3")
const CYCLE := Color("ff3d7f")
const REC := Color("ef4444")
var seq: Sequencer
var selected: Array = []  # region ids
var open_region := -1  # the region whose clip is open in the dock (Make Unique acts on it)
var px_per_tick := 0.5
var scroll_tick := 0.0
var _drag := {}
var _menu: PopupMenu
var _menu_tick := 0
var _menu_track := -1
var _headers: Array = []  # [{track_id, mute, solo, vol, pan, name}]
var _syncing := false


func setup(sequencer: Sequencer) -> void:
	seq = sequencer
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_CLICK
	_menu = PopupMenu.new()
	add_child(_menu)
	_menu.id_pressed.connect(_on_menu)
	seq.timeline_changed.connect(_rebuild_headers)
	seq.pattern_changed.connect(queue_redraw)
	resized.connect(func():
		_layout_headers()
		queue_redraw())
	_rebuild_headers()


func project() -> DawProject:
	return seq.project


# ---------- geometry ----------

func lane_x0() -> float:
	return HEAD_W + METER_W


func tick_to_x(t: float) -> float:
	return lane_x0() + (t - scroll_tick) * px_per_tick


func x_to_tick(x: float) -> float:
	return (x - lane_x0()) / px_per_tick + scroll_tick


func row_y(i: int) -> float:
	return RULER_H + i * ROW_H


func row_at(y: float) -> int:
	if y < RULER_H:
		return -1
	var i := int((y - RULER_H) / ROW_H)
	return i if i < project().tracks.size() else -1


func region_rect(i: int, r: Dictionary) -> Rect2:
	var x0 := tick_to_x(int(r.start))
	var x1 := tick_to_x(DawProject.end_of(r))
	return Rect2(x0 + 1, row_y(i) + 4, maxf(x1 - x0 - 2, 3.0), ROW_H - 8)


## Show `bars` bars across the lane area.
func zoom_bars(bars: float) -> void:
	var w := maxf(size.x - lane_x0(), 100.0)
	px_per_tick = w / (bars * DawProject.TPB)
	queue_redraw()


## Z: fit the whole song (at least 8 bars).
func zoom_fit() -> void:
	scroll_tick = 0.0
	zoom_bars(maxf(ceil(float(project().end_tick()) / DawProject.TPB) + 1.0, 8.0))


# ---------- headers (real controls: M / S / volume / pan) ----------

func _rebuild_headers() -> void:
	if _syncing:
		return
	var ids := project().tracks.map(func(t): return int(t.id))
	var have := _headers.map(func(h): return int(h.track_id))
	if ids != have:
		for h in _headers:
			(h.root as Control).queue_free()
		_headers.clear()
		for t in project().tracks:
			_headers.append(_make_header(t))
		_layout_headers()
	_sync_headers()
	queue_redraw()


func _make_header(t: Dictionary) -> Dictionary:
	var root := Control.new()
	add_child(root)
	var col: Color = DawProject.COLORS[int(t.color)]
	var id := int(t.id)
	var mute := _small_btn("M")
	mute.toggle_mode = true
	mute.tooltip_text = "Mute track (Shift+M)"
	mute.toggled.connect(func(on): if not _syncing: seq.set_track_mix(id, "mute", on))
	root.add_child(mute)
	var solo := _small_btn("S")
	solo.toggle_mode = true
	solo.tooltip_text = "Solo track"
	solo.toggled.connect(func(on): if not _syncing: seq.set_track_mix(id, "solo", on))
	root.add_child(solo)
	var name_l := Label.new()
	name_l.text = str(t.name)
	name_l.add_theme_font_size_override("font_size", 17)
	name_l.add_theme_color_override("font_color", TEXT)
	root.add_child(name_l)
	var kind := Label.new()
	kind.text = {"beat": "drum machine", "instrument": "keys · melody", "bass": "808 · bass", "vocal": "rapper · takes", "sound": "samples · sounds"}.get(str(t.type), "")
	kind.add_theme_font_size_override("font_size", 12)
	kind.add_theme_color_override("font_color", DIM)
	root.add_child(kind)
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.25
	vol.step = 0.01
	vol.tooltip_text = "Volume"
	vol.value_changed.connect(func(v): if not _syncing: seq.set_track_mix(id, "volume", v))
	root.add_child(vol)
	var pan := HSlider.new()
	pan.min_value = -1.0
	pan.max_value = 1.0
	pan.step = 0.05
	pan.tooltip_text = "Pan (L / R)"
	pan.value_changed.connect(func(v): if not _syncing: seq.set_track_mix(id, "pan", v))
	root.add_child(pan)
	var lr := Label.new()
	lr.text = "L        R"
	lr.add_theme_font_size_override("font_size", 12)
	lr.add_theme_color_override("font_color", DIM)
	root.add_child(lr)
	var arm: Button = null
	if t.type == "vocal":
		arm = _small_btn("●")
		arm.toggle_mode = true
		arm.tooltip_text = "Arm: the rapper records on this track (R)"
		arm.toggled.connect(func(on): if not _syncing: seq.set_track_mix(id, "arm", on))
		root.add_child(arm)
	return {"track_id": id, "root": root, "mute": mute, "solo": solo, "name": name_l, "kind": kind, "vol": vol, "pan": pan, "lr": lr, "color": col, "arm": arm}


func _small_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	return b


func _layout_headers() -> void:
	for i in _headers.size():
		var h: Dictionary = _headers[i]
		var y := row_y(i)
		(h.root as Control).position = Vector2(0, y)
		(h.root as Control).size = Vector2(HEAD_W, ROW_H)
		(h.mute as Button).position = Vector2(8, 6)
		(h.mute as Button).size = Vector2(40, ROW_H / 2.0 - 8)
		(h.solo as Button).position = Vector2(8, ROW_H / 2.0 + 2)
		(h.solo as Button).size = Vector2(40, ROW_H / 2.0 - 8)
		(h.name as Label).position = Vector2(66, 2)
		(h.kind as Label).position = Vector2(140, 7)
		(h.vol as HSlider).position = Vector2(66, ROW_H - 26)
		(h.vol as HSlider).size = Vector2(150, 20)
		(h.pan as HSlider).position = Vector2(232, ROW_H - 26)
		(h.pan as HSlider).size = Vector2(72, 20)
		(h.lr as Label).position = Vector2(232, ROW_H - 42)
		if h.arm:
			(h.arm as Button).position = Vector2(276, 2)
			(h.arm as Button).size = Vector2(36, 22)


func _sync_headers() -> void:
	_syncing = true
	for h in _headers:
		var t := project().track(int(h.track_id))
		if t.is_empty():
			continue
		(h.mute as Button).button_pressed = bool(t.mute)
		(h.solo as Button).button_pressed = bool(t.solo)
		(h.vol as HSlider).value = float(t.volume)
		(h.pan as HSlider).value = float(t.pan)
		(h.name as Label).text = str(t.name)
		if h.arm:
			var armed := bool(t.get("arm", true))
			(h.arm as Button).button_pressed = armed
			(h.arm as Button).add_theme_color_override("font_color", REC if armed else DIM)
			(h.arm as Button).add_theme_color_override("font_pressed_color", REC)
	_syncing = false


# ---------- drawing ----------

func _process(_delta: float) -> void:
	if is_visible_in_tree() and (seq.playing or not _drag.is_empty()):
		queue_redraw()


func _draw() -> void:
	var p := project()
	var w := size.x
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	# lanes
	for i in p.tracks.size():
		var t: Dictionary = p.tracks[i]
		var y := row_y(i)
		draw_rect(Rect2(0, y, HEAD_W, ROW_H), PANEL)
		draw_rect(Rect2(HEAD_W - 3, y, 3, ROW_H), DawProject.COLORS[int(t.color)])
		draw_rect(Rect2(lane_x0(), y, w - lane_x0(), ROW_H), LANE_A if i % 2 == 0 else LANE_B)
		draw_line(Vector2(0, y + ROW_H), Vector2(w, y + ROW_H), LINE, 1.0)
		_draw_meter(t, y)
	_draw_grid()
	for i in p.tracks.size():
		var t: Dictionary = p.tracks[i]
		for r in t.regions:
			_draw_region(i, t, r, 1.0)
	_draw_drag_ghost()
	_draw_recording()
	_draw_ruler()
	_draw_playhead()
	var below := row_y(p.tracks.size())
	if below + 24 < size.y:
		draw_string(get_theme_default_font(), Vector2(lane_x0() + 14, below + 22), "Double-click an empty lane to add a region  ·  right-click for more  ·  Z = zoom to fit",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)


func _draw_meter(t: Dictionary, y: float) -> void:
	var lv := 0.0
	match str(t.type):
		"beat":
			for n in ["Kick", "Snare", "Hi-hat", "Clap"]:
				lv = maxf(lv, float(seq.levels.get(n, 0.0)))
		"bass":
			lv = float(seq.levels.get("808", 0.0))
		"instrument":
			lv = float(seq.levels.get("Keys", 0.0))
		"vocal":
			lv = float(seq.levels.get("Vocal", 0.0))
		"sound":
			lv = float(seq.levels.get("Sounds", 0.0))
	var h := clampf(lv / 0.6, 0.0, 1.0) * (ROW_H - 8)
	draw_rect(Rect2(HEAD_W, y + 4, METER_W, ROW_H - 8), Color(0, 0, 0, 0.4))
	draw_rect(Rect2(HEAD_W, y + ROW_H - 4 - h, METER_W, h), Color("22c55e") if lv < 0.55 else Color("facc15"))


func _draw_grid() -> void:
	var p := project()
	var y1 := row_y(p.tracks.size())
	var t0 := int(floor(scroll_tick / 48.0)) * 48
	var t := t0
	while tick_to_x(t) < size.x:
		var x := tick_to_x(t)
		if x >= lane_x0():
			var bar := t % DawProject.TPB == 0
			draw_line(Vector2(x, RULER_H), Vector2(x, y1), LINE if bar else Color(LINE, 0.4), 1.0)
		t += 48


func _draw_ruler() -> void:
	var p := project()
	draw_rect(Rect2(0, 0, size.x, RULER_H), PANEL)
	draw_line(Vector2(0, RULER_H), Vector2(size.x, RULER_H), LINE, 1.0)
	var font := get_theme_default_font()
	# corner: snap + cycle state
	draw_string(font, Vector2(12, 22), "SNAP %s  ·  CYCLE %s" % [p.snap.to_upper(), "ON" if p.cycle.on else "off"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
	# cycle bar (top half)
	var cx0 := maxf(tick_to_x(int(p.cycle.start)), lane_x0())
	var cx1 := tick_to_x(int(p.cycle.end))
	if cx1 > cx0:
		draw_rect(Rect2(cx0, 2, cx1 - cx0, RULER_H / 2.0 - 3), Color(CYCLE, 0.35 if p.cycle.on else 0.1))
	var bar := int(floor(scroll_tick / DawProject.TPB))
	while tick_to_x(bar * DawProject.TPB) < size.x:
		var x := tick_to_x(bar * DawProject.TPB)
		if x >= lane_x0() - 1:
			draw_line(Vector2(x, RULER_H / 2.0), Vector2(x, RULER_H), DIM, 1.0)
			draw_string(font, Vector2(x + 4, RULER_H - 5), str(bar + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TEXT)
		bar += 1


func _draw_playhead() -> void:
	var x := tick_to_x(seq.playhead_tick())
	if x < lane_x0() or x > size.x:
		return
	var y1 := row_y(project().tracks.size())
	draw_line(Vector2(x, RULER_H), Vector2(x, y1), Color(1, 1, 1, 0.25), 5.0)  # glow
	draw_line(Vector2(x, RULER_H), Vector2(x, y1), Color.WHITE, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 7, RULER_H - 12), Vector2(x + 7, RULER_H - 12), Vector2(x, RULER_H)]), Color.WHITE)


func _draw_region(i: int, t: Dictionary, r: Dictionary, alpha: float, rect := Rect2()) -> void:
	if rect.size == Vector2.ZERO:
		rect = region_rect(i, r)
	if rect.end.x < lane_x0() or rect.position.x > size.x:
		return
	var col: Color = DawProject.COLORS[int(t.color)]
	var muted: bool = r.get("muted", false)
	if muted:
		col = Color(col.v * 0.5, col.v * 0.5, col.v * 0.55)
	var body := col.darkened(0.55)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(body, alpha)
	sb.set_corner_radius_all(6)
	var sel := int(r.id) in selected
	if sel:
		sb.border_color = Color.WHITE
		sb.set_border_width_all(2)
		sb.shadow_color = Color(1, 1, 1, 0.25)
		sb.shadow_size = 8
	draw_style_box(sb, rect)
	var title := StyleBoxFlat.new()
	title.bg_color = Color(col, alpha)
	title.corner_radius_top_left = 6
	title.corner_radius_top_right = 6
	draw_style_box(title, Rect2(rect.position, Vector2(rect.size.x, TITLE_H)))
	var font := get_theme_default_font()
	var label := _region_label(t, r)
	var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	if rect.size.x > lw + 14:
		draw_rect(Rect2(rect.position + Vector2(4, 3), Vector2(lw + 10, TITLE_H - 6)), Color(0, 0, 0, 0.35))
		draw_string(font, rect.position + Vector2(9, 15), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, alpha))
	if _linked(t, r) and rect.size.x > lw + 40:
		draw_string(font, Vector2(rect.end.x - 18, rect.position.y + 15), "⟲", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8 * alpha))
	# loop handle hint
	draw_rect(Rect2(rect.end.x - 6, rect.position.y + 2, 4, TITLE_H - 4), Color(1, 1, 1, 0.25 * alpha))
	var content := Rect2(rect.position + Vector2(4, TITLE_H + 3), Vector2(rect.size.x - 8, rect.size.y - TITLE_H - 7))
	_draw_preview(t, r, content, Color(col.lightened(0.25), alpha * (0.45 if muted else 1.0)))
	# loop seams
	var src := int(r.src_len)
	var k := src - int(r.offset)
	while k < int(r.length):
		var sx := tick_to_x(int(r.start) + k)
		draw_dashed_line(Vector2(sx, rect.position.y + TITLE_H), Vector2(sx, rect.end.y), Color(1, 1, 1, 0.35 * alpha), 1.0, 4.0)
		k += src
	if muted:
		var x := rect.position.x - rect.size.y
		while x < rect.end.x:
			var a := Vector2(maxf(x, rect.position.x), rect.end.y - maxf(rect.position.x - x, 0.0))
			draw_line(a, Vector2(minf(x + rect.size.y, rect.end.x), rect.position.y + maxf(x + rect.size.y - rect.end.x, 0.0)), Color(0, 0, 0, 0.35), 2.0)
			x += 12.0


func _region_label(t: Dictionary, r: Dictionary) -> String:
	if t.type == "sound":
		var sm := project().sample(int(r.pattern))
		return str(sm.get("name", "Sound")) + ("" if bool(sm.get("cleared", true)) else " · uncleared")
	if t.type != "vocal":
		return "%s %s" % [str(t.name), Sequencer.PATTERN_NAMES[int(r.pattern)]]
	var c := project().clip(int(r.pattern))
	if c.is_empty() or (c.takes as Array).is_empty():
		return "Vocal"
	var who := str(Rappers.by_id(str(c.takes[0].rapper)).get("name", "Vocal"))
	var comp := Takes.composite(c)
	return "%s · %d take%s · %s" % [who, c.takes.size(), "" if c.takes.size() == 1 else "s", "★".repeat(int(comp.stars))]


## A take as a waveform: mirrored peaks, in a darker tint of the track colour.
func _draw_wave(peaks: PackedFloat32Array, t0: int, area: Rect2, col: Color, from_tick := 0, to_tick := -1) -> void:
	if peaks.is_empty():
		return
	var tick_s := 60.0 / seq.bpm / 4.0 / DawProject.TPS  # seconds per tick
	var mid := area.get_center().y
	var half := area.size.y * 0.5
	var x0 := maxf(area.position.x, lane_x0())
	var x1 := minf(area.end.x, size.x)
	var stop := float(to_tick) if to_tick >= 0 else INF
	var x := x0
	while x < x1:
		var a := x_to_tick(x) - t0
		var b := x_to_tick(x + 2.0) - t0
		if a >= stop:
			break
		if b > from_tick:
			var i0 := int(maxf(a, 0.0) * tick_s * Takes.RATE / Takes.PEAK_HOP)
			var i1 := maxi(int(b * tick_s * Takes.RATE / Takes.PEAK_HOP), i0 + 1)
			var m := 0.0
			for i in range(i0, mini(i1, peaks.size())):
				m = maxf(m, peaks[i])
			var hgt := maxf(m * half, 0.5)
			draw_rect(Rect2(x, mid - hgt, 2.0, hgt * 2.0), col)
		x += 2.0


## While a take is being recorded: a red region that grows with the playhead, with the live waveform.
func _draw_recording() -> void:
	if not seq.recording():
		return
	var p := project()
	var vi := p.tracks.find(p.track_of_type("vocal"))
	var t0 := int(seq.rec.start_bar) * DawProject.TPB
	var t_end := t0 + int(seq.rec.bars) * DawProject.TPB
	var y := row_y(vi)
	var font := get_theme_default_font()
	var outline := Rect2(tick_to_x(t0) + 1, y + 4, tick_to_x(t_end) - tick_to_x(t0) - 2, ROW_H - 8)
	draw_rect(outline, Color(REC, 0.7), false, 1.0)
	if seq.count_in > 0:
		var beat := 4 - int((seq.count_in - 1) / 4)
		draw_string(font, outline.position + Vector2(10, 26), "COUNT-IN  %d" % clampi(beat, 1, 4), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, REC)
		return
	var now := int(seq.playhead_tick())
	var grow := Rect2(outline.position, Vector2(maxf(tick_to_x(now) - outline.position.x, 2.0), outline.size.y))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(REC, 0.35)
	sb.border_color = REC
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	draw_style_box(sb, grow)
	draw_string(font, grow.position + Vector2(8, 15), "● REC", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	var area := Rect2(grow.position + Vector2(0, TITLE_H), Vector2(outline.size.x, outline.size.y - TITLE_H - 3))
	_draw_wave(seq.rec.render.peaks, t0, area, Color(1, 0.85, 0.85, 0.9), 0, now - t0)


## Mini preview: drums as dots, notes as dashes, the 808 as a line at its pitch, a take as its waveform.
func _draw_preview(t: Dictionary, r: Dictionary, area: Rect2, col: Color) -> void:
	if t.type == "sound":
		var sm := project().sample(int(r.pattern))
		var a := Samples.audio(int(r.pattern), sm) if not sm.is_empty() else {}
		if a.is_empty():
			return
		var src := int(r.src_len)
		var k := -int(r.offset)
		while k < int(r.length):
			var seg := Rect2(Vector2(tick_to_x(int(r.start) + maxi(k, 0)), area.position.y), Vector2(0, area.size.y))
			seg.end.x = minf(tick_to_x(int(r.start) + mini(k + src, int(r.length))), area.end.x)
			_draw_wave(a.peaks, int(r.start) + k, seg, col)
			k += src
		return
	if t.type == "vocal":
		var c := project().clip(int(r.pattern))
		if c.is_empty() or (c.takes as Array).is_empty():
			return
		var src := int(r.src_len)
		var k := -int(r.offset)
		var pk: PackedFloat32Array = Takes.comp_render(c, seq.bpm).peaks
		while k < int(r.length):  # a looped vocal region repeats the comp
			var seg := Rect2(Vector2(tick_to_x(int(r.start) + maxi(k, 0)), area.position.y), Vector2(0, area.size.y))
			seg.end.x = minf(tick_to_x(int(r.start) + mini(k + src, int(r.length))), area.end.x)
			_draw_wave(pk, int(r.start) + k, seg, col)
			k += src
		return
	var pat: Dictionary = seq.patterns[int(r.pattern)]
	var step_px := DawProject.TPS * px_per_tick
	var t0 := int(r.start)
	var n_steps := int(r.length) / DawProject.TPS
	if step_px < 1.5:
		return
	for k in n_steps:
		var local := posmod(int(r.offset) + k * DawProject.TPS, int(r.src_len)) / DawProject.TPS
		var x := tick_to_x(t0 + k * DawProject.TPS)
		if x > size.x:
			break
		if x + step_px < lane_x0():
			continue
		match str(t.type):
			"beat":
				for row in 4:
					if pat.pattern[row][local]:
						var y := area.position.y + (row + 0.5) * area.size.y / 4.0
						draw_rect(Rect2(x + 1, y - 2, maxf(step_px - 2, 2.0), 4), col)
			"bass":
				if pat.pattern[Sequencer.BASS][local]:
					var y := area.end.y - (float(pat.bass[local]) / 12.0) * area.size.y * 0.85 - 3
					draw_rect(Rect2(x + 1, y, maxf(step_px - 1, 2.0), 4), col)
			"instrument":
				for semi in pat.melody[local]:
					var y := area.end.y - (float(semi) / 12.0) * area.size.y * 0.9 - 3
					draw_rect(Rect2(x + 1, y, maxf(step_px - 2, 2.0), 3), col)


func _linked(t: Dictionary, r: Dictionary) -> bool:
	if t.type in DawProject.AUDIO_TYPES:
		return false
	for o in t.regions:
		if int(o.id) != int(r.id) and int(o.pattern) == int(r.pattern):
			return true
	return false


func _draw_drag_ghost() -> void:
	if _drag.is_empty() or not _drag.get("moved", false) or _drag.mode == "cycle":
		return
	var p := project()
	var ti: int = _drag.track_index
	var t: Dictionary = p.tracks[ti]
	var ghost: Dictionary = _drag.orig.duplicate()
	ghost.start = _drag.g_start
	ghost.length = _drag.g_len
	var rect := region_rect(ti, ghost)
	_draw_region(ti, t, ghost, 0.6, rect)
	draw_line(Vector2(rect.position.x, row_y(ti)), Vector2(rect.position.x, row_y(ti) + ROW_H), Color("22c55e"), 2.0)


# ---------- input ----------

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var dir := -1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
			if mb.ctrl_pressed:
				var anchor := x_to_tick(mb.position.x)
				px_per_tick = clampf(px_per_tick * (1.15 if dir < 0 else 1.0 / 1.15), 0.05, 4.0)
				scroll_tick = maxf(anchor - (mb.position.x - lane_x0()) / px_per_tick, 0.0)
			else:
				scroll_tick = maxf(scroll_tick + dir * 120.0 / px_per_tick, 0.0)
			queue_redraw()
			accept_event()
			return
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			_press(mb.position, mb.double_click, mb.shift_pressed, mb.alt_pressed)
			accept_event()
		elif not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_release(mb.alt_pressed)
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			_context(mb.position)
			accept_event()
	elif ev is InputEventMouseMotion and not _drag.is_empty():
		_motion((ev as InputEventMouseMotion).position, (ev as InputEventMouseMotion).alt_pressed)
		accept_event()


## What is under the mouse: {kind: "ruler"|"region"|"lane"|"header"|"none", ...}
func hit(pos: Vector2) -> Dictionary:
	if pos.y < RULER_H:
		return {"kind": "ruler", "top": pos.y < RULER_H / 2.0} if pos.x >= lane_x0() else {"kind": "none"}
	if pos.x < lane_x0():
		return {"kind": "header"}
	var i := row_at(pos.y)
	if i < 0:
		return {"kind": "none"}
	var t: Dictionary = project().tracks[i]
	for r in t.regions:
		var rect := region_rect(i, r)
		if rect.grow(1).has_point(pos):
			var zone := "body"
			if pos.x <= rect.position.x + EDGE:
				zone = "left"
			elif pos.x >= rect.end.x - EDGE:
				zone = "loop" if pos.y <= rect.position.y + TITLE_H else "right"
			return {"kind": "region", "id": int(r.id), "track_index": i, "zone": zone}
	return {"kind": "lane", "track_index": i, "tick": x_to_tick(pos.x)}


func _press(pos: Vector2, double: bool, shift: bool, alt: bool) -> void:
	var h := hit(pos)
	var p := project()
	match str(h.kind):
		"ruler":
			_drag = {"mode": "cycle" if h.top else "seek", "x0": pos.x, "t0": p.snap_tick(int(x_to_tick(pos.x)), "bar" if p.snap == "bar" else "beat"), "moved": false}
			if not h.top:
				seq.seek(maxi(p.snap_tick(int(x_to_tick(pos.x)), "step"), 0))
		"lane":
			selected.clear()
			if double and p.tracks[h.track_index].type in DawProject.AUDIO_TYPES:
				open_editor.emit(str(p.tracks[h.track_index].type))
			elif double:
				var tid := int(p.tracks[h.track_index].id)
				var start := maxi(_snap_floor(int(h.tick)), 0)
				var rid = seq.edit(func(): return p.add_region(tid, start, DawProject.TPB, seq.current_pattern))
				if int(rid) > 0:
					selected = [int(rid)]
					open_editor.emit(str(p.tracks[h.track_index].type))
			queue_redraw()
		"region":
			var rid: int = h.id
			if shift:
				if rid in selected:
					selected.erase(rid)
				else:
					selected.append(rid)
			elif not rid in selected:
				selected = [rid]
			if double:
				_open(rid)
				return
			var r := p.region(rid)
			_drag = {"mode": "move" if h.zone == "body" else str(h.zone), "id": rid, "orig": r.duplicate(), "track_index": h.track_index,
				"x0": pos.x, "y0": pos.y, "g_start": int(r.start), "g_len": int(r.length), "moved": false, "alt": alt}
			queue_redraw()


func _snap_floor(tick: int) -> int:
	var g: int = DawProject.SNAP.get(project().snap, 48)
	return int(floor(float(tick) / g)) * g


func _motion(pos: Vector2, alt: bool) -> void:
	var p := project()
	if absf(pos.x - float(_drag.x0)) > 3.0 or absf(pos.y - float(_drag.get("y0", pos.y))) > 3.0:
		_drag.moved = true
	if not _drag.moved:
		return
	var dt := int((pos.x - float(_drag.x0)) / px_per_tick)
	match str(_drag.mode):
		"cycle":
			var a: int = _drag.t0
			var b := p.snap_tick(int(x_to_tick(pos.x)), "bar" if p.snap == "bar" else "beat")
			_drag.c_start = maxi(mini(a, b), 0)
			_drag.c_end = maxi(a, b)
		"seek":
			seq.seek(maxi(p.snap_tick(int(x_to_tick(pos.x)), "step"), 0))
		"move":
			var o: Dictionary = _drag.orig
			_drag.g_start = maxi(p.snap_tick(int(o.start) + dt), 0)
			var ti := row_at(pos.y)
			if ti >= 0 and p.tracks[ti].type == p.tracks[_drag.track_index].type:
				_drag.track_index = ti
			_drag.alt = alt
		"left":
			var o: Dictionary = _drag.orig
			var end := DawProject.end_of(o)
			_drag.g_start = clampi(p.snap_tick(int(o.start) + dt), 0, end - DawProject.MIN_LEN)
			_drag.g_len = end - int(_drag.g_start)
		"right":
			var o: Dictionary = _drag.orig
			var limit := maxi(int(o.length), int(o.src_len) - int(o.offset))
			_drag.g_len = clampi(p.snap_tick(DawProject.end_of(o) + dt) - int(o.start), DawProject.MIN_LEN, limit)
		"loop":
			var o: Dictionary = _drag.orig
			_drag.g_len = maxi(p.snap_tick(DawProject.end_of(o) + dt) - int(o.start), DawProject.MIN_LEN)
	queue_redraw()


func _release(_alt: bool) -> void:
	if _drag.is_empty():
		return
	var d := _drag
	_drag = {}
	var p := project()
	if not d.moved:
		if d.mode == "cycle":
			# click on the cycle bar: cycle on/off
			seq.edit(func(): p.cycle.on = not p.cycle.on)
		queue_redraw()
		return
	match str(d.mode):
		"cycle":
			if int(d.get("c_end", 0)) > int(d.get("c_start", 0)):
				seq.edit(func():
					p.cycle.start = int(d.c_start)
					p.cycle.end = int(d.c_end)
					p.cycle.on = true)
		"move":
			var tid := int(p.tracks[d.track_index].id)
			if d.alt:
				var nid = seq.edit(func(): return p.copy_region(int(d.id), int(d.g_start), tid))
				if int(nid) > 0:
					selected = [int(nid)]
			else:
				seq.edit(func(): return p.move_region(int(d.id), int(d.g_start), tid))
		"left":
			seq.edit(func(): return p.trim_left(int(d.id), int(d.g_start)))
		"right":
			seq.edit(func(): return p.trim_right(int(d.id), int(d.orig.start) + int(d.g_len)))
		"loop":
			seq.edit(func(): return p.loop_to(int(d.id), int(d.orig.start) + int(d.g_len)))
	queue_redraw()


func _open(rid: int) -> void:
	var r := project().region(rid)
	if r.is_empty():
		return
	open_region = rid
	var type := str(project().track_of_region(rid).type)
	if not (type in DawProject.AUDIO_TYPES):
		seq.select_pattern(int(r.pattern))
	open_editor.emit(type)


# ---------- context menu and keys ----------

func _context(pos: Vector2) -> void:
	var h := hit(pos)
	_menu.clear()
	if h.kind == "region":
		if not int(h.id) in selected:
			selected = [int(h.id)]
		var r := project().region(int(h.id))
		_menu.add_item("Open in editor    Enter", 1)
		_menu.add_item("Duplicate    Ctrl+D", 2)
		_menu.add_item("Split at playhead    S", 3)
		_menu.add_item(("Unmute" if r.get("muted", false) else "Mute") + " region    M", 4)
		var t := project().track_of_region(int(h.id))
		if not (t.type in DawProject.AUDIO_TYPES) and seq.linked_count(str(t.type), int(r.pattern)) > 1:
			_menu.add_item("Make Unique    U", 6)
		_menu.add_separator()
		_menu.add_item("Delete    Del", 5)
	elif h.kind == "lane" and project().tracks[h.track_index].type in DawProject.AUDIO_TYPES:
		return
	elif h.kind == "lane":
		_menu_track = int(project().tracks[h.track_index].id)
		_menu_tick = maxi(_snap_floor(int(h.tick)), 0)
		for i in Sequencer.PATTERNS:
			_menu.add_item("Add region: clip %s" % Sequencer.PATTERN_NAMES[i], 10 + i)
	elif h.kind == "ruler":
		for s in ["bar", "beat", "step", "off"]:
			_menu.add_item("Snap: %s" % s.capitalize(), 20 + ["bar", "beat", "step", "off"].find(s))
		_menu.add_item("Cycle on/off    C", 30)
	else:
		return
	_menu.position = Vector2i(get_screen_position() + pos)
	_menu.reset_size()
	_menu.popup()
	queue_redraw()


func _on_menu(id: int) -> void:
	var p := project()
	match id:
		1:
			if not selected.is_empty():
				_open(int(selected[0]))
		2, 3, 4, 5, 6:
			action({2: "duplicate", 3: "split", 4: "mute", 5: "delete", 6: "unique"}[id])
		10, 11, 12, 13, 14, 15, 16, 17:
			var tid := _menu_track
			var tick := _menu_tick
			var rid = seq.edit(func(): return p.add_region(tid, tick, DawProject.TPB, id - 10))
			if int(rid) > 0:
				selected = [int(rid)]
		20, 21, 22, 23:
			p.snap = ["bar", "beat", "step", "off"][id - 20]
		30:
			action("cycle")
	queue_redraw()


## Region and transport actions (menu and keys). Returns true if something happened.
func action(what: String) -> bool:
	var p := project()
	var ids := selected.duplicate()
	var done := false
	match what:
		"delete":
			done = bool(seq.edit(func():
				var any := false
				for rid in ids:
					any = p.delete_region(int(rid)) or any
				return any))
			selected.clear()
		"duplicate":
			var made: Array = []
			seq.edit(func():
				for rid in ids:
					var n := p.duplicate_region(int(rid))
					if n > 0:
						made.append(n))
			if not made.is_empty():
				selected = made
				done = true
		"split":
			var tick := int(seq.playhead_tick())
			done = bool(seq.edit(func():
				var any := false
				for rid in ids:
					any = p.split_region(int(rid), tick) > 0 or any
				return any))
		"mute":
			done = bool(seq.edit(func():
				var any := false
				for rid in ids:
					var r := p.region(int(rid))
					if not r.is_empty():
						any = p.set_region_muted(int(rid), not r.get("muted", false)) or any
				return any))
		"cycle":
			seq.edit(func(): p.cycle.on = not p.cycle.on)
			done = true
		"unique":
			if ids.is_empty() and open_region >= 0:
				ids = [open_region]
			for rid in ids:
				if seq.make_unique(int(rid)) >= 0:
					done = true
					if int(rid) != open_region:
						_open(int(rid))
		"open":
			if not ids.is_empty():
				_open(int(ids[0]))
				done = true
		"zoom":
			zoom_fit()
			done = true
	queue_redraw()
	return done


## Keys while LOOPR is open (main forwards them). Returns true when used.
func handle_key(ev: InputEventKey) -> bool:
	if ev.ctrl_pressed and ev.physical_keycode == KEY_D:
		return action("duplicate")
	if ev.ctrl_pressed or ev.alt_pressed:
		return false
	match ev.physical_keycode:
		KEY_DELETE, KEY_BACKSPACE:
			return action("delete")
		KEY_S:
			return action("split")
		KEY_M:
			if ev.shift_pressed and not selected.is_empty():
				var t := project().track_of_region(int(selected[0]))
				if not t.is_empty():
					seq.set_track_mix(int(t.id), "mute", not bool(t.mute))
					return true
				return false
			return action("mute")
		KEY_ENTER, KEY_KP_ENTER:
			return action("open")
		KEY_C:
			return action("cycle")
		KEY_U:
			return action("unique")
		KEY_Z:
			return action("zoom")
	return false
