class_name Game
extends Node3D
## Mecz 1 na 1. Host (serwer) decyduje o rundach, życiu, pieniądzach i wynikach,
## a obaj gracze dostają te same zdarzenia przez sieć.

enum State { WAITING, FREEZE, LIVE, ROUND_END, MATCH_END }

var rounds_to_win := 8
var freeze_time := 6.0
var round_time := 105.0
var round_end_time := 4.5
var match_end_time := 12.0

var practice := false
var autotest := false
var ui_blocking := false
## Sklep otwarty (można chodzić, ale nie strzelać ani rozglądać się).
var buy_open := false

var state: int = State.WAITING
var time_left := 0.0
var round_number := 0
var scores := {}
var stats := {}
var money := {}
var players := {}
var local_player: Player = null

var map: GameMap
var effects: Effects
var grenades: GrenadeSystem
var hud: Hud
var buy_menu: BuyMenu
var pause_menu: PauseMenu
var players_root: Node3D

var _spawn_seq := 0
var _round_damage := {}
var _match_count := 0
var _loss_streak := {}
var _start_team := {}
var _buy_until := 0.0
var _nade_seq := 0
var _round_over := false
## Bronie leżące na ziemi: id -> {id, weapon, mag, reserve, pos, node, by}.
var drops := {}
var _drop_seq := 0
var _drops_root: Node3D


func _ready() -> void:
	# Mapę wybiera host; klient dostaje jej nazwę razem z graczami (_rpc_spawn_players).
	map = GameMap.new(Net.map_id if multiplayer.is_server() else "dust")
	add_child(map)
	effects = Effects.new()
	add_child(effects)
	grenades = GrenadeSystem.new()
	grenades.game = self
	add_child(grenades)
	players_root = Node3D.new()
	players_root.name = "Players"
	add_child(players_root)
	_drops_root = Node3D.new()
	_drops_root.name = "Drops"
	add_child(_drops_root)
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	buy_menu = BuyMenu.new()
	buy_menu.game = self
	add_child(buy_menu)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.resume_requested.connect(_close_pause)
	pause_menu.leave_requested.connect(_leave)

	if autotest:
		rounds_to_win = 3
		freeze_time = 0.6
		round_end_time = 1.0
		match_end_time = 1.0
		round_time = 40.0

	if multiplayer.is_server():
		if practice:
			_setup_players([
				{"id": 1, "team": 0, "name": Net.player_names.get(1, "Gracz"), "bot": false},
				{"id": 2, "team": 1, "name": "Bot", "bot": true},
			])
		else:
			Net.opponent_ready.connect(_on_opponent_ready)
			hud.show_center("Czekam na przeciwnika...", "", 30.0)
	else:
		hud.show_center("Łączenie...", "", 30.0)
		Net.send_hello()
	_capture_mouse()


func _capture_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_opponent_ready(peer_id: int) -> void:
	if players.size() >= 2:
		return
	_setup_players([
		{"id": 1, "team": 0, "name": Net.player_names.get(1, "Host"), "bot": false},
		{"id": peer_id, "team": 1, "name": Net.player_names.get(peer_id, "Gracz"), "bot": false},
	])


func _setup_players(list: Array) -> void:
	for e in list:
		_start_team[int(e["id"])] = int(e["team"])
	_rpc_spawn_players.rpc(list, map.map_id)
	_start_match()


# --- Sterowanie (ESC, B, kliknięcie) ------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if buy_open:
			close_buy_menu()
		elif pause_menu.visible:
			_close_pause()
		else:
			ui_blocking = true
			pause_menu.open()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("buy_menu") and not ui_blocking:
		if buy_open:
			close_buy_menu()
		else:
			open_buy_menu()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and not ui_blocking and not buy_open:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_capture_mouse()


func _close_pause() -> void:
	ui_blocking = false
	pause_menu.close()


func open_buy_menu() -> void:
	if local_player == null:
		return
	var why := buy_block_reason(local_player)
	if why != "":
		hud.show_notice(why)
		return
	buy_open = true
	buy_menu.open()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_buy_menu() -> void:
	if not buy_open:
		return
	buy_open = false
	buy_menu.close()
	if not ui_blocking:
		_capture_mouse()


