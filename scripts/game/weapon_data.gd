class_name WeaponData
extends RefCounted
## Statystyki broni wzorowane na CS:GO.
## Odległości w CS liczone są w jednostkach (1 jednostka = 2,54 cm), tutaj przeliczamy je na metry.

const UNIT := 0.0254

const SLOT_PRIMARY := 1
const SLOT_SECONDARY := 2
const SLOT_KNIFE := 3
const SLOT_NADE := 4

## Drużyny: 0 = antyterroryści (CT), 1 = terroryści (TT), -1 = broń dla obu.
const TEAM_CT := 0
const TEAM_T := 1

enum Hit { HEAD, CHEST, STOMACH, LEGS }
const HIT_MULT := [4.0, 1.0, 1.25, 0.75]

## Kolejność używana do przesyłania broni przez sieć jako liczby.
const ORDER := ["knife", "p2000", "ak47", "glock", "deagle", "m4a4", "awp", "he", "flash", "smoke"]
const NADES := ["he", "flash", "smoke"]

const WEAPONS := {
	"ak47": {
		"name": "AK-47", "slot": 1, "type": "rifle", "team": 1,
		"damage": 36, "armor_pen": 0.775, "range_mod": 0.98, "range": 8192.0,
		"cycle": 0.1, "auto": true, "mag": 30, "reserve": 90,
		"reload": 2.43, "draw": 1.0, "speed": 215.0,
		"price": 2700, "kill_reward": 300,
		"inacc_stand": 0.18, "inacc_crouch": 0.12, "inacc_move": 7.0, "inacc_air": 14.0,
		"inacc_shot": 0.32, "inacc_shot_max": 3.2, "inacc_recover": 7.0,
		"pattern": "ak47", "recoil_scale": 1.3, "view_kick": 1.0, "tracer_every": 3,
		"sound": "ak47_shot", "desc": "1 strzał w głowę zabija nawet w hełmie",
	},
	"m4a4": {
		"name": "M4A4", "slot": 1, "type": "rifle", "team": 0,
		"damage": 33, "armor_pen": 0.7, "range_mod": 0.97, "range": 8192.0,
		"cycle": 0.09, "auto": true, "mag": 30, "reserve": 90,
		"reload": 3.07, "draw": 1.0, "speed": 225.0,
		"price": 3100, "kill_reward": 300,
		"inacc_stand": 0.15, "inacc_crouch": 0.1, "inacc_move": 6.2, "inacc_air": 13.0,
		"inacc_shot": 0.27, "inacc_shot_max": 2.9, "inacc_recover": 7.5,
		"pattern": "m4a4", "recoil_scale": 1.15, "view_kick": 0.85, "tracer_every": 3,
		"sound": "m4a4_shot", "desc": "szybszy i łatwiejszy w serii niż AK",
	},
	"awp": {
		"name": "AWP", "slot": 1, "type": "sniper", "team": -1,
		"damage": 115, "armor_pen": 0.975, "range_mod": 0.99, "range": 8192.0,
		"cycle": 1.46, "auto": false, "mag": 5, "reserve": 30,
		"reload": 3.67, "draw": 1.1, "speed": 200.0, "speed_scoped": 100.0,
		"price": 4750, "kill_reward": 100,
		"inacc_stand": 4.5, "inacc_crouch": 3.6, "inacc_move": 14.0, "inacc_air": 22.0,
		"inacc_scoped": 0.0, "inacc_scoped_move": 9.0,
		"inacc_shot": 0.0, "inacc_shot_max": 0.0, "inacc_recover": 5.0,
		"pattern": "awp", "recoil_scale": 1.0, "view_kick": 2.2, "tracer_every": 1,
		"sound": "awp_shot", "desc": "luneta pod prawym przyciskiem, zabija w tułów",
		# Pionowe pole widzenia przy kolejnych stopniach przybliżenia (jak fov 40 i 10 w CS).
		"zoom_fov": [30.5, 7.5], "zoom_sens": [0.444, 0.111],
	},
	"glock": {
		"name": "Glock-18", "slot": 2, "type": "pistol", "team": 1,
		"damage": 30, "armor_pen": 0.47, "range_mod": 0.85, "range": 4096.0,
		"cycle": 0.15, "auto": false, "mag": 20, "reserve": 120,
		"reload": 2.27, "draw": 0.8, "speed": 240.0,
		"price": 200, "kill_reward": 300,
		"inacc_stand": 0.34, "inacc_crouch": 0.27, "inacc_move": 2.4, "inacc_air": 7.0,
		"inacc_shot": 0.7, "inacc_shot_max": 3.6, "inacc_recover": 5.5,
		"pattern": "pistol", "recoil_scale": 0.85, "view_kick": 0.7, "tracer_every": 1,
		"sound": "glock_shot", "desc": "prawy przycisk: seria 3 strzałów", "burst": true,
	},
	"p2000": {
		"name": "P2000", "slot": 2, "type": "pistol", "team": 0,
		"damage": 35, "armor_pen": 0.505, "range_mod": 0.91, "range": 4096.0,
		"cycle": 0.17, "auto": false, "mag": 13, "reserve": 52,
		"reload": 2.2, "draw": 0.8, "speed": 240.0,
		"price": 200, "kill_reward": 300,
		"inacc_stand": 0.28, "inacc_crouch": 0.22, "inacc_move": 2.6, "inacc_air": 7.0,
		"inacc_shot": 0.75, "inacc_shot_max": 3.5, "inacc_recover": 5.5,
		"pattern": "pistol", "recoil_scale": 1.0, "view_kick": 0.8, "tracer_every": 1,
		"sound": "p2000_shot", "desc": "celny pistolet antyterrorystów",
	},
	"deagle": {
		"name": "Desert Eagle", "slot": 2, "type": "pistol", "team": -1,
		"damage": 63, "armor_pen": 0.932, "range_mod": 0.81, "range": 4096.0,
		"cycle": 0.225, "auto": false, "mag": 7, "reserve": 35,
		"reload": 2.2, "draw": 0.9, "speed": 230.0,
		"price": 700, "kill_reward": 300,
		"inacc_stand": 0.32, "inacc_crouch": 0.22, "inacc_move": 6.0, "inacc_air": 10.0,
		"inacc_shot": 2.6, "inacc_shot_max": 6.0, "inacc_recover": 3.6,
		"pattern": "deagle", "recoil_scale": 1.0, "view_kick": 1.7, "tracer_every": 1,
		"sound": "deagle_shot", "desc": "strzał w głowę zabija z bliska",
	},
	"knife": {
		"name": "Karambit", "slot": 3, "type": "knife", "team": -1,
		"armor_pen": 0.85, "speed": 250.0, "draw": 0.6,
		"slash_damage": 40, "slash_damage_next": 25, "slash_back": 90,
		"stab_damage": 65, "stab_back": 180,
		"slash_range": 1.3, "stab_range": 0.95,
		"slash_cycle": 0.4, "slash_cycle_miss": 0.5, "stab_cycle": 1.0,
		"mag": 0, "reserve": 0, "kill_reward": 1500,
	},
	"he": {
		"name": "Granat HE", "slot": 4, "type": "grenade", "team": -1,
		"price": 300, "max": 1, "speed": 245.0, "draw": 0.6, "fuse": 1.6,
		"damage": 98, "armor_pen": 0.575, "radius": 8.7, "kill_reward": 300,
		"mag": 0, "reserve": 0, "desc": "wybuch do 98 obrażeń",
	},
	"flash": {
		"name": "Granat błyskowy", "slot": 4, "type": "grenade", "team": -1,
		"price": 200, "max": 2, "speed": 245.0, "draw": 0.6, "fuse": 1.6,
		"armor_pen": 1.0, "kill_reward": 300,
		"mag": 0, "reserve": 0, "desc": "oślepia każdego, kto patrzy",
	},
	"smoke": {
		"name": "Granat dymny", "slot": 4, "type": "grenade", "team": -1,
		"price": 300, "max": 1, "speed": 245.0, "draw": 0.6, "fuse": 0.0,
		"armor_pen": 1.0, "kill_reward": 300,
		"mag": 0, "reserve": 0, "desc": "zasłona dymna na 18 sekund",
	},
}

