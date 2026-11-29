class_name PhoneLife
extends RefCounted
## Keeps your phone alive through the night: rapper DMs, the KADE 17 CREW group chat, side jobs you can take
## (DEAL / NAH in the chat), life (Mama, Henk, apps) and extra calls. Something every 35–75 game minutes
## (= real seconds), so roughly ten things a night. Pure logic: main calls tick() every game minute and
## on_track() when a counter changes, and turns the returned actions into messages and calls.
## State lives in GameState.night (reset every night): next_ping, offers {id: {...}}, replies [...], pings.

const GAP := Vector2i(35, 75)
const FIRST_PING := 22 * 60 + 6
const LAST_PING := 29 * 60 + 30
const MAX_CALLS := 3
const MAX_OFFERS := 3
const ANSWER_WINDOW := 60  # minutes to say DEAL before an offer lapses
const CREW := "KADE 17 CREW"

static var enabled := true  # main only runs the director when this is on (tests switch it off)

const BANTER := {
	"big_earl": ["listening to tapes from '94. they don't make drums like that no more", "kids today rap over ringtones. we fix that tonight",
		"who sampled my uncle's record without asking. was it you", "real talk: your snare is getting better. still too clean tho",
		"went to the record fair. came back with 12 records and no money", "if a beat don't make my neck move it's not a beat"],
	"lil_tear": ["its 2am and i miss someone i never met", "wrote 3 songs in the bath again", "do u think the moon gets lonely",
		"my mom found my lyrics. we're not talking about it", "can u make the 808 sound like crying", "my ex posted a sunset. im not ok"],
	"ghost": ["seen.", "streets quiet tonight. too quiet", "dont put my face on nothing", "beat needs to be colder. like january",
		"who's the guy in the green coat at the metro. asking for a friend", "16 bars ready. no adlibs. i dont do adlibs"],
	"spike": ["BRO I JUST DRANK 3 RAKETS", "WHO WANTS TO MOSH", "my neighbour called the cops on my DOORBELL", "i need a beat that sounds like a car crash but in a good way",
		"jumped off the stage tonight. nobody caught me. still worth it", "BRO WHAT IF WE PUT A SIREN ON EVERY BEAT"],
}
const REACT_GOOD := {
	"big_earl": "heard our track on the tram today. people nodding. that's the real stats",
	"lil_tear": "someone said our song made them cry in the metro. best day of my life",
	"ghost": "track is moving. dont let it go to your head",
	"spike": "OUR TRACK IS GOING CRAZY BRO",
}
const REACT_BAD := {
	"big_earl": "listened back. the mix was muddy. we do better next time",
	"lil_tear": "nobody's listening to our song. which honestly fits the vibe",
	"ghost": "that last one. we dont talk about that one",
	"spike": "the track flopped but at least it was LOUD",
}
const REACT_JEALOUS := "saw u made a track with %s. so we're cheating now?"

## Group chat scenes: lines in order, one every few minutes. Only scenes where everyone is unlocked.
const SCENES := [
	[["spike", "who took my charger out of the studio"], ["lil_tear", "it was me. i was sad and low on battery"], ["spike", "THAT'S NOT A REASON"]],
	[["big_earl", "name one good drill song"], ["ghost", "mine"], ["big_earl", "name one good drill song that's not yours"], ["ghost", "..."]],
	[["lil_tear", "does anyone want to come to the pier and look at the water"], ["spike", "is there a party at the pier"], ["lil_tear", "no just water"], ["spike", "pass"]],
	[["ghost", "someone is using my flow on the internet"], ["big_earl", "your flow is a quarter note on every beat"], ["ghost", "exactly. mine"]],
	[["spike", "i'm at the snackbar. who wants a kapsalon"], ["big_earl", "bring two"], ["lil_tear", "no onions pls they make me cry. more than usual"]],
	[["big_earl", "producer, when we doing the tape"], ["spike", "WHAT TAPE"], ["big_earl", "the one we talk about every week"], ["ghost", "we're not doing a tape"]],
	[["lil_tear", "the cat at the zuidkade looked at me today"], ["ghost", "it does that to everyone"], ["lil_tear", "let me have this"]],
	[["spike", "inspector caught me without checking in AGAIN"], ["ghost", "run next time"], ["big_earl", "or pay two euros like an adult"], ["spike", "NEVER"]],
]