func _leave() -> void:
	var main := get_parent()
	if main and main.has_method("leave_game"):
		main.leave_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not ui_blocking and DisplayServer.get_name() != "headless":
		close_buy_menu()
		ui_blocking = true
		pause_menu.open()


# --- Pomocnicze ------------------------------------------------------------------

func can_move() -> bool:
	return state != State.FREEZE and state != State.WAITING


func get_opponent(of_id: int) -> Player:
	for id in players:
		if id != of_id:
			return players[id]
	return null


func _name_of(id: int) -> String:
	if players.has(id):
		return (players[id] as Player).display_name
	return "?"


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func get_money(id: int) -> int:
	return int(money.get(id, 0))


## Ile sekund zostało na zakupy (0 = już nie można).
func buy_time_left() -> float:
	if state == State.FREEZE:
		return maxf(time_left, 0.0) + Economy.BUY_TIME
	if state == State.LIVE:
		return maxf(_buy_until - _now(), 0.0)
	return 0.0


func in_buy_zone(p: Player) -> bool:
	var d := p.global_position - p.spawn_point
	d.y = 0.0
	return d.length() <= Economy.BUY_RADIUS


## "" gdy gracz może teraz otworzyć sklep, w przeciwnym razie powód.
func buy_block_reason(p: Player) -> String:
	if state == State.WAITING or state == State.MATCH_END:
		return "Mecz jeszcze się nie zaczął"
	if not p.alive:
		return "Nie żyjesz – kupisz w następnej rundzie"
	if buy_time_left() <= 0.0:
		return "Czas na zakupy minął"
	if not in_buy_zone(p):
		return "Kupować można tylko przy swoim odrodzeniu"
	return ""


# --- Serwer: przebieg meczu ---------------------------------------------------------

func _start_match() -> void:
	_match_count += 1
	round_number = 0
	scores.clear()
	stats.clear()
	money.clear()
	_loss_streak.clear()
	for id in players:
		scores[id] = 0
		money[id] = Economy.START_MONEY
		_loss_streak[id] = 0
		stats[id] = {"kills": 0, "deaths": 0, "hs": 0, "damage": 0, "rounds": 0}
	print("[GAME] start meczu %d" % _match_count)
	_start_round(true)


## Połowa meczu: po tylu rundach gracze zamieniają się stronami (jak w CS).
func half_rounds() -> int:
	return rounds_to_win - 1


func _start_round(new_match := false) -> void:
	round_number += 1
	_spawn_seq += 1
	_round_over = false
	var halftime := round_number == half_rounds() + 1 and not new_match
	var teams := {}
	for id in players:
		var p: Player = players[id]
		var t := p.team
		if new_match:
			t = int(_start_team.get(id, p.team))
		elif halftime:
			t = 1 - p.team
		teams[id] = t
	if halftime or new_match:
		for id in players:
			money[id] = Economy.START_MONEY
			_loss_streak[id] = 0
	if Net.free_money and not autotest:
		for id in players:
			money[id] = Economy.MAX_MONEY
	var spawns := {}
	var keep := {}
	for id in players:
		var p: Player = players[id]
		var pick: Array
		var team_now: int = teams[id]
		if autotest:
			pick = map.test_spawns[team_now]
		elif p.is_bot:
			pick = [map.bot_spots[team_now][randi() % map.bot_spots[team_now].size()], map.spawns[team_now][0][1]]
		else:
			var opts: Array = map.spawns[team_now]
			pick = opts[randi() % opts.size()]
		spawns[id] = [pick[0], pick[1]]
		keep[id] = p.alive and not halftime and not new_match and round_number > 1
		stats[id]["rounds"] = int(stats[id]["rounds"]) + 1
	_rpc_start_round.rpc(round_number, _spawn_seq, spawns, keep, teams, halftime, Net.free_money and not autotest)
	_set_state(State.FREEZE, freeze_time)


