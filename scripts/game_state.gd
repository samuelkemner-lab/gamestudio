class_name GameState
extends Node
## Player progress: money, reputation, street cred, released tracks. Saved to user://.

signal changed
signal notified(from: String, text: String)  # new message: phone banner
signal goal_completed(goal: Dictionary)
signal leveled(level: int)
signal tracked(key: String)  # a per-night counter changed (dailies, side jobs)

const RENT := 100  # per week, due every 7th night
## Streams 2.0 (S1): the algorithm's favour. Releasing often (and well) keeps it HOT; stop and it goes COLD.
const MOMENTUM_MIN := 0.55
const MOMENTUM_MAX := 1.6
const STREAM_BASE := 6000.0  # streams of a 100-score track on its first night at REP 0 and WARM momentum
const PLAQUES := [[25000, "gold"], [100000, "platinum"], [500000, "diamond"]]

const SAVE_PATH := "user://studio_grind_save.json"

var cash := 50
var bank := 0  # may go negative up to the card's overdraft (Bank)
var daily_pin := 0
var daily_atm := 0
var safe := 0  ## cash in the kluis (protected from Pietje and Big Jos)
var card := "basic"
## Total of both pots. Legacy callers add/subtract this: gains land in cash, costs take cash first.
var money: int:
	get:
		return cash + bank
	set(v):
		var d := v - (cash + bank)
		if d >= 0:
			var repay := mini(d, maxi(-bank, 0))  # income pays off the overdraft first
			bank += repay
			cash += d - repay
		else:
			var take := mini(-d, maxi(cash, 0))
			cash -= take
			bank -= -d - take
var reputation := 0
var street_cred := 0
var sessions := 0
var tracks: Array = []  # [{rapper, stars, score}]
var noise := 0.0  # 0..100, neighbours call the cops at 100
var persist := true
var day := 1
var minutes := 22 * 60  # in-game clock, starts 22:00
var frac := 0.0  # the part of the current minute that has passed (set by main every frame; not saved)
var upgrades: Array = []
var booked_today: Array = []
var total_streams := 0
# City buffs: chill = next rapper +1 patience, awake = minutes you stay up past 06:00,
# gift = neighbours got stroopwafels (noise rises slower tonight)
var buffs := {"chill": 0, "awake": 0, "gift": false}
var casino_net := 0
var weather := "rain"  # "dry" | "rain" | "mist"  (Rotterdam in November: it rains a lot)
# GRIND OS (phone)
var inbox: Array = []  # [{from, text, day, time, read, me}]
var call_log: Array = []  # [{from, day, time, kind: answered/missed/declined}]
var pending := {}  # rapper on the way after a call: {rapper, until}
var calls_tonight := 0
# Home (Huisraad): owned furniture ids, slot -> placed id
var furniture: Array = []
var placed := {}
# E-step: owned, battery 0..100, home (= taken upstairs, charges overnight), upgrades
var estep := {"owned": false, "battery": 100.0, "home": true, "motor": false, "big_battery": false}
var deliveries := 0
var night_noise_peak := 0.0
# Progression (P5): producer XP/level, release streak, goals, misc stats
var xp := 0
var streak := 0
var last_release_day := -10
var goals_done: Array = []
var stats := {"hot_sessions": 0}
# Vitals: energy 0..100, active effects {name: minutes}, inventory {item: count}, per-night counters
var energy := 100.0
var effects := {}
var items := {}
var night := {}
# Style + side records: owned clothes, worn outfit {slot: id}, personal bests {trial: secs, arcade: score}
var clothes: Array = []
var outfit := {}
var records := {}
# Bonds with rappers {rapper_id: points} and the morning city chart (MAAS TOP 20)
var bonds := {}
var charts := {}
var known := {}  # what you know about each rapper's taste {rapper_id: {facet_id: 1 = hint, 2 = exact}} (Taste)
var momentum := 1.0  # the algorithm (S1): MOMENTUM_MIN..MOMENTUM_MAX
var debt := {}  # rent arrears, the bailiff, the pawn shop (S2, Debt)
var loan := {}  # Nico Nul's loan (S3, Loan)
var rival := {}  # DJ Kopie and the rappers he's after (S4, Rival)
var stream_log: Array = []  # the last 30 nights: [{day, streams, euros, momentum, releases}]

const MAMA := ["Are you eating well, jongen? x Mama", "Your aunt says she saw you on the internet. Is that good?",
	"Sunday dinner at 5. Bring that rapper friend, he looks hungry.", "Did you sleep at all this week? Answer me.",
	"I put a pan of soup by your door. Don't let it go bad."]


