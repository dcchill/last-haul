extends Node

var failures := 0
var count := 0

func check(valid: bool, what: String) -> void:
	count += 1
	if not valid:
		failures += 1
		push_error(what)

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	var buses := AudioServer.bus_count
	var rx := preload("res://scripts/field_os/radio.gd").new()
	var source := Node3D.new()
	var listener := Node3D.new()
	add_child(source)
	add_child(listener)
	rx.listener = listener
	add_child(rx)
	check(not rx.is_processing(),"idle")
	check(not rx.request("watch",null) and not rx.request("absent",source),"invalid request")
	rx.catalogue.senders["dispatch"] = {"name":"DISPATCH","channel":"E5","spacing":0}
	rx.catalogue.events["notice"] = {"sender":"dispatch","text":"Stand by.","audio":"res://assets/audio/field/open.wav"}
	rx.catalogue.events["missing"] = {"sender":"dispatch","audio":"res://missing.wav"}
	rx.catalogue.events["anonymous"] = {"audio":"res://assets/audio/field/open.wav"}
	check(not rx.request("anonymous",source),"missing sender id")
	check(not rx.request("missing",source),"missing voice")
	source.position.x = 900
	check(not rx.request("fault",source),"outside range")
	check(rx.request("watch",source),"global")
	check(not rx.request("glass",source),"out of range during active playback")
	check(not rx.request("watch",source),"duplicate")
	check(rx.request("notice",source) and rx.pending.size()==1,"independent sender queued")
	check(rx.request("challenge",source) and rx.active.id=="challenge","interruption")
	check(rx.strip.caption=="" and rx.strip.level==0,"cleared display")
	var before: float = Game.settings.radio_volume
	Game.settings.radio_volume = 0.0
	rx._volume()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(rx._bus)),"mute")
	Game.settings.radio_volume = before
	rx._volume()
	var timeout := Time.get_ticks_msec()+10000
	var peak := .0
	var words := false
	var queued := false
	while rx.is_processing() and Time.get_ticks_msec()<timeout:
		await get_tree().process_frame
		if rx.active.get("id","")=="notice":
			queued = true
		if rx.strip.caption.begins_with("Hostile") and rx.phase==rx.Phase.VOICE:
			words = true
		peak = maxf(peak,rx.strip.level)
	check(words and queued,"subtitle timing and queue drain")
	check(peak>0,"voice spectrum")
	check(not rx.is_processing() and not rx.strip.visible and not rx.player.stream,"release")
	source.position.x = 10
	check(not rx.request("watch",source),"event cooldown")
	rx._senders.clear()
	check(rx.request("fault",source),"in range")
	check(not rx.request("glass",source),"same sender spacing")
	var dispatch := Node3D.new()
	add_child(dispatch)
	rx.catalogue.events["expired"] = {"sender":"dispatch","audio":"res://assets/audio/field/open.wav","ttl":-1.0}
	check(rx.request("expired",dispatch),"expire while waiting")
	rx.catalogue.events["delayed"] = {"sender":"dispatch","audio":"res://assets/audio/field/open.wav","range":8}
	check(rx.request("delayed",dispatch),"accept nearby dispatch")
	dispatch.position.x = 30
	rx.cancel(source)
	check(rx.active.is_empty() and rx.pending.is_empty() and not rx.player.stream,"cancel, expiry and range recheck")
	rx._senders.clear()
	check(rx.request("glass",source),"repeat after cancel")
	source.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(rx.active.is_empty(),"invalidated sender")
	var captions: bool = Game.settings.radio_subtitles
	Game.settings.radio_subtitles = false
	check(not rx.burst("dry",dispatch,"Aid","Count requested.",0),"no reception without signal")
	check(rx.burst("call",dispatch,"Aid","Count requested.",.6),"field data burst")
	timeout = Time.get_ticks_msec()+3000
	while rx.strip.caption=="" and Time.get_ticks_msec()<timeout:
		await get_tree().process_frame
	check(rx.strip.visible and rx.strip.caption=="Count requested." and rx.strip.level==0,"readable text without voice or subtitles")
	Game.settings.radio_subtitles = captions
	check(rx.request("rl_warn",dispatch) and rx.active.id=="rl_warn","normal priority warning preempts text")
	check(rx.burst("pending",dispatch,"Aid","Received.",.9) and rx.pending.size()==1,"secondary report waits")
	rx.cancel(dispatch)
	check(rx.active.is_empty() and rx.pending.is_empty(),"teardown removes queued data")
	rx.queue_free()
	# Dummy audio releases stopped streams on its mixer thread.
	await get_tree().create_timer(.16).timeout
	check(AudioServer.bus_count==buses,"bus teardown")
	print("RADIO ",count," checks, failures ",failures," peak ",peak)
	get_tree().quit(int(failures>0))
