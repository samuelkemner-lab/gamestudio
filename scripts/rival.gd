class_name Rival
extends RefCounted
## DJ Kopie, the producer who copies your sound (docs/STAKES_MASTERPROMPT.md S4). A rapper you've worked with and then
## ignored for 6+ nights (or who stormed out on you) can get tempted: they DM you, and you have two nights to keep them
## (a 3★+ session, or an advance of one session fee). Miss it and they sign with Kopie: not bookable, no DMs, and
## their new songs chart against you. A week later, if you've become big enough, they might want to come back.
## State: GameState.rival {rid: {state: tempted / gone / back, since, until}, "_last": {rid: night}, "_storm": {...}}.

const NAME := "DJ Kopie"
const NEGLECT := 6  # nights without a session before they start looking around
const START := 5  # nobody leaves in your first nights
const CHANCE := 0.35
const STORM_CHANCE := 0.6
const DECIDE := 2  # nights to keep them
const AWAY := 7  # nights before a way back
const TEMPT := ["DJ Kopie offered me free studio time. tomorrow. give me one reason to stay.",
	"yo. Kopie hit me up. says he can make me sound like the stuff you make, but faster. we good or nah?",
	"not gonna lie, Kopie's been calling. haven't heard from you in a while. convince me."]
const KEEP := ["aight. staying. don't make me regret it.", "ok ok. you're my producer. Kopie can wait.", "say less. we good."]
const LEAVE := ["signed with DJ Kopie. nothing personal. you went quiet.", "it's done, I'm with Kopie now. door's not locked forever tho."]
static var enabled := true  # tests switch it off (no surprise DMs) and test it on its own

const BACK := ["Kopie's beats all sound the same. we good?", "made 3 songs with Kopie. they all sound like yours but worse. can I come back?"]


static func state(gs: GameState) -> Dictionary:
	for k in ["_last", "_storm"]:
		if not gs.rival.has(k):
			gs.rival[k] = {}
	return gs.rival


static func status(gs: GameState, rid: String) -> String:
	var e: Dictionary = state(gs).get(rid, {})
	return str(e.get("state", ""))


static func is_gone(gs: GameState, rid: String) -> bool:
	return status(gs, rid) in ["gone", "back"]


## A finished session (or a storm-out): remembered for neglect; a good one keeps a tempted rapper.
static func on_session(gs: GameState, rid: String, stars: int, stormed: bool) -> void:
	var st := state(gs)
	st._last[rid] = gs.day
	if stormed:
		st._storm[rid] = gs.day
	elif status(gs, rid) == "tempted" and stars >= 3:
		keep(gs, rid)


## Pay them an advance (one session fee) to stay.
static func advance(gs: GameState, rid: String) -> bool:
	var fee := advance_fee(rid)
	if status(gs, rid) != "tempted" or gs.money < fee:
		return false
	gs.money -= fee
	keep(gs, rid)
	return true


static func advance_fee(rid: String) -> int:
	return int(Rappers.by_id(rid).get("pay", 60))


static func keep(gs: GameState, rid: String) -> void:
	state(gs).erase(rid)
	var r := Rappers.by_id(rid)
	gs.message(str(r.name), KEEP[randi() % KEEP.size()])
	Bond.add(gs, rid, 5)


## The way back: they're your client again, but they start over as a Stranger.
static func welcome_back(gs: GameState, rid: String) -> bool:
	if status(gs, rid) != "back":
		return false
	state(gs).erase(rid)
	gs.bonds[rid] = 0
	gs.message(str(Rappers.by_id(rid).name), "back where I belong. let's cook.")
	return true


## Every morning (GameState.sleep): decisions, a way back, and maybe a new temptation. Returns lines for the results.
## force = a rapper id to tempt now (tests).
static func morning(gs: GameState, force := "") -> Array:
	var st := state(gs)
	var lines: Array = []
	if not enabled and force == "":
		return lines
	var tempted := ""
	for rid in st.keys():
		if str(rid).begins_with("_"):
			continue
		var e: Dictionary = st[rid]
		var r := Rappers.by_id(str(rid))
		match str(e.state):
			"tempted":
				if gs.day > int(e.until):
					e.state = "gone"
					e.since = gs.day
					gs.message(str(r.name), LEAVE[randi() % LEAVE.size()])
					Bond.add(gs, str(rid), -30)
					lines.append("%s signed with %s." % [r.name, NAME])
				else:
					tempted = str(rid)
			"gone":
				var big := gs.reputation >= int(r.get("min_rep", 0)) + 20 or (int(gs.charts.get("peak", 0)) > 0 and int(gs.charts.get("peak", 0)) <= 10)
				if gs.day - int(e.since) >= AWAY and big:
					e.state = "back"
					gs.message(str(r.name), BACK[randi() % BACK.size()])
					lines.append("%s wants to come back from %s." % [r.name, NAME])
	if tempted != "" or (gs.day < START and force == ""):
		return lines
	var pick := force
	if pick == "":
		for r in Rappers.all():
			var rid := str(r.id)
			if status(gs, rid) != "" or not st._last.has(rid):
				continue
			if gs.street_cred < int(r.get("min_cred", 0)) or gs.reputation < int(r.get("min_rep", 0)):
				continue
			var stormed := int(st._storm.get(rid, -99)) == gs.day - 1
			var neglected := gs.day - int(st._last[rid]) >= NEGLECT
			if (stormed and randf() < STORM_CHANCE) or (neglected and randf() < CHANCE):
				pick = rid
				break
	if pick != "":
		st[pick] = {"state": "tempted", "since": gs.day, "until": gs.day + DECIDE}
		gs.message(str(Rappers.by_id(pick).name), TEMPT[randi() % TEMPT.size()] + "  (keep me: book a 3★+ session or pay an advance by night %d)" % (gs.day + DECIDE))
		lines.append("%s is talking to %s. Two nights to keep them." % [Rappers.by_id(pick).name, NAME])
	return lines


## Songs your old rappers make with Kopie: they chart against you (Charts.update).
static func chart_entries(gs: GameState) -> Array:
	var out: Array = []
	var st := state(gs)
	for rid in st.keys():
		if str(rid).begins_with("_") or not is_gone(gs, str(rid)):
			continue
		var r := Rappers.by_id(str(rid))
		var nights := gs.day - int(st[rid].get("since", gs.day))
		var titles: Array = r.get("titles", ["Untitled"])
		out.append({"artist": "%s (prod. %s)" % [r.name, NAME], "title": "%s (Kopie Mix)" % titles[(nights / 4) % titles.size()],
			"streams": int(2600.0 * (1.0 + minf(nights, 10) * 0.12)), "you": false, "rival": true})
	return out