func add(money_delta: int, rep_delta: int, cred_delta: int) -> void:
	money += money_delta
	reputation = maxi(reputation + rep_delta, 0)
	street_cred = maxi(street_cred + cred_delta, 0)
	changed.emit()
	save()
	if money_delta > 0:
		track("earned", money_delta)


## Count something that happened tonight (night counters drive TONIGHT jobs and side jobs from DMs).
func track(key: String, n := 1) -> void:
	night[key] = int(night.get(key, 0)) + n
	tracked.emit(key)


## song = arranged in Arrange (4+ bars, 2+ patterns): a full song streams 1.5x better.
func record_track(rapper_id: String, stars: int, score: int, song: bool = false) -> void:
	sessions += 1
	# release streak: one track a night keeps it going (one missed night is forgiven)
	if day != last_release_day:
		streak = streak + 1 if day - last_release_day <= 2 else 1
		last_release_day = day
	var n_by := tracks.filter(func(t): return str(t.rapper) == rapper_id).size()
	tracks.append({"rapper": rapper_id, "stars": stars, "score": score, "day": day, "streams": 0, "song": song,
		"title": Charts.title_for(rapper_id, n_by)})
	save()
	track("release")
	if stars >= 3:
		track("release3")
	if stars >= 4:
		track("release4")
	if song:
		track("release_song")


## Minute (from 00:00 day 1 base) at which you pass out. Snacks keep you up longer.
func dawn_minutes() -> int:
	return 30 * 60 + int(buffs.get("awake", 0)) + Furniture.comfort_minutes(room_stats())


# ---------- Progression ----------

func level() -> int:
	return int(sqrt(xp / 60.0)) + 1


## XP for the next level (total).
func level_xp(lv: int) -> int:
	return (lv - 1) * (lv - 1) * 60


func add_xp(n: int) -> void:
	var before := level()
	xp += n
	var now := level()
	if now > before:
		money += 25 * now
		leveled.emit(now)
	changed.emit()


## Releases in the last 7 nights (tonight included). A weak one (≤2★) only counts for 0.4: spam doesn't fool it.
func releases_7d() -> float:
	var n := 0.0
	for t in tracks:
		if day - int(t.get("day", -99)) < 7:
			n += 1.0 if int(t.stars) >= 3 else 0.4
	return n


## Every morning the algorithm moves halfway towards what your week deserves.
func update_momentum() -> float:
	var target := clampf(MOMENTUM_MIN + 0.25 * releases_7d(), MOMENTUM_MIN, MOMENTUM_MAX)
	momentum = lerpf(momentum, target, 0.5)
	return momentum


static func momentum_label(m: float) -> String:
	return "COLD" if m < 0.8 else ("WARM" if m < 1.2 else "HOT")


## What a track would stream tonight before the dice: score (quality), REP, full song, the algorithm, the release-radar
## boost on its first night, and age (a good tune has a long tail, a weak one drops off fast).
func stream_base(t: Dictionary, age: int) -> float:
	var q := clampf(float(t.get("score", int(t.get("stars", 1)) * 18)) / 100.0, 0.05, 1.0)
	var base := STREAM_BASE * pow(q, 2.4) * (1.0 + reputation / 40.0) * momentum
	if t.get("song", false):
		base *= 1.5
	if int(t.get("viral_until", -1)) >= day:
		base *= Freedom.VIRAL_MULT
	if age == 0 and momentum >= 1.0:
		base *= 1.3
	return base / (1.0 + age * (0.5 - 0.3 * q))


func plaques() -> Array:
	var out: Array = []
	for p in PLAQUES:
		if total_streams >= int(p[0]):
			out.append(p[1])
	return out


## Pays out every goal that's done. Returns the completed ones.
func check_goals() -> Array:
	var done: Array = []
	for g in Goals.active(self):
		if Goals.progress(g.id, self) >= int(g.target):
			goals_done.append(g.id)
			money += int(g.money)
			reputation += int(g.rep)
			done.append(g)
	for g in done:
		add_xp(int(g.xp))
		goal_completed.emit(g)
	if not done.is_empty():
		changed.emit()
		save()
	return done


func room_stats() -> Dictionary:
	return Furniture.stats(placed)


# ---------- Phone ----------

func message(from: String, text: String, me := false) -> void:
	inbox.append({"from": from, "text": text, "day": day, "time": clock_text(), "read": me, "me": me})
	if inbox.size() > 200:
		inbox = inbox.slice(inbox.size() - 200)
	if not me:
		notified.emit(from, text)
	changed.emit()


