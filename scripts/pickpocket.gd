class_name Pickpocket
extends RefCounted
## Zakkenroller Pietje: hangs around Centraal and Marktplein at night and goes for your cash once you carry too much.
## Visible approach, a quick grab (30% of your cash, max €300), then he runs. Catch him and you get it back.
## Cash in the kluis and money in the bank are safe.

const MIN_CASH := 300
const SHARE := 0.3
const MAX_TAKE := 300
const PER_NIGHT := 2
const AREAS := ["centraal", "markt"]
const DATA := {"id": "pietje", "name": "Pietje", "model": "worker_male", "accessory": "", "voice_hz": 120.0,
	"recolor": {"Worker_Vest": Color("1b1b22"), "Worker_Yellow": Color("1b1b22")}, "interact": "pickpocket",
	"face": {"style": "m", "base": "annoyed"},
	"fit": [{"piece": "puffer", "color": Color("22222b")}, {"piece": "boots", "color": Color("141418"), "sole": Color("0a0a0c")}]}


static func wants(gs: GameState, area: String) -> bool:
	return area in AREAS and gs.cash > MIN_CASH and int(gs.night.get("pietje", 0)) < PER_NIGHT


## What he lifts from you right now.
static func take(gs: GameState) -> int:
	var t := mini(int(gs.cash * SHARE), MAX_TAKE)
	gs.cash -= t
	gs.night.pietje = int(gs.night.get("pietje", 0)) + 1
	gs.changed.emit()
	return t


static func recover(gs: GameState, amount: int) -> void:
	gs.cash += amount
	gs.changed.emit()
