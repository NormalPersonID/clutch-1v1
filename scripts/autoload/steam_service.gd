extends Node
## Połączenie ze Steamem. AppID 480 to darmowa testowa aplikacja Valve ("Spacewar"),
## dzięki której działają lobby i serwery pośredniczące Steama bez kupowania własnego AppID.

## Gracz zgodził się dołączyć (kliknął zaproszenie w Steamie albo „Dołącz do gry” u znajomego).
signal invite_received(lobby_id: int)
## Znajomy zaprosił nas do swojej gry, a my mamy włączoną grę (pokazujemy okienko w menu).
signal lobby_invite_received(inviter_id: int, lobby_id: int)

const APP_ID := 480

var available := false
var init_message := ""
var steam_id := 0
var persona := ""
## Lobby, do którego gracz został zaproszony (przez nakładkę Steama lub z linii poleceń).
var pending_invite_lobby := 0


func _init() -> void:
	OS.set_environment("SteamAppId", str(APP_ID))
	OS.set_environment("SteamGameId", str(APP_ID))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--no-steam"):
		init_message = "Steam wyłączony (tryb testowy)."
		return
	var res: Dictionary = Steam.steamInitEx(APP_ID, false)
	var status := int(res.get("status", 1))
	print("[STEAM] init: ", res)
	if status != Steam.STEAM_API_INIT_RESULT_OK:
		match status:
			2:
				init_message = "Nie widzę Steama. Włącz Steam, zaloguj się i uruchom grę ponownie."
			3:
				init_message = "Twój Steam jest nieaktualny. Zaktualizuj go i uruchom grę ponownie."
			_:
				init_message = "Steam nie odpowiada: %s" % str(res.get("verbal", "nieznany błąd"))
		return
	available = true
	steam_id = Steam.getSteamID()
	persona = Steam.getPersonaName()
	init_message = "Steam: zalogowano jako %s" % persona
	Steam.initRelayNetworkAccess()
	Steam.join_requested.connect(_on_join_requested)
	Steam.join_game_requested.connect(_on_join_game_requested)
	Steam.lobby_invite.connect(_on_lobby_invite)
	_check_command_line()


func _process(_delta: float) -> void:
	if available:
		Steam.run_callbacks()


func _on_join_requested(lobby_id: int, _friend_id: int) -> void:
	print("[STEAM] zaproszenie do lobby ", lobby_id)
	pending_invite_lobby = lobby_id
	invite_received.emit(lobby_id)


## „Dołącz do gry” z listy znajomych Steama (działa dzięki wpisowi "connect" w statusie hosta).
func _on_join_game_requested(_user: int, connect: String) -> void:
	var id := _parse_connect(connect)
	print("[STEAM] dołączenie z listy znajomych: ", connect)
	if id != 0:
		pending_invite_lobby = id
		invite_received.emit(id)


func _on_lobby_invite(inviter: int, lobby: int, _game: int) -> void:
	print("[STEAM] zaproszenie od ", inviter, " do lobby ", lobby)
	lobby_invite_received.emit(inviter, lobby)


func _parse_connect(text: String) -> int:
	var parts := text.strip_edges().split(" ", false)
	for i in parts.size():
		if parts[i] == "+connect_lobby" and i + 1 < parts.size():
			return int(parts[i + 1])
	return 0


func _check_command_line() -> void:
	var args := OS.get_cmdline_args()
	for i in args.size():
		if args[i] == "+connect_lobby" and i + 1 < args.size():
			pending_invite_lobby = int(args[i + 1])


## Znajomi, którzy są teraz w sieci: [{id, name, in_game}], najpierw ci z włączoną grą.
func get_online_friends() -> Array:
	var out := []
	if not available:
		return out
	var flags: int = Steam.FRIEND_FLAG_IMMEDIATE
	for i in Steam.getFriendCount(flags):
		var fid: int = Steam.getFriendByIndex(i, flags)
		if fid == 0 or Steam.getFriendPersonaState(fid) == Steam.PERSONA_STATE_OFFLINE:
			continue
		var played: Dictionary = Steam.getFriendGamePlayed(fid)
		out.append({"id": fid, "name": Steam.getFriendPersonaName(fid), "in_game": int(played.get("id", 0)) == APP_ID})
	out.sort_custom(func(a, b):
		if a["in_game"] != b["in_game"]:
			return a["in_game"]
		return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0)
	return out


func friend_name(id: int) -> String:
	if not available:
		return "Znajomy"
	var n := Steam.getFriendPersonaName(id)
	return n if n != "" else "Znajomy"


## Status widoczny u znajomych. "connect" pozwala im kliknąć „Dołącz do gry” na liście znajomych.
func set_lobby_presence(lobby_id: int) -> void:
	if not available:
		return
	Steam.setRichPresence("status", "Czeka na przeciwnika (Clutch 1v1)")
	Steam.setRichPresence("connect", "+connect_lobby %d" % lobby_id)


## Mecz trwa: nie da się już dołączyć, więc usuwamy "connect" (pusta wartość kasuje wpis).
func set_match_presence() -> void:
	if not available:
		return
	Steam.setRichPresence("connect", "")
	Steam.setRichPresence("status", "Gra mecz 1v1 (Clutch 1v1)")


func clear_presence() -> void:
	if available:
		Steam.clearRichPresence()


## Nakładka Steama działa tylko, gdy gra została uruchomiona przez Steama.
func overlay_available() -> bool:
	return available and Steam.isOverlayEnabled()


func take_pending_invite() -> int:
	var id := pending_invite_lobby
	pending_invite_lobby = 0
	return id