func unread(from := "") -> int:
	var n := 0
	for m in inbox:
		if not m.read and (from == "" or m.from == from):
			n += 1
	return n


func mark_read(from: String) -> void:
	for m in inbox:
		if m.from == from:
			m.read = true
	changed.emit()


## Contacts ordered by latest message.
func threads() -> Array:
	var order: Array = []
	for i in range(inbox.size() - 1, -1, -1):
		var f: String = inbox[i].from
		if not f in order:
			order.append(f)
	return order


func log_call(from: String, kind: String) -> void:
	call_log.append({"from": from, "day": day, "time": clock_text(), "kind": kind})
	if call_log.size() > 60:
		call_log = call_log.slice(call_log.size() - 60)
	changed.emit()


## New night: rappers who are unlocked DM you, plus life happening around you.
func nightly_messages() -> void:
	for r in Rappers.all():
		if street_cred >= int(r.get("min_cred", 0)) and reputation >= int(r.get("min_rep", 0)) and not Rival.is_gone(self, str(r.id)):
			var again: Array = r.get("again", [])
			var first := true
			for m in inbox:
				if m.from == r.name:
					first = false
					break
			message(r.name, r.dm if first or again.is_empty() else again[randi() % again.size()])
	if day == 1:
		message("Zoef", "Earn cash on your own schedule. Open Zoef and go online to deliver food in your area.")
		message("Ruilmarkt", "Welcome! There's a used e-step for sale near you. Check the app.")
	elif randf() < 0.45:
		message("Mama", MAMA[randi() % MAMA.size()])
	if night_noise_peak > 70.0:
		message("Buurman Henk", "Some of us start work at 7. Just saying. Henk (no. 15)")
	night_noise_peak = 0.0


# ---------- Furniture ----------

func buy_furniture(id: String, price := -1) -> bool:
	var it := Furniture.item(id)
	var cost := int(it.get("price", 0)) if price < 0 else price
	if it.is_empty() or id in furniture or not Bank.pay(self, cost, "transfer").ok:
		return false
	furniture.append(id)
	placed[it.slot] = id  # new stuff goes straight into the room
	changed.emit()
	save()
	return true


func place(id: String) -> void:
	var it := Furniture.item(id)
	if it.is_empty() or not id in furniture:
		return
	if placed.get(it.slot, "") == id:
		placed.erase(it.slot)  # put it back in storage
	else:
		placed[it.slot] = id
	changed.emit()
	save()


# ---------- E-step ----------

const STEP_ITEMS := [
	{"id": "estep", "name": "Used e-step", "price": 120, "desc": "\"Works fine, battery ok-ish, small scratch.\" 22 km/h. Picks you up from your front door."},
	{"id": "step_motor", "name": "Motor tune (e-step)", "price": 90, "desc": "Someone's cousin unlocks the speed limiter. 31 km/h.", "needs": "estep"},
	{"id": "step_battery", "name": "Big battery (e-step)", "price": 70, "desc": "Twice the range before you have to kick-push.", "needs": "estep"},
]


func step_owned(id: String) -> bool:
	match id:
		"estep":
			return bool(estep.owned)
		"step_motor":
			return bool(estep.motor)
		"step_battery":
			return bool(estep.big_battery)
	return false


func buy_step_item(id: String) -> bool:
	var it: Dictionary = {}
	for x in STEP_ITEMS:
		if x.id == id:
			it = x
	if it.is_empty() or step_owned(id) or (it.has("needs") and not step_owned(it.needs)) or not Bank.pay(self, int(it.price), "transfer").ok:
		return false
	match id:
		"estep":
			estep.owned = true
			estep.battery = 100.0
			estep.home = true
		"step_motor":
			estep.motor = true
		"step_battery":
			estep.big_battery = true
	changed.emit()
	save()
	return true


func add_buff(id: String, amount: int = 1) -> void:
	match id:
		"chill":
			buffs.chill = mini(int(buffs.chill) + amount, 1)  # max one in the pocket
		"awake":
			buffs.awake = mini(int(buffs.awake) + amount, 120)
		"gift":
			buffs.gift = true
			noise = 0.0
	changed.emit()
	save()


## Pays `price` instead of the list price (cash price in the music store).
func buy_at(upgrade: String, price: int) -> bool:
	var it: Dictionary = Shop.item(upgrade)
	if it.is_empty() or has(upgrade) or not Bank.pay(self, price, "cash").ok:
		return false
	upgrades.append(upgrade)
	changed.emit()
	save()
	return true


