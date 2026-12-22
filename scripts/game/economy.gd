class_name Economy
extends RefCounted
## Pieniądze i sklep jak w CS:GO: $800 na start, nagrody za wygraną rundę, za zabójstwo
## i rosnący bonus za kolejne przegrane. Kupować można na początku rundy w strefie odrodzenia.

const START_MONEY := 800
const MAX_MONEY := 16000
const WIN_REWARD := 3250
const LOSS_BASE := 1400
const LOSS_STEP := 500
## Po 5 przegranych z rzędu bonus przestaje rosnąć (1400 + 4 × 500 = 3400).
const LOSS_MAX_STREAK := 5
## Ile sekund po starcie rundy można jeszcze kupować (plus cały czas przed startem).
const BUY_TIME := 15.0
## Promień strefy zakupów wokół miejsca odrodzenia (m).
const BUY_RADIUS := 8.0

## Sklep: kategorie i przedmioty (bronie z WeaponData oraz wyposażenie).
const CATALOG := [
	{"title": "PISTOLETY", "items": ["glock", "p2000", "deagle"]},
	{"title": "KARABINY", "items": ["ak47", "m4a4", "awp"]},
	{"title": "GRANATY", "items": ["he", "flash", "smoke"]},
	{"title": "WYPOSAŻENIE", "items": ["vest", "vesthelm"]},
]

const EQUIPMENT := {
	"vest": {"name": "Kamizelka", "desc": "100 pancerza na tułów"},
	"vesthelm": {"name": "Kamizelka + hełm", "desc": "chroni też głowę"},
}


static func loss_bonus(streak: int) -> int:
	return LOSS_BASE + LOSS_STEP * clampi(streak - 1, 0, LOSS_MAX_STREAK - 1)


static func kill_reward(weapon_id: String) -> int:
	return int(WeaponData.get_weapon(weapon_id).get("kill_reward", 300))


static func item_name(id: String) -> String:
	if EQUIPMENT.has(id):
		return EQUIPMENT[id]["name"]
	return WeaponData.get_weapon(id)["name"]


static func item_desc(id: String) -> String:
	if EQUIPMENT.has(id):
		return EQUIPMENT[id]["desc"]
	return str(WeaponData.get_weapon(id).get("desc", ""))


## Cena dla danego gracza (hełm dokupiony do pełnej kamizelki kosztuje mniej, jak w CS).
static func price_for(p: Node, id: String) -> int:
	if id == "vest":
		return 650
	if id == "vesthelm":
		if int(p.armor) >= 100 and not bool(p.helmet):
			return 350
		if bool(p.helmet) and int(p.armor) < 100:
			return 650
		return 1000
	return int(WeaponData.get_weapon(id).get("price", 0))


## Zwraca "" gdy gracz może kupić przedmiot, w przeciwnym razie powód (do pokazania w sklepie).
static func check_item(p: Node, id: String, money: int) -> String:
	if id == "vest":
		if int(p.armor) >= 100:
			return "Masz już kamizelkę"
	elif id == "vesthelm":
		if int(p.armor) >= 100 and bool(p.helmet):
			return "Masz już kamizelkę i hełm"
	elif WeaponData.has_weapon(id):
		var w := WeaponData.get_weapon(id)
		var team := int(w.get("team", -1))
		if team >= 0 and team != int(p.team):
			return "Tylko dla %s" % ("antyterrorystów" if team == WeaponData.TEAM_CT else "terrorystów")
		if w["type"] == "grenade":
			if int(p.nades.get(id, 0)) >= int(w["max"]):
				return "Masz już maksymalną liczbę"
		elif w["type"] == "knife":
			return "Nie na sprzedaż"
		elif str(p.inventory.get(int(w["slot"]), "")) == id:
			return "Masz już tę broń"
	else:
		return "Nieznany przedmiot"
	if price_for(p, id) > money:
		return "Za mało pieniędzy"
	return ""


## Czy przedmiot w ogóle jest dostępny dla drużyny gracza (sklep ukrywa bronie drugiej strony).
static func available_for_team(id: String, team: int) -> bool:
	if not WeaponData.has_weapon(id):
		return true
	var t := int(WeaponData.get_weapon(id).get("team", -1))
	return t < 0 or t == team