## Skumulowane przesunięcie celownika (w stopniach) dla kolejnych pocisków serii.
## x > 0 = w prawo, y > 0 = w górę. Wzory przypominają serie z CS:GO.
const PATTERNS := {
	"ak47": [
		Vector2(0, 0), Vector2(0, 0.45), Vector2(0.03, 1.1), Vector2(-0.02, 1.9), Vector2(0.03, 2.75),
		Vector2(-0.07, 3.55), Vector2(0.03, 4.25), Vector2(0.23, 4.8), Vector2(-0.07, 5.2), Vector2(-0.67, 5.4),
		Vector2(-1.37, 5.5), Vector2(-1.97, 5.55), Vector2(-2.27, 5.55), Vector2(-1.87, 5.6), Vector2(-1.17, 5.55),
		Vector2(-0.37, 5.55), Vector2(0.33, 5.6), Vector2(0.83, 5.6), Vector2(1.03, 5.65), Vector2(0.63, 5.7),
		Vector2(0.03, 5.7), Vector2(-0.47, 5.75), Vector2(-0.67, 5.75), Vector2(-0.37, 5.75), Vector2(0.23, 5.75),
		Vector2(0.73, 5.8), Vector2(0.83, 5.8), Vector2(0.43, 5.8), Vector2(-0.07, 5.8), Vector2(-0.57, 5.8),
	],
	"m4a4": [
		Vector2(0, 0), Vector2(0, 0.4), Vector2(0.0, 0.95), Vector2(0.05, 1.6), Vector2(-0.05, 2.3),
		Vector2(0.05, 2.95), Vector2(0.1, 3.5), Vector2(0.3, 3.9), Vector2(0.65, 4.2), Vector2(1.05, 4.4),
		Vector2(1.35, 4.55), Vector2(1.5, 4.65), Vector2(1.35, 4.75), Vector2(0.95, 4.8), Vector2(0.4, 4.85),
		Vector2(-0.2, 4.9), Vector2(-0.75, 4.95), Vector2(-1.15, 5.0), Vector2(-1.35, 5.05), Vector2(-1.25, 5.1),
		Vector2(-0.95, 5.1), Vector2(-0.55, 5.15), Vector2(-0.15, 5.15), Vector2(0.25, 5.2), Vector2(0.55, 5.2),
		Vector2(0.7, 5.2), Vector2(0.6, 5.25), Vector2(0.3, 5.25), Vector2(0.0, 5.25), Vector2(-0.25, 5.3),
	],
	"pistol": [
		Vector2(0, 0), Vector2(0.05, 1.0), Vector2(-0.1, 1.9), Vector2(0.15, 2.6), Vector2(-0.1, 3.2),
		Vector2(0.2, 3.6), Vector2(-0.2, 3.9), Vector2(0.1, 4.1), Vector2(-0.1, 4.2), Vector2(0.1, 4.3),
		Vector2(0, 4.35), Vector2(-0.1, 4.4), Vector2(0.1, 4.4),
	],
	"deagle": [
		Vector2(0, 0), Vector2(0.1, 2.8), Vector2(-0.25, 5.0), Vector2(0.3, 6.6), Vector2(-0.1, 7.8),
		Vector2(0.25, 8.6), Vector2(-0.15, 9.2),
	],
	"awp": [Vector2(0, 0), Vector2(0.0, 2.4)],
}