## Side jobs. key = GameState.night counter; target counted from the moment you say DEAL.
const OFFERS := [
	{"id": "kees_fish", "from": "Ome Kees", "needs": "hengel", "key": "fish_sold", "target": 3, "minutes": 150, "money": 20,
		"text": "Jongen, the night crowd wants kibbeling. Sell me 3 fish before %s. €20 on top, cash.",
		"done": "That's proper fish. €20, as promised. Don't tell the wholesaler.", "fail": "Never mind, my cousin brought frozen ones. Next time."},
	{"id": "mo_rematch", "from": "Mo (Kade)", "needs": "estep", "key": "kade_fast30", "target": 1, "minutes": 120, "money": 20,
		"text": "KADE RUN. Under 30 seconds before %s and I'll give you €20. Can't do it? Thought so.",
		"done": "Okay okay. Under 30. Respect. €20 sent.", "fail": "Thought so."},
	{"id": "yasmina_mic", "from": "Yasmina (De Kraan)", "needs": "track", "key": "openmic", "target": 1, "minutes": 180, "money": 15, "cred": 1,
		"text": "Hey! Open mic at De Kraan tonight, good crowd. Perform before %s and I'll pay you €15 on top.",
		"done": "You killed it. €15, and the bar staff want your number.", "fail": "Shame you didn't make it. Next week?"},
	{"id": "zoef_peak", "from": "Zoef", "key": "delivery", "target": 2, "minutes": 90, "money": 12,
		"text": "Peak hour bonus! Complete 2 deliveries before %s and get an extra €12.",
		"done": "Peak bonus unlocked: +€12. Thanks for riding with Zoef!", "fail": "The peak bonus has ended. Stay online for the next one!"},
	{"id": "spike_busk", "from": "spike", "key": "busk", "target": 1, "minutes": 120, "money": 10,
		"text": "yo go busk at Centraal and play OUR song. €10 if u do it before %s lol",
		"done": "BRO SOMEONE FILMED U. €10 SENT", "fail": "u didnt go. coward lol"},
	{"id": "earl_tape", "from": "big_earl", "needs": "tapes_left", "key": "tape", "target": 1, "minutes": 180, "money": 20,
		"text": "word is there's old tapes lying around this city. find me one before %s and I pay €20. that's history.",
		"done": "that's a real tape. history in your pocket. €20.", "fail": "no tape? the past stays lost then."},
	{"id": "ghost_drop", "from": "ghost", "key": "release3", "target": 1, "minutes": 240, "money": 35,
		"text": "prove ur not washed. drop a 3 star track before %s. €35",
		"done": "ok. not washed. €35", "fail": "washed."},
	{"id": "henk_quiet", "from": "Buurman Henk", "hold": true, "minutes": 120, "max_noise": 60.0,
		"text": "Big meeting tomorrow. Keep the noise down until %s and there's a bottle of wine at your door. Deal?",
		"done": "Lovely and quiet. The wine is at your door. The neighbours will be patient with you tonight.", "fail": "So much for quiet. Forget the wine."},
	{"id": "kiosk_coffee", "from": "Kiosk Centraal", "key": "coffee", "target": 1, "minutes": 120, "money": 0, "energy": 30,
		"text": "Night owl special: come get a coffee before %s and the second one's on us.",
		"done": "Enjoy! The second one's on the house. (+30 energy)", "fail": ""},
]

