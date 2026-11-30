class_name ResultsUI
extends Control
## End-of-session card: stars, score, feedback, rewards.

signal closed
signal restart  # evicted on Pro: start a new life

var _panel: PanelContainer


## Night summary after sleeping: streams per track, money, leaks.
func show_night(n: Dictionary) -> void:
	for c in get_children():
		c.queue_free()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.0, 0.03, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIKit.box(UIKit.BG, 24, UIKit.CYAN, 2, 32))
	_panel.custom_minimum_size = Vector2(620, 0)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_panel.add_child(col)
	col.add_child(UIKit.label("YOU SLEPT. THE INTERNET DIDN'T.", 16, UIKit.CYAN))
	col.add_child(UIKit.label("Day %d" % n.day, 40, UIKit.TEXT))
	var lines: Array = n.lines
	if lines.is_empty():
		col.add_child(UIKit.wrap_label("No tracks out yet, so no streams. Release something tonight.", 16, UIKit.DIM, 540))
	# the five biggest tracks tonight (the rest in one line, so a long career still fits the screen)
	var sorted := lines.duplicate()
	sorted.sort_custom(func(a, b): return int(a.streams) > int(b.streams))
	for l in sorted.slice(0, 5):
		var r := Rappers.by_id(str(l.rapper))
		var txt := "%s – %s %s   %d streams   +€%d" % [r.get("name", "?"), str(l.get("title", "")), UIKit.stars(int(l.stars)), l.streams, l.euros]
		var lb := UIKit.label(txt, 16, UIKit.POP if l.leaked else UIKit.TEXT)
		col.add_child(lb)
		if l.leaked:
			col.add_child(UIKit.label("   LEAKED! Everyone's listening, nobody's paying.", 14, UIKit.POP))
	if sorted.size() > 5:
		var rest := 0
		for l in sorted.slice(5):
			rest += int(l.streams)
		col.add_child(UIKit.label("+ %d older tracks: %d streams" % [sorted.size() - 5, rest], 14, UIKit.DIM))
	col.add_child(UIKit.label("+%d streams  ·  +€%d" % [n.streams, n.earned], 26, UIKit.GOLD))
	if not lines.is_empty():
		var m := float(n.get("momentum", 1.0))
		var lbl := GameState.momentum_label(m)
		col.add_child(UIKit.label("Algorithm: %s ×%.2f  ·  %s releases this week" % [lbl, m, String.num(float(n.get("releases", 0.0)), 1)], 16,
			UIKit.POP if lbl == "COLD" else (UIKit.GOLD if lbl == "HOT" else UIKit.CYAN)))
		if lbl == "COLD":
			col.add_child(UIKit.label("   You went quiet. Release something good tonight or the algorithm forgets you.", 13, UIKit.DIM))
	if int(n.get("rent", 0)) > 0:
		col.add_child(UIKit.label("Rent  −€%d" % int(n.rent), 18, UIKit.POP))
	var dn: Dictionary = n.get("debt", {})
	if int(dn.get("paid", 0)) > 0:
		col.add_child(UIKit.label("Arrears paid off  −€%d" % int(dn.paid), 16, UIKit.POP))
	for l in dn.get("lines", []):
		col.add_child(UIKit.label(str(l), 15, UIKit.POP))
	if not (dn.get("taken", []) as Array).is_empty():
		col.add_child(UIKit.wrap_label("The bailiff took: %s" % ", ".join((dn.taken as Array).map(func(it): return str(it.name))), 15, UIKit.POP, 540))
	for l in (n.get("loan", {}) as Dictionary).get("lines", []):
		col.add_child(UIKit.label(str(l), 15, UIKit.POP))
	for l in n.get("rival", []):
		col.add_child(UIKit.label(str(l), 15, UIKit.POP))
	if int(dn.get("owed", 0)) > 0 and not bool(dn.get("evicted", false)):
		col.add_child(UIKit.label("You owe €%d  ·  Bills app" % int(dn.owed), 18, UIKit.POP))
	if bool(dn.get("evicted", false)):
		_evicted(col, n)
		return
	var chart: Dictionary = n.get("chart", {})
	for e in (chart.get("entries", []) as Array).slice(0, 3):
		var mv := "NEW ENTRY" if int(e.prev) == 0 else ("up from #%d" % int(e.prev) if int(e.prev) > int(e.pos) else ("down from #%d" % int(e.prev) if int(e.prev) < int(e.pos) else "holding"))
		col.add_child(UIKit.label("MAAS TOP 20  #%d  ·  %s  ·  %s" % [int(e.pos), str(e.title), mv], 16, UIKit.GOLD))
	for t in chart.get("new_tiers", []):
		col.add_child(UIKit.label("First time %s!  +%d REP%s" % ["at #1" if int(t.pos) == 1 else "in the top %d" % int(t.pos), int(t.rep), "  +€%d" % int(t.money) if int(t.money) > 0 else ""], 16, UIKit.CYAN))
	var btn := UIKit.button("NEXT NIGHT", UIKit.ACCENT, 18)
	btn.pressed.connect(func():
		visible = false
		closed.emit())
	col.add_child(btn)
	visible = true
	_panel.reset_size()
	_panel.position = (get_viewport_rect().size - _panel.size) / 2.0


