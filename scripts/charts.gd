class_name Charts
extends RefCounted
## MAAS TOP 20: the city chart, updated every morning. Your tracks (by tonight's streams) against fictional
## local artists whose songs rise, peak and fade. First time in the top 20 / 10 / 3 / #1 pays once.
## State: GameState.charts {day, list: [{artist, title, streams, you, track}], peak: best position ever}.

const SIZE := 20
## Fictional local acts: [artist, title, streams on their best night, phase]. Songs cycle every CYCLE nights.
const NPC := [
	["Kade Kids", "Natte Stoep", 2600, 1], ["DJ Rotterdammert", "Nachtbus", 4200, 1], ["Lil Kapsalon", "Saus Erover", 7800, 2],
	["Mevrouw Maas", "Haven Blues", 1900, 1], ["Zuid Zusters", "Tram 4 Liefde", 3300, 3], ["Bram Beton", "Grijze Lucht", 2200, 1],
	["Yung Ferry", "Overkant", 5600, 4], ["Sjaak Sirene", "Blauwe Zwaai", 9800, 5], ["Noor", "Kubus", 4700, 2],
	["Wolkbreuk", "Paraplu Weer", 1500, 1], ["Kraanmeisje", "Hoog Boven", 6400, 6], ["Tegelzetters", "Stoeptegel Flow", 2800, 3],
	["MC Markthal", "Boog", 3900, 5], ["Lil Lente", "Eerste Zon", 2400, 7], ["Rotterdam Rookies", "Geen Woorden", 8800, 8],
	["Spuit 11", "Snelweg", 5100, 9], ["De Havenbaronnen", "Containers", 12500, 10], ["Fatima F", "Avondwinkel", 3600, 4],
	["Kapitein Koek", "Zout Water", 2100, 6], ["Boulevard Boys", "Rondje Zuid", 4400, 11], ["Lil Pier", "Golfbreker", 6900, 12],
	["Stoplicht", "Oranje", 3100, 9], ["Nachtploeg", "Dienst Tot Zes", 7300, 13], ["Mo Melodie", "Kade 17", 2500, 14],
]
const CYCLE := 21  # an NPC song charts for three weeks, then comes back with a "new" one later
const TIERS := [{"pos": 20, "rep": 1, "money": 0}, {"pos": 10, "rep": 2, "money": 25}, {"pos": 3, "rep": 3, "money": 60}, {"pos": 1, "rep": 5, "money": 150}]
const TITLES := {
	"big_earl": ["Dusty Fingers", "Back in '94", "Crates & Concrete", "Old Soul, New Block", "Real Recognise Real"],
	"lil_tear": ["Sad on the Tram", "Moon Talk", "Bathwater", "Left on Read", "Rain on Zuid"],
	"ghost": ["Cold Kade", "No Face", "January", "Seen.", "Quiet Streets"],
	"spike": ["CAR CRASH", "MOSH PIT ON THE MAAS", "3 RAKETS", "SIREN SEASON", "NO SLEEP"],
}


## A title for a new release (stays with the track in GameState.tracks).
static func title_for(rid: String, n: int) -> String:
	var list: Array = TITLES.get(rid, ["Untitled"])
	var t: String = list[n % list.size()]
	if n >= list.size():
		t += " (Remix)" if n < list.size() * 2 else " pt. %d" % (n / list.size() + 1)
	return t


## Streams of an NPC song on a night: rises for 3 nights, peaks, then fades. 0 = not charting.
## Each act runs on its own phase, so about two thirds of them are charting on any night (also on night 1).
static func npc_streams(entry: Array, day: int) -> int:
	var age := (day + int(entry[3]) * 3) % CYCLE
	if age >= 14:
		return 0
	var curve := (age + 1) / 4.0 if age < 3 else maxf(1.0 - (age - 3) * 0.07, 0.25)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s-%d" % [entry[0], day])
	return int(float(entry[2]) * curve * rng.randf_range(0.85, 1.15))


## Build the morning chart from tonight's stream lines (GameState.sleep). Returns {list, best, new_tiers, entries}.
static func update(gs: GameState, lines: Array) -> Dictionary:
	var all: Array = []
	for e in NPC:
		var s := npc_streams(e, gs.day)
		if s > 0:
			all.append({"artist": e[0], "title": e[1], "streams": s, "you": false})
	for i in lines.size():
		var l: Dictionary = lines[i]
		if int(l.streams) <= 0 or bool(l.get("leaked", false)):
			continue
		var t: Dictionary = gs.tracks[int(l.get("index", i))] if int(l.get("index", i)) < gs.tracks.size() else {}
		var rname := str(Rappers.by_id(str(l.rapper)).get("name", "?"))
		all.append({"artist": "%s (prod. you)" % rname, "title": str(t.get("title", "Untitled")), "streams": int(l.streams), "you": true,
			"track": int(l.get("index", i)), "rapper": str(l.rapper)})
	all.sort_custom(func(a, b): return int(a.streams) > int(b.streams))
	var top: Array = all.slice(0, SIZE)
	var prev: Dictionary = {}
	for k in (gs.charts.get("list", []) as Array).size():
		var p: Dictionary = gs.charts.list[k]
		prev[str(p.artist) + "|" + str(p.title)] = k + 1
	var best := 0
	var entries: Array = []
	for k in top.size():
		var e: Dictionary = top[k]
		var id := str(e.artist) + "|" + str(e.title)
		e.pos = k + 1
		e.prev = int(prev.get(id, 0))
		if e.you:
			if best == 0:
				best = k + 1
			entries.append(e)
	var old_peak := int(gs.charts.get("peak", 0))
	var tiers_done: Array = gs.records.get("chart_tiers", [])
	var new_tiers: Array = []
	if best > 0:
		for t in TIERS:
			if best <= int(t.pos) and not int(t.pos) in tiers_done:
				tiers_done.append(int(t.pos))
				new_tiers.append(t)
				gs.money += int(t.money)
				gs.reputation += int(t.rep)
	gs.records.chart_tiers = tiers_done
	gs.charts = {"day": gs.day, "list": top, "peak": best if old_peak == 0 or (best > 0 and best < old_peak) else old_peak}
	return {"list": top, "best": best, "new_tiers": new_tiers, "entries": entries}


## Rapper texts when their song does something on the chart.
static func reaction(e: Dictionary) -> String:
	var pos := int(e.pos)
	match str(e.get("rapper", "")):
		"big_earl":
			return "#%d on the city chart. that's what dusty drums do." % pos
		"lil_tear":
			return "we're #%d?? i'm crying (happy for once)" % pos
		"ghost":
			return "#%d. not bad." % pos
		"spike":
			return "WE'RE #%d BRO I'M SCREAMING" % pos
	return "#%d on the chart!" % pos
