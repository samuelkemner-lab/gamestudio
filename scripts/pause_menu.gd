class_name PauseMenu
extends Control
## ESC in the world: the game pauses (tree paused, this menu keeps running). Settings live in
## user://settings.cfg (separate from the save, so a new game keeps them): volume, mouse, field of view, graphics.

signal resumed
signal quality_toggled
signal quit_to_title
signal quit_game
signal tips_requested  # show the intro and the first-night tips again

const PATH := "user://settings.cfg"
const DEFAULTS := {"volume": 0.8, "sensitivity": 1.0, "fov": 75.0, "quality_high": true}

var settings := DEFAULTS.duplicate()
var game: GameState
var session: Session
var _col: VBoxContainer
var _status: Label


static func load_settings() -> Dictionary:
	var out := DEFAULTS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k in DEFAULTS:
			out[k] = cfg.get_value("settings", k, DEFAULTS[k])
	return out


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings:
		cfg.set_value("settings", k, settings[k])
	cfg.save(PATH)


## Push the settings into the engine and the player.
func apply(player: Node) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(settings.volume), 0.0001)))
	AudioServer.set_bus_mute(0, float(settings.volume) <= 0.001)
	if player:
		player.set("sens_mult", float(settings.sensitivity))
		player.set("base_fov", float(settings.fov))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.BG, 0.97), 18, UIKit.ACCENT, 2, 26))
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 10)
	panel.add_child(_col)


func open() -> void:
	_build()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func resume() -> void:
	visible = false
	get_tree().paused = false
	save_settings()
	resumed.emit()


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		resume()
		get_viewport().set_input_as_handled()


func _build() -> void:
	for c in _col.get_children():
		c.queue_free()
	_col.add_child(UIKit.label("PAUSED", 34, UIKit.TEXT))
	if game:
		_col.add_child(UIKit.label("Night %d  ·  %s  ·  €%d  ·  REP %d  ·  CRED %d" % [game.day, game.clock_text(), game.money, game.reputation, game.street_cred], 14, UIKit.CYAN))
	var resume_btn := UIKit.button("Resume  (ESC)", UIKit.ACCENT, 18)
	resume_btn.pressed.connect(resume)
	_col.add_child(resume_btn)
	_col.add_child(UIKit.label("SETTINGS", 13, UIKit.DIM))
	_slider("Master volume", 0.0, 1.0, 0.05, float(settings.volume), func(v): settings.volume = v; apply(null), func(v): return "%d%%" % int(round(v * 100.0)))
	_slider("Mouse sensitivity", 0.3, 2.5, 0.05, float(settings.sensitivity), func(v): settings.sensitivity = v; _push_player(), func(v): return "%.2f×" % v)
	_slider("Field of view", 65.0, 95.0, 1.0, float(settings.fov), func(v): settings.fov = v; _push_player(), func(v): return "%d°" % int(v))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var q := UIKit.button("Graphics: %s" % ("HIGH" if settings.quality_high else "LOW"), UIKit.PANEL_LIGHT, 14)
	q.pressed.connect(func():
		settings.quality_high = not settings.quality_high
		quality_toggled.emit()
		_build())
	row.add_child(q)
	if game:
		var dnd := bool(game.stats.get("dnd", false))
		var d := UIKit.button("Do not disturb: %s" % ("ON" if dnd else "OFF"), UIKit.PANEL_LIGHT, 14)
		d.pressed.connect(func():
			game.stats.dnd = not dnd
			_build())
		row.add_child(d)
	if game:
		var pro := Debt.mode(game) == "pro"
		var m := UIKit.button("Stakes: %s" % ("PRO (eviction = game over)" if pro else "EASY (never evicted)"), UIKit.PANEL_LIGHT, 14)
		m.pressed.connect(func():
			game.stats.mode = "easy" if pro else "pro"
			game.save()
			_build())
		row.add_child(m)
	if session:
		var h := UIKit.button("Beat hints: %s" % ("EASY" if session.easy_mode else "PRO"), UIKit.PANEL_LIGHT, 14)
		h.pressed.connect(func():
			session.easy_mode = not session.easy_mode
			_build())
		row.add_child(h)
	_col.add_child(row)
	_col.add_child(UIKit.label("HOW IT WORKS", 13, UIKit.DIM))
	_col.add_child(UIKit.wrap_label("1  Phone (TAB): invite a rapper  ·  2  LOOPR (E at your desk): build the beat from their brief  ·  3  R: record, keep the best bars (Takes), FINISH  ·  4  Sleep before 06:00: streams and money come in. Rent every 7 nights: fall behind and the bailiff comes.", 13, UIKit.TEXT, 520))
	if game:
		var tips := UIKit.button("Show the intro and tips again", UIKit.PANEL_LIGHT, 14)
		tips.pressed.connect(func():
			tips_requested.emit()
			_build())
		_col.add_child(tips)
	_col.add_child(UIKit.label("CONTROLS", 13, UIKit.DIM))
	_col.add_child(UIKit.wrap_label("WASD move · SHIFT sprint · CTRL/C crouch · Z lie down · SPACE jump/stand up · E interact · F flashlight · TAB phone · Y/N answer/decline a call · 1–6 hotbar items · U umbrella · on the e-step: W/S/A/D, B bell, E get off · in LOOPR: SPACE play, R record a take, 1–8 clip, Q W E R T pads, U make unique, CTRL+S save, CTRL+Z undo · F9 graphics", 13, UIKit.TEXT, 520))
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	var title := UIKit.button("Save & quit to title", UIKit.PANEL_LIGHT, 14)
	title.pressed.connect(func():
		visible = false
		get_tree().paused = false
		save_settings()
		quit_to_title.emit())
	bottom.add_child(title)
	var quit := UIKit.button("Save & quit game", UIKit.POP, 14)
	quit.pressed.connect(func():
		save_settings()
		quit_game.emit())
	bottom.add_child(quit)
	_col.add_child(bottom)
	_status = UIKit.label("Your game saves automatically after every change.", 12, UIKit.DIM)
	_col.add_child(_status)


var player_ref: Node


func _push_player() -> void:
	apply(player_ref)


func _slider(label: String, lo: float, hi: float, step: float, value: float, on_change: Callable, fmt: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := UIKit.label(label, 15, UIKit.TEXT)
	l.custom_minimum_size.x = 170
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(240, 28)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(s)
	var v := UIKit.label(fmt.call(value), 15, UIKit.CYAN)
	v.custom_minimum_size.x = 64
	row.add_child(v)
	s.value_changed.connect(func(x: float):
		on_change.call(x)
		v.text = fmt.call(x))
	_col.add_child(row)
