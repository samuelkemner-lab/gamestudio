class_name Debt
extends RefCounted
## Rent, arrears, the bailiff, the pawn shop and eviction (docs/STAKES_MASTERPROMPT.md S2). Pure logic on
## GameState.debt; main.gd plays the bailiff's visit, the Bills app and Goud & Pand show it.
##
## Timeline from the morning you're behind (night N):
##   N    reminder letter (+€15 costs)
##   N+2  the bailiff announces himself: tomorrow 23:00
##   N+3  23:00 the bailiff takes your gear (home or not), 50% of the price counts against the debt
##   N+7  still behind: eviction notice, three nights to pay everything
##   N+10 evicted. Pro: game over. Easy: he takes everything that's left, −5 REP, the slate is clean.
## Seized (or pawned) gear waits at Goud & Pand (Marktplein) for 7 nights: buy it back for the price +30%.

const RENT_STEPS := [[0, 100], [30, 150], [80, 200], [150, 275]]  # [REP, rent per week]
const FEE := 15
const VISIT_MINUTE := 23 * 60
const SEIZE_RATE := 0.5  # what a seized item takes off the debt
const PAWN_RATE := 0.4  # what Goud & Pand pays you for your own gear
const BUYBACK := 1.3
const PAWN_NIGHTS := 7
const ANNOUNCE_AFTER := 2
const NOTICE_AFTER := 7
const EVICT_AFTER := 3
const PHYSICAL := ["mic_pro", "monitors", "neon", "foam"]  # software (kits, synths) can't be seized
const LANDLORD := "Huisbaas De Vries"
const AGENCY := "Incasso Kramer & Zn"
const BAILIFF := "Deurwaarder Van Dam"

enum Stage { CLEAR, REMINDER, ANNOUNCED, SEIZED, NOTICE }


static func state(gs: GameState) -> Dictionary:
	var defaults := {"owed": 0, "since": -1, "stage": Stage.CLEAR, "letters": [], "seized": [], "next_rent": RENT_STEPS[0][1],
		"visit_day": -1, "evict_day": -1}
	for k in defaults:
		if not gs.debt.has(k):
			gs.debt[k] = defaults[k]
	return gs.debt


static func mode(gs: GameState) -> String:
	return str(gs.stats.get("mode", "pro"))


static func rent_for(rep: int) -> int:
	var r := int(RENT_STEPS[0][1])
	for s in RENT_STEPS:
		if rep >= int(s[0]):
			r = int(s[1])
	return r


static func next_rent(gs: GameState) -> int:
	return int(state(gs).next_rent)


static func nights_to_rent(gs: GameState) -> int:
	return 7 - ((gs.day - 1) % 7)


static func owed(gs: GameState) -> int:
	return int(state(gs).owed)


## A letter: kept in the Bills app and sent to your phone.
static func letter(gs: GameState, from: String, title: String, text: String) -> void:
	var d := state(gs)
	var l: Array = d.letters
	l.append({"day": gs.day, "from": from, "title": title, "text": text})
	d.letters = l.slice(maxi(l.size() - 20, 0))
	gs.message(from, "%s: %s" % [title.to_upper(), text])


## Rent day (every 7th night, from GameState.sleep): pay this week's rent, and De Vries sets next week's (he raises it
## a week ahead when you've become a name). Returns what was charged.
static func rent_day(gs: GameState) -> int:
	var d := state(gs)
	var rent := int(d.next_rent)
	gs.money -= rent
	var nxt := rent_for(gs.reputation)
	if nxt > rent:
		gs.message(LANDLORD, "Saw you on the internet. Fancy. From next week the rent is €%d. Market prices, jongen." % nxt)
	d.next_rent = nxt
	return rent


