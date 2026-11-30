class_name Freedom
extends RefCounted
## LOOPR freedom (docs/LOOPR_SOUNDS_MASTERPROMPT.md): anything goes on the Sounds track, but it has a price.
## Meme sounds on the rapper's bars cost points, uncleared imports risk a takedown, your own mic over their vocal
## costs bond, and chaos can go viral. Pure statics: call `evaluate()` from Session.finish, apply the result there.

const MEME_BAR_COST := 3.0  # points per vocal bar with a meme sound on it (before the rapper's tolerance)
const MAX_PENALTY := 20
const TAKEDOWN_CHANCE := 0.4
const VIRAL_BASE := 0.12
const VIRAL_PER_CHAOS := 0.06
const VIRAL_MAX := 0.45
const VIRAL_NIGHTS := 3
const VIRAL_MULT := 2.5


## Bars (0-based) that have a vocal on them.
static func vocal_bars(p: DawProject) -> Dictionary:
	var out := {}
	for r in p.track_of_type("vocal").regions:
		if r.get("muted", false):
			continue
		for b in range(int(r.start) / DawProject.TPB, int(ceil(float(DawProject.end_of(r)) / DawProject.TPB))):
			out[b] = true
	return out


## What the Sounds track does to a session. `roll` is a 0–1 random number (seeded by the caller, so tests can force it).
## Returns {points, rep, cred, fine, bond, viral, takedown, chaos, lines}. `points` ≤ 0.
static func evaluate(p: DawProject, rapper: Dictionary, roll := 0.5) -> Dictionary:
	var out := {"points": 0, "rep": 0, "cred": 0, "fine": 0, "bond": 0, "viral": false, "takedown": false, "chaos": 0, "lines": []}
	var bars := vocal_bars(p)
	var tol := clampf(float(rapper.get("tolerance", 0.5)), 0.0, 1.0)
	var meme_bars := {}
	var mic_bars := {}
	var uncleared := {}
	var any := false
	for r in p.track_of_type("sound").regions:
		if r.get("muted", false):
			continue
		var sm := p.sample(int(r.pattern))
		if sm.is_empty():
			continue
		any = true
		var span := range(int(r.start) / DawProject.TPB, int(ceil(float(DawProject.end_of(r)) / DawProject.TPB)))
		var meme := Samples.is_meme(sm)
		var src := str(sm.get("src", ""))
		for b in span:
			if not bars.has(b):
				continue
			if meme:
				meme_bars[b] = true
			if src == "mic":
				mic_bars[b] = true
		if src == "import" and not bool(sm.get("cleared", true)):
			uncleared[int(sm.id)] = str(sm.get("name", "a sample"))
	if not any:
		return out
	var lines: Array = out.lines
	if not meme_bars.is_empty():
		var cost := int(round(meme_bars.size() * MEME_BAR_COST * (1.0 - tol * 0.8)))
		out.points = -mini(cost, MAX_PENALTY)
		out.chaos += meme_bars.size()
		lines.append("Meme sounds over %d vocal bar%s: %s." % [meme_bars.size(), "" if meme_bars.size() == 1 else "s",
			"%s does not care" % str(rapper.get("name", "they")) if cost == 0 else "%d points off" % -out.points])
	if not mic_bars.is_empty():
		out.bond = -maxi(mic_bars.size() / 2, 1)
		out.rep -= 1
		out.chaos += mic_bars.size()
		lines.append("You talked over the rapper for %d bar%s. They noticed." % [mic_bars.size(), "" if mic_bars.size() == 1 else "s"])
	if not uncleared.is_empty():
		out.chaos += uncleared.size()
		if roll < TAKEDOWN_CHANCE:
			out.takedown = true
			out.fine = 50 + int(roll / TAKEDOWN_CHANCE * 100.0)
			out.rep -= 2
			lines.append("Takedown: \"%s\" was not yours. Fine €%d." % [str(uncleared.values()[0]), out.fine])
		else:
			lines.append("\"%s\" is not yours, but nobody noticed. This time." % str(uncleared.values()[0]))
	# chaos can go viral: the funnier it is, the likelier (and no takedown if it blew up)
	if int(out.chaos) >= 2 and not out.takedown:
		var chance := minf(VIRAL_BASE + VIRAL_PER_CHAOS * out.chaos, VIRAL_MAX)
		if 1.0 - roll < chance:
			out.viral = true
			out.cred += 2
			lines.append("It went viral. Streams ×%.1f for %d nights, +2 Street Cred." % [VIRAL_MULT, VIRAL_NIGHTS])
	return out