## Pro mode, three weeks behind: the locks are changed. Your career in numbers, then a new start.
func _evicted(col: VBoxContainer, n: Dictionary) -> void:
	var gs: GameState = n.get("gs", null)
	col.add_child(UIKit.label("EVICTED", 48, UIKit.POP))
	col.add_child(UIKit.wrap_label("De Vries changed the locks. Your stuff is on the landing. Kade 17 isn't yours anymore.", 16, UIKit.TEXT, 540))
	if gs:
		var peak := int(gs.charts.get("peak", 0))
		col.add_child(UIKit.label("%d nights  ·  %d tracks  ·  %d streams  ·  chart peak %s" % [gs.day - 1, gs.tracks.size(), gs.total_streams,
			"#%d" % peak if peak > 0 else "--"], 16, UIKit.GOLD))
	col.add_child(UIKit.label("(Easy mode never evicts you: pause menu → Stakes)", 12, UIKit.DIM))
	var btn := UIKit.button("START OVER", UIKit.POP, 18)
	btn.pressed.connect(func():
		visible = false
		restart.emit())
	col.add_child(btn)
	visible = true
	_panel.reset_size()
	_panel.position = (get_viewport_rect().size - _panel.size) / 2.0


func show_summary(s: Dictionary) -> void:
	for c in get_children():
		c.queue_free()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIKit.box(UIKit.BG, 24, UIKit.ACCENT, 2, 32))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(620, 0)
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_panel.add_child(col)
	var r: Dictionary = s.rapper
	var title := "WALKED OUT" if s.stormed_out else "TRACK RELEASED"
	col.add_child(UIKit.label(title, 16, UIKit.POP if s.stormed_out else UIKit.CYAN))
	col.add_child(UIKit.label("%s  ·  %s" % [r.name, r.style], 30, UIKit.TEXT))
	var stars := UIKit.label(UIKit.stars(int(s.stars)), 54, UIKit.GOLD)
	col.add_child(stars)
	col.add_child(UIKit.label("Score %d / 100   ·   %d take(s)" % [s.score, s.takes], 16, UIKit.DIM))

	var notes: Array = s.notes
	if notes.size() > 0:
		col.add_child(UIKit.label("Feedback", 16, UIKit.TEXT))
		for n in notes.slice(0, 4):
			col.add_child(UIKit.wrap_label("•  " + str(n), 15, UIKit.DIM, 540))
	else:
		col.add_child(UIKit.label("Flawless. Nothing to add.", 16, UIKit.DIM))

	var rewards := HBoxContainer.new()
	rewards.add_theme_constant_override("separation", 24)
	rewards.add_child(UIKit.label("%+d €" % s.money, 26, UIKit.GOLD))
	rewards.add_child(UIKit.label("%+d REP" % s.rep, 26, UIKit.ACCENT))
	rewards.add_child(UIKit.label("%+d CRED" % s.cred, 26, UIKit.CYAN))
	col.add_child(rewards)
	if int(s.tip) > 0:
		col.add_child(UIKit.label("incl. €%d tip" % s.tip, 14, UIKit.DIM))
	if not s.stormed_out:
		if s.get("song", false):
			col.add_child(UIKit.label("FULL SONG ARRANGEMENT  ·  ×1.5 streams tonight", 15, UIKit.CYAN))
		else:
			col.add_child(UIKit.wrap_label("Just a loop. Put 4+ bars with 2+ clips on the timeline before FINISH for ×1.5 streams.", 14, UIKit.DIM, 540))
		for a in s.get("asks", []):
			var txt := ("✓  %s  (+15%% pay)" if a.ok else "✗  missed: %s  (−1 star)") % str(a.text)
			col.add_child(UIKit.wrap_label(txt, 14, UIKit.CYAN if a.ok else UIKit.POP, 540))
		for line in (s.get("freedom", {}) as Dictionary).get("lines", []):
			col.add_child(UIKit.wrap_label(str(line), 14, UIKit.GOLD if (s.freedom as Dictionary).get("viral", false) else UIKit.POP, 540))
		if str(s.get("buff_text", "")) != "":
			col.add_child(UIKit.wrap_label(str(s.buff_text), 14, UIKit.GOLD, 540))

	var btn := UIKit.button("CONTINUE", UIKit.ACCENT, 18)
	btn.pressed.connect(func():
		visible = false
		closed.emit())
	col.add_child(btn)
	visible = true
	_panel.reset_size()
	_panel.position = (get_viewport_rect().size - _panel.size) / 2.0