func _set_state(new_state: int, duration: float) -> void:
	_rpc_state.rpc(new_state, duration, round_number, scores, stats, rounds_to_win, money)


func _process(delta: float) -> void:
	if state != State.WAITING:
		time_left -= delta
	if buy_open and local_player and buy_block_reason(local_player) != "":
		close_buy_menu()
	if not multiplayer.is_server() or players.size() < 2:
		return
	if time_left > 0.0:
		return
	match state:
		State.FREEZE:
			_set_state(State.LIVE, round_time)
			_rpc_live.rpc()
		State.LIVE:
			_end_round(0, "time")
		State.ROUND_END:
			_start_round()
		State.MATCH_END:
			if autotest:
				print("[TEST] OK – mecz zakończony, wynik: ", scores, " statystyki: ", stats, " pieniądze: ", money)
				get_tree().quit(0)
				set_process(false)
				return
			_start_match()


func _end_round(winner_id: int, reason: String) -> void:
	if state != State.LIVE or _round_over:
		return
	_round_over = true
	if winner_id != 0:
		scores[winner_id] = int(scores.get(winner_id, 0)) + 1
	var match_winner := 0
	for id in scores:
		if int(scores[id]) >= rounds_to_win:
			match_winner = id
	# Pieniądze za rundę: wygrana albo bonus za przegraną (rośnie z każdą kolejną porażką).
	for id in players:
		if id == winner_id:
			_loss_streak[id] = maxi(int(_loss_streak.get(id, 0)) - 1, 0)
			_add_money(id, Economy.WIN_REWARD, "za wygraną rundę")
		else:
			_loss_streak[id] = mini(int(_loss_streak.get(id, 0)) + 1, Economy.LOSS_MAX_STREAK)
			_add_money(id, Economy.loss_bonus(int(_loss_streak[id])), "za przegraną rundę" if winner_id != 0 else "za remis")
	print("[GAME] koniec rundy %d: zwycięzca=%d powód=%s wynik=%s pieniądze=%s" % [round_number, winner_id, reason, str(scores), str(money)])
	_rpc_round_end.rpc(winner_id, reason, scores, match_winner)
	if match_winner != 0:
		print("[GAME] KONIEC MECZU: wygrał %s" % _name_of(match_winner))
		_set_state(State.MATCH_END, match_end_time)
	else:
		_set_state(State.ROUND_END, round_end_time)


func _add_money(id: int, amount: int, reason: String) -> void:
	var before := get_money(id)
	money[id] = mini(before + amount, Economy.MAX_MONEY)
	_rpc_money.rpc(id, int(money[id]), int(money[id]) - before, reason)


## Gracz zgłasza trafienie (strzelający sam sprawdza, w co trafił; host liczy obrażenia).
func report_hit(shooter_id: int, target_id: int, hitgroup: int, weapon_id: String, distance: float,
		attack: int, backstab: bool, consecutive := false, pen_mult := 1.0) -> void:
	if multiplayer.is_server():
		_server_hit(shooter_id, target_id, hitgroup, weapon_id, distance, attack, backstab, consecutive, pen_mult)
	else:
		_rpc_hit.rpc_id(1, shooter_id, target_id, hitgroup, weapon_id, distance, attack, backstab, consecutive, pen_mult)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_hit(shooter_id: int, target_id: int, hitgroup: int, weapon_id: String, distance: float,
		attack: int, backstab: bool, consecutive: bool, pen_mult: float) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != shooter_id:
		return
	_server_hit(shooter_id, target_id, hitgroup, weapon_id, distance, attack, backstab, consecutive, pen_mult)