## Every morning (from GameState.sleep, the new day already set): what you can't pay becomes arrears, what you have
## pays them off, and the case moves on. Returns {owed, paid, taken, evicted, lines}.
static func morning(gs: GameState) -> Dictionary:
	var d := state(gs)
	var out := {"owed": 0, "paid": 0, "taken": [], "evicted": false, "lines": []}
	_expire(gs, out)
	if gs.money < 0:
		d.owed = int(d.owed) - gs.money
		gs.money = 0
	if int(d.owed) > 0 and gs.money > 0:
		var pay := mini(gs.money, int(d.owed))
		gs.money -= pay
		d.owed = int(d.owed) - pay
		out.paid = pay
	if int(d.owed) <= 0:
		_close(gs, out)
		return out
	# the bailiff came while you slept through 23:00
	if int(d.stage) == Stage.ANNOUNCED and gs.day > int(d.visit_day):
		out.taken = visit(gs)
		out.lines.append("Van Dam came by at 23:00. He let himself in.")
	if int(d.since) < 0:
		d.since = gs.day
		d.stage = Stage.REMINDER
		d.owed = int(d.owed) + FEE
		letter(gs, AGENCY, "Reminder", "You owe €%d (incl. €%d costs). Pay within 2 nights to avoid further action. Bills app → PAY NOW." % [int(d.owed), FEE])
	var n := gs.day - int(d.since)
	if int(d.stage) == Stage.REMINDER and n >= ANNOUNCE_AFTER:
		d.stage = Stage.ANNOUNCED
		d.visit_day = gs.day + 1
		var list := seizable(gs).slice(0, 3).map(func(it): return str(it.name))
		letter(gs, BAILIFF, "Seizure notice", "Tomorrow night at 23:00 I'll come by for €%d. Likely items: %s. Pay before then and I stay home." % [
			int(d.owed), ", ".join(list) if not list.is_empty() else "whatever I find"])
	elif int(d.stage) == Stage.SEIZED and n >= NOTICE_AFTER:
		d.stage = Stage.NOTICE
		d.evict_day = gs.day + EVICT_AFTER
		letter(gs, LANDLORD, "Eviction notice", "Still €%d behind. You have until night %d to pay it ALL, or you're out. %s" % [int(d.owed), int(d.evict_day),
			"I mean it." if mode(gs) == "pro" else "Don't make me do this."])
	elif int(d.stage) == Stage.NOTICE and gs.day >= int(d.evict_day):
		_evict(gs, out)
	out.owed = int(d.owed)
	return out


## Is it time for the bailiff tonight? (main.gd plays the visit; he also comes if you're out)
static func visit_due(gs: GameState) -> bool:
	var d := state(gs)
	return int(d.stage) == Stage.ANNOUNCED and gs.day >= int(d.visit_day) and gs.minutes >= VISIT_MINUTE and int(d.owed) > 0


## The bailiff takes gear until the debt is covered (he counts 50% of the price). Returns what he took.
static func visit(gs: GameState) -> Array:
	var d := state(gs)
	var taken := seize(gs, false)
	d.stage = Stage.SEIZED
	var names := ", ".join(taken.map(func(it): return str(it.name)))
	if taken.is_empty():
		letter(gs, BAILIFF, "Seized", "Nothing worth taking. €%d still open. This doesn't end here." % int(d.owed))
	elif int(d.owed) > 0:
		letter(gs, BAILIFF, "Seized", "Taken: %s. €%d still open. Buy it back at Goud & Pand (Marktplein) within %d nights." % [names, int(d.owed), PAWN_NIGHTS])
	else:
		letter(gs, BAILIFF, "Seized", "Taken: %s. That covers it: case closed. Buy it back at Goud & Pand (Marktplein) within %d nights." % [names, PAWN_NIGHTS])
		d.since = -1
		d.stage = Stage.CLEAR
		d.visit_day = -1
	return taken


## What can be taken, most valuable first: physical studio gear, furniture and the e-step.
static func seizable(gs: GameState) -> Array:
	var out: Array = []
	for id in PHYSICAL:
		if gs.has(id):
			out.append({"kind": "upgrade", "id": id, "name": str(Shop.item(id).name), "price": int(Shop.item(id).price)})
	for id in gs.furniture:
		var it := Furniture.item(str(id))
		if not it.is_empty():
			out.append({"kind": "furniture", "id": str(id), "name": str(it.name), "price": int(it.price)})
	if bool(gs.estep.owned):
		out.append({"kind": "estep", "id": "estep", "name": "E-step", "price": 120 + (90 if gs.estep.motor else 0) + (70 if gs.estep.big_battery else 0),
			"motor": bool(gs.estep.motor), "big_battery": bool(gs.estep.big_battery)})
	out.sort_custom(func(a, b): return int(a.price) > int(b.price))
	return out


## Take gear (all of it, or until the debt is covered). It goes to Goud & Pand for PAWN_NIGHTS.
static func seize(gs: GameState, all: bool) -> Array:
	var d := state(gs)
	var taken: Array = []
	for it in seizable(gs):
		if not all and int(d.owed) <= 0:
			break
		_remove(gs, it)
		d.owed = maxi(int(d.owed) - int(round(int(it.price) * SEIZE_RATE)), 0)
		_to_pawn(gs, it)
		taken.append(it)
	gs.changed.emit()
	return taken


## Pawn your own gear at Goud & Pand for cash (40%). Same buy-back deal.
static func pawn(gs: GameState, kind: String, id: String) -> int:
	for it in seizable(gs):
		if it.kind == kind and it.id == id:
			_remove(gs, it)
			_to_pawn(gs, it)
			var cash := int(round(int(it.price) * PAWN_RATE))
			gs.money += cash
			gs.changed.emit()
			gs.save()
			return cash
	return 0


static func pawn_list(gs: GameState) -> Array:
	return (state(gs).seized as Array).filter(func(it): return int(it.until) >= gs.day)


