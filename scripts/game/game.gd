class_name Game
extends Node3D
## Mecz 1 na 1. Host (serwer) decyduje o rundach, życiu i wynikach,
## a obaj gracze dostają te same zdarzenia przez sieć.

enum State { WAITING, FREEZE, LIVE, ROUND_END, MATCH_END }

var rounds_to_win := 8
var freeze_time := 3.0
var round_time := 105.0
var round_end_time := 4.0
var match_end_time := 12.0

var practice := false
var autotest := false
var ui_blocking := false

var state: int = State.WAITING
var time_left := 0.0
var round_number := 0
var scores := {}
var stats := {}
var players := {}
var local_player: Player = null

var map: GameMap
var effects: Effects
var hud: Hud
var pause_menu: PauseMenu
var players_root: Node3D

var _spawn_seq := 0
var _round_damage := {}
var _match_count := 0


func _ready() -> void:
	map = GameMap.new()
	add_child(map)
	effects = Effects.new()
	add_child(effects)
	players_root = Node3D.new()
	players_root.name = "Players"
	add_child(players_root)
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.resume_requested.connect(_close_pause)
	pause_menu.leave_requested.connect(_leave)

	if autotest:
		rounds_to_win = 3
		freeze_time = 0.5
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
	_rpc_spawn_players.rpc(list)
	_start_match()


# --- Sterowanie (ESC, kliknięcie) --------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if pause_menu.visible:
			_close_pause()
		else:
			ui_blocking = true
			pause_menu.open()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and not ui_blocking:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_capture_mouse()


func _close_pause() -> void:
	ui_blocking = false
	pause_menu.close()


func _leave() -> void:
	var main := get_parent()
	if main and main.has_method("leave_game"):
		main.leave_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not ui_blocking and DisplayServer.get_name() != "headless":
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


# --- Serwer: przebieg meczu ---------------------------------------------------------

func _start_match() -> void:
	_match_count += 1
	round_number = 0
	scores.clear()
	stats.clear()
	for id in players:
		scores[id] = 0
		stats[id] = {"kills": 0, "deaths": 0, "hs": 0, "damage": 0, "rounds": 0}
	print("[GAME] start meczu %d" % _match_count)
	_start_round()


func _start_round() -> void:
	round_number += 1
	_spawn_seq += 1
	var spawns := {}
	for id in players:
		var p: Player = players[id]
		var pick: Array
		if autotest:
			pick = map.test_spawns[p.team]
		elif p.is_bot:
			pick = [map.bot_spots[randi() % map.bot_spots.size()], PI / 2]
		else:
			var opts: Array = map.spawns[p.team]
			pick = opts[randi() % opts.size()]
		spawns[id] = [pick[0], pick[1]]
		stats[id]["rounds"] = int(stats[id]["rounds"]) + 1
	_rpc_start_round.rpc(round_number, _spawn_seq, spawns)
	_set_state(State.FREEZE, freeze_time)


func _set_state(new_state: int, duration: float) -> void:
	_rpc_state.rpc(new_state, duration, round_number, scores, stats, rounds_to_win)


func _process(delta: float) -> void:
	if state != State.WAITING:
		time_left -= delta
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
				print("[TEST] OK – mecz zakończony, wynik: ", scores, " statystyki: ", stats)
				get_tree().quit(0)
				set_process(false)
				return
			_start_match()


func _end_round(winner_id: int, reason: String) -> void:
	if state != State.LIVE:
		return
	if winner_id != 0:
		scores[winner_id] = int(scores.get(winner_id, 0)) + 1
	var match_winner := 0
	for id in scores:
		if int(scores[id]) >= rounds_to_win:
			match_winner = id
	print("[GAME] koniec rundy %d: zwycięzca=%d powód=%s wynik=%s" % [round_number, winner_id, reason, str(scores)])
	_rpc_round_end.rpc(winner_id, reason, scores, match_winner)
	if match_winner != 0:
		print("[GAME] KONIEC MECZU: wygrał %s" % _name_of(match_winner))
		_set_state(State.MATCH_END, match_end_time)
	else:
		_set_state(State.ROUND_END, round_end_time)


## Gracz zgłasza trafienie (strzelający sam sprawdza, w co trafił; host liczy obrażenia).
func report_hit(shooter_id: int, target_id: int, hitgroup: int, weapon_id: String, distance: float,
		attack: int, backstab: bool, consecutive := false) -> void:
	if multiplayer.is_server():
		_server_hit(shooter_id, target_id, hitgroup, weapon_id, distance, attack, backstab, consecutive)
	else:
		_rpc_hit.rpc_id(1, shooter_id, target_id, hitgroup, weapon_id, distance, attack, backstab, consecutive)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_hit(shooter_id: int, target_id: int, hitgroup: int, weapon_id: String, distance: float,
		attack: int, backstab: bool, consecutive: bool) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != shooter_id:
		return
	_server_hit(shooter_id, target_id, hitgroup, weapon_id, distance, attack, backstab, consecutive)