const QUICK := {
	"rapper": ["say less", "bet, studio's open", "can't tonight"],
	"Mama": ["love you ma", "yes I'm eating", "can't talk, working"],
	CREW: ["lmao", "studio's open btw", "y'all are crazy"],
	"other": ["ok", "thanks!", "lol"],
}
const ANSWERS := {
	"Mama": ["Eat something with vegetables. x", "Good boy. Call me Sunday. x", "Working at 3am? Your father would worry. So do I. x"],
	"rapper": {"big_earl": ["word.", "real recognise real."], "lil_tear": ["ok :(", "thank u. really"], "ghost": ["k.", "seen."], "spike": ["LETS GOOO", "BET BET BET"]},
}
const LIFE := [
	["Mama", "Did you lock your bike? There are thieves everywhere. x Mama"],
	["Mama", "Your cousin got a real job at the port. Just saying. x"],
	["Lucky Stack", "Tonight only: free spin on the slots with your first €10 bet!"],
	["WAVR", "Your listeners are most active right now. Good time to drop something."],
	["Ruilmarkt", "New in your area: 'speaker, slightly wet, works'. €15."],
	["Buurman Henk", "Is that bass or is the building collapsing. Henk (no. 15)"],
	["Huisbaas De Vries", "Reminder: the lift is broken again. Take the stairs. Seven floors, good exercise."],
	["Zoef", "Busy night in your area. Go online to earn more."],
]


# ---------- the director ----------

static func rapper_id(name_or_id: String) -> String:
	for r in Rappers.all():
		if r.id == name_or_id or r.name == name_or_id:
			return r.id
	return ""


static func contact(id_or_name: String) -> String:
	var rid := rapper_id(id_or_name)
	return str(Rappers.by_id(rid).name) if rid != "" else id_or_name


static func unlocked_rappers(gs: GameState) -> Array:
	return Rappers.all().filter(func(r): return gs.street_cred >= int(r.get("min_cred", 0)) and gs.reputation >= int(r.get("min_rep", 0)))


static func _needs_ok(o: Dictionary, gs: GameState) -> bool:
	match str(o.get("needs", "")):
		"estep":
			return bool(gs.estep.owned)
		"hengel":
			return Vitals.count(gs, "hengel") > 0
		"track":
			return gs.tracks.size() > 0
		"tapes_left":
			return (gs.records.get("tapes", []) as Array).size() < LostTapes.SPOTS.size()
	var rid := rapper_id(str(o.from))
	if rid != "":
		return unlocked_rappers(gs).any(func(r): return r.id == rid)
	return true


static func offer(id: String) -> Dictionary:
	for o in OFFERS:
		if o.id == id:
			return o
	return {}


static func offers(gs: GameState) -> Dictionary:
	if not gs.night.has("offers"):
		gs.night.offers = {}
	return gs.night.offers


## Every game minute. `ctx`: {busy: bool (session/recording), can_call: bool}. Returns actions:
## {kind: "msg", from, text} or {kind: "call"}.
static func tick(gs: GameState, ctx: Dictionary, rng: RandomNumberGenerator = null) -> Array:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var out: Array = []
	var m := gs.minutes
	_queued(gs, m, out)
	_expire(gs, m, out)
	if m < FIRST_PING or m > LAST_PING:
		return out
	if not gs.night.has("next_ping"):
		gs.night.next_ping = FIRST_PING + rng.randi_range(0, 8)
	if m < int(gs.night.next_ping) or bool(ctx.get("busy", false)):
		return out
	gs.night.next_ping = m + rng.randi_range(GAP.x, GAP.y)
	gs.night.pings = int(gs.night.get("pings", 0)) + 1
	out.append_array(_event(gs, ctx, rng))
	return out


