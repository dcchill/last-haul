extends Node
## Party authority. Only this node maps connection IDs to stable squad slots.
signal changed
signal deploy_requested(conditions: Dictionary)
signal returned(result: Dictionary)
signal gameplay(slot: String, packet: Dictionary)
const Transport := preload("res://scripts/coop/transport.gd")
const Journal := preload("res://scripts/coop/journal.gd")
const Manifest := preload("res://scripts/coop/manifest.gd")
const Escrow := preload("res://scripts/coop/escrow.gd")
const PROTOCOL := 1
const CONTENT := "lh-v10-20261216.7"
const LIMIT := 6
const LOADING_MS := 240000
var wire := Transport.new()
var phase := "offline"
var status := ""
var mine := ""
var leader := ""
var roster := {}
var routes := {}
var accounts := {}
var tokens := {}
var plans := {}
var conditions := {}
var raid_id := ""
var deadline := 0
var zone := "everglades"
var journal
var outbox := preload("res://scripts/coop/outbox.gd").new()
var result := {}
var receipts := {}
var _stamp := ""
var _poll := 0.0
var _sequence := 0
var _last := {}
var _motion := {}
var _hello := false
var _port := 0
var _retry_at := 0
var _rejoining := false
var _cold := false
var _recovery: ConfirmationDialog
var _generation := 0
var steam
var world
var voice
var share_transport := false
var _speech := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	voice = preload("res://scripts/coop/voice.gd").new()
	add_child(voice)
	if Engine.has_singleton("Steam"):
		steam = preload("res://scripts/coop/steam.gd").new()
		steam.initialize()
	deploy_requested.connect(func(c):
		if Game.main:
			Game.deploy(c))
	returned.connect(func(outcome):
		if Game.main:
			if outcome.is_empty():
				Game.goto_hub()
			else:
				Game.main.show_screen("results", {"result": outcome}))

func active() -> bool:
	return phase != "offline"

func authority() -> bool:
	return not active() or wire.hosting

func random_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

func local(host: bool, port := 38473) -> void:
	if active():
		return
	if wire.local(host,port) != OK:
		report("Loopback unavailable")
		return
	_port = port
	start(host)

func start(host: bool) -> void:
	_hello = false
	phase = "bunker" if host else "joining"
	deadline = Time.get_ticks_msec() + 15000
	if host:
		if not Profile.claim_save() or not outbox.open(Profile.save_path):
			stop("Profile busy or outcome cache damaged")
			return
		mine = "1"
		leader = mine
		_admit(1,mine,"host","")
	report("Party open" if host else "Connecting")

func report(message: String) -> void:
	status = message
	changed.emit()

func _admit(id: int, slot: String, account: String, token: String) -> void:
	routes[id] = slot
	accounts[slot] = account
	tokens[slot] = token
	roster[slot] = {"ready":false,"live":true,"state":"bunker","loaded":false}
	_reset()

func _reset() -> void:
	plans.clear()
	for member in roster.values():
		member.ready = false
	_generation += 1

func _sync() -> void:
	for id in routes:
		if id != 1:
			wire.send(id,{"op":"party","roster":roster,"leader":leader,"mine":routes[id],
				"phase":phase,"zone":zone,"generation":_generation,"raid":raid_id})
	if steam:
		steam.publish()
	changed.emit()

func send_to(slot: String, message: Dictionary, channel := 0) -> bool:
	var id = routes.find_key(slot)
	return id != null and id != 1 and wire.send(id,message,channel)

func request(op: String, args := {}) -> void:
	if phase in ["offline","joining","lost"]:
		return
	if op=="abandon":
		if phase!="active" or not result.is_empty() or not journal or not journal.abandon(raid_id,Profile):
			report("Could not save departure")
			return
	_sequence += 1
	var msg := {"op":op,"seq":_sequence,"gen":_generation,"raid":raid_id}
	msg.merge(args)
	if wire.hosting:
		_receive(1,msg)
	else:
		wire.send(1,msg,3 if op == "voice" else 1 if op == "input" else 0)

func toggle_ready() -> void:
	if phase != "bunker" or not roster.has(mine):
		return
	var manifest := Manifest.prepare(Profile)
	_stamp = JSON.stringify(manifest)
	request("ready",{"plan":{} if roster[mine].ready else manifest})