func _server_hit(shooter_id: int, target_id: int, hitgroup: int, weapon_id: String, distance: float,
		attack: int, backstab: bool, consecutive: bool) -> void:
	if state != State.LIVE:
		return
	var shooter: Player = players.get(shooter_id)
	var target: Player = players.get(target_id)
	if shooter == null or target == null or shooter == target:
		return
	if not shooter.alive or not target.alive:
		return
	if not WeaponData.WEAPONS.has(weapon_id):
		return
	if weapon_id == "knife" and shooter.global_position.distance_to(target.global_position) > 3.0:
		return
	var res := WeaponData.compute_damage(weapon_id, hitgroup, distance, target.armor, target.helmet, attack, backstab, consecutive)
	var dealt := mini(int(res["hp"]), target.hp)
	var new_hp := maxi(target.hp - int(res["hp"]), 0)
	var new_armor := maxi(target.armor - int(res["armor"]), 0)
	var killed := new_hp <= 0
	var headshot := hitgroup == WeaponData.Hit.HEAD and weapon_id != "knife"
	stats[shooter_id]["damage"] = int(stats[shooter_id]["damage"]) + dealt
	if killed:
		stats[shooter_id]["kills"] = int(stats[shooter_id]["kills"]) + 1
		stats[target_id]["deaths"] = int(stats[target_id]["deaths"]) + 1
		if headshot:
			stats[shooter_id]["hs"] = int(stats[shooter_id]["hs"]) + 1
	_rpc_damage.rpc(target_id, shooter_id, new_hp, new_armor, dealt, hitgroup, weapon_id, killed, headshot)
	if killed:
		_end_round(shooter_id, "kill")


# --- Zdarzenia wysyłane przez hosta do obu graczy ---------------------------------------

@rpc("authority", "call_local", "reliable")
func _rpc_spawn_players(list: Array) -> void:
	for e in list:
		var id := int(e["id"])
		if players.has(id):
			continue
		var p := Player.new()
		p.setup(self, id, int(e["team"]), str(e["name"]), bool(e["bot"]))
		players_root.add_child(p)
		players[id] = p
		if p.is_bot and multiplayer.is_server():
			p.brain = BotBrain.new(p, self, 1 if autotest else 0)
		if p.is_local_human:
			local_player = p
			if autotest:
				p.brain = BotBrain.new(p, self, 2)
	hud.show_center("", "", 0.0)


@rpc("authority", "call_local", "reliable")
func _rpc_start_round(round_no: int, seq: int, spawns: Dictionary) -> void:
	round_number = round_no
	_round_damage.clear()
	for id in spawns:
		if players.has(id):
			var p: Player = players[id]
			p.respawn(spawns[id][0], float(spawns[id][1]), seq)
			if p.brain:
				p.brain.reset(spawns[id][0])
	hud.on_round_start(round_no)


@rpc("authority", "call_local", "reliable")
func _rpc_state(new_state: int, duration: float, round_no: int, p_scores: Dictionary, p_stats: Dictionary, to_win: int) -> void:
	state = new_state
	time_left = duration
	round_number = round_no
	scores = p_scores.duplicate(true)
	stats = p_stats.duplicate(true)
	rounds_to_win = to_win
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
		hitgroup: int, weapon_id: String, killed: bool, headshot: bool) -> void:
	var target: Player = players.get(target_id)
	var attacker: Player = players.get(attacker_id)
	if target == null:
		return
	var attacker_pos := attacker.global_position if attacker else target.global_position
	target.on_damaged(new_hp, new_armor, killed, attacker_pos)
	var key := "%d>%d" % [attacker_id, target_id]
	var rec: Array = _round_damage.get(key, [0, 0])
	rec[0] = int(rec[0]) + dealt
	rec[1] = int(rec[1]) + 1
	_round_damage[key] = rec
	if target == local_player:
		hud.on_local_damaged(attacker_pos, dealt)
		Sfx.play_2d("hurt", -10.0)
	if killed:
		hud.add_kill(_name_of(attacker_id), _name_of(target_id), weapon_id, headshot,
			attacker == local_player, target == local_player)
		if target == local_player:
			_show_death_info(attacker_id, weapon_id, headshot, hitgroup)


func _show_death_info(killer_id: int, weapon_id: String, headshot: bool, _hitgroup: int) -> void:
	var me := local_player.peer_id
	var taken: Array = _round_damage.get("%d>%d" % [killer_id, me], [0, 0])
	var given: Array = _round_damage.get("%d>%d" % [me, killer_id], [0, 0])
	var w := WeaponData.get_weapon(weapon_id)
	var how := " w głowę" if headshot else ""
	var opp: Player = players.get(killer_id)
	var left := opp.hp if opp else 0
	hud.show_death_info("Zabił Cię %s – %s%s.\nOtrzymałeś %d obrażeń (%d trafień). Ty zadałeś %d obrażeń (%d trafień). Przeciwnikowi zostało %d HP." % [
		_name_of(killer_id), w["name"], how, int(taken[0]), int(taken[1]), int(given[0]), int(given[1]), left])


@rpc("authority", "call_local", "reliable")
func _rpc_round_end(winner_id: int, reason: String, p_scores: Dictionary, match_winner: int) -> void:
	scores = p_scores.duplicate(true)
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
	if draw:
		hud.on_round_end("REMIS", "Skończył się czas rundy", false, true)
	elif won:
		hud.on_round_end("WYGRAŁEŚ RUNDĘ", "", true, false)
		Sfx.play_2d("round_win", -8.0)
	else:
		hud.on_round_end("PRZEGRAŁEŚ RUNDĘ", "Wygrał %s" % _name_of(winner_id), false, false)
		Sfx.play_2d("round_lose", -8.0)
