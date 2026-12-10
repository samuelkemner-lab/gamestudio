class_name Loan
extends RefCounted
## Nico Nul, "0% interest*" (docs/STAKES_MASTERPROMPT.md S3). Quick cash outside the Lucky Stack casino
## (22:00–04:00): you pay back ×1.5 within 5 nights, only to him. Late: +25% and Big Jos starts looking for you on
## the street. If Jos catches you he takes all your cash (−3 REP); what's still open he takes from your place the
## next morning, and that gear is gone for good (no pawn shop). State: GameState.loan.

const OFFERS := [100, 250, 500]
const RATE := 1.5
const NIGHTS := 5
const LATE := 1.25
const SHARK := "Nico Nul"
const COLLECTOR := "Big Jos"
const OPEN := 22 * 60
const CLOSE := 28 * 60  # 04:00
const SHARK_DATA := {"id": "nico", "name": "Nico Nul", "model": "punk_male", "accessory": "", "voice_hz": 132.0,
	"recolor": {"Red_Dark": Color("1c1a1f"), "Red": Color("2a2730")}, "interact": "loan_shark", "idle": "bounce",
	"face": {"style": "m", "base": "happy"},
	"fit": [{"piece": "jacket", "color": Color("141318"), "collar": Color("0c0b0e")}, {"piece": "shades", "frame": Color("d4a84a"), "lens": Color("1a1206")},
		{"piece": "shoes", "color": Color("f4f2ee"), "sole": Color("f4f2ee")}]}
const COLLECTOR_DATA := {"id": "jos", "name": "Big Jos", "model": "worker_male", "accessory": "", "voice_hz": 82.0,
	"recolor": {"Worker_Vest": Color("2a2320"), "Worker_Yellow": Color("2a2320")}, "interact": "collector",
	"face": {"style": "m", "base": "annoyed"},
	"fit": [{"piece": "puffer", "color": Color("3a2e26")}, {"piece": "boots", "color": Color("1e1a17"), "sole": Color("0e0c0b")}]}


static func state(gs: GameState) -> Dictionary:
	var defaults := {"owed": 0, "principal": 0, "due": -1, "late": false, "home_visit": -1, "done_day": -1}
	for k in defaults:
		if not gs.loan.has(k):
			gs.loan[k] = defaults[k]
	return gs.loan


static func active(gs: GameState) -> bool:
	return int(state(gs).owed) > 0


## Big Jos is out tonight: late, and he hasn't already caught you tonight.
static func hunting(gs: GameState) -> bool:
	var l := state(gs)
	return active(gs) and bool(l.late) and int(l.done_day) != gs.day


static func max_offer(gs: GameState) -> int:
	return 100 if gs.reputation < 10 else (250 if gs.reputation < 30 else 500)


static func borrow(gs: GameState, amount: int) -> bool:
	if active(gs) or amount > max_offer(gs) or not amount in OFFERS:
		return false
	var l := state(gs)
	gs.money += amount
	l.principal = amount
	l.owed = int(ceil(amount * RATE))
	l.due = gs.day + NIGHTS
	l.late = false
	gs.message(SHARK, "€%d, as agreed. €%d back by night %d. Only to me, in person. Don't make it weird." % [amount, int(l.owed), int(l.due)])
	gs.changed.emit()
	gs.save()
	return true


## Pay Nico back (all or part). Returns what you paid.
static func repay(gs: GameState, amount: int) -> int:
	var l := state(gs)
	var pay := mini(mini(amount, gs.money), int(l.owed))
	if pay <= 0:
		return 0
	gs.money -= pay
	l.owed = int(l.owed) - pay
	if int(l.owed) <= 0:
		_clear(gs)
		gs.message(SHARK, "Pleasure doing business. You know where I am.")
	gs.changed.emit()
	gs.save()
	return pay


## Every morning (GameState.sleep): past the deadline = late (+25%, Jos is out); a promised home visit happens.
static func morning(gs: GameState) -> Dictionary:
	var l := state(gs)
	var out := {"lines": [], "taken": []}
	if not active(gs):
		return out
	if int(l.home_visit) >= 0 and gs.day >= int(l.home_visit):
		l.home_visit = -1
		var all := Debt.seizable(gs)
		if not all.is_empty():
			var it: Dictionary = all[0]
			Debt.lose(gs, it)
			l.owed = maxi(int(l.owed) - int(round(int(it.price) * 0.5)), 0)
			(out.taken as Array).append(it)
			(out.lines as Array).append("Big Jos came by. Your %s is gone. For good." % str(it.name))
			gs.message(COLLECTOR, "Took the %s. Nico says you still owe €%d." % [str(it.name), int(l.owed)] if int(l.owed) > 0 else "Took the %s. We're square." % str(it.name))
			if int(l.owed) <= 0:
				_clear(gs)
				return out
	if not bool(l.late) and gs.day > int(l.due):
		l.late = true
		l.owed = int(ceil(int(l.owed) * LATE))
		(out.lines as Array).append("You're late on Nico's loan: now €%d. Big Jos is looking for you." % int(l.owed))
		gs.message(SHARK, "Night %d came and went. It's €%d now. Jos will find you. He always does." % [int(l.due), int(l.owed)])
	return out


## Jos caught you on the street: all your cash, −3 REP, and the rest he picks up at your place tomorrow morning.
static func caught(gs: GameState) -> Dictionary:
	var l := state(gs)
	var take := mini(gs.cash, int(l.owed))  # Big Jos only takes cash: the kluis and the bank are safe
	gs.cash -= take
	l.owed = int(l.owed) - take
	gs.reputation = maxi(gs.reputation - 3, 0)
	l.done_day = gs.day
	var left := int(l.owed)
	if left <= 0:
		_clear(gs)
	else:
		l.home_visit = gs.day + 1
	gs.changed.emit()
	gs.save()
	return {"taken": take, "left": left}


static func status(gs: GameState) -> String:
	var l := state(gs)
	if not active(gs):
		return ""
	if bool(l.late) and int(l.home_visit) >= 0:
		return "Nico: €%d LATE · Big Jos comes to your place in the morning" % int(l.owed)
	if bool(l.late):
		return "Nico: €%d LATE · Big Jos is looking for you" % int(l.owed)
	return "Nico: €%d by night %d" % [int(l.owed), int(l.due)]


static func _clear(gs: GameState) -> void:
	var l := state(gs)
	l.owed = 0
	l.principal = 0
	l.due = -1
	l.late = false
	l.home_visit = -1