static func get_weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, WEAPONS["knife"])


static func has_weapon(id: String) -> bool:
	return WEAPONS.has(id)


static func is_nade(id: String) -> bool:
	return id in NADES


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


## Pancerz: część obrażeń przejmuje kamizelka (i hełm przy trafieniu w głowę).
static func _apply_armor(dmg: float, pen: float, armored: bool, armor: int) -> Dictionary:
	var hp_dmg := dmg
	var armor_dmg := 0.0
	if armored:
		hp_dmg = dmg * pen
		armor_dmg = (dmg - hp_dmg) * 0.5
		if armor_dmg > armor:
			armor_dmg = armor
			hp_dmg = dmg - armor_dmg * 2.0
	return {"hp": int(hp_dmg), "armor": int(armor_dmg)}


## Obrażenia jak w CS:GO: spadek z odległością, mnożnik trafienia, pancerz i hełm.
## pen_mult – osłabienie pocisku po przebiciu ściany (1 = bez przebicia).
static func compute_damage(id: String, hitgroup: int, distance_m: float, armor: int, helmet: bool,
		attack: int = 0, backstab: bool = false, consecutive: bool = false, pen_mult := 1.0) -> Dictionary:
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
	elif w.has("damage"):
		var units := distance_m / UNIT
		dmg = float(w["damage"]) * pow(float(w["range_mod"]), units / 500.0)
		dmg *= HIT_MULT[clampi(hitgroup, 0, 3)]
		dmg *= clampf(pen_mult, 0.0, 1.0)
	var armored := armor > 0 and (hitgroup == Hit.CHEST or hitgroup == Hit.STOMACH or (hitgroup == Hit.HEAD and helmet))
	return _apply_armor(dmg, float(w["armor_pen"]), armored, armor)


## Granat HE: obrażenia maleją z odległością (krzywa Gaussa jak w CS:GO), pancerz chroni tułów.
static func he_damage(distance_m: float, armor: int) -> Dictionary:
	var w: Dictionary = WEAPONS["he"]
	var radius := float(w["radius"])
	if distance_m >= radius:
		return {"hp": 0, "armor": 0}
	var sigma := radius / 3.0
	var dmg := float(w["damage"]) * exp(-(distance_m * distance_m) / (2.0 * sigma * sigma))
	return _apply_armor(dmg, float(w["armor_pen"]), armor > 0, armor)
