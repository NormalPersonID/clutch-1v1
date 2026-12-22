extends Node
## Sieć: lobby Steama + SteamMultiplayerPeer (bez otwierania portów)
## albo ENet dla gry w sieci lokalnej / po IP.

signal status_changed(text: String)
signal lobby_code_ready(code: String)
signal session_ready
signal session_ended(reason: String)
signal opponent_ready(peer_id: int)

const GAME_VERSION := "0.3.0"
const LAN_PORT := 27777
const LOBBY_TAG_KEY := "clutch1v1"
const LOBBY_TAG_VALUE := "v1"
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CONNECT_TIMEOUT := 25.0

enum Mode { NONE, PRACTICE, STEAM_HOST, STEAM_CLIENT, LAN_HOST, LAN_CLIENT }

var mode: Mode = Mode.NONE
var lobby_id := 0
var lobby_code := ""
var player_names := {}
var ping_ms := {}
var opponent_id := 0
## Ustawienia meczu wybierane przed grą: poziom bota w treningu (0–2) i rozgrzewka ($16000 co rundę).
var bot_difficulty := 0
var free_money := false
var map_id := "dust"

var _connect_timer := 0.0
var _ping_timer := 0.0
var _in_session := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	if SteamService.available:
		Steam.lobby_created.connect(_on_lobby_created)
		Steam.lobby_joined.connect(_on_lobby_joined)
		Steam.lobby_match_list.connect(_on_lobby_match_list)


func _process(delta: float) -> void:
	if _connect_timer > 0.0:
		_connect_timer -= delta
		if _connect_timer <= 0.0 and not _in_session:
			_fail("Nie udało się połączyć z hostem (minął czas oczekiwania).")
	if _in_session and is_online():
		_ping_timer -= delta
		if _ping_timer <= 0.0:
			_ping_timer = 1.0
			_ping.rpc(Time.get_ticks_msec())


func is_online() -> bool:
	return mode in [Mode.STEAM_HOST, Mode.STEAM_CLIENT, Mode.LAN_HOST, Mode.LAN_CLIENT]


func is_host() -> bool:
	return mode in [Mode.STEAM_HOST, Mode.LAN_HOST, Mode.PRACTICE]


# --- Trening (gra z botem) ---------------------------------------------------

func start_practice() -> void:
	leave()
	mode = Mode.PRACTICE
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	player_names = {1: Settings.get_display_name(), 2: "Bot"}
	_in_session = true
	session_ready.emit()


# --- Steam -------------------------------------------------------------------

func host_steam() -> void:
	leave()
	if not SteamService.available:
		_fail(SteamService.init_message)
		return
	mode = Mode.STEAM_HOST
	status_changed.emit("Tworzę grę na Steamie...")
	Steam.createLobby(Steam.LOBBY_TYPE_PUBLIC, 2)