func _server_hit(shooter_id: int, target_id: int, hitgroup: int, weapon_id: String, distance: float,
		attack: int, backstab: bool, consecutive: bool, pen_mult: float) -> void:
	if state != State.LIVE:
		return
	var shooter: Player = players.get(shooter_id)
	var target: Player = players.get(target_id)
	if shooter == null or target == null or shooter == target:
		return
	if not shooter.alive or not target.alive:
		return
	if not WeaponData.has_weapon(weapon_id) or WeaponData.is_nade(weapon_id):
		return
	if weapon_id == "knife" and shooter.global_position.distance_to(target.global_position) > 3.0:
		return
	var res := WeaponData.compute_damage(weapon_id, hitgroup, distance, target.armor, target.helmet, attack, backstab, consecutive, pen_mult)
	var headshot := hitgroup == WeaponData.Hit.HEAD and weapon_id != "knife"
	_apply_damage(shooter_id, target_id, int(res["hp"]), int(res["armor"]), weapon_id, hitgroup, headshot, shooter.global_position)
	_check_round_over()


## Wspólne dla kul, noża i granatów: odejmuje życie, liczy statystyki i nagrody, wysyła zdarzenie.
func _apply_damage(attacker_id: int, target_id: int, hp_dmg: int, armor_dmg: int, weapon_id: String,
		hitgroup: int, headshot: bool, from_pos: Vector3) -> void:
	var target: Player = players.get(target_id)
	if target == null or not target.alive or hp_dmg <= 0:
		return
	var dealt := mini(hp_dmg, target.hp)
	var new_hp := maxi(target.hp - hp_dmg, 0)
	var new_armor := maxi(target.armor - armor_dmg, 0)
	var killed := new_hp <= 0
	var self_dmg := attacker_id == target_id
	if not self_dmg and stats.has(attacker_id):
		stats[attacker_id]["damage"] = int(stats[attacker_id]["damage"]) + dealt
	if killed:
		stats[target_id]["deaths"] = int(stats[target_id]["deaths"]) + 1
		if not self_dmg and stats.has(attacker_id):
			stats[attacker_id]["kills"] = int(stats[attacker_id]["kills"]) + 1
			if headshot:
				stats[attacker_id]["hs"] = int(stats[attacker_id]["hs"]) + 1
	# Najpierw zmiana życia u wszystkich, potem pieniądze za zabójstwo.
	target.hp = new_hp
	_rpc_damage.rpc(target_id, attacker_id, new_hp, new_armor, dealt, hitgroup, weapon_id, killed, headshot, from_pos)
	if killed:
		# Zabity upuszcza najlepszą broń (jak w CS) – zwycięzca może ją podnieść.
		var bs := target.best_slot()
		if bs == WeaponData.SLOT_PRIMARY or bs == WeaponData.SLOT_SECONDARY:
			var wid: String = target.inventory[bs]
			var w := WeaponData.get_weapon(wid)
			var a: Array = target.ammo.get(wid, [int(w["mag"]), int(w["reserve"])]) if target.simulated else [int(w["mag"]), int(w["reserve"])]
			var away := (target.global_position - from_pos)
			away.y = 0.0
			_spawn_drop(wid, int(a[0]), int(a[1]), target.global_position + Vector3(0, 1.1, 0), away.normalized() * 1.5, target_id)
	if killed and not self_dmg and players.has(attacker_id):
		_add_money(attacker_id, Economy.kill_reward(weapon_id), "za zabójstwo (%s)" % WeaponData.get_weapon(weapon_id)["name"])


func _check_round_over() -> void:
	if state != State.LIVE or _round_over:
		return
	var alive_ids := []
	for id in players:
		if (players[id] as Player).hp > 0 and (players[id] as Player).alive:
			alive_ids.append(id)
	if alive_ids.size() == players.size():
		return
	if alive_ids.is_empty():
		_end_round(0, "both")
	else:
		_end_round(alive_ids[0], "kill")


# --- Sklep ------------------------------------------------------------------------

## Kupno przedmiotu przez gracza (lub bota na hoście).
func request_buy(buyer_id: int, item: String) -> void:
	if multiplayer.is_server():
		_server_buy(buyer_id, item)
	else:
		_rpc_buy.rpc_id(1, item)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_buy(item: String) -> void:
	if not multiplayer.is_server():
		return
	_server_buy(multiplayer.get_remote_sender_id(), item)