func can_pay(amount: int, method: String = "auto") -> bool:
	return Bank.can_pay(self, amount, method)


func spend(amount: int, method: String = "auto") -> bool:
	if not Bank.pay(self, amount, method).ok:
		return false
	changed.emit()
	save()
	return true


## New night, new weather: ~40% rain, ~20% mist, otherwise dry (but the streets stay damp).
func roll_weather(r := -1.0) -> void:
	var v := randf() if r < 0.0 else r
	weather = "rain" if v < 0.4 else ("mist" if v < 0.6 else "dry")


func has(upgrade: String) -> bool:
	return upgrade in upgrades


func buy(upgrade: String) -> bool:
	var it: Dictionary = Shop.item(upgrade)
	if it.is_empty() or has(upgrade) or not Bank.pay(self, int(it.price), "transfer").ok:
		return false
	upgrades.append(upgrade)
	changed.emit()
	save()
	return true


## The clock with the running minute: what timetables and patrols use (22:00 = 1320.0).
func now() -> float:
	return float(minutes) + frac


func clock_text_at(m: int) -> String:
	var mm := m % (24 * 60)
	return "%02d:%02d" % [mm / 60, mm % 60]


func clock_text() -> String:
	var m := minutes % (24 * 60)
	return "%02d:%02d" % [m / 60, m % 60]


## Sleep → next day: streaming royalties for every released track, maybe a leak.
func sleep() -> Dictionary:
	var lines: Array = []
	var earned := 0
	var streams_night := 0
	var leak := -1
	if tracks.size() > 0 and randf() < 0.15:
		leak = randi() % tracks.size()
	var releases := releases_7d()
	update_momentum()
	for i in tracks.size():
		var t: Dictionary = tracks[i]
		var age := day - int(t.get("day", day))
		var s := int(stream_base(t, age) * randf_range(0.8, 1.2))
		var pay_rate := 0.004
		if i == leak:
			s *= 3
			pay_rate *= 0.25
		t.streams = int(t.get("streams", 0)) + s
		var daily: Array = t.get("daily", [])
		daily.append(s)
		t.daily = daily.slice(maxi(daily.size() - 14, 0))
		var euros := int(round(s * pay_rate))
		earned += euros
		streams_night += s
		lines.append({"rapper": t.rapper, "stars": t.stars, "streams": s, "euros": euros, "leaked": i == leak, "index": i,
			"title": str(t.get("title", "Untitled"))})
	bank += earned  # streaming royalties are paid into the bank
	total_streams += streams_night
	stream_log.append({"day": day, "streams": streams_night, "euros": earned, "momentum": snappedf(momentum, 0.01), "releases": releases})
	if stream_log.size() > 30:
		stream_log = stream_log.slice(stream_log.size() - 30)
	if day - last_release_day >= 2:
		streak = 0  # two nights without a release: streak over
	day += 1
	var rent := 0
	if day > 1 and (day - 1) % 7 == 0:
		rent = Debt.rent_day(self)
	var short := money < 0
	var debt_night := Debt.morning(self)
	var bank_line := Bank.morning(self)  # after Debt: arrears have left the account by then
	if bank_line != "":
		message("Kadebank", bank_line)
	var loan_night := Loan.morning(self)
	var rival_lines := Rival.morning(self)
	minutes = 22 * 60
	noise = 0.0
	booked_today.clear()
	energy = 100.0
	effects = {}
	night = {}
	pending = {}
	calls_tonight = 0
	if estep.owned and estep.home:
		estep.battery = 100.0
	buffs.awake = 0
	buffs.gift = false
	roll_weather()
	nightly_messages()
	var chart := Charts.update(self, lines)
	if not chart.entries.is_empty():
		var top_e: Dictionary = chart.entries[0]
		if int(top_e.prev) == 0 or int(top_e.pos) < int(top_e.prev):
			message(str(Rappers.by_id(str(top_e.rapper)).get("name", "WAVR")), Charts.reaction(top_e))
	changed.emit()
	save()
	if rent > 0:
		message(Debt.LANDLORD, "Rent for this week: €%d. %s" % [rent, "You're short. It goes on your tab, and on my nerves." if short else "Thanks, received."])
	return {"day": day, "earned": earned, "streams": streams_night, "lines": lines, "leak": leak, "rent": rent, "streak": streak,
		"momentum": momentum, "releases": releases, "chart": chart, "debt": debt_night, "loan": loan_night, "rival": rival_lines, "gs": self}


