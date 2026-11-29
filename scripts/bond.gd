class_name Bond
extends RefCounted
## How tight you are with each rapper. Points come from good sessions, picking up when they call and answering
## their DMs; flops and ignored calls cost points. Higher levels make sessions easier and pay better.
## State: GameState.bonds {rapper_id: points}.

const LEVELS := [
	{"name": "Stranger", "min": 0, "takes": 0, "pay": 0.0},
	{"name": "Regular", "min": 20, "takes": 1, "pay": 0.0},
	{"name": "Homie", "min": 50, "takes": 1, "pay": 0.10},
	{"name": "Day One", "min": 100, "takes": 2, "pay": 0.20},
]
const LEVEL_UP := {
	"big_earl": ["you keep showing up. I respect that.", "you're alright, kid. most producers don't listen. you do.", "we're family now. real hip hop family."],
	"lil_tear": ["u actually answer my texts. thats rare", "ur the only one who gets my music. not being dramatic", "day one. forever. even when i'm sad. especially then."],
	"ghost": ["ur ok.", "ok. u can have my number. my real number.", "day one. dont tell anyone i said that."],
	"spike": ["YO YOU'RE MY GUY NOW", "BRO WE'RE BEST FRIENDS NOW. NO TAKEBACKS", "DAY ONE!!!! I'M GETTING YOUR NAME TATTOOED. (I'M NOT) (MAYBE)"],
}


static func points(gs: GameState, rid: String) -> int:
	return int(gs.bonds.get(rid, 0))


static func level(gs: GameState, rid: String) -> int:
	var p := points(gs, rid)
	var lv := 0
	for i in LEVELS.size():
		if p >= int(LEVELS[i].min):
			lv = i
	return lv


## "Regular · 34/50" for the phone.
static func label(gs: GameState, rid: String) -> String:
	var lv := level(gs, rid)
	var txt := "%s · %d" % [str(LEVELS[lv].name), points(gs, rid)]
	if lv < LEVELS.size() - 1:
		txt += "/%d" % int(LEVELS[lv + 1].min)
	return txt


static func extra_takes(gs: GameState, rid: String) -> int:
	return int(LEVELS[level(gs, rid)].takes)


static func pay_bonus(gs: GameState, rid: String) -> float:
	return float(LEVELS[level(gs, rid)].pay)


## Change the bond. Returns the new level if it went up (else -1), and the rapper texts you about it.
static func add(gs: GameState, rid: String, delta: int) -> int:
	if rid == "" or Rappers.by_id(rid).is_empty():
		return -1
	var before := level(gs, rid)
	gs.bonds[rid] = clampi(points(gs, rid) + delta, 0, 200)
	var after := level(gs, rid)
	if after > before:
		var lines: Array = LEVEL_UP.get(rid, ["we good."])
		gs.message(str(Rappers.by_id(rid).name), "%s  [%s]" % [lines[clampi(after - 1, 0, lines.size() - 1)], str(LEVELS[after].name).to_upper()])
		return after
	return -1


## A release: stars decide how it lands.
static func on_release(gs: GameState, rid: String, stars: int, hot: bool) -> int:
	var d := stars * 3 if stars >= 3 else -3
	if hot:
		d += 2
	return add(gs, rid, d)


## Replies count at most twice per rapper per night (no spamming your way to Day One).
static func on_reply(gs: GameState, rid: String) -> void:
	var key := "bond_reply_" + rid
	if int(gs.night.get(key, 0)) >= 2:
		return
	gs.night[key] = int(gs.night.get(key, 0)) + 1
	add(gs, rid, 1)