func _server_buy(id: int, item: String) -> void:
	var p: Player = players.get(id)
	if p == null:
		return
	var why := buy_block_reason(p)
	if why == "":
		why = Economy.check_item(p, item, get_money(id))
	if why != "":
		print("[BUY] odmowa: gracz %d, %s – %s" % [id, item, why])
		if p == local_player:
			hud.show_notice(why)
		elif not p.is_bot:
			_rpc_buy_failed.rpc_id(id, why)
		return
	money[id] = get_money(id) - Economy.price_for(p, item)
	_rpc_bought.rpc(id, item, int(money[id]))


@rpc("authority", "call_remote", "reliable")
func _rpc_buy_failed(reason: String) -> void:
	hud.show_notice(reason)


@rpc("authority", "call_local", "reliable")
func _rpc_bought(id: int, item: String, new_money: int) -> void:
	money[id] = new_money
	var p: Player = players.get(id)
	if p == null:
		return
	p.give_item(item)
	if p == local_player:
		Sfx.play_2d("buy", -8.0)
		buy_menu.refresh()


@rpc("authority", "call_local", "reliable")
func _rpc_money(id: int, new_money: int, change: int, reason: String) -> void:
	money[id] = new_money
	if local_player and id == local_player.peer_id and change != 0:
		hud.on_money(change, reason)


# --- Bronie na ziemi ---------------------------------------------------------------

## Najbliższa leżąca broń w zasięgu ręki (pusty słownik, gdy nic nie leży blisko).
func drop_near(pos: Vector3) -> Dictionary:
	var best := {}
	var best_d := 1.3
	for id in drops:
		var d: Dictionary = drops[id]
		var dp: Vector3 = d["pos"]
		var dist := Vector2(dp.x - pos.x, dp.z - pos.z).length()
		if dist < best_d and absf(dp.y - pos.y) < 1.3:
			best = d
			best_d = dist
	return best


func request_drop(pid: int, slot: int, mag: int, reserve: int, from: Vector3, dir: Vector3) -> void:
	if multiplayer.is_server():
		_server_drop(pid, slot, mag, reserve, from, dir)
	else:
		_rpc_req_drop.rpc_id(1, slot, mag, reserve, from, dir)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_req_drop(slot: int, mag: int, reserve: int, from: Vector3, dir: Vector3) -> void:
	if multiplayer.is_server():
		_server_drop(multiplayer.get_remote_sender_id(), slot, mag, reserve, from, dir)


func _server_drop(pid: int, slot: int, mag: int, reserve: int, from: Vector3, dir: Vector3) -> void:
	var p: Player = players.get(pid)
	if p == null or not p.alive or state == State.WAITING:
		return
	var wid := str(p.inventory.get(slot, ""))
	if wid == "" or wid == "knife" or WeaponData.is_nade(wid):
		return
	var w := WeaponData.get_weapon(wid)
	_rpc_dropped.rpc(pid, slot)
	_spawn_drop(wid, clampi(mag, 0, int(w["mag"])), clampi(reserve, 0, int(w["reserve"])), from, dir.normalized() * 3.2, pid)


func request_pickup(pid: int, drop_id: int, cur_mag: int, cur_reserve: int) -> void:
	if multiplayer.is_server():
		_server_pickup(pid, drop_id, cur_mag, cur_reserve)
	else:
		_rpc_req_pickup.rpc_id(1, drop_id, cur_mag, cur_reserve)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_req_pickup(drop_id: int, cur_mag: int, cur_reserve: int) -> void:
	if multiplayer.is_server():
		_server_pickup(multiplayer.get_remote_sender_id(), drop_id, cur_mag, cur_reserve)