static func buy_back(gs: GameState, index: int) -> bool:
	var list: Array = state(gs).seized
	if index < 0 or index >= list.size():
		return false
	var it: Dictionary = list[index]
	if int(it.until) < gs.day or gs.money < int(it.buyback):
		return false
	gs.money -= int(it.buyback)
	list.remove_at(index)
	match str(it.kind):
		"upgrade":
			if not gs.has(str(it.id)):
				gs.upgrades.append(str(it.id))
		"furniture":
			if not str(it.id) in gs.furniture:
				gs.furniture.append(str(it.id))
			var slot := str(Furniture.item(str(it.id)).slot)
			if not gs.placed.has(slot):
				gs.placed[slot] = str(it.id)
		"estep":
			gs.estep.owned = true
			gs.estep.motor = bool(it.get("motor", false))
			gs.estep.big_battery = bool(it.get("big_battery", false))
			gs.estep.home = true
	gs.changed.emit()
	gs.save()
	return true


## PAY NOW (Bills app): whatever you have goes to the arrears. Paid in full = case closed.
static func pay_now(gs: GameState) -> int:
	var d := state(gs)
	var pay := mini(gs.money, int(d.owed))
	if pay <= 0:
		return 0
	gs.money -= pay
	d.owed = int(d.owed) - pay
	if int(d.owed) <= 0:
		_close(gs, {})
	gs.changed.emit()
	gs.save()
	return pay


## One line for the HUD and the Bills app: what happens next if you don't pay.
static func status(gs: GameState) -> String:
	var d := state(gs)
	if int(d.owed) <= 0:
		return ""
	match int(d.stage):
		Stage.REMINDER:
			return "€%d behind · bailiff letter on night %d" % [int(d.owed), int(d.since) + ANNOUNCE_AFTER]
		Stage.ANNOUNCED:
			return "€%d behind · BAILIFF %s 23:00" % [int(d.owed), "TONIGHT" if gs.day >= int(d.visit_day) else "night %d" % int(d.visit_day)]
		Stage.SEIZED:
			return "€%d behind · eviction notice on night %d" % [int(d.owed), int(d.since) + NOTICE_AFTER]
		Stage.NOTICE:
			return "€%d behind · EVICTION on night %d" % [int(d.owed), int(d.evict_day)]
	return "€%d behind" % int(d.owed)


## Gone for good (Big Jos doesn't use a pawn shop).
static func lose(gs: GameState, it: Dictionary) -> void:
	_remove(gs, it)
	gs.changed.emit()


static func _remove(gs: GameState, it: Dictionary) -> void:
	match str(it.kind):
		"upgrade":
			gs.upgrades.erase(str(it.id))
		"furniture":
			gs.furniture.erase(str(it.id))
			for slot in gs.placed.keys():
				if str(gs.placed[slot]) == str(it.id):
					gs.placed.erase(slot)
		"estep":
			gs.estep.owned = false
			gs.estep.motor = false
			gs.estep.big_battery = false
			gs.estep.home = true


static func _to_pawn(gs: GameState, it: Dictionary) -> void:
	var d := state(gs)
	var p := it.duplicate()
	p.buyback = int(ceil(int(it.price) * BUYBACK))
	p.until = gs.day + PAWN_NIGHTS
	(d.seized as Array).append(p)


## Gear nobody bought back in time is sold.
static func _expire(gs: GameState, out: Dictionary) -> void:
	var d := state(gs)
	var keep: Array = []
	for it in d.seized:
		if int(it.until) >= gs.day:
			keep.append(it)
		else:
			(out.lines as Array).append("Goud & Pand sold your %s." % str(it.name))
	d.seized = keep


static func _close(gs: GameState, out: Dictionary) -> void:
	var d := state(gs)
	if int(d.stage) != Stage.CLEAR:
		letter(gs, AGENCY, "Paid", "Your debt is paid in full. Case closed. Pleasure doing business.")
		if out.has("lines"):
			(out.lines as Array).append("Debt paid off. Case closed.")
	d.owed = 0
	d.since = -1
	d.stage = Stage.CLEAR
	d.visit_day = -1
	d.evict_day = -1


static func _evict(gs: GameState, out: Dictionary) -> void:
	var d := state(gs)
	if mode(gs) == "pro":
		out.evicted = true
		d.evicted = true
		letter(gs, LANDLORD, "Evicted", "Locks are changed. Your stuff is on the landing. Good luck, jongen.")
		return
	out.taken = (out.taken as Array) + seize(gs, true)
	gs.reputation = maxi(gs.reputation - 5, 0)
	letter(gs, LANDLORD, "Last chance", "Van Dam took the rest and the slate is clean. You can stay. Your stuff couldn't. Don't make me do this again.")
	d.owed = 0
	_close(gs, {})