func _join(id: int, msg: Dictionary) -> void:
	if routes.has(id):
		return
	var account := wire.identity(id)
	var token = msg.get("token")
	var why := ""
	if id<=1:
		return
	if msg.get("protocol") != PROTOCOL or msg.get("content") != CONTENT:
		why = "Incompatible protocol or content"
	elif account == "" or not token is String or token.length() != 32 or not token.is_valid_hex_number():
		why = "Identity unavailable"
	elif not msg.get("raid") is String or msg.raid.length()>32:
		why = "Invalid session"
	elif msg.raid!="" and (msg.raid!=raid_id or phase=="settling" or roster.get(tokens.find_key(token),{}).get("state","") in ["extracted","mia","died"]):
		var packet := outbox.get_receipt(msg.raid,account,token)
		if packet.is_empty():
			wire.send(id,{"op":"closed","reason":"Raid ended without a receipt. Deployment restored."})
			return
		var owner_slot = tokens.find_key(token)
		if raid_id==msg.raid and owner_slot!=null and accounts[owner_slot]==account and not roster[owner_slot].live:
			routes[id] = owner_slot
			roster[owner_slot].live = true
			roster[owner_slot].loaded = false
			_sync()
		else:
			packet.detached = true
		wire.send(id,packet)
		return
	elif phase == "active":
		var slot = tokens.find_key(token)
		if slot != null and roster[slot].live and routes.find_key(slot) not in wire.members:
			routes.erase(routes.find_key(slot))
			roster[slot].live = false
		if slot == null or msg.get("raid") != raid_id or accounts[slot] != account or roster[slot].live or roster[slot].state not in ["alive","down"]:
			why = "Raid locked"
		else:
			routes[id] = slot
			roster[slot].live = true
			roster[slot].loaded = false
			_sync()
			wire.send(id,{"op":"resume","conditions":conditions})
			return
	elif phase != "bunker" or roster.size() >= LIMIT:
		why = "Party full or deploying"
	elif token in tokens.values() or (account != "loopback" and account in accounts.values()):
		why = "Already connected"
	if why != "":
		wire.send(id,{"op":"denied","reason":why})
		return
	for i in range(2,LIMIT+1):
		if not roster.has(str(i)):
			_admit(id,str(i),account,token)
			_sync()
			return

func _receive(id: int, msg: Dictionary) -> void:
	if not wire.hosting:
		if id == 1:
			_client(msg)
		return
	if msg.op == "hello":
		_join(id,msg)
		return
	var lane := _speech if msg.op == "voice" else _motion if msg.op == "input" else _last
	if not routes.has(id) or msg.get("raid") != raid_id or not Manifest.number(msg.get("seq"),1,2147483647) or msg.seq <= lane.get(id,0):
		return
	lane[id] = msg.seq
	var slot: String = routes[id]
	if msg.op == "voice":
		voice.receive(slot,msg)
		return
	if phase == "bunker":
		if msg.get("gen") != _generation:
			return
		match msg.op:
			"leader":
				if slot != leader or not roster.has(msg.get("target")):
					return
				leader = msg.target
			"map":
				if slot != leader or not msg.get("zone") in Raid.active_zone_ids():
					return
				zone = msg.zone
				_reset()
			"ready":
				if msg.get("plan") == {}:
					plans.erase(slot)
				elif Manifest.deployment(msg.get("plan")):
					plans[slot] = msg.plan.duplicate(true)
				else:
					report("Invalid deployment loadout")
					return
				roster[slot].ready = plans.has(slot)
			"launch":
				if slot != leader or roster.size() != plans.size() or roster.size() < 2:
					return
				_launch()
				return
			_:
				gameplay.emit(slot,msg)
				return
		_sync()
	elif phase in ["loading","active"] and msg.op == "loaded":
		_loaded(slot)
	elif phase in ["active","settling"] and msg.op == "ack":
		if roster[slot].state in ["died","extracted","mia"] and msg.get("settlement") == raid_id+"/"+slot:
			_confirm(slot)
			_check_end()
	elif phase == "active":
		if msg.op == "abandon":
			if world and world.raid:
				world._resolve(slot,"mia","")
			else:
				finish(slot,{"outcome":"mia","duration":0.0,"kills":{}},{})
		elif msg.op=="watch" or (roster[slot].loaded and roster[slot].state in ["alive","down"]):
			gameplay.emit(slot,msg)