func _server_pickup(pid: int, drop_id: int, cur_mag: int, cur_reserve: int) -> void:
	var p: Player = players.get(pid)
	if p == null or not p.alive or not drops.has(drop_id):
		return
	var d: Dictionary = drops[drop_id]
	var dp: Vector3 = d["pos"]
	if Vector2(dp.x - p.global_position.x, dp.z - p.global_position.z).length() > 2.3:
		return
	var wid: String = d["weapon"]
	var slot := int(WeaponData.get_weapon(wid)["slot"])
	var old := str(p.inventory.get(slot, ""))
	_rpc_drop_remove.rpc(drop_id)
	if old != "":
		var ow := WeaponData.get_weapon(old)
		_rpc_dropped.rpc(pid, slot)
		_spawn_drop(old, clampi(cur_mag, 0, int(ow["mag"])), clampi(cur_reserve, 0, int(ow["reserve"])),
			p.global_position + Vector3(0, 1.0, 0), -Basis(Vector3.UP, p.yaw).z * 1.2, pid)
	_rpc_picked.rpc(pid, wid, int(d["mag"]), int(d["reserve"]))


func _spawn_drop(wid: String, mag: int, reserve: int, from: Vector3, vel: Vector3, by: int) -> void:
	_drop_seq += 1
	var space := get_world_3d().direct_space_state
	var h := Vector3(vel.x, 0.0, vel.z) * 0.45
	var target := from + h
	var q := PhysicsRayQueryParameters3D.create(from, target, Player.LAYER_WORLD)
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		target = (hit["position"] as Vector3) - h.normalized() * 0.25
	var q2 := PhysicsRayQueryParameters3D.create(target, target + Vector3(0, -6, 0), Player.LAYER_WORLD)
	var floor_hit := space.intersect_ray(q2)
	var land := target + Vector3(0, -1.0, 0)
	if not floor_hit.is_empty():
		land = (floor_hit["position"] as Vector3) + Vector3(0, 0.025, 0)
	_rpc_drop_spawn.rpc(_drop_seq, wid, mag, reserve, from, land, by)


@rpc("authority", "call_local", "reliable")
func _rpc_drop_spawn(id: int, wid: String, mag: int, reserve: int, from: Vector3, land: Vector3, by: int) -> void:
	var node := WeaponModels.build(wid)
	_drops_root.add_child(node)
	var yaw := float(id * 2654435761 % 628) / 100.0
	# Broń leży na boku (prawą stroną do góry), obrócona losowo.
	var lying := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI * 0.5)
	node.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.4), from)
	var tw := node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "global_position", land, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(node, "quaternion", lying.get_rotation_quaternion(), 0.35)
	tw.chain().tween_callback(func(): Sfx.play_3d("nade_bounce", land, -6.0, 5.0, 0.7))
	drops[id] = {"id": id, "weapon": wid, "mag": mag, "reserve": reserve, "pos": land, "node": node, "by": by}


@rpc("authority", "call_local", "reliable")
func _rpc_drop_remove(id: int) -> void:
	if drops.has(id):
		(drops[id]["node"] as Node).queue_free()
		drops.erase(id)


@rpc("authority", "call_local", "reliable")
func _rpc_dropped(pid: int, slot: int) -> void:
	var p: Player = players.get(pid)
	if p:
		p.on_dropped(slot)


@rpc("authority", "call_local", "reliable")
func _rpc_picked(pid: int, wid: String, mag: int, reserve: int) -> void:
	var p: Player = players.get(pid)
	if p:
		p.on_picked(wid, mag, reserve)


func _clear_drops() -> void:
	for id in drops:
		(drops[id]["node"] as Node).queue_free()
	drops.clear()


# --- Granaty ----------------------------------------------------------------------

func throw_grenade(thrower_id: int, kind: String, origin: Vector3, vel: Vector3) -> void:
	_nade_seq += 1
	_rpc_throw.rpc(thrower_id, kind, origin, vel, thrower_id * 10000 + _nade_seq)


