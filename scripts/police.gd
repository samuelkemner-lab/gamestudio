class_name Police
extends RefCounted
## Police on foot: the 24-hour roster, how strict they are at what time, what they react to and what it
## costs you (docs/CITY_LIFE_MASTERPROMPT.md §6). Pure data + rules; the officers themselves are in PolicePatrol.
##
## Fair by design: they only act on what they see or hear (never on looks), they warn before they act,
## and they run a little slower than your sprint, so breaking line of sight always works.

## Hour of day [from, to) → duos per place and the mood they're in. Covers 24 h (the night runs 22:00–06:00
## now, but a day can be added later without touching the patrol code).
const SHIFTS := [
	{"from": 6, "to": 18, "duos": {"zuidkade": 1, "centraal": 1, "markt": 1, "haven": 0}, "mood": "calm"},
	{"from": 18, "to": 24, "duos": {"zuidkade": 1, "centraal": 1, "markt": 1, "haven": 1}, "mood": "calm"},
	{"from": 0, "to": 3, "duos": {"zuidkade": 1, "centraal": 2, "markt": 1, "haven": 2}, "mood": "strict"},
	{"from": 3, "to": 6, "duos": {"zuidkade": 2, "centraal": 2, "markt": 1, "haven": 2}, "mood": "hard", "risk": ["centraal", "haven"]},
]

const MOODS := {
	"calm": {"gain": 1.0, "stop_at": 60.0, "frisk": 0.10, "sight": 14.0, "run": 4.9, "lose": 5.0, "checks": 0.15},
	"strict": {"gain": 1.4, "stop_at": 45.0, "frisk": 0.35, "sight": 16.0, "run": 5.1, "lose": 7.0, "checks": 0.35},
	"hard": {"gain": 1.8, "stop_at": 30.0, "frisk": 0.70, "sight": 18.0, "run": 5.3, "lose": 10.0, "checks": 0.6},
}

## Things you do once. heat = suspicion when they see it (or hear it, within `hear` metres).
const OFFENSES := {
	"joint": {"heat": 35, "fine": 100, "take": "joint", "why": "Smoking a joint in the street. Not here, not in front of us."},
	"pils": {"heat": 25, "fine": 100, "take": "pils", "why": "Open alcohol on the street. That's a fine."},
	"throw": {"heat": 30, "fine": 0, "why": "Throwing stuff at people."},
	"bump": {"heat": 25, "fine": 0, "why": "You walked right into me."},
	"car": {"heat": 30, "fine": 140, "rep": -2, "why": "Trying car doors. We saw that."},
	"car_alarm": {"heat": 45, "fine": 140, "rep": -2, "why": "That car alarm. That was you.", "hear": 30.0},
	"police_car": {"heat": 50, "fine": 0, "why": "Keep your hands off the police car."},
	"gate": {"heat": 45, "fine": 50, "why": "Jumping the metro gate. Fare dodging."},
	"drunk_step": {"heat": 100, "fine": 80, "rep": -1, "why": "Riding an e-step drunk. Off it."},
}

## Things you keep doing: suspicion per second while they can see it.
const CONTINUOUS := {
	"sprint": {"rate": 6.0, "why": "Why are you running?"},
	"drunk": {"rate": 4.0, "why": "You're drunk in public."},
	"high": {"rate": 2.0, "why": "You smell like a coffeeshop."},
	"loiter": {"rate": 3.0, "why": "Hanging around here at this hour."},
	"prone": {"rate": 5.0, "why": "Lying in the street."},
	"sneak": {"rate": 10.0, "why": "Sneaking up behind an officer. Bad idea."},
}

const NAMES := ["Dekker", "Yilmaz", "De Vries", "Bakker", "Pinas", "Jansen", "El Idrissi", "Visser"]
const ARREST_FINE := 150
const ARREST_MINUTES := 120
const BULK := 2  # more joints than this on you = dealing, they take them all

