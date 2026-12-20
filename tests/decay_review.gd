extends Node
func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://Documentation/DeCay/"+id+".jpg",0.92)
	print("FRAME ",id)

func click(target: Control) -> void:
	var at := target.get_global_rect().get_center()
	var screen := target.get_viewport()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	screen.push_input(move,true)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = at
		e.global_position = at
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		screen.push_input(e,true)

func choose_button(page: Control,title: String) -> void:
	for b in page.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text==title:
			click(b)
			await get_tree().create_timer(0.18).timeout
			return
	assert(false,"Missing button "+title)

func _ready() -> void:
	Profile.save_path = "user://decay_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Profile.decay = DeCay.eco.start(421)
	var hub = load("res://scripts/world/bunker_hub.gd").new()
	add_child(hub)
	await get_tree().create_timer(1).timeout
	Profile.bunker.instances["probe"] = {"def":"personal_computer","phase":"completed","container":"","upgrade":{}}
	var tablet = hub.inventory_ui
	tablet.open("deCay")
	await get_tree().create_timer(1.5).timeout
	await snap("browse")
	var grid = tablet.shell.page.find_child("Listings",true,false)
	if grid==null or grid.get_child_count()<4:
		push_error("Missing listings grid")
		get_tree().quit(1)
		return
	print("PAGE ",tablet.shell.page.size," GRID ",grid.size," CARD ",grid.get_child(0).size)
	print("Shop draw calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var sample = grid.get_child(0)
	var search_id := String(sample.lot.s.id)
	click(sample)
	await get_tree().create_timer(0.55).timeout
	await snap("auction")
	var clock_label: Label = tablet.shell.page.find_child("TimeRemaining",true,false)
	var first := clock_label.text
	assert("m " in first and "s left" in first and "h left" not in first)
	var limit: LineEdit = tablet.shell.page.find_child("BidLimit",true,false)
	limit.text = "350"
	limit.text_changed.emit(limit.text)
	await get_tree().create_timer(1.4).timeout
	assert(first!=clock_label.text and limit.text=="350")
	var selected: Dictionary = Profile.decay.book[tablet.shell.page.mem.lot]
	var cash := Profile.currency
	click(tablet.shell.page.find_child("PlaceBid",true,false))
	await get_tree().create_timer(0.35).timeout
	assert(selected.high=="me" and cash-Profile.currency==350+DeCay.freight(selected))
	assert(not tablet.shell.page.find_child("PlaceBid",true,false))
	await snap("leading")
	var back = tablet.shell.page.find_child("BackToResults",true,false)
	assert(back)
	click(back)
	await get_tree().create_timer(0.3).timeout
	grid = tablet.shell.page.find_child("Listings",true,false)
	for card in grid.get_children():
		if card.lot.kind=="sale":
			click(card)
			break
	await get_tree().create_timer(0.4).timeout
	await snap("listing")
	assert(tablet.shell.page.mem.has("lot"))
	var bar = tablet.shell.page.find_child("MarketSearch",true,false)
	click(bar)
	assert(bar.has_focus())
	for character in ItemDB.display_name(search_id):
		var key := InputEventKey.new()
		key.pressed = true
		key.unicode = character.unicode_at(0)
		bar.get_viewport().push_input(key,true)
	assert(bar.text==ItemDB.display_name(search_id))
	click(tablet.shell.page.find_child("SubmitSearch",true,false))
	await get_tree().create_timer(0.45).timeout
	await snap("search")
	grid = tablet.shell.page.find_child("Listings",true,false)
	if not grid or grid.get_child_count()==0 or grid.get_child(0).lot.s.id!=search_id:
		push_error("Search did not return the selected lot")
		get_tree().quit(1)
		return
	click(grid.get_child(0).heart)
	await get_tree().create_timer(0.2).timeout
	assert(Profile.decay.watch.has(search_id))
	var sort = tablet.shell.page.find_child("SortOffers",true,false)
	sort.item_selected.emit(1)
	await get_tree().create_timer(0.25).timeout
	grid = tablet.shell.page.find_child("Listings",true,false)
	var previous := 0
	for card in grid.get_children():
		assert(card.lot.price>=previous)
		previous = card.lot.price
	bar = tablet.shell.page.find_child("MarketSearch",true,false)
	click(bar)
	bar.clear()
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	bar.get_viewport().push_input(enter,true)
	await get_tree().create_timer(0.25).timeout
	assert(tablet.shell.page.mem.query=="")
	grid = tablet.shell.page.find_child("Listings",true,false)
	grid.get_parent().scroll_vertical = 261
	await get_tree().process_frame
	click(grid.get_child(4))
	await get_tree().create_timer(0.3).timeout
	click(tablet.shell.page.find_child("BackToResults",true,false))
	await get_tree().create_timer(0.3).timeout
	grid = tablet.shell.page.find_child("Listings",true,false)
	assert(grid.get_parent().scroll_vertical==261)
	tablet.shell.page.find_child("SortOffers",true,false).item_selected.emit(2)
	await get_tree().create_timer(0.25).timeout
	grid = tablet.shell.page.find_child("Listings",true,false)
	previous = 0
	for card in grid.get_children():
		assert(DeCay.closing_time(card.lot)>=previous)
		previous = DeCay.closing_time(card.lot)
	tablet.shell.page.mem.erase("sort")
	tablet.shell.page.mem.catalog_scroll = 0
	tablet.shell.page.mem.erase("lot")
	tablet.shell.page.mem.item = Profile.stash.stacks()[0]
	tablet.shell.page.choose("tab","Sell")
	await get_tree().create_timer(0.5).timeout
	await snap("sell")
	var amount: LineEdit = tablet.shell.page.find_child("LotPrice",true,false)
	amount.text = "123"
	amount.text_changed.emit(amount.text)
	await choose_button(tablet.shell.page,"72h")
	await choose_button(tablet.shell.page,"Auction")
	var publish: Button = tablet.shell.page.find_child("PublishLot",true,false)
	assert("10 min" in publish.text)
	await choose_button(tablet.shell.page,"5 min")
	assert(amount.text=="123" and "5 min" in publish.text)
	await snap("sell_auction")
	tablet.shell.page.right.get_parent().ensure_control_visible(publish)
	await get_tree().process_frame
	click(publish)
	await get_tree().create_timer(0.35).timeout
	assert(tablet.shell.page.mem.tab=="Mine")
	grid = tablet.shell.page.find_child("Listings",true,false)
	var own: Dictionary = grid.get_child(0).lot
	assert(own.kind=="auction" and own.price==123 and absi(own.closes_at-int(Time.get_unix_time_from_system())-300)<3)
	click(grid.get_child(0))
	await get_tree().create_timer(0.35).timeout
	await choose_button(tablet.shell.page,"15 min")
	await choose_button(tablet.shell.page,"Update auction")
	assert(absi(own.closes_at-int(Time.get_unix_time_from_system())-900)<3)
	await snap("edit_auction")
	own.closes_at = int(Time.get_unix_time_from_system())+1
	await get_tree().create_timer(2.2).timeout
	assert(not Profile.decay.book.has(own.key) and Profile.decay.shipments.size()==1)
	assert(not tablet.shell.page.find_child("TimeRemaining",true,false))
	print("PASS live bid, publish, edit and automatic close")
	for tab in ["Watch","Depot","Orders","Mine","Inbox","Dark","Browse"]:
		tablet.shell.page.choose("tab",tab)
		await get_tree().create_timer(0.22).timeout
	tablet.shell.page.choose("filters",true)
	await get_tree().create_timer(0.25).timeout
	await snap("filters")
	var start := Time.get_ticks_usec()
	tablet.shell.activate("deCay")
	print("Warm storefront rebuild (us) ",Time.get_ticks_usec()-start)
	await get_tree().create_timer(0.2).timeout
	var category := ItemDB.CATEGORY_LABEL.keys().find(ItemDB.category(search_id))+1
	click(tablet.shell.page.find_child("Category%d" % category,true,false))
	await get_tree().create_timer(0.25).timeout
	tablet.shell.page.find_child("MaxPrice",true,false).text = "100"
	click(tablet.shell.page.find_child("ApplyFilters",true,false))
	await get_tree().create_timer(0.25).timeout
	grid = tablet.shell.page.find_child("Listings",true,false)
	assert(grid and grid.get_child_count()>0)
	for card in grid.get_children():
		assert(ItemDB.category(card.lot.s.id)==ItemDB.category(search_id))
		assert(card.lot.price<=100)
	Profile.decay.level = 3
	tablet.shell.page.choose("filters",false)
	await get_tree().create_timer(0.3).timeout
	assert(tablet.shell.page.size.x<=tablet.device.RES.x)
	print("PASS storefront")
	Profile.bunker.instances.erase("probe")
	get_tree().quit()
