class_name Asks
extends RefCounted
## Rappers grow with you: the closer your bond, the more they expect from a release. Each rapper has three asks
## (rappers.gd "asks": [[kind, their words], ...]); Regular unlocks the first, Homie the second, Day One the third.
## FINISH checks them on the timeline: every missed ask costs a star, every met ask adds 15% to the pay.

const KINDS := {
	"song": "a real song: 8+ bars of beat on the timeline",
	"hook": "a hook that comes back: a beat clip, another clip, then the first one again",
	"intro": "an intro: at least one bar of beat before the vocal starts",
	"drop": "a drop: a bar where the drums stop, then come back",
	"verses": "room for two verses: vocals on 8+ bars",
}
const PAY_PER_ASK := 0.15


## What this rapper expects at your current bond: [{kind, text, line}].
static func active(gs: GameState, r: Dictionary) -> Array:
	var out: Array = []
	var asks: Array = r.get("asks", [])
	for i in mini(Bond.level(gs, str(r.id)), asks.size()):
		var a: Array = asks[i]
		out.append({"kind": str(a[0]), "text": str(KINDS[a[0]]), "line": str(a[1])})
	return out


## The ask that a bond level unlocks (for the level-up text), or {}.
static func unlocked_at(r: Dictionary, level: int) -> Dictionary:
	var asks: Array = r.get("asks", [])
	if level < 1 or level > asks.size():
		return {}
	return {"kind": str(asks[level - 1][0]), "text": str(KINDS[asks[level - 1][0]]), "line": str(asks[level - 1][1])}


## Check every active ask against the timeline: [{kind, text, line, ok}].
static func evaluate(gs: GameState, r: Dictionary, seq: Sequencer) -> Array:
	var out: Array = []
	for a in active(gs, r):
		var res: Dictionary = (a as Dictionary).duplicate()
		res.ok = check(str(a.kind), seq)
		out.append(res)
	return out


static func check(kind: String, seq: Sequencer) -> bool:
	var p := seq.project
	var bars := _beat_bars(seq)  # clip per bar on the Beat track (-1 = no beat)
	var first := bars.find_custom(func(x): return int(x) >= 0)
	var last := -1
	for i in bars.size():
		if int(bars[i]) >= 0:
			last = i
	match kind:
		"song":
			return int(seq.arrangement().bars) >= 8
		"hook":
			var runs: Array = []
			for b in bars:
				if int(b) >= 0 and (runs.is_empty() or int(runs[-1]) != int(b)):
					runs.append(int(b))
			for i in runs.size():
				if runs.slice(i + 2).has(runs[i]):
					return true  # X, something else, X again
			return false
		"intro":
			var vocal := _vocal_first_bar(p)
			return first >= 0 and vocal > first
		"drop":
			for b in range(first + 1, last):
				if int(bars[b]) < 0:
					return true
			return false
		"verses":
			var n := 0
			for r in p.track_of_type("vocal").regions:
				if not r.get("muted", false):
					n += int(ceil(float(r.length) / DawProject.TPB))
			return n >= 8
	return false


static func _beat_bars(seq: Sequencer) -> Array:
	var p := seq.project
	var t := p.track_of_type("beat")
	var n := int(ceil(float(p.end_tick()) / DawProject.TPB))
	var out: Array = []
	for b in n:
		var clip := -1
		for s in Sequencer.STEPS:
			var src := p.source_at(t, (b * Sequencer.STEPS + s) * DawProject.TPS)
			if not src.is_empty() and not DawProject.layer_empty(seq.patterns[int(src.pattern)], "beat"):
				clip = int(src.pattern)
				break
		out.append(clip)
	return out


static func _vocal_first_bar(p: DawProject) -> int:
	var first := 1 << 20
	for r in p.track_of_type("vocal").regions:
		if not r.get("muted", false):
			first = mini(first, int(r.start) / DawProject.TPB)
	return first if first < (1 << 20) else -1
