class_name WeaponData
extends RefCounted
## Statystyki broni wzorowane na CS:GO.
## Odległości w CS liczone są w jednostkach (1 jednostka = 2,54 cm), tutaj przeliczamy je na metry.

const UNIT := 0.0254

const SLOT_PRIMARY := 1
const SLOT_SECONDARY := 2
const SLOT_KNIFE := 3

enum Hit { HEAD, CHEST, STOMACH, LEGS }
const HIT_MULT := [4.0, 1.0, 1.25, 0.75]

## Kolejność używana do przesyłania broni przez sieć jako liczby.
const ORDER := ["knife", "p2000", "ak47"]

const WEAPONS := {
	"ak47": {
		"name": "AK-47", "slot": 1, "type": "rifle",
		"damage": 36, "armor_pen": 0.775, "range_mod": 0.98, "range": 8192.0,
		"cycle": 0.1, "auto": true, "mag": 30, "reserve": 90,
		"reload": 2.43, "draw": 1.0, "speed": 215.0,
		"price": 2700, "kill_reward": 300,
		"inacc_stand": 0.18, "inacc_crouch": 0.12, "inacc_move": 7.0, "inacc_air": 14.0,
		"inacc_shot": 0.32, "inacc_shot_max": 3.2, "inacc_recover": 7.0,
		"pattern": "ak47", "recoil_scale": 1.3, "view_kick": 1.0, "tracer_every": 3,
		"sound": "ak47_shot",
	},
	"p2000": {
		"name": "P2000", "slot": 2, "type": "pistol",
		"damage": 35, "armor_pen": 0.505, "range_mod": 0.91, "range": 4096.0,
		"cycle": 0.17, "auto": false, "mag": 13, "reserve": 52,
		"reload": 2.2, "draw": 0.8, "speed": 240.0,
		"price": 200, "kill_reward": 300,
		"inacc_stand": 0.28, "inacc_crouch": 0.22, "inacc_move": 2.6, "inacc_air": 7.0,
		"inacc_shot": 0.75, "inacc_shot_max": 3.5, "inacc_recover": 5.5,
		"pattern": "pistol", "recoil_scale": 1.0, "view_kick": 0.8, "tracer_every": 1,
		"sound": "p2000_shot",
	},
	"knife": {
		"name": "Karambit", "slot": 3, "type": "knife",
		"armor_pen": 0.85, "speed": 250.0, "draw": 0.6,
		"slash_damage": 40, "slash_damage_next": 25, "slash_back": 90,
		"stab_damage": 65, "stab_back": 180,
		"slash_range": 1.3, "stab_range": 0.95,
		"slash_cycle": 0.4, "slash_cycle_miss": 0.5, "stab_cycle": 1.0,
		"mag": 0, "reserve": 0,
	},
}

## Skumulowane przesunięcie celownika (w stopniach) dla kolejnych pocisków serii.
## x > 0 = w prawo, y > 0 = w górę. Wzór przypomina serię AK-47 z CS:GO.
const PATTERNS := {
	"ak47": [
		Vector2(0, 0), Vector2(0, 0.45), Vector2(0.03, 1.1), Vector2(-0.02, 1.9), Vector2(0.03, 2.75),
		Vector2(-0.07, 3.55), Vector2(0.03, 4.25), Vector2(0.23, 4.8), Vector2(-0.07, 5.2), Vector2(-0.67, 5.4),
		Vector2(-1.37, 5.5), Vector2(-1.97, 5.55), Vector2(-2.27, 5.55), Vector2(-1.87, 5.6), Vector2(-1.17, 5.55),
		Vector2(-0.37, 5.55), Vector2(0.33, 5.6), Vector2(0.83, 5.6), Vector2(1.03, 5.65), Vector2(0.63, 5.7),
		Vector2(0.03, 5.7), Vector2(-0.47, 5.75), Vector2(-0.67, 5.75), Vector2(-0.37, 5.75), Vector2(0.23, 5.75),
		Vector2(0.73, 5.8), Vector2(0.83, 5.8), Vector2(0.43, 5.8), Vector2(-0.07, 5.8), Vector2(-0.57, 5.8),
	],
	"pistol": [
		Vector2(0, 0), Vector2(0.05, 1.0), Vector2(-0.1, 1.9), Vector2(0.15, 2.6), Vector2(-0.1, 3.2),
		Vector2(0.2, 3.6), Vector2(-0.2, 3.9), Vector2(0.1, 4.1), Vector2(-0.1, 4.2), Vector2(0.1, 4.3),
		Vector2(0, 4.35), Vector2(-0.1, 4.4), Vector2(0.1, 4.4),
	],
}


static func get_weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, WEAPONS["knife"])


static func index_of(id: String) -> int:
	return maxi(ORDER.find(id), 0)


static func id_at(index: int) -> String:
	if index < 0 or index >= ORDER.size():
		return "knife"
	return ORDER[index]


static func speed_ms(id: String) -> float:
	return float(get_weapon(id)["speed"]) * UNIT


## Przesunięcie odrzutu dla (ułamkowego) numeru pocisku w serii.
static func punch_at(id: String, index: float) -> Vector2:
	var w := get_weapon(id)
	if not w.has("pattern"):
		return Vector2.ZERO
	var p: Array = PATTERNS[w["pattern"]]
	if index <= 0.0:
		return Vector2.ZERO
	var i0 := mini(int(index), p.size() - 1)
	var i1 := mini(i0 + 1, p.size() - 1)
	var f := index - floorf(index)
	var v: Vector2 = (p[i0] as Vector2).lerp(p[i1], f)
	return v * float(w["recoil_scale"])


## Obrażenia jak w CS:GO: spadek z odległością, mnożnik trafienia, pancerz i hełm.
static func compute_damage(id: String, hitgroup: int, distance_m: float, armor: int, helmet: bool,
		attack: int = 0, backstab: bool = false, consecutive: bool = false) -> Dictionary:
	var w := get_weapon(id)
	var dmg := 0.0
	if w["type"] == "knife":
		if attack == 1:
			dmg = w["stab_back"] if backstab else w["stab_damage"]
		else:
			if backstab:
				dmg = w["slash_back"]
			else:
				dmg = w["slash_damage_next"] if consecutive else w["slash_damage"]
	else:
		var units := distance_m / UNIT
		dmg = float(w["damage"]) * pow(float(w["range_mod"]), units / 500.0)
		dmg *= HIT_MULT[clampi(hitgroup, 0, 3)]
	var armored := armor > 0 and (hitgroup == Hit.CHEST or hitgroup == Hit.STOMACH or (hitgroup == Hit.HEAD and helmet))
	var hp_dmg := dmg
	var armor_dmg := 0.0
	if armored:
		hp_dmg = dmg * float(w["armor_pen"])
		armor_dmg = (dmg - hp_dmg) * 0.5
		if armor_dmg > armor:
			armor_dmg = armor
			hp_dmg = dmg - armor_dmg * 2.0
	return {"hp": int(hp_dmg), "armor": int(armor_dmg)}