@rpc("any_peer", "call_local", "reliable")
func _rpc_throw(thrower_id: int, kind: String, origin: Vector3, vel: Vector3, key: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender != 0 and sender != thrower_id and sender != 1 and sender != multiplayer.get_unique_id():
		return
	if not WeaponData.is_nade(kind):
		return
	var p: Player = players.get(thrower_id)
	if p:
		p.on_nade_used(kind)
		if not p.simulated:
			p.model.play_swing(2)
	grenades.spawn(key, thrower_id, kind, origin, vel)


## Host: granat wybuchł (wywołuje GrenadeSystem po czasie zapalnika albo gdy dym się zatrzyma).
func on_grenade_detonate(key: int, thrower_id: int, kind: String, pos: Vector3) -> void:
	if not multiplayer.is_server():
		return
	_rpc_detonate.rpc(key, thrower_id, kind, pos)
	if kind == "he" and state == State.LIVE:
		for id in players:
			var t: Player = players[id]
			if not t.alive:
				continue
			var d := pos.distance_to(t.global_position + Vector3(0, 0.9, 0))
			if d >= float(WeaponData.WEAPONS["he"]["radius"]) or not grenades.explosion_reaches(pos, t):
				continue
			var res := WeaponData.he_damage(d, t.armor)
			_apply_damage(thrower_id, id, int(res["hp"]), int(res["armor"]), "he", WeaponData.Hit.CHEST, false, pos)
		_check_round_over()
	elif kind == "flash":
		# Boty oślepia host (ludzi – ich własna gra).
		for id in players:
			var t: Player = players[id]
			if t.is_bot:
				t.apply_flash(pos)


@rpc("authority", "call_local", "reliable")
func _rpc_detonate(key: int, thrower_id: int, kind: String, pos: Vector3) -> void:
	grenades.detonate(key, kind, pos)
	if local_player == null:
		return
	if kind == "flash":
		var s := local_player.apply_flash(pos)
		if s > 0.0:
			hud.on_flashed(s)
	elif kind == "he":
		var d := local_player.get_eye_position().distance_to(pos)
		if d < 16.0:
			local_player.add_shake(clampf(1.0 - d / 16.0, 0.0, 1.0) * 0.9)
	var _unused := thrower_id


# --- Zdarzenia wysyłane przez hosta do obu graczy ---------------------------------------

func _set_map(id: String) -> void:
	if map and map.map_id == id:
		return
	var old := map
	remove_child(old)
	old.queue_free()
	map = GameMap.new(id)
	add_child(map)
	move_child(map, 0)


@rpc("authority", "call_local", "reliable")
func _rpc_spawn_players(list: Array, map_id: String) -> void:
	_set_map(map_id)
	for e in list:
		var id := int(e["id"])
		if players.has(id):
			continue
		var p := Player.new()
		p.setup(self, id, int(e["team"]), str(e["name"]), bool(e["bot"]))
		players_root.add_child(p)
		players[id] = p
		if p.is_bot and multiplayer.is_server():
			p.brain = BotBrain.new(p, self, 1 if autotest else Net.bot_difficulty)
		if p.is_local_human:
			local_player = p
			if autotest:
				p.brain = BotBrain.new(p, self, 2)
	hud.show_center("", "", 0.0)


@rpc("authority", "call_local", "reliable")
func _rpc_start_round(round_no: int, seq: int, spawns: Dictionary, keep: Dictionary, teams: Dictionary, halftime: bool, rich: bool) -> void:
	round_number = round_no
	_round_damage.clear()
	grenades.clear_all()
	_clear_drops()
	for id in spawns:
		if players.has(id):
			var p: Player = players[id]
			p.set_team(int(teams.get(id, p.team)))
			p.respawn(spawns[id][0], float(spawns[id][1]), seq, bool(keep.get(id, false)))
			if p.brain:
				p.brain.reset(spawns[id][0])
	hud.on_round_start(round_no, halftime, rich)


@rpc("authority", "call_local", "reliable")
func _rpc_state(new_state: int, duration: float, round_no: int, p_scores: Dictionary, p_stats: Dictionary,
		to_win: int, p_money: Dictionary) -> void:
	state = new_state
	time_left = duration
	round_number = round_no
	scores = p_scores.duplicate(true)
	stats = p_stats.duplicate(true)
	money = p_money.duplicate(true)
	rounds_to_win = to_win
	if state == State.LIVE:
		_buy_until = _now() + Economy.BUY_TIME
	if autotest and state == State.MATCH_END and not multiplayer.is_server():
		print("[TEST] OK – klient otrzymał koniec meczu, wynik: ", scores)
		get_tree().quit(0)


@rpc("authority", "call_local", "reliable")
func _rpc_live() -> void:
	hud.show_center("START!", "", 1.0, Color(1.0, 0.85, 0.4))
	if local_player and local_player.is_local_human:
		Sfx.play_2d("round_start", -8.0)


@rpc("authority", "call_local", "reliable")
func _rpc_damage(target_id: int, attacker_id: int, new_hp: int, new_armor: int, dealt: int,
		hitgroup: int, weapon_id: String, killed: bool, headshot: bool, from_pos: Vector3) -> void:
	var target: Player = players.get(target_id)
	if target == null:
		return
	target.on_damaged(new_hp, new_armor, killed, from_pos)
	var key := "%d>%d" % [attacker_id, target_id]
	var rec: Array = _round_damage.get(key, [0, 0])
	rec[0] = int(rec[0]) + dealt
	rec[1] = int(rec[1]) + 1
	_round_damage[key] = rec
	if target == local_player:
		hud.on_local_damaged(from_pos, dealt)
		Sfx.play_2d("hurt", -10.0)
	if killed:
		var attacker: Player = players.get(attacker_id)
		hud.add_kill(_name_of(attacker_id), _name_of(target_id), weapon_id, headshot,
			attacker == local_player, target == local_player)
		if target == local_player:
			_show_death_info(attacker_id, weapon_id, headshot, hitgroup)


func _show_death_info(killer_id: int, weapon_id: String, headshot: bool, _hitgroup: int) -> void:
	var me := local_player.peer_id
	var w := WeaponData.get_weapon(weapon_id)
	if killer_id == me:
		hud.show_death_info("Zabiłeś się własnym granatem (%s)." % w["name"])
		return
	var taken: Array = _round_damage.get("%d>%d" % [killer_id, me], [0, 0])
	var given: Array = _round_damage.get("%d>%d" % [me, killer_id], [0, 0])
	var how := " w głowę" if headshot else ""
	var opp: Player = players.get(killer_id)
	var left := opp.hp if opp else 0
	hud.show_death_info("Zabił Cię %s – %s%s.\nOtrzymałeś %d obrażeń (%d trafień). Ty zadałeś %d obrażeń (%d trafień). Przeciwnikowi zostało %d HP." % [
		_name_of(killer_id), w["name"], how, int(taken[0]), int(taken[1]), int(given[0]), int(given[1]), left])


@rpc("authority", "call_local", "reliable")
func _rpc_round_end(winner_id: int, reason: String, p_scores: Dictionary, match_winner: int) -> void:
	scores = p_scores.duplicate(true)
	close_buy_menu()
	var me := local_player.peer_id if local_player else 1
	var won := winner_id == me
	var draw := winner_id == 0
	if match_winner != 0:
		var my_score := int(scores.get(me, 0))
		var opp_score := 0
		for id in scores:
			if id != me:
				opp_score = int(scores[id])
		if match_winner == me:
			hud.on_round_end("WYGRAŁEŚ MECZ!", "%d : %d   •   nowy mecz za chwilę" % [my_score, opp_score], true, false)
			Sfx.play_2d("round_win", -6.0)
		else:
			hud.on_round_end("PRZEGRAŁEŚ MECZ", "%d : %d   •   nowy mecz za chwilę" % [my_score, opp_score], false, false)
			Sfx.play_2d("round_lose", -6.0)
		return
	var next_half := round_number == half_rounds()
	var tail := "   •   zmiana stron!" if next_half else ""
	if draw:
		hud.on_round_end("REMIS", ("Obaj zginęliście" if reason == "both" else "Skończył się czas rundy") + tail, false, true)
	elif won:
		hud.on_round_end("WYGRAŁEŚ RUNDĘ", tail.trim_prefix("   •   "), true, false)
		Sfx.play_2d("round_win", -8.0)
	else:
		hud.on_round_end("PRZEGRAŁEŚ RUNDĘ", "Wygrał %s%s" % [_name_of(winner_id), tail], false, false)
		Sfx.play_2d("round_lose", -8.0)