func join_steam_code(code: String) -> void:
	leave()
	if not SteamService.available:
		_fail(SteamService.init_message)
		return
	code = code.strip_edges().to_upper()
	if code.length() < 4:
		_fail("Wpisz kod gry, który podał Ci host.")
		return
	mode = Mode.STEAM_CLIENT
	status_changed.emit("Szukam gry o kodzie %s..." % code)
	Steam.addRequestLobbyListDistanceFilter(Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	Steam.addRequestLobbyListStringFilter(LOBBY_TAG_KEY, LOBBY_TAG_VALUE, Steam.LOBBY_COMPARISON_EQUAL)
	Steam.addRequestLobbyListStringFilter("code", code, Steam.LOBBY_COMPARISON_EQUAL)
	Steam.addRequestLobbyListResultCountFilter(5)
	Steam.requestLobbyList()


func join_steam_lobby(id: int) -> void:
	leave()
	if not SteamService.available:
		_fail(SteamService.init_message)
		return
	mode = Mode.STEAM_CLIENT
	status_changed.emit("Dołączam do gry znajomego...")
	Steam.joinLobby(id)


## Okno zaproszeń w nakładce Steama (działa tylko, gdy nakładka jest dostępna).
func invite_friend() -> void:
	if SteamService.available and lobby_id != 0:
		Steam.activateGameOverlayInviteDialog(lobby_id)


## Zaproszenie bez nakładki: znajomy dostaje okienko w grze i wiadomość na czacie Steama.
func invite_user(friend_id: int) -> bool:
	if not SteamService.available or lobby_id == 0 or mode != Mode.STEAM_HOST:
		return false
	var ok: bool = Steam.inviteUserToLobby(lobby_id, friend_id)
	print("[NET] zaproszenie do ", friend_id, ": ", ok)
	return ok


func _on_lobby_created(result: int, new_lobby_id: int) -> void:
	if mode != Mode.STEAM_HOST:
		return
	if result != Steam.RESULT_OK:
		_fail("Steam nie pozwolił utworzyć gry (kod %d). Spróbuj ponownie." % result)
		return
	lobby_id = new_lobby_id
	lobby_code = _make_code()
	Steam.setLobbyData(lobby_id, LOBBY_TAG_KEY, LOBBY_TAG_VALUE)
	Steam.setLobbyData(lobby_id, "code", lobby_code)
	Steam.setLobbyData(lobby_id, "host", SteamService.persona)
	Steam.setLobbyData(lobby_id, "ver", GAME_VERSION)
	var peer := SteamMultiplayerPeer.new()
	var err := peer.create_host(0)
	if err != OK:
		_fail("Nie udało się uruchomić serwera Steam (błąd %d)." % err)
		return
	multiplayer.multiplayer_peer = peer
	player_names = {1: Settings.get_display_name()}
	SteamService.set_lobby_presence(lobby_id)
	print("[NET] lobby Steam utworzone: ", lobby_id, " kod ", lobby_code)
	status_changed.emit("Czekam na przeciwnika...")
	lobby_code_ready.emit(lobby_code)


func _on_lobby_match_list(lobbies: Array) -> void:
	if mode != Mode.STEAM_CLIENT or lobby_id != 0:
		return
	if lobbies.is_empty():
		_fail("Nie znaleziono gry o tym kodzie. Sprawdź kod i czy host ma otwartą grę.")
		return
	status_changed.emit("Znaleziono grę, dołączam...")
	Steam.joinLobby(int(lobbies[0]))


func _on_lobby_joined(joined_lobby: int, _permissions, _locked, response: int) -> void:
	if response != Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		if mode == Mode.STEAM_CLIENT:
			var reason := "Nie można dołączyć do gry."
			if response == 4:
				reason = "Ta gra jest już pełna."
			elif response == 2:
				reason = "Ta gra już nie istnieje."
			_fail(reason)
		return
	var owner := Steam.getLobbyOwner(joined_lobby)
	if owner == SteamService.steam_id:
		return  # To my jesteśmy hostem.
	if mode != Mode.STEAM_CLIENT:
		Steam.leaveLobby(joined_lobby)
		return
	lobby_id = joined_lobby
	var ver := Steam.getLobbyData(lobby_id, "ver")
	if ver != "" and ver != GAME_VERSION:
		_fail("Masz inną wersję gry niż host (Ty: %s, host: %s). Pobierzcie obaj najnowszą wersję." % [GAME_VERSION, ver])
		return
	status_changed.emit("Łączę się z hostem przez Steam...")
	var peer := SteamMultiplayerPeer.new()
	var err := peer.create_client(owner, 0)
	if err != OK:
		_fail("Nie udało się połączyć z hostem (błąd %d)." % err)
		return
	multiplayer.multiplayer_peer = peer
	_connect_timer = CONNECT_TIMEOUT


func _make_code() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var s := ""
	for i in 5:
		s += CODE_CHARS[rng.randi_range(0, CODE_CHARS.length() - 1)]
	return s


# --- LAN / IP ----------------------------------------------------------------

func host_lan() -> void:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(LAN_PORT, 1)
	if err != OK:
		_fail("Nie udało się uruchomić serwera na porcie %d (błąd %d)." % [LAN_PORT, err])
		return
	mode = Mode.LAN_HOST
	multiplayer.multiplayer_peer = peer
	player_names = {1: Settings.get_display_name()}
	status_changed.emit("Czekam na przeciwnika w sieci lokalnej...")
	lobby_code_ready.emit(", ".join(get_local_ips()))


func join_lan(address: String) -> void:
	leave()
	address = address.strip_edges()
	if address == "":
		address = "127.0.0.1"
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, LAN_PORT)
	if err != OK:
		_fail("Nieprawidłowy adres: %s" % address)
		return
	mode = Mode.LAN_CLIENT
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Łączę się z %s..." % address)
	_connect_timer = CONNECT_TIMEOUT


