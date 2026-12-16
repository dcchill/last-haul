extends RefCounted
## Own this peer directly. No SceneMultiplayer RPC dispatch or client relay.
const MAX_BYTES := 49152
const MAX_PER_FRAME := 128
const MAX_RATE := 150
var peer: MultiplayerPeer
var hosting := false
var steam: Object
var lobby := 0
var members := {}
var rates := {}
var links := {}
var sent := [0, 0, 0, 0]
var received := 0
var dropped := 0
var impairment

func local(server: bool, port: int) -> Error:
	if not OS.is_debug_build() or port < 1024 or port > 65535:
		return ERR_UNAUTHORIZED
	var enet := ENetMultiplayerPeer.new()
	enet.set_bind_ip("127.0.0.1")
	var err := enet.create_server(port, 5, 4) if server else enet.create_client("127.0.0.1", port, 4)
	if err == OK:
		attach(enet, server)
	return err

func attach(socket: MultiplayerPeer, server: bool) -> void:
	peer = socket
	hosting = server
	peer.peer_connected.connect(_connected)
	peer.peer_disconnected.connect(_disconnected)

func _connected(id: int) -> void:
	if (hosting and id<=1) or (not hosting and id!=1):
		peer.disconnect_peer(id)
		return
	members[id] = Time.get_ticks_msec()
	if peer is ENetMultiplayerPeer:
		links[id] = peer.get_peer(id)
		links[id].set_timeout(32,240000,260000)

func _disconnected(id: int) -> void:
	members.erase(id)
	links.erase(id)
	rates.erase(id)

func identity(id: int) -> String:
	if not members.has(id):
		return ""
	if steam == null:
		return "loopback"
	var account := int(peer.call("get_steam_id_for_peer_id", id))
	if account <= 0:
		return ""
	for i in steam.getNumLobbyMembers(lobby):
		if steam.getLobbyMemberByIndex(lobby, i) == account:
			return str(account)
	return ""

func connected() -> bool:
	return peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func send(id: int, data: Dictionary, channel := 0) -> bool:
	if not connected() or id <= 0 or not members.has(id):
		return false
	if links.has(id) and links[id].get_state()!=ENetPacketPeer.STATE_CONNECTED:
		return false
	var bytes := JSON.stringify(data).to_utf8_buffer()
	if bytes.size() > (MAX_BYTES if channel == 0 else 1200):
		dropped += 1
		return false
	peer.set_target_peer(id)
	peer.transfer_channel = channel
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if channel == 0 else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	var ok := peer.put_packet(bytes) == OK
	if ok:
		sent[channel] += bytes.size()
	return ok

func pump(deliver: Callable) -> void:
	if peer == null or peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	peer.poll()
	var now := Time.get_ticks_msec()
	for n in MAX_PER_FRAME:
		if peer == null or peer.get_available_packet_count() == 0:
			break
		var id := peer.get_packet_peer()
		var channel := peer.get_packet_channel()
		var bytes := peer.get_packet()
		if not members.has(id) or (hosting and id<=1) or (not hosting and id != 1) or bytes.size() > (MAX_BYTES if channel==0 else 1200):
			dropped += 1
			continue
		received += bytes.size()
		if not rates.has(id) or now >= rates[id].until:
			rates[id] = {"until": now + 1000, "count": 0}
		rates[id].count += 1
		if rates[id].count > MAX_RATE:
			dropped += 1
			continue
		var parser := JSON.new()
		if parser.parse(bytes.get_string_from_utf8()) != OK or not parser.data is Dictionary or not parser.data.get("op") is String:
			dropped += 1
			continue
		if hosting and channel != (1 if parser.data.op=="input" else 3 if parser.data.op=="voice" else 0):
			dropped += 1
			continue
		if OS.is_debug_build() and impairment and not steam:
			impairment.intercept(id,parser.data,deliver)
		else:
			deliver.call(id, parser.data)
	if OS.is_debug_build() and impairment and not steam:
		impairment.drain()

func close() -> void:
	if peer:
		peer.close()
	peer = null
	members.clear()
	links.clear()
	rates.clear()