func _prepare() -> bool:
	if JSON.stringify(Manifest.prepare(Profile)) != _stamp:
		return false
	journal = Journal.new(Profile.save_path)
	result = {}
	receipts.clear()
	var ticket := {}
	if not wire.hosting:
		ticket = {"token":_token,"slot":mine,"port":_port,"content":CONTENT}
		if not _port and steam and steam.api:
			ticket.merge({"lobby":str(steam.lobby),"host":str(steam.owner),"account":str(steam.api.getSteamID())})
	return journal.prepare(raid_id,Profile,ticket)

func resume_guest() -> bool:
	if active() or Profile.coop_pending:
		return false
	var pending := Journal.new(Profile.save_path)
	var ticket: Dictionary = pending.record.get("ticket",{})
	if ticket.get("content")!=CONTENT or not ticket.get("token") is String or ticket.token.length()!=32:
		return false
	var port := int(ticket.get("port",0))
	if port:
		if not OS.is_debug_build() or port<1 or port>65535:
			return false
	elif not steam or not steam.initialize() or str(steam.api.getSteamID())!=ticket.get("account"):
		return false
	if not pending.resume(Profile):
		return false
	journal = pending
	raid_id = journal.record.raid
	mine = ticket.slot
	_token = ticket.token
	_port = port
	_cold = true
	receipts.clear()
	_begin_reconnect()
	if not port:
		steam.rejoin(int(ticket.lobby),int(ticket.host))
	return true

func _begin_reconnect() -> void:
	phase = "lost"
	_rejoining = true
	if world:
		world.scene.process_mode = Node.PROCESS_MODE_DISABLED
	report("Reconnecting to raid")
	_retry(Time.get_ticks_msec())
	if not Game.main or is_instance_valid(_recovery):
		return
	_recovery = ConfirmationDialog.new()
	_recovery.title = "Reconnecting to raid"
	_recovery.dialog_text = "Your survivor remains in the raid. Retrying automatically.\nIf the host is gone, restore your pre-raid save. This ends reconnection."
	_recovery.ok_button_text = "Keep trying"
	_recovery.cancel_button_text = "Restore pre-raid save"
	_recovery.exclusive = true
	_recovery.dialog_hide_on_ok = false
	_recovery.confirmed.connect(func(): _retry_at = 0)
	_recovery.canceled.connect(func():
		if _rejoining:
			stop("Connection interrupted. Pre-raid save restored."))
	add_child(_recovery)
	_recovery.popup_centered()

func _end_reconnect() -> void:
	_rejoining = false
	_cold = false
	if is_instance_valid(_recovery):
		_recovery.queue_free()
		_recovery = null

func _launch() -> void:
	conditions = Raid.roll_conditions(Profile.raid_counter+1,Profile.discoveries,zone)
	# Static furniture and tabletop keys are rebuilt on every peer,
	# including a cold rejoin. The host owns this one world roll.
	conditions["world_loot_mult"] = Profile.character.mod("rare_loot_mult")
	raid_id = random_id()
	if not _prepare():
		raid_id = ""
		_reset()
		_sync()
		report("Loadout changed or save unavailable")
		return
	phase = "loading"
	deadline = Time.get_ticks_msec() + LOADING_MS
	for m in roster.values():
		m.state = "loading"
		m.loaded = false
	_sync()
	for slot in roster:
		send_to(slot,{"op":"deploy","conditions":conditions})
	deploy_requested.emit(conditions)

func loaded() -> void:
	request("loaded")

func _loaded(slot: String) -> void:
	if roster[slot].loaded or roster[slot].state not in ["loading","alive","down"]:
		return
	roster[slot].loaded = true
	if phase == "active" and world:
		world.resync(slot)
		_normal_timeout(routes.find_key(slot))
	if phase == "loading" and roster.values().all(func(m): return m.loaded):
		phase = "active"
		for id in routes:
			_normal_timeout(id)
		for m in roster.values():
			m.state = "alive"
	_sync()

func _normal_timeout(id) -> void:
	if wire.peer is ENetMultiplayerPeer and wire.members.has(id):
		wire.peer.get_peer(id).set_timeout(32,5000,30000)