func reset() -> void:
	cash = 50
	bank = 0
	daily_pin = 0
	daily_atm = 0
	safe = 0
	card = "basic"
	reputation = 0
	street_cred = 0
	sessions = 0
	tracks = []
	noise = 0.0
	day = 1
	minutes = 22 * 60
	upgrades = []
	booked_today = []
	total_streams = 0
	buffs = {"chill": 0, "awake": 0, "gift": false}
	casino_net = 0
	weather = "rain"
	inbox = []
	call_log = []
	pending = {}
	calls_tonight = 0
	furniture = []
	placed = {}
	estep = {"owned": false, "battery": 100.0, "home": true, "motor": false, "big_battery": false}
	deliveries = 0
	night_noise_peak = 0.0
	xp = 0
	streak = 0
	last_release_day = -10
	goals_done = []
	stats = {"hot_sessions": 0}
	energy = 100.0
	effects = {}
	items = {}
	night = {}
	clothes = []
	outfit = {}
	records = {}
	bonds = {}
	known = {}
	charts = {}
	momentum = 1.0
	stream_log = []
	debt = {}
	loan = {}
	rival = {}
	changed.emit()


func save() -> void:
	if not persist:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"money": money, "cash": cash, "bank": bank, "daily_pin": daily_pin, "daily_atm": daily_atm, "safe": safe, "card": card, "reputation": reputation, "street_cred": street_cred,
			"sessions": sessions, "tracks": tracks, "day": day, "upgrades": upgrades,
			"booked_today": booked_today, "total_streams": total_streams,
			"buffs": buffs, "casino_net": casino_net, "weather": weather,
			"inbox": inbox, "call_log": call_log, "furniture": furniture, "placed": placed,
			"estep": estep, "deliveries": deliveries,
			"xp": xp, "streak": streak, "last_release_day": last_release_day, "goals_done": goals_done, "stats": stats,
			"energy": energy, "effects": effects, "items": items, "night": night,
			"clothes": clothes, "outfit": outfit, "records": records, "bonds": bonds, "charts": charts, "known": known,
			"momentum": momentum, "stream_log": stream_log, "debt": debt, "loan": loan, "rival": rival,
		}))


func load_game() -> void:
	if not persist or not FileAccess.file_exists(SAVE_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if d is Dictionary:
		var total := int(d.get("money", money))
		if d.has("cash"):
			cash = int(d.cash)
			bank = int(d.get("bank", total - cash))
		else:  # saves from before M1: the old total goes to the bank, €50 of it in cash
			cash = clampi(total, 0, 50)
			bank = total - cash
		daily_pin = int(d.get("daily_pin", 0))
		daily_atm = int(d.get("daily_atm", 0))
		safe = int(d.get("safe", 0))
		card = str(d.get("card", "basic"))
		reputation = int(d.get("reputation", 0))
		street_cred = int(d.get("street_cred", 0))
		sessions = int(d.get("sessions", 0))
		tracks = d.get("tracks", [])
		# saves from before v0.15: give every track a title
		var per_rapper := {}
		for t in tracks:
			var rid := str(t.get("rapper", ""))
			if not t.has("title"):
				t.title = Charts.title_for(rid, int(per_rapper.get(rid, 0)))
			per_rapper[rid] = int(per_rapper.get(rid, 0)) + 1
		day = int(d.get("day", 1))
		upgrades = d.get("upgrades", [])
		booked_today = d.get("booked_today", [])
		total_streams = int(d.get("total_streams", 0))
		var b = d.get("buffs", {})
		if b is Dictionary:
			buffs.merge(b, true)
		casino_net = int(d.get("casino_net", 0))
		weather = str(d.get("weather", weather))
		inbox = d.get("inbox", [])
		call_log = d.get("call_log", [])
		furniture = d.get("furniture", [])
		var pl = d.get("placed", {})
		if pl is Dictionary:
			placed = pl
		var st = d.get("estep", {})
		if st is Dictionary:
			estep.merge(st, true)
		deliveries = int(d.get("deliveries", 0))
		xp = int(d.get("xp", 0))
		streak = int(d.get("streak", 0))
		last_release_day = int(d.get("last_release_day", -10))
		goals_done = d.get("goals_done", [])
		var stt = d.get("stats", {})
		if stt is Dictionary:
			stats.merge(stt, true)
		energy = float(d.get("energy", 100.0))
		momentum = float(d.get("momentum", 1.0))
		stream_log = d.get("stream_log", [])
		clothes = d.get("clothes", [])
		for key in ["effects", "items", "night", "outfit", "records", "bonds", "charts", "known", "debt", "loan", "rival"]:
			var v = d.get(key, {})
			if v is Dictionary:
				set(key, v)
	changed.emit()