## Pick one thing to happen. A side job comes first when tonight's list asks for one.
static func _event(gs: GameState, ctx: Dictionary, rng: RandomNumberGenerator) -> Array:
	var open_offers := _offer_pool(gs)
	var want_offer := "side_job" in Dailies.tonight(gs) and offers(gs).is_empty()
	if want_offer and not open_offers.is_empty():
		return [_make_offer(gs, open_offers[rng.randi() % open_offers.size()])]
	var weights := {"banter": 30, "group": 20, "offer": 28 if not open_offers.is_empty() else 0, "life": 12,
		"call": 18 if bool(ctx.get("can_call", false)) and gs.calls_tonight < MAX_CALLS and not bool(gs.stats.get("dnd", false)) else 0}
	var total := 0
	for k in weights:
		total += int(weights[k])
	var roll := rng.randi_range(1, total)
	var pick := "banter"
	for k in weights:
		roll -= int(weights[k])
		if roll <= 0:
			pick = k
			break
	match pick:
		"offer":
			return [_make_offer(gs, open_offers[rng.randi() % open_offers.size()])]
		"call":
			return [{"kind": "call"}]
		"group":
			var scene := _scene(gs, rng)
			if not scene.is_empty():
				return scene
		"life":
			var l: Array = LIFE[rng.randi() % LIFE.size()]
			return [{"kind": "msg", "from": l[0], "text": l[1]}]
	return [_banter(gs, rng)]


static func _banter(gs: GameState, rng: RandomNumberGenerator) -> Dictionary:
	var pool := unlocked_rappers(gs)
	if pool.is_empty():
		var l: Array = LIFE[rng.randi() % LIFE.size()]
		return {"kind": "msg", "from": l[0], "text": l[1]}
	var r: Dictionary = pool[rng.randi() % pool.size()]
	var text := ""
	if not gs.tracks.is_empty() and rng.randf() < 0.35:
		var last: Dictionary = gs.tracks[gs.tracks.size() - 1]
		if str(last.rapper) == r.id:
			text = REACT_GOOD[r.id] if int(last.stars) >= 3 else REACT_BAD[r.id]
		elif Rappers.by_id(str(last.rapper)).has("name"):
			text = REACT_JEALOUS % str(Rappers.by_id(str(last.rapper)).name)
	if text == "":
		var lines: Array = BANTER.get(r.id, ["yo"])
		text = lines[rng.randi() % lines.size()]
	return {"kind": "msg", "from": str(r.name), "text": text}


## A group chat scene: the first line now, the rest queued a few minutes apart.
static func _scene(gs: GameState, rng: RandomNumberGenerator) -> Array:
	var ids := unlocked_rappers(gs).map(func(r): return r.id)
	var seen: Array = gs.night.get("scenes", [])
	var ok: Array = []
	for i in SCENES.size():
		if i in seen:
			continue
		if SCENES[i].all(func(line): return line[0] in ids):
			ok.append(i)
	if ok.is_empty():
		return []
	var idx: int = ok[rng.randi() % ok.size()]
	seen.append(idx)
	gs.night.scenes = seen
	var lines: Array = SCENES[idx]
	var at := gs.minutes
	for k in range(1, lines.size()):
		at += rng.randi_range(2, 5)
		_queue(gs, at, CREW, "%s: %s" % [contact(lines[k][0]), lines[k][1]])
	return [{"kind": "msg", "from": CREW, "text": "%s: %s" % [contact(lines[0][0]), lines[0][1]]}]


static func _offer_pool(gs: GameState) -> Array:
	var have := offers(gs)
	if have.size() >= MAX_OFFERS:
		return []
	return OFFERS.filter(func(o): return not have.has(o.id) and _needs_ok(o, gs))


static func _make_offer(gs: GameState, o: Dictionary) -> Dictionary:
	var until := gs.minutes + int(o.minutes)
	offers(gs)[o.id] = {"state": "open", "asked": gs.minutes, "until": until}
	var text := str(o.text) % gs.clock_text_at(until)
	return {"kind": "msg", "from": contact(str(o.from)), "text": text, "offer": o.id}


## The open (unanswered) offer in a thread, if any.
static func open_offer(gs: GameState, from: String) -> String:
	for id in offers(gs):
		var o := offer(id)
		if offers(gs)[id].state == "open" and contact(str(o.from)) == from:
			return id
	return ""


## DEAL or NAH from the chat.
static func answer(gs: GameState, id: String, yes: bool) -> void:
	var st: Dictionary = offers(gs).get(id, {})
	if st.is_empty() or st.state != "open":
		return
	var o := offer(id)
	var from := contact(str(o.from))
	if yes:
		st.state = "accepted"
		st.start = int(gs.night.get(str(o.get("key", "")), 0))
		st.until = gs.minutes + int(o.minutes)
		st.peak = gs.noise
		gs.message(from, "deal", true)
		gs.track("reply")
	else:
		st.state = "declined"
		gs.message(from, "nah, not tonight", true)
		gs.track("reply")


