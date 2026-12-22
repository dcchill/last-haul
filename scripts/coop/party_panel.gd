extends VBoxContainer

signal back
var sound := false
var meter: Label

func _ready() -> void:
	Coop.changed.connect(refresh)
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			Coop.voice.testing = false)
	refresh()

func refresh() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if sound:
		_audio()
		return
	UITheme.Design.brand(self,"FIELD","SQUAD   /   %02d OF 06" % Coop.roster.size(),UITheme.ACCENT,25)
	if Coop.status != "":
		add_child(UITheme.wrapped(Coop.status,UITheme.DIM,410))
	if not Coop.active():
		if Coop.steam and Coop.steam.pending:
			add_child(UITheme.button("Cancel",Coop.stop))
			add_child(UITheme.button("Back",back.emit))
			return
		add_child(UITheme.button("Private Steam party",_steam.bind(true,false)))
		add_child(UITheme.button("Friends only",_steam.bind(true,true)))
		add_child(UITheme.button("Accept Steam invite",_steam.bind(false,false)))
		if OS.is_debug_build():
			add_child(UITheme.button("Local test   /   Host",Coop.local.bind(true)))
			add_child(UITheme.button("Local test   /   Join",Coop.local.bind(false)))
	else:
		if Coop.phase == "bunker":
			var lead: bool = Coop.mine == Coop.leader
			for id in Coop.roster:
				var row := HBoxContainer.new()
				add_child(row)
				var text := "Survivor %s    %s    %s" % [id,"YOU" if id == Coop.mine else "", "READY" if Coop.roster[id].ready else "Preparing"]
				row.add_child(UITheme.label(text,16))
				if id == Coop.leader:
					row.add_child(UITheme.label("  LEADER",15,UITheme.ACCENT))
				elif lead:
					row.add_child(UITheme.button("Make leader",Coop.request.bind("leader",{"target":id})))
			if Coop.wire.lobby and Coop.wire.hosting:
				add_child(UITheme.button("Invite friends",func(): Coop.steam.api.activateGameOverlayInviteDialog(Coop.wire.lobby)))
			var zones := Raid.active_zone_ids()
			var next: String = zones[(zones.find(Coop.zone)+1)%zones.size()]
			var map := UITheme.button("Map   /   "+Raid.zone_title(Coop.zone),Coop.request.bind("map",{"zone":next}))
			map.disabled = not lead
			if not lead:
				map.text += "  /  Leader selects"
			add_child(map)
			if Coop.wire.hosting and (Profile.selected_vehicle!="" or Profile.selected_aircraft!=""):
				var note := VehicleGarage.departure_note(Profile,Coop.zone)
				if note != "":
					add_child(UITheme.wrapped(note, UITheme.WARN,410))
				add_child(UITheme.button("Crew access   /   "+("Squad" if Coop.share_transport else "Owner only"),func():
					Coop.share_transport = not Coop.share_transport
					refresh()))
			if not Coop.authority() and (Profile.selected_vehicle != "" or Profile.selected_aircraft != ""):
				add_child(UITheme.wrapped("Guest vehicles remain in storage.",UITheme.DIM,410))
			add_child(UITheme.button("Stand down" if Coop.roster[Coop.mine].ready else "Ready",Coop.toggle_ready))
			if lead:
				var launch := UITheme.button("Deploy squad",Coop.request.bind("launch"))
				launch.disabled = Coop.roster.size() < 2 or not Coop.roster.values().all(func(m): return m.ready)
				if launch.disabled:
					launch.text = "Need two survivors" if Coop.roster.size() < 2 else "Waiting for all survivors to ready up"
				add_child(launch)
		add_child(UITheme.button("Close party" if Coop.wire.hosting else "Leave party",Coop.stop))
	add_child(UITheme.button("Voice and radio",func():
		sound = true
		refresh()))
	add_child(UITheme.button("Back",back.emit))

func _audio() -> void:
	var voice = Coop.voice
	UITheme.Design.brand(self,"FIELD","SQUAD   /   AUDIO",UITheme.ACCENT,25)
	add_child(UITheme.label("Hold F9 nearby    /    Hold F10 for radio",16))
	var mode := OptionButton.new()
	for label in ["Microphone off","Push to talk","Voice activation nearby"]:
		mode.add_item(label)
	mode.select(0 if not voice.enabled else 2 if voice.automatic else 1)
	mode.item_selected.connect(func(index):
		voice.enabled = index>0
		voice.automatic = index==2)
	add_child(mode)
	var device := OptionButton.new()
	for name_ in AudioServer.get_input_device_list():
		device.add_item(name_)
		if AudioServer.input_device==name_:
			device.select(device.item_count-1)
	device.item_selected.connect(func(index):
		voice._stop()
		AudioServer.input_device = device.get_item_text(index))
	add_child(device)
	var test := UITheme.button("Hold to test locally",func(): pass)
	test.button_down.connect(func(): voice.testing = true)
	test.button_up.connect(func(): voice.testing = false)
	add_child(test)
	meter = UITheme.label("",14,UITheme.ACCENT)
	add_child(meter)
	for row in [["Threshold","threshold"],["Nearby volume","near_volume"],["Radio volume","radio_volume"]]:
		var line := HBoxContainer.new()
		add_child(line)
		var title := UITheme.label(row[0],15)
		title.custom_minimum_size.x = 160
		line.add_child(title)
		var slider := HSlider.new()
		slider.custom_minimum_size.x = 245
		slider.max_value = 1.0
		slider.step = 0.005
		slider.value = voice.get(row[1])
		slider.value_changed.connect(func(value): voice.set(row[1],value))
		line.add_child(slider)
	var band := OptionButton.new()
	for label in ["Squad radio","Channel 1","Channel 2","Channel 3"]:
		band.add_item(label)
	band.select(voice.channel)
	band.item_selected.connect(func(index): voice.channel = index)
	add_child(band)
	var mutes := HBoxContainer.new()
	add_child(mutes)
	for id in Coop.roster:
		if id != Coop.mine:
			var mute := CheckBox.new()
			mute.text = "Mute "+id
			mute.button_pressed = voice.muted.get(id,false)
			mute.toggled.connect(func(on): voice.muted[id] = on)
			mutes.add_child(mute)
	add_child(UITheme.button("Back",func():
		voice.testing = false
		sound = false
		refresh()))

func _process(_dt: float) -> void:
	if sound and is_instance_valid(meter):
		meter.text = "Input peak   %d%%" % roundi(Coop.voice.peak*100.0)

func _steam(host: bool, friends: bool) -> void:
	if not Coop.steam:
		Coop.steam = preload("res://scripts/coop/steam.gd").new()
	Coop.steam.begin(host,friends)
	refresh()
