class_name Dailies
extends RefCounted
## TONIGHT: three jobs every night (one studio, one street, one hustle), picked from the pool by the day number.
## Progress = per-night counters in GameState.night, filled by GameState.track(key). Each job pays on its own;
## all three = night bonus, and doing that night after night builds a job streak (+€5 per night, max +€25).
## Balance (v0.15): the studio stays the main income; jobs pay pocket money and mostly XP.

const POOL := [
	# studio
	{"id": "release_1", "cat": "studio", "text": "Release a track (any rapper, any stars)", "key": "release", "target": 1, "money": 15, "xp": 25},
	{"id": "release_3star", "cat": "studio", "text": "Release a track with 3+ stars", "key": "release3", "target": 1, "money": 25, "xp": 30},
	{"id": "release_2", "cat": "studio", "text": "Release 2 tracks tonight", "key": "release", "target": 2, "money": 30, "xp": 40},
	{"id": "answer_call", "cat": "studio", "text": "Answer a rapper's call", "key": "call_answered", "target": 1, "money": 15, "xp": 20},
	{"id": "release_4star", "cat": "studio", "text": "Release a 4-star track", "key": "release4", "target": 1, "money": 40, "xp": 50, "min_level": 3},
	{"id": "spray", "cat": "studio", "text": "Give a rapper throat spray before a take", "key": "spray", "target": 1, "money": 10, "xp": 20},
	{"id": "song", "cat": "studio", "text": "Release a full song (Arrange)", "key": "release_song", "target": 1, "money": 30, "xp": 40, "min_level": 2},
	# street
	{"id": "catch_3", "cat": "street", "text": "Pull 3 things out of the Maas", "key": "catch", "target": 3, "money": 12, "xp": 25, "needs": "hengel"},
	{"id": "deliver_2", "cat": "street", "text": "Do 2 Zoef deliveries", "key": "delivery", "target": 2, "money": 12, "xp": 25},
	{"id": "kade_run", "cat": "street", "text": "Finish a KADE RUN on your step", "key": "kade_run", "target": 1, "money": 12, "xp": 25, "needs": "estep"},
	{"id": "busk", "cat": "street", "text": "Busk at Centraal", "key": "busk", "target": 1, "money": 10, "xp": 20},
	{"id": "openmic", "cat": "street", "text": "Perform at the open mic in De Kraan", "key": "openmic", "target": 1, "money": 15, "xp": 30, "needs": "track"},
	{"id": "pigeons", "cat": "street", "text": "Feed the pigeons on the Zuidkade", "key": "pigeons", "target": 1, "money": 5, "xp": 15},
	{"id": "rides", "cat": "street", "text": "Take 2 rides (metro, tram or bus)", "key": "ride", "target": 2, "money": 8, "xp": 20},
	{"id": "talk_3", "cat": "street", "text": "Talk to 3 people on the street", "key": "talk", "target": 3, "money": 8, "xp": 20},
	{"id": "cat", "cat": "street", "text": "Pet the street cat", "key": "cat", "target": 1, "money": 5, "xp": 10},
	{"id": "tapes", "cat": "street", "text": "Find a lost tape somewhere in the city", "key": "tape", "target": 1, "money": 10, "xp": 25, "needs": "tapes_left"},
	# hustle
	{"id": "earn_150", "cat": "hustle", "text": "Earn €150 tonight", "key": "earned", "target": 150, "money": 15, "xp": 30},
	{"id": "arcade", "cat": "hustle", "text": "Score 10,000+ on BEAT DROP", "key": "arcade10k", "target": 1, "money": 8, "xp": 20},
	{"id": "scratch", "cat": "hustle", "text": "Scratch a Maas Miljoen card", "key": "scratch", "target": 1, "money": 3, "xp": 10},
	{"id": "sell_fish", "cat": "hustle", "text": "Sell fish to Ome Kees", "key": "sell_fish", "target": 1, "money": 6, "xp": 15, "needs": "hengel"},
	{"id": "coffee", "cat": "hustle", "text": "Grab a coffee at the Centraal kiosk", "key": "coffee", "target": 1, "money": 5, "xp": 10},
	{"id": "haircut", "cat": "hustle", "text": "Get a cut at Fresh Fades", "key": "haircut", "target": 1, "money": 5, "xp": 15},
	{"id": "reply_2", "cat": "hustle", "text": "Reply to 2 messages", "key": "reply", "target": 2, "money": 5, "xp": 15},
	{"id": "side_job", "cat": "hustle", "text": "Finish a side job from your DMs", "key": "offer_done", "target": 1, "money": 12, "xp": 25},
]
const CATS := ["studio", "street", "hustle"]
const ALL_BONUS := 25
const STREAK_STEP := 5
const STREAK_MAX := 25
## The first nights teach the game: studio, the street, the phone; then the metro, a call and the night shop.
const CURATED := {1: ["release_1", "talk_3", "reply_2"], 2: ["answer_call", "rides", "scratch"]}

