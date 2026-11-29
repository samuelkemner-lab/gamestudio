class_name Tutorial
extends CanvasLayer
## First night: a short story intro (four cards) and a coach strip that walks you through one full session,
## from your desk to your bed. Progress lives in GameState.stats.tutorial (step index, -1 = done or hidden).
## main calls tick() a few times a second with what is going on (ctx), and forwards keys while the intro shows.

signal intro_done
signal completed(paid: bool)

static var enabled := true  # tests switch it off and test it on its own

const STEPS := [
	{"id": "desk", "title": "WALK TO YOUR DESK",
		"text": "WASD to walk, mouse to look. Walk to the PC on your desk and press E."},
	{"id": "play", "title": "THIS IS LOOPR, YOUR STUDIO",
		"text": "Press SPACE to hear the demo beat. Top = your song on a timeline, bottom = the editors."},
	{"id": "edit", "title": "MAKE IT YOURS",
		"text": "Click a few steps in the Beat Pad to change the drums (right-click erases). Q W E R T play the pads."},
	{"id": "book", "title": "CALL A RAPPER",
		"text": "Leave LOOPR (ESC), open your phone (TAB) → Messages → Big Earl → INVITE. He walks over from the door."},
	{"id": "record", "title": "MATCH THE BRIEF, THEN RECORD",
		"text": "With him in the booth, open LOOPR: the bar on top says what he wants. Fix the beat, then press R. He rates every bar."},
	{"id": "finish", "title": "RELEASE IT",
		"text": "Happy? ✓ FINISH releases the best bars (Takes tab). Not happy? Fix the beat and press R again (costs patience)."},
	{"id": "sleep", "title": "END THE NIGHT",
		"text": "At 06:00 you pass out. Better: go to bed (E on the bed, E again). Streams and money come in while you sleep."},
]
const CARDS := [
	["ROTTERDAM-ISH. KADE 17, FOURTH FLOOR.", "Your mum thinks you're studying.\nYou think you're the next big producer."],
	["YOU MAKE BEATS IN YOUR BEDROOM.", "Nobody knows your name. Yet."],
	["TONIGHT, RAPPERS ARE TEXTING.", "They hear a beat in their head. You make it, record them, release it.\nGood tracks = money, reputation and Street Cred. Better rappers follow."],
	["HOW A NIGHT WORKS", "1   PHONE  (TAB)  ·  invite a rapper\n2   LOOPR  (E at your desk)  ·  build the beat from their brief\n3   RECORD  (R)  ·  keep the best bars, then FINISH\n4   SLEEP before 06:00  ·  streams and money come in\n\nRent is €100 every 7 nights. Don't get evicted."],
]
const REWARD := 20

var card := -1
var _gs: GameState
var _coach: PanelContainer
var _coach_title: Label
var _coach_text: Label
var _intro: Control
var _card_title: Label
var _card_body: Label
var _card_count: Label


func setup(gs: GameState) -> void:
	_gs = gs
	layer = 25  # above LOOPR (10), below toasts (30) and the pause menu (40)
	_build_coach()
	_build_intro()
	if not gs.stats.has("tutorial"):
		gs.stats.tutorial = 0 if is_fresh(gs) else -1
		gs.stats.tut_base = {"sessions": gs.sessions, "day": gs.day}


## A brand-new save: night 1, nothing released yet.
static func is_fresh(gs: GameState) -> bool:
	return gs.day == 1 and gs.sessions == 0


func step() -> int:
	return int(_gs.stats.get("tutorial", -1))


func active() -> bool:
	return enabled and step() >= 0 and step() < STEPS.size()


# ---------- the coach strip ----------

func _build_coach() -> void:
	_coach = PanelContainer.new()
	_coach.add_theme_stylebox_override("panel", UIKit.box(Color(0.07, 0.05, 0.13, 0.94), 12, UIKit.GOLD, 2, 12))
	_coach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_coach.add_child(v)
	_coach_title = UIKit.label("", 15, UIKit.GOLD)
	v.add_child(_coach_title)
	_coach_text = UIKit.wrap_label("", 15, UIKit.TEXT, 760)
	v.add_child(_coach_text)
	add_child(_coach)
	_coach.visible = false