func get_local_ips() -> PackedStringArray:
	var out := PackedStringArray()
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			out.append(ip)
	if out.is_empty():
		out.append("127.0.0.1")
	return out


# --- Wspólne zdarzenia sieci ---------------------------------------------------

func _on_peer_connected(id: int) -> void:
	if not multiplayer.is_server():
		return
	if opponent_id != 0 and opponent_id != id:
		print("[NET] odrzucam trzeciego gracza ", id)
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	print("[NET] przeciwnik połączony: ", id)
	opponent_id = id
	if lobby_id != 0:
		Steam.setLobbyJoinable(lobby_id, false)
		SteamService.set_match_presence()
	_in_session = true
	session_ready.emit()


func _on_connected_to_server() -> void:
	print("[NET] połączono z hostem, moje id: ", multiplayer.get_unique_id())
	_connect_timer = 0.0
	opponent_id = 1
	_in_session = true
	session_ready.emit()


func _on_peer_disconnected(id: int) -> void:
	print("[NET] rozłączono: ", id)
	if multiplayer.is_server() and id == opponent_id:
		_end("Przeciwnik opuścił grę.")


func _on_connection_failed() -> void:
	_fail("Nie udało się połączyć z hostem.")


func _on_server_disconnected() -> void:
	_end("Host zakończył grę lub połączenie zostało zerwane.")


## Klient wywołuje to po załadowaniu mapy. Host sprawdza wersję i startuje mecz.
func send_hello() -> void:
	if multiplayer.is_server():
		return
	_hello.rpc_id(1, GAME_VERSION, Settings.get_display_name())


@rpc("any_peer", "call_remote", "reliable")
func _hello(version: String, nick: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if version != GAME_VERSION:
		_rejected.rpc_id(sender, "Masz inną wersję gry niż host (Ty: %s, host: %s)." % [version, GAME_VERSION])
		return
	nick = nick.strip_edges().substr(0, 24)
	if nick == "":
		nick = "Gracz"
	player_names[sender] = nick
	opponent_ready.emit(sender)


@rpc("authority", "call_remote", "reliable")
func _rejected(reason: String) -> void:
	_end(reason)


@rpc("any_peer", "call_remote", "unreliable")
func _ping(sent_ms: int) -> void:
	_pong.rpc_id(multiplayer.get_remote_sender_id(), sent_ms)


@rpc("any_peer", "call_remote", "unreliable")
func _pong(sent_ms: int) -> void:
	var rtt := Time.get_ticks_msec() - sent_ms
	ping_ms[multiplayer.get_unique_id()] = rtt
	ping_ms[multiplayer.get_remote_sender_id()] = rtt


func _fail(reason: String) -> void:
	print("[NET] błąd: ", reason)
	leave()
	session_ended.emit(reason)


func _end(reason: String) -> void:
	if mode == Mode.NONE:
		return
	leave()
	session_ended.emit(reason)


func leave() -> void:
	_connect_timer = 0.0
	_in_session = false
	opponent_id = 0
	ping_ms.clear()
	var peer := multiplayer.multiplayer_peer
	if peer != null and not (peer is OfflineMultiplayerPeer):
		peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if lobby_id != 0 and SteamService.available:
		Steam.leaveLobby(lobby_id)
		SteamService.clear_presence()
	lobby_id = 0
	lobby_code = ""
	mode = Mode.NONE
