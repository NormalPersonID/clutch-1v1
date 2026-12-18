extends Node
## Połączenie ze Steamem. AppID 480 to darmowa testowa aplikacja Valve ("Spacewar"),
## dzięki której działają lobby i serwery pośredniczące Steama bez kupowania własnego AppID.

signal invite_received(lobby_id: int)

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
	_check_command_line()


func _process(_delta: float) -> void:
	if available:
		Steam.run_callbacks()


func _on_join_requested(lobby_id: int, _friend_id: int) -> void:
	print("[STEAM] zaproszenie do lobby ", lobby_id)
	pending_invite_lobby = lobby_id
	invite_received.emit(lobby_id)


func _check_command_line() -> void:
	var args := OS.get_cmdline_args()
	for i in args.size():
		if args[i] == "+connect_lobby" and i + 1 < args.size():
			pending_invite_lobby = int(args[i + 1])


func take_pending_invite() -> int:
	var id := pending_invite_lobby
	pending_invite_lobby = 0
	return id
