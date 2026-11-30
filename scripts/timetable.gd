class_name Timetable
extends RefCounted
## Night timetables for the metro, tram 4 and bus 38 / night bus N38 (docs/CITY_LIFE_MASTERPROMPT.md §4.1).
## Times are game minutes on the night's clock: 22:00 = 1320, 01:00 = 1500, 06:00 = 1800.
## Outdoors 1 real second = 1 game minute, so "in 12 min" on a board = 12 seconds of waiting.
##
## A vehicle reaches stop s at  period.from + k·every + offset[s]  for every k with from + k·every ≤ to.
## Pure lookups (no state): arrivals per stop, the last one tonight, fares, line labels and board text.

const LINES := {
	"metro": {
		"name": "Metro", "stops": ["zuidkade", "centraal", "markt", "haven"], "loop": false,
		"periods": [{"from": 22 * 60, "to": 25 * 60, "every": 30, "fare": 2, "label": "M"}],
		"offset": {"zuidkade": 7, "centraal": 13, "markt": 19, "haven": 25},
	},
	"tram4": {
		"name": "Tram 4", "stops": ["zuidkade", "centraal", "markt"], "loop": true,
		"periods": [{"from": 22 * 60, "to": 24 * 60 + 30, "every": 45, "fare": 2, "label": "4"}],
		"offset": {"zuidkade": 10, "centraal": 18, "markt": 26},
	},
	"bus38": {
		"name": "Bus 38", "stops": ["centraal", "markt", "zuidkade", "haven"], "loop": true,
		"periods": [
			{"from": 22 * 60, "to": 25 * 60, "every": 45, "fare": 2, "label": "38"},
			{"from": 25 * 60 + 30, "to": 30 * 60 + 30, "every": 60, "fare": 6, "label": "N38"},
		],
		"offset": {"centraal": 0, "markt": 8, "zuidkade": 16, "haven": 24},
	},
}

static var _cache := {}


static func serves(line: String, stop: String) -> bool:
	return LINES.has(line) and stop in LINES[line].stops


## Every arrival at `stop` tonight, in order (game minutes).
static func slots(line: String, stop: String) -> Array:
	var key := line + "/" + stop
	if _cache.has(key):
		return _cache[key]
	var out: Array = []
	if serves(line, stop):
		var l: Dictionary = LINES[line]
		var off := int(l.offset[stop])
		for p in l.periods:
			var b := int(p.from)
			while b <= int(p.to):
				out.append(b + off)
				b += int(p.every)
	_cache[key] = out
	return out


## First arrival at or after `after` (game minutes), or -1 when nothing runs any more tonight.
static func next_arrival(line: String, stop: String, after: float) -> float:
	for m in slots(line, stop):
		if float(m) >= after - 0.001:
			return float(m)
	return -1.0


## Last arrival at or before `now`, or -1.
static func prev_arrival(line: String, stop: String, now: float) -> float:
	var best := -1.0
	for m in slots(line, stop):
		if float(m) <= now + 0.001:
			best = float(m)
		else:
			break
	return best


## The scheduled arrival closest to `now` (within `window` minutes), or -1.
static func nearest_arrival(line: String, stop: String, now: float, window := 25.0) -> float:
	var best := -1.0
	for m in slots(line, stop):
		if absf(float(m) - now) <= window and (best < 0.0 or absf(float(m) - now) < absf(best - now)):
			best = float(m)
	return best


static func last_arrival(line: String, stop: String) -> int:
	var s := slots(line, stop)
	return int(s.back()) if not s.is_empty() else -1


## No more vehicles at this stop tonight (the last one has come and gone).
static func closed(line: String, stop: String, now: float, grace := 12.0) -> bool:
	return next_arrival(line, stop, now - grace) < 0.0


## The service period a vehicle belongs to when it is at a stop at `minute` (day bus 38 or night bus N38).
static func period_at(line: String, minute: float) -> Dictionary:
	var l: Dictionary = LINES[line]
	var pick: Dictionary = l.periods[0]
	for p in l.periods:
		if minute >= float(p.from):
			pick = p
	return pick


static func fare(line: String, minute: float) -> int:
	return int(period_at(line, minute).fare)


static func label(line: String, minute: float) -> String:
	return str(period_at(line, minute).label)


## Stops you can ride to from `from`: the stops after it on a loop line, every other stop on the metro.
static func stops_ahead(line: String, from: String) -> Array:
	var st: Array = LINES[line].stops
	var i := st.find(from)
	var out: Array = []
	if i < 0:
		return out
	if LINES[line].loop:
		for k in range(1, st.size()):
			out.append(st[(i + k) % st.size()])
	else:
		for s in st:
			if s != from:
				out.append(s)
	return out


static func stops_between(line: String, a: String, b: String) -> int:
	var st: Array = LINES[line].stops
	var ia := st.find(a)
	var ib := st.find(b)
	if ia < 0 or ib < 0:
		return 1
	if LINES[line].loop:
		return maxi((ib - ia + st.size()) % st.size(), 1)
	return maxi(absi(ib - ia), 1)


## Where the vehicle at `stop` is heading (the sign on the front): the next stop on a loop line,
## the far terminus on the metro.
static func heading(line: String, stop: String) -> String:
	if line == "metro":
		return Transit.station_name("zuidkade" if stop == "haven" else "haven")
	var ahead := stops_ahead(line, stop)
	return Transit.station_name(ahead[0]) if not ahead.is_empty() else ""


static func clock(m: float) -> String:
	var mm := int(round(m)) % (24 * 60)
	return "%02d:%02d" % [mm / 60, mm % 60]


## One line for a departure board: "4  MARKTPLEIN   23:40   3 min" (or "now" / "LAST" / closed).
static func board_line(line: String, stop: String, now: float) -> String:
	var nxt := next_arrival(line, stop, now - 0.5)
	if nxt < 0.0:
		return "%s  NO MORE SERVICE TONIGHT" % (LINES[line].name as String).to_upper()
	var mins := int(ceil(nxt - now))
	var when := "now" if mins <= 0 else "%d min" % mins
	var last := " · LAST" if int(nxt) == last_arrival(line, stop) else ""
	return "%s  %s   %s   %s%s" % [label(line, nxt), heading(line, stop).to_upper(), clock(nxt), when, last]


## Second board line: the last one tonight (and the night bus that takes over).
static func board_footer(line: String, stop: String) -> String:
	if line == "bus38":
		return "NIGHT BUS N38 01:30–06:00  ·  NIGHT FARE €6"
	var last := last_arrival(line, stop)
	if last < 0:
		return ""
	return "LAST %s TONIGHT %s  ·  THEN NIGHT BUS N38" % [str(LINES[line].name).to_upper(), clock(last)]