const LINES := {
	"hail": {
		"calm": ["Hey. You there. Got a minute?", "Evening. Hold on a second, please.", "Excuse me. Stay right there."],
		"strict": ["Hey, you! Wait.", "Stop right there.", "Oi. Stay where you are."],
		"hard": ["Politie! Stand still!", "Hands where I can see them. Don't move.", "You. Against the wall. Now."],
	},
	"chase": ["Stop! Politie!", "STOP! Stand still!", "He's running! Control, we have a runner!"],
	"lost": ["Lost him. Damn.", "Where'd he go?", "Gone. Control, suspect lost."],
	"check": {
		"calm": ["Evening. Everything alright tonight?", "Just a routine check. Have you got some ID?"],
		"strict": ["ID, please. Where are you headed?", "What are you doing out here at this hour?"],
		"hard": ["ID. Hands out of your pockets.", "Empty your pockets. Slowly.", "Turn around. Hands on the wall."],
	},
	"check_reply": {
		"student": ["Just going home from a party, officer.", "Here, my student card. Can I go?"],
		"nightshift": ["I'm on my way to work. Night shift at the port.", "Again? You stopped me last week too."],
		"business": ["Is this really necessary? I have a train to catch.", "Here's my passport. Satisfied?"],
		"local": ["I live right there. Seriously.", "Ja ja. Here. Every night, man."],
		"smoker": ["We're just having a smoke, chief.", "Okay, okay, we're going."],
		"hard": ["Why me? I didn't do anything!", "This is the third time this week, man.", "Fine. Here. Can I go now?"],
	},
	"move_along": ["Move along, guys. No hanging around here tonight.", "Alright, break it up. Go home."],
}


static func hour(minute: float) -> int:
	return int(floor(minute / 60.0)) % 24


static func shift_at(minute: float) -> Dictionary:
	var h := hour(minute)
	for s in SHIFTS:
		if h >= int(s.from) and h < int(s.to):
			return s
	return SHIFTS[1]


static func duos(place: String, minute: float) -> int:
	return int(shift_at(minute).duos.get(place, 0))


static func mood_at(minute: float) -> String:
	return str(shift_at(minute).mood)


static func mood(minute: float) -> Dictionary:
	return MOODS[mood_at(minute)]


## Late at night the mayor lets them frisk without a reason in Centraal and the harbour ("risk area").
static func risk_area(place: String, minute: float) -> bool:
	return place in shift_at(minute).get("risk", [])


## Suspicion an offense adds: base × how strict they are now × how well they know your face (Street Cred).
static func gain(base: float, minute: float, cred: int) -> float:
	return base * float(mood(minute).gain) * (1.0 + clampf(float(cred), 0.0, 100.0) / 100.0)


static func why(reason: String) -> String:
	if OFFENSES.has(reason):
		return str(OFFENSES[reason].why)
	if CONTINUOUS.has(reason):
		return str(CONTINUOUS[reason].why)
	return "Routine check."


static func pick(arr: Array) -> String:
	return str(arr[randi() % arr.size()]) if not arr.is_empty() else ""


static func line(kind: String, minute: float) -> String:
	var l = LINES[kind]
	return pick(l[mood_at(minute)] if l is Dictionary else l)


## What a stop costs you once they've seen your ID (and maybe searched you).
## `reasons` = what they saw; `frisked` = they went through your pockets; `warning` = let off with a warning.
static func outcome(gs: GameState, reasons: Array, frisked: bool, warning: bool) -> Dictionary:
	var res := {"fine": 0, "rep": 0, "take": {}, "lines": []}
	if warning:
		res.lines.append("Consider this a warning.")
		return res
	var done := {}
	for r in reasons:
		if done.has(r) or not OFFENSES.has(r):
			continue
		done[r] = true
		var o: Dictionary = OFFENSES[r]
		res.fine += int(o.get("fine", 0))
		res.rep += int(o.get("rep", 0))
		var take: String = o.get("take", "")
		if take != "" and Vitals.count(gs, take) > 0:
			res.take[take] = Vitals.count(gs, take) if take == "pils" else mini(Vitals.count(gs, take), 1)
	if frisked:
		var joints := Vitals.count(gs, "joint")
		if joints > BULK:
			res.take["joint"] = joints
			res.fine += 150
			res.lines.append("%d joints? That's not personal use. We're taking them." % joints)
		elif joints > 0:
			res.lines.append("Personal use. Keep it out of sight.")
		if Vitals.count(gs, "pils") > 0 and done.has("pils"):
			res.take["pils"] = Vitals.count(gs, "pils")
		if gs.money > 500:
			res.lines.append("That's a lot of cash. Where's it from? ...Music. Right.")
	res.fine = mini(res.fine, 300)
	return res