static var enabled := true  # tests switch this off so payouts stay predictable


static func item(id: String) -> Dictionary:
	for j in POOL:
		if j.id == id:
			return j
	return {}


static func available(j: Dictionary, gs: GameState) -> bool:
	if gs.level() < int(j.get("min_level", 0)):
		return false
	match str(j.get("needs", "")):
		"estep":
			return bool(gs.estep.owned)
		"hengel":
			return Vitals.count(gs, "hengel") > 0
		"track":
			return gs.tracks.size() > 0
		"tapes_left":
			return (gs.records.get("tapes", []) as Array).size() < LostTapes.SPOTS.size()
	return true


## Tonight's three job ids. Picked once per night (stored in night.jobs), same day = same picks.
static func tonight(gs: GameState) -> Array:
	if not enabled:
		return []
	if gs.night.has("jobs"):
		return gs.night.jobs
	if CURATED.has(gs.day):
		gs.night.jobs = (CURATED[gs.day] as Array).duplicate()
		gs.night.jobs_done = []
		return gs.night.jobs
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("jobs-%d" % gs.day)
	var picks: Array = []
	for cat in CATS:
		var opts: Array = POOL.filter(func(j): return j.cat == cat and available(j, gs))
		if not opts.is_empty():
			picks.append(opts[rng.randi() % opts.size()].id)
	gs.night.jobs = picks
	gs.night.jobs_done = []
	return picks


static func progress(id: String, gs: GameState) -> int:
	var j := item(id)
	return mini(int(gs.night.get(str(j.key), 0)), int(j.target))


static func done(id: String, gs: GameState) -> bool:
	return id in (gs.night.get("jobs_done", []) as Array)


## Pays out every job that just got finished. Returns {jobs: [...], all: bool, bonus: int}.
static func check(gs: GameState) -> Dictionary:
	var out := {"jobs": [], "all": false, "bonus": 0}
	var ids := tonight(gs)
	var done_list: Array = gs.night.get("jobs_done", [])
	for id in ids:
		if id in done_list:
			continue
		var j := item(id)
		if int(gs.night.get(str(j.key), 0)) >= int(j.target):
			done_list.append(id)
			gs.money += int(j.money)
			out.jobs.append(j)
	gs.night.jobs_done = done_list
	for j in out.jobs:
		gs.add_xp(int(j.xp))
	if not out.jobs.is_empty() and done_list.size() >= ids.size() and not gs.night.get("jobs_bonus", false):
		gs.night.jobs_bonus = true
		var last := int(gs.stats.get("jobs_last_day", -10))
		var streak := int(gs.stats.get("job_streak", 0))
		streak = streak + 1 if last == gs.day - 1 else 1
		gs.stats.job_streak = streak
		gs.stats.jobs_last_day = gs.day
		var bonus := ALL_BONUS + mini((streak - 1) * STREAK_STEP, STREAK_MAX)
		gs.money += bonus
		gs.reputation += 1
		out.all = true
		out.bonus = bonus
	if not out.jobs.is_empty():
		gs.changed.emit()
		gs.save()
	return out


## Streak as shown on the phone: still alive if you finished all jobs last night (or already tonight).
static func streak(gs: GameState) -> int:
	var last := int(gs.stats.get("jobs_last_day", -10))
	return int(gs.stats.get("job_streak", 0)) if last >= gs.day - 1 else 0