func _client(msg: Dictionary) -> void:
	match msg.op:
		"voice":
			if msg.get("raid")==raid_id:
				voice.receive(msg.get("from",""),msg)
		"denied","closed":
			if _rejoining and msg.op=="denied" and msg.get("reason")=="Raid locked":
				wire.close()
				_hello = false
				_retry_at = Time.get_ticks_msec()+1500
				return
			stop(msg.get("reason","Session closed"))
		"party":
			if not msg.get("roster") is Dictionary or not msg.roster.has(msg.get("mine")):
				return
			if _rejoining and (msg.mine!=mine or msg.get("raid")!=raid_id):
				return
			mine = msg.mine
			leader = msg.leader
			phase = msg.phase
			if phase == "active":
				_normal_timeout(1)
			_generation = int(msg.generation)
			zone = msg.zone
			raid_id = msg.raid
			roster = msg.roster
			report("Connected")
		"deploy":
			deadline = Time.get_ticks_msec() + LOADING_MS
			if phase == "loading" and _prepare():
				conditions = msg.conditions
				deploy_requested.emit(conditions)
			else:
				stop("Could not lock deployment save")
		"resume":
			if phase == "active" and Profile.coop_pending:
				var rebuild := _cold
				_end_reconnect()
				if rebuild:
					conditions = msg.conditions
					deploy_requested.emit(conditions)
					return
				if world:
					world.last_tick = -1
					world.history.clear()
					world.samples.clear()
				loaded()
		"outcome":
			if msg.get("raid") == raid_id and msg.get("settlement")==raid_id+"/"+mine and result.is_empty() and journal != null:
				_end_reconnect()
				for proof in msg.get("proofs",[]):
					receipts[proof] = true
				if msg.result.outcome == "extracted":
					if not Manifest.valid(msg.get("plan")) or not msg.get("parcels") is Array or not Escrow.reserve(Profile,raid_id,mine,msg.parcels):
						report("Invalid extraction receipt")
						return
					Manifest.install(Profile,msg.plan)
					for id in msg.result.get("discoveries",[]):
						if id is String and RecordNote.RECORDS.has(id):
							Profile.add_discovery(id)
				if msg.result.get("growth") is Dictionary:
					Manifest.apply_growth(Profile,msg.result.growth)
					msg.result.erase("growth")
				if msg.result.get("field_entries") is Dictionary:
					Profile.tablet.guide.merge(msg.result.field_entries,true)
					msg.result.erase("field_entries")
				_commit(msg.result)
				if msg.get("detached",false):
					stop("Recovered final raid outcome")
		"confirmed":
			if msg.get("raid")==raid_id and roster.has(msg.get("slot")):
				_confirm(msg.slot)
		"return":
			if msg.get("raid")==raid_id and phase=="settling":
				_home()
		_:
			if msg.get("raid") == raid_id:
				gameplay.emit("1",msg)

func _commit(outcome: Dictionary) -> void:
	outcome.settlement = raid_id+"/"+mine
	if journal.commit(raid_id,Profile,outcome):
		result = outcome
		if wire.hosting:
			_confirm(mine)
		else:
			_deliver(false)
			request("ack",{"settlement":outcome.settlement})
		report("Settlement saved")
	else:
		report("Save error. Settlement requires recovery.")

func _confirm(slot: String) -> void:
	if receipts.has(slot):
		return
	receipts[slot] = true
	if wire.hosting:
		if not outbox.confirm(raid_id,slot):
			report("Outcome proof could not be cached")
		for id in roster:
			send_to(id,{"op":"confirmed","slot":slot,"raid":raid_id})
	_deliver(false)

func _deliver(close: bool) -> void:
	if result.is_empty() or not Profile.flags.has(Escrow.KEY):
		return
	var delivery := Escrow.deliver(Profile,raid_id,receipts,close)
	result.delivered = result.get("delivered",0)+delivery.delivered
	result.cancelled = result.get("cancelled",0)+delivery.cancelled
	result.pending = delivery.pending
	if delivery.has("error"):
		report("Transfer save failed. Delivery deferred.")

func finish(slot: String, outcome: Dictionary, plan: Dictionary, parcels := []) -> void:
	if not wire.hosting or phase != "active" or not roster.has(slot) or roster[slot].state not in ["alive","down"]:
		return
	roster[slot].state = outcome.outcome
	if slot == mine:
		if not Escrow.reserve(Profile,raid_id,mine,parcels):
			stop("Invalid local settlement")
			return
		_commit(outcome)
	else:
		var packet := {"op":"outcome","raid":raid_id,"settlement":raid_id+"/"+slot,"result":outcome,
			"plan":plan if outcome.outcome=="extracted" else {},"parcels":parcels,"proofs":receipts.keys()}
		if not outbox.remember(accounts[slot],tokens[slot],packet):
			report("Outcome could not be cached for reconnection")
		send_to(slot,packet)
	_sync()
	if roster.values().all(func(m): return m.state not in ["alive","down"]):
		phase = "settling"
		deadline = Time.get_ticks_msec()+10000
		_sync()
		_check_end()