## What is going on (main fills it in): {loopr, playing, edits, booked, takes, sessions, day, hidden}.
func tick(ctx: Dictionary) -> void:
	if not active():
		_coach.visible = false
		return
	var s := step()
	# counted from when the tips started (a replay from the pause menu starts from zero again)
	var base: Dictionary = _gs.stats.get("tut_base", {"sessions": 0, "day": 1})
	ctx = ctx.duplicate()
	ctx.sessions = int(ctx.get("sessions", 0)) - int(base.get("sessions", 0))
	ctx.day = int(ctx.get("day", 1)) - int(base.get("day", 1)) + 1
	# skip ahead when you're further than the coach (you booked before editing, ...)
	if int(ctx.day) >= 2:
		s = STEPS.size()
	elif int(ctx.sessions) >= 1:
		s = maxi(s, 6)
	elif int(ctx.get("takes", 0)) >= 1:
		s = maxi(s, 5)
	elif bool(ctx.get("booked", false)):
		s = maxi(s, 4)
	while s < STEPS.size() and _done(s, ctx):
		s += 1
	_gs.stats.tutorial = s
	if s >= STEPS.size():
		_finish()
		return
	_coach_title.text = "FIRST NIGHT  %d/%d  ·  %s        [H] hide tips" % [s + 1, STEPS.size(), STEPS[s].title]
	_coach_text.text = str(STEPS[s].text)
	_coach.visible = not bool(ctx.get("hidden", false)) and _intro.visible == false
	var in_daw := bool(ctx.get("loopr", false))
	_coach_text.custom_minimum_size.x = 540.0 if in_daw else 760.0
	_coach.size = Vector2.ZERO
	_coach.reset_size()
	var vp := _coach.get_viewport_rect().size if _coach.is_inside_tree() else Vector2(1600, 900)
	if in_daw:
		# in LOOPR: over the empty right end of the timeline, not over the editors you need to click
		_coach.position = Vector2(vp.x - _coach.size.x - 36, 196)
	else:
		_coach.position = Vector2((vp.x - _coach.size.x) / 2.0, vp.y - _coach.size.y - 14)


func _done(s: int, ctx: Dictionary) -> bool:
	match str(STEPS[s].id):
		"desk":
			return bool(ctx.get("loopr", false))
		"play":
			return bool(ctx.get("loopr", false)) and bool(ctx.get("playing", false))
		"edit":
			return int(ctx.get("edits", 0)) >= 3
		"book":
			return bool(ctx.get("booked", false))
		"record":
			return int(ctx.get("takes", 0)) >= 1
		"finish":
			return int(ctx.get("sessions", 0)) >= 1
		"sleep":
			return int(ctx.get("day", 1)) >= 2
	return false


func _finish() -> void:
	_gs.stats.tutorial = -1
	_coach.visible = false
	var paid := not bool(_gs.stats.get("tut_paid", false))
	if paid:
		_gs.stats.tut_paid = true
		_gs.add(REWARD, 0, 0)  # once per save, not per replay
	completed.emit(paid)


## [H]: hide the tips for good (the pause menu can bring them back).
func hide_tips() -> void:
	_gs.stats.tutorial = -1
	_coach.visible = false


## Pause menu: the tips again, counted from now.
func restart() -> void:
	_gs.stats.tutorial = 0
	_gs.stats.tut_base = {"sessions": _gs.sessions, "day": _gs.day}


# ---------- the intro cards ----------

func _build_intro() -> void:
	_intro = Control.new()
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.07, 0.86)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.custom_minimum_size = Vector2(900, 0)
	center.add_child(v)
	_card_count = UIKit.label("", 14, UIKit.CYAN)
	v.add_child(_card_count)
	_card_title = UIKit.label("", 46, UIKit.TEXT)
	_card_title.add_theme_color_override("font_outline_color", UIKit.ACCENT)
	_card_title.add_theme_constant_override("outline_size", 3)
	_card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_card_title)
	_card_body = UIKit.label("", 22, Color("d8cffa"))
	_card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_card_body)
	v.add_child(UIKit.label("SPACE / click  next      ESC  skip", 14, UIKit.DIM))
	add_child(_intro)
	_intro.visible = false


func intro_showing() -> bool:
	return _intro.visible


## The story cards, once per new save (main only calls this with a window, not in headless tests).
func start_intro() -> void:
	card = -1
	_intro.visible = true
	next_card()


func next_card() -> void:
	card += 1
	if card >= CARDS.size():
		end_intro()
		return
	_card_count.text = "%d / %d" % [card + 1, CARDS.size()]
	_card_title.text = CARDS[card][0]
	_card_body.text = CARDS[card][1]
	_intro.modulate.a = 0.0
	if _intro.is_inside_tree():
		create_tween().tween_property(_intro, "modulate:a", 1.0, 0.35)
	else:
		_intro.modulate.a = 1.0


func end_intro() -> void:
	_intro.visible = false
	_gs.stats.intro_seen = true
	intro_done.emit()


## Keys and clicks while the intro shows: next card, or ESC to skip it.
func intro_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			end_intro()
		else:
			next_card()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		next_card()
