class_name Bank
extends RefCounted
## M1: two pots (cash + bank), bank cards with daily limits, ATM and overdraft.
## Pure static logic on GameState (fields: cash, bank, daily_pin, daily_atm, card).
## Design: docs/FINANCE_MASTERPROMPT.md §3.

const CARDS := {
	"basic": {"name": "Basic", "pin": 150, "tap": 50, "atm": 250, "overdraft": 250},
	"plus": {"name": "Plus", "pin": 400, "tap": 100, "atm": 500, "overdraft": 750},
	"gold": {"name": "Gold", "pin": 1500, "tap": 250, "atm": 1000, "overdraft": 2000},
	"black": {"name": "Black", "pin": 5000, "tap": 500, "atm": 2500, "overdraft": 5000},
}
const ORDER := ["basic", "plus", "gold", "black"]
const OVERDRAFT_RATE := 0.01  # per night on a negative balance
const ATM_FEE_PRIVATE := 2  # the machine at the casino

## Set when a payment is refused; UI shows it ("LIMIT REACHED, €87 left today").
static var note := ""


static func spec(gs) -> Dictionary:
	return CARDS.get(gs.card, CARDS.basic)


static func pin_left(gs) -> int:
	return maxi(int(spec(gs).pin) - gs.daily_pin, 0)


static func atm_left(gs) -> int:
	return maxi(int(spec(gs).atm) - gs.daily_atm, 0)


static func overdraft(gs) -> int:
	return int(spec(gs).overdraft)


## What the bank pot can still pay out (balance plus the overdraft room).
static func bank_room(gs) -> int:
	return gs.bank + overdraft(gs)


## method: "charge" (automatic debits, may use the overdraft), "auto" (pin while the balance is there and the limit allows, else cash; never the overdraft), "cash", "pin", "transfer".
## Purchases (pin, transfer) never use the overdraft; only "charge" does. Returns {ok, via}. On refusal `note` says why.
static func pay(gs, amount: int, method: String = "auto") -> Dictionary:
	note = ""
	if amount <= 0:
		return {"ok": true, "via": "none"}
	match method:
		"cash":
			if gs.cash < amount:
				note = "Not enough cash."
				return {"ok": false, "via": "none"}
			gs.cash -= amount
			return {"ok": true, "via": "cash"}
		"transfer":
			if gs.bank < amount:
				note = "Not enough on the bank."
				return {"ok": false, "via": "none"}
			gs.bank -= amount
			return {"ok": true, "via": "transfer"}
		"charge":  # automatic debits (rent, instalments): these may use the overdraft
			if bank_room(gs) < amount:
				note = "Not enough on the bank."
				return {"ok": false, "via": "none"}
			gs.bank -= amount
			return {"ok": true, "via": "charge"}
		"pin":
			return _pin(gs, amount)
		_:
			if amount <= pin_left(gs) and gs.bank >= amount:
				return _pin(gs, amount)
			if gs.cash >= amount:
				gs.cash -= amount
				return {"ok": true, "via": "cash"}
			note = "Not enough cash, and the card won't cover it." if amount <= pin_left(gs) else "LIMIT REACHED, €%d left today." % pin_left(gs)
			return {"ok": false, "via": "none"}


static func _pin(gs, amount: int) -> Dictionary:
	if amount > pin_left(gs):
		note = "LIMIT REACHED, €%d left today." % pin_left(gs)
		return {"ok": false, "via": "none"}
	if gs.bank < amount:
		note = "Card declined."
		return {"ok": false, "via": "none"}
	gs.bank -= amount
	gs.daily_pin += amount
	return {"ok": true, "via": "pin"}


## Can this be paid at all with the given method (for greying out menu options)?
static func can_pay(gs, amount: int, method: String = "auto") -> bool:
	match method:
		"cash":
			return gs.cash >= amount
		"transfer":
			return gs.bank >= amount
		"charge":
			return bank_room(gs) >= amount
		"pin":
			return amount <= pin_left(gs) and gs.bank >= amount
		_:
			return gs.cash >= amount or (amount <= pin_left(gs) and gs.bank >= amount)


## ATM: bank → cash, up to the daily withdrawal limit. No overdraft on cash withdrawals.
static func withdraw(gs, amount: int, fee: int = 0) -> bool:
	note = ""
	if amount <= 0:
		return false
	if amount > atm_left(gs):
		note = "ATM LIMIT, €%d left today." % atm_left(gs)
		return false
	if gs.bank < amount + fee:
		note = "Not enough on the bank."
		return false
	gs.bank -= amount + fee
	gs.cash += amount
	gs.daily_atm += amount
	return true


## ATM deposit: cash → bank (no limit).
static func deposit(gs, amount: int) -> bool:
	note = ""
	if amount <= 0 or gs.cash < amount:
		note = "Not enough cash."
		return false
	gs.cash -= amount
	gs.bank += amount
	return true


static func eligible(gs, id: String) -> bool:
	match id:
		"basic":
			return true
		"plus":
			return gs.reputation >= 30 and int(gs.stats.get("rich_nights", 0)) >= 3
		"gold":
			return gs.reputation >= 80 and int(gs.stats.get("credit", 40)) >= 60
		"black":
			return int(gs.stats.get("studio_tier", 1)) >= 3
	return false


static func best_card(gs) -> String:
	var best := "basic"
	for id in ORDER:
		if eligible(gs, id):
			best = id
	return best


## Called from GameState.sleep(): new daily limits, overdraft interest, card upgrade.
## Returns a line for the morning mail when something changed, else "".
static func morning(gs) -> String:
	gs.daily_pin = 0
	gs.daily_atm = 0
	var interest := 0
	if gs.bank < 0:
		interest = maxi(int(ceil(-gs.bank * OVERDRAFT_RATE)), 1)
		gs.bank -= interest
	if gs.bank >= 1000:
		gs.stats.rich_nights = int(gs.stats.get("rich_nights", 0)) + 1
	else:
		gs.stats.rich_nights = 0
	var line := ""
	var best := best_card(gs)
	if ORDER.find(best) > ORDER.find(gs.card):
		gs.card = best
		line = "Your %s card has arrived: pin €%d a day, ATM €%d." % [spec(gs).name, spec(gs).pin, spec(gs).atm]
	if interest > 0:
		line = (line + " " if line != "" else "") + "Overdraft interest: €%d." % interest
	return line