func _check_end() -> void:
	if phase != "settling":
		return
	for slot in roster:
		if roster[slot].live and not receipts.has(slot) and Time.get_ticks_msec() < deadline:
			return
	for slot in roster.keys():
		if not roster[slot].live:
			_remove(slot)
		else:
			send_to(slot,{"op":"return","raid":raid_id})
	_home()
	_sync()

func _home() -> void:
	if Profile.coop_pending and not journal.recover(Profile,true):
		report("Save recovery failed")
		return
	_deliver(true)
	phase = "bunker"
	raid_id = ""
	for m in roster.values():
		m.state = "bunker"
		m.loaded = false
	_reset()
	var previous := result
	result = {}
	returned.emit(previous)

func _remove(slot: String) -> void:
	roster.erase(slot)
	accounts.erase(slot)
	tokens.erase(slot)
	if leader == slot:
		leader = "1"
	_reset()

var _token := ""

func _retry(now: int) -> void:
	wire.close()
	wire = Transport.new()
	_hello = false
	_retry_at = now + 5000
	if _port:
		wire.local(false,_port)
	elif steam and steam.lobby:
		var socket = ClassDB.instantiate("SteamMultiplayerPeer")
		if socket and socket.create_client(steam.owner,0) == OK:
			wire.attach(socket,false)
			wire.steam = steam.api
			wire.lobby = steam.lobby

func _process(dt: float) -> void:
	if steam:
		steam.poll()
	if not active():
		return
	wire.pump(_receive)
	var now := Time.get_ticks_msec()
	if phase in ["joining","loading"] and now > deadline:
		stop("Party connection or load timed out")
		return
	if not wire.hosting:
		if phase == "lost" and now > _retry_at and not wire.connected():
			_retry(now)
		if wire.connected() and not _hello:
			if _token.is_empty():
				_token = random_id()
			_hello = wire.send(1,{"op":"hello","protocol":PROTOCOL,"content":CONTENT,"token":_token,"raid":raid_id})
		elif _hello and not wire.connected():
			if phase == "lost":
				_hello = false
				return
			if phase == "active" and result.is_empty():
				_begin_reconnect()
				return
			stop("Host connection lost. Unresolved deployment restored.")
			return
	else:
		for id in routes.keys():
			if id == 1 or wire.members.has(id):
				continue
			var slot: String = routes[id]
			routes.erase(id)
			_last.erase(id)
			_motion.erase(id)
			_speech.erase(id)
			if phase == "loading":
				stop("Deployment interrupted")
				return
			if phase == "bunker":
				_remove(slot)
			else:
				roster[slot].live = false
			_sync()
		for id in wire.members.keys():
			if not routes.has(id) and now-wire.members[id] > 10000:
				wire.peer.disconnect_peer(id)
		_check_end()
	_poll += dt
	if _poll > 0.4:
		_poll = 0
		if phase == "bunker" and roster.has(mine) and roster[mine].ready and JSON.stringify(Manifest.prepare(Profile)) != _stamp:
			request("ready",{"plan":{}})

func stop(reason := "Party closed") -> void:
	voice.clear()
	voice.muted.clear()
	_speech.clear()
	var deployed := phase in ["loading","active","settling","lost"]
	if deployed:
		_deliver(true)
	if wire.hosting:
		for slot in roster:
			send_to(slot,{"op":"closed","reason":reason})
	if steam:
		steam.leave()
	wire.close()
	wire = Transport.new()
	if journal and Profile.coop_pending and not journal.recover(Profile,true):
		reason = "Could not recover deployment save"
	phase = "offline"
	roster.clear()
	accounts.clear()
	tokens.clear()
	routes.clear()
	plans.clear()
	_last.clear()
	_motion.clear()
	raid_id = ""
	mine = ""
	_token = ""
	_hello = false
	_port = 0
	share_transport = false
	_end_reconnect()
	report(reason)
	if deployed:
		returned.emit(result)
	result = {}