## A counter changed: finish accepted offers that reached their target. Returns messages.
static func on_track(gs: GameState, key: String) -> Array:
	var out: Array = []
	var all := offers(gs)
	for id in all:
		var st: Dictionary = all[id]
		var o := offer(id)
		if st.state != "accepted" or o.get("hold", false) or str(o.get("key", "")) != key:
			continue
		if int(gs.night.get(key, 0)) - int(st.start) >= int(o.target):
			st.state = "done"
			out.append(_pay(gs, o))
	return out


static func _pay(gs: GameState, o: Dictionary) -> Dictionary:
	gs.add(int(o.get("money", 0)), 0, int(o.get("cred", 0)))
	if o.has("energy"):
		gs.energy = minf(gs.energy + float(o.energy), 100.0)
	if o.id == "henk_quiet":
		gs.buffs.gift = true
	gs.add_xp(15)
	Bond.add(gs, rapper_id(str(o.from)), 5)
	gs.track("offer_done")
	return {"kind": "msg", "from": contact(str(o.from)), "text": str(o.done)}


## Deadlines: unanswered offers lapse, accepted ones fail (or, for "hold" offers, succeed if you held out).
static func _expire(gs: GameState, m: int, out: Array) -> void:
	var all := offers(gs)
	for id in all:
		var st: Dictionary = all[id]
		var o := offer(id)
		if st.state == "accepted" and o.get("hold", false):
			st.peak = maxf(float(st.get("peak", 0.0)), gs.noise)
		if st.state == "open" and m >= int(st.asked) + ANSWER_WINDOW:
			st.state = "lapsed"
		elif st.state == "accepted" and m >= int(st.until):
			if o.get("hold", false) and float(st.peak) < float(o.max_noise):
				st.state = "done"
				out.append(_pay(gs, o))
			else:
				st.state = "failed"
				if str(o.fail) != "":
					out.append({"kind": "msg", "from": contact(str(o.from)), "text": str(o.fail)})


# ---------- quick replies ----------

static func quick_replies(gs: GameState, from: String) -> Array:
	var last := {}
	for i in range(gs.inbox.size() - 1, -1, -1):
		if gs.inbox[i].from == from:
			last = gs.inbox[i]
			break
	if last.is_empty() or last.get("me", false) or last.get("replied", false) or open_offer(gs, from) != "":
		return []
	if rapper_id(from) != "":
		return QUICK.rapper
	return QUICK.get(from, QUICK.other)


static func reply(gs: GameState, from: String, text: String, rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for i in range(gs.inbox.size() - 1, -1, -1):
		if gs.inbox[i].from == from:
			gs.inbox[i].replied = true
			break
	gs.message(from, text, true)
	gs.track("reply")
	var rid := rapper_id(from)
	if rid != "":
		Bond.on_reply(gs, rid)
	var answers: Array = []
	if rid != "":
		answers = ANSWERS.rapper.get(rid, [])
	elif from == "Mama":
		answers = ANSWERS.Mama
	if not answers.is_empty() and rng.randf() < 0.7:
		_queue(gs, gs.minutes + rng.randi_range(2, 6), from, answers[rng.randi() % answers.size()])


static func _queue(gs: GameState, at: int, from: String, text: String) -> void:
	var q: Array = gs.night.get("queue", [])
	q.append({"at": at, "from": from, "text": text})
	gs.night.queue = q


static func _queued(gs: GameState, m: int, out: Array) -> void:
	var q: Array = gs.night.get("queue", [])
	var keep: Array = []
	for e in q:
		if int(e.at) <= m:
			out.append({"kind": "msg", "from": e.from, "text": e.text})
		else:
			keep.append(e)
	if q.size() != keep.size():
		gs.night.queue = keep
