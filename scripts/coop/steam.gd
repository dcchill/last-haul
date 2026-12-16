extends RefCounted
## GodotSteam is optional. No constants or types from the native extension
## are resolved on the solo startup path.
var api
var lobby := 0
var invite := 0
var creating := false
var pending := false
var deadline := 0
var owner := 0
var expected_owner := 0

func rejoin(id: int, original: int) -> void:
	expected_owner = original
	creating = false
	pending = true
	invite = id
	deadline = Time.get_ticks_msec()+20000
	api.joinLobby(id)

func initialize() -> bool:
	if api != null:
		return true
	var app := int(ProjectSettings.get_setting("last_haul/steam/app_id",0))
	if OS.is_debug_build() and OS.has_environment("LH_STEAM_TEST_APP"):
		app = OS.get_environment("LH_STEAM_TEST_APP").to_int()
	if app <= 0 or not Engine.has_singleton("Steam") or not ClassDB.class_exists("SteamMultiplayerPeer"):
		Coop.report("Steam unavailable. Check App ID and GodotSteam.")
		return false
	var service := Engine.get_singleton("Steam")
	if not service.steamInit(app,false) or not service.loggedOn() or service.getAppID() != app:
		Coop.report("Sign in to Steam and check the game build.")
		return false
	api = service
	api.initRelayNetworkAccess()
	api.lobby_created.connect(_created)
	api.lobby_joined.connect(_joined)
	api.join_requested.connect(func(id,_friend):
		invite = id
		Coop.report("Invite waiting in bunker" if not Coop.active() else "Invite deferred until party exit"))
	return true

func begin(host: bool, friends := false) -> void:
	if pending or Coop.active() or not initialize():
		return
	creating = host
	pending = true
	deadline = Time.get_ticks_msec()+20000
	if host:
		api.createLobby(1 if friends else 0,Coop.LIMIT)
	elif invite != 0:
		api.joinLobby(invite)
	else:
		pending = false
		Coop.report("No Steam invite pending")

func _created(code: int, id: int) -> void:
	if not pending or not creating:
		if code == 1:
			api.leaveLobby(id)
		return
	if code != 1:
		Coop.stop("Could not create private lobby")
		return
	_connect(id,true)

func _joined(id: int,_permissions: int,_locked: bool,response: int) -> void:
	if creating:
		return
	if not pending or response != 1 or invite != id:
		if response == 1:
			api.leaveLobby(id)
		if pending:
			Coop.stop("Invite denied or lobby full")
		return
	if api.getLobbyData(id,"content") != Coop.CONTENT or api.getLobbyData(id,"protocol") != str(Coop.PROTOCOL) or api.getLobbyData(id,"visibility") != "private":
		api.leaveLobby(id)
		Coop.stop("Incompatible lobby")
		return
	_connect(id,false)

func _connect(id: int, host: bool) -> void:
	pending = false
	lobby = id
	owner = api.getLobbyOwner(id)
	if expected_owner and owner!=expected_owner:
		Coop.stop("Original host unavailable")
		return
	var socket = ClassDB.instantiate("SteamMultiplayerPeer")
	if not socket or not socket.has_method("get_steam_id_for_peer_id") or not socket.has_method("create_host") or not socket.has_method("create_client"):
		Coop.stop("Incompatible Steam socket binding")
		return
	var err: int = socket.create_host(0) if host else socket.create_client(owner,0)
	if err != OK:
		Coop.stop("Steam socket unavailable")
		return
	Coop.wire.attach(socket,host)
	Coop.wire.steam = api
	Coop.wire.lobby = lobby
	if not expected_owner:
		Coop.start(host)
	expected_owner = 0
	publish()

func publish() -> void:
	if not lobby or not Coop.wire.hosting:
		return
	var meta := {"protocol":str(Coop.PROTOCOL),"content":Coop.CONTENT,"phase":Coop.phase,
		"zone":Coop.zone,"capacity":str(Coop.LIMIT),"visibility":"private",
		"join": "open" if Coop.phase == "bunker" else "reconnect"}
	for key in meta:
		api.setLobbyData(lobby,key,meta[key])

func poll() -> void:
	if api == null:
		return
	api.run_callbacks()
	if pending and Time.get_ticks_msec() > deadline:
		Coop.stop("Steam lobby timed out")
	if lobby and api.getLobbyOwner(lobby) != owner:
		Coop.stop("Host left the Steam lobby")
	if lobby and Coop.wire.connected():
		for id in Coop.wire.members.keys():
			if Coop.wire.identity(id) == "" or (not Coop.wire.hosting and Coop.wire.identity(id) != str(owner)):
				Coop.wire.peer.disconnect_peer(id)

func leave() -> void:
	expected_owner = 0
	pending = false
	if lobby:
		api.leaveLobby(lobby)
	lobby = 0
	owner = 0
