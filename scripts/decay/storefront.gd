extends Node
## FIELD OS storefront. All actions route back through the existing market service.
const UI := preload("res://scripts/field_os/ui.gd")
const Listing := preload("res://scripts/decay/listing.gd")
const FACE := UI.Design.FACE
const INK := Color("191b16")
const PAPER := Color("f5efdc")
const HONEY := Color("f2bf63")
const DIM := Color("c2c2ae")
const TOP := Color("282a21")
const TABS := {"Browse":"Shop","Sell":"Sell","Mine":"My listings","Orders":"Buy orders","Watch":"Watchlist","Depot":"Deliveries","Inbox":"Inbox","Dark":"Underground"}
const KINDS := {"":"All","sale":"Buy now","auction":"Auction","swap":"Barter"}
var app
var page
var mem: Dictionary
var d: Dictionary
var query: LineEdit
var words: PackedStringArray
var results: ScrollContainer
var sidebar: ScrollContainer
var grid: GridContainer
var auction_cards: Array[Listing] = []
var countdown: Label
var last_second := -1

func _box(bg: Color,x := 0,y := 0,radius := 0) -> StyleBoxFlat:
	var box := UI.box(bg,0)
	box.content_margin_left = x
	box.content_margin_right = x
	box.content_margin_top = y
	box.content_margin_bottom = y
	box.set_corner_radius_all(radius)
	return box

func _bar(parent: Control,bg: Color,x := 10,y := 0) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_box(bg,x,y))
	parent.add_child(panel)
	var h := UI.row(panel)
	h.add_theme_constant_override("separation",0)
	return h

func _text(parent: Control,value: String,px := 21,color := PAPER) -> Label:
	var label := UI.label(parent,value,px,color)
	label.add_theme_font_override("font",FACE)
	return label

func _link(parent: Control,title: String,callback: Callable,active := false,px := 21) -> Button:
	var b := UI.button(parent,title,callback)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",FACE)
	b.add_theme_font_size_override("font_size",px)
	for state in ["normal","hover","pressed"]:
		var style := _box(Color.TRANSPARENT if state=="normal" else Color("484537"),12,6)
		if active:
			style.border_width_bottom = 3
			style.border_color = HONEY
			style.content_margin_bottom = 3
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",HONEY if active or state!="normal" else PAPER)
	return b

func _spacer(parent: Control) -> void:
	var empty := Control.new()
	empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(empty)

func header(market,held: int) -> void:
	app = market
	page = app.page
	mem = app.mem
	d = app.d
	page.add_theme_constant_override("separation",0)
	var head := _bar(page,TOP,12,8)
	head.add_theme_constant_override("separation",14)
	var logo := Button.new()
	logo.flat = true
	logo.focus_mode = Control.FOCUS_NONE
	logo.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	logo.custom_minimum_size = Vector2(184,63)
	head.add_child(logo)
	page.Art.add(logo,"deCay",Color("93ccb4"),0)
	logo.get_child(0).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	logo.pressed.connect(home)
	# The query and submit control share a single high-contrast search field.
	var search := _bar(head,PAPER,0)
	search.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
	search.get_parent().add_theme_stylebox_override("panel",_box(PAPER,0,0,5))
	var lens := Control.new()
	lens.custom_minimum_size.x = 48
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	search.add_child(lens)
	lens.draw.connect(func():
		var at := Vector2(24,lens.size.y/2-2)
		lens.draw_arc(at,9,0,TAU,32,INK,3,true)
		lens.draw_line(at+Vector2(6,6),at+Vector2(15,15),INK,3,true))
	query = app.input(search,mem.get("query",""),"Search items, categories or sellers")
	query.name = "MarketSearch"
	query.custom_minimum_size.y = 54
	query.add_theme_font_override("font",FACE)
	query.add_theme_font_size_override("font_size",24)
	for state in ["normal","focus","read_only"]:
		query.add_theme_stylebox_override(state,_box(Color.TRANSPARENT,4))
	for color in ["font_color","caret_color","clear_button_color","clear_button_color_pressed"]:
		query.add_theme_color_override(color,INK)
	query.add_theme_color_override("font_placeholder_color",Color("65665b"))
	query.add_theme_color_override("selection_color",Color("b1c9af"))
	query.add_theme_color_override("font_selected_color",INK)
	query.clear_button_enabled = true
	query.text_submitted.connect(_search)
	var submit := _link(search,"Search",func(): _search(query.text),false,24)
	submit.name = "SubmitSearch"
	submit.custom_minimum_size.x = 148
	submit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal","hover","pressed"]:
		var style := _box(HONEY if state=="normal" else Color("ffdb8e"),15,5,5)
		style.corner_radius_top_left = 0
		style.corner_radius_bottom_left = 0
		submit.add_theme_stylebox_override(state,style)
		submit.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",INK)
	var wallet := VBoxContainer.new()
	head.add_child(wallet)
	wallet.add_theme_constant_override("separation",0)
	_text(wallet,Listing.dollars(Profile.currency)+" available",24,HONEY)
	_text(wallet,"%s held   /   Rep %d" % [Listing.dollars(held),d.rep],18,DIM)
	var nav := _bar(page,Color("1e211b"),6)
	for key in TABS:
		_link(nav,TABS[key],app.select.bind("tab",key),app.tab==key)
	_spacer(nav)
	if d.level==1:
		_text(nav,"Woodlands   /   "+d.events[0]+"  ",19,Color("acccaa"))
	else:
		for i in int(d.level):
			var route := _link(nav,DeCay.eco.REGIONS[i],app.select.bind("region",i),i==app.region,18)
			route.tooltip_text = d.events[i]
	if d.has("pickup"):
		var strip := _bar(page,Color("503918"))
		app.pickup_status(strip)

func home() -> void:
	mem.erase("sort")
	app.select("tab","Browse")

func _search(text: String) -> void:
	if app.tab in ["Sell","Inbox","Depot"] or (app.tab=="Dark" and not DeCay.underground()):
		mem.tab = "Browse"
	mem.side_scroll = 0
	app.select("query",text.strip_edges())

func _matches(o: Dictionary) -> bool:
	if app.tab=="Mine":
		if o.owner!="":
			return false
	elif o.owner=="" or o.r!=app.region or not DeCay.accessible(o) or o.dark!=(app.tab=="Dark"):
		return false
	if app.tab=="Watch" and not d.watch.has(o.s.id) and not d.follow.has(o.owner):
		return false
	if mem.get("kind","")!="" and mem.kind!=o.kind:
		return false
	if mem.get("filters",false):
		if int(mem.get("grade","0"))>DeCay.eco.quality(o.s)*100:
			return false
		if int(mem.get("ceiling","0"))>0 and o.price>int(mem.ceiling):
			return false
	if words.is_empty():
		return true
	var category := ItemDB.category(o.s.id)
	var terms := " ".join([ItemDB.display_name(o.s.id),o.s.id,category,ItemDB.CATEGORY_LABEL.get(category,""),d.people.get(o.owner,{"name":"You"}).name,Listing.MODES[o.kind],o.s.get("custom_name",""),o.s.get("finish","")])
	for word in words:
		if terms.findn(word)<0:
			return false
	return true

func _sort(lots: Array) -> void:
	match mem.get("sort","Featured"):
		"Price": lots.sort_custom(func(a,b): return a.price<b.price)
		"Ending": lots.sort_custom(func(a,b): return DeCay.closing_time(a)<DeCay.closing_time(b))
		"Quality": lots.sort_custom(func(a,b): return DeCay.eco.quality(a.s)>DeCay.eco.quality(b.s))
		_:
			# Put one of each kind of equipment first, then fill from the remaining real offers.
			var groups := {}
			for o in lots:
				groups.get_or_add(ItemDB.category(o.s.id),[]).append(o)
			lots.clear()
			while not groups.is_empty():
				for category in groups.keys():
					lots.append(groups[category].pop_front())
					if groups[category].is_empty():
						groups.erase(category)

func _save_search() -> void:
	var filters := {}
	for key in ["grade","ceiling","class_index","filters","kind","sort"]:
		if mem.has(key):
			filters[key] = mem[key]
	filters.region = app.region
	app.send("searches",{"key":query.text.strip_edges(),"filters":filters})

func _restore_search(text: String) -> void:
	for key in ["grade","ceiling","class_index","filters","kind","sort"]:
		mem.erase(key)
	if d.searches[text] is Dictionary:
		mem.merge(d.searches[text],true)
	mem.tab = "Browse"
	_search(text)

func _category(parent: Control,title: String,index: int,count: int) -> void:
	var current: bool = mem.get("class_index",0)==index
	var b := _link(parent,title,app.select.bind("class_index",index),false,20)
	b.name = "Category%d" % index
	b.clip_text = true
	b.tooltip_text = title
	var style := _box(Color("484331") if current else Color.TRANSPARENT,12,5)
	style.content_margin_right = 38
	if current:
		style.border_color = HONEY
		style.border_width_left = 4
		style.content_margin_left = 8
		b.add_theme_color_override("font_color",HONEY)
	b.add_theme_stylebox_override("normal",style)
	var n := _text(b,str(count),18,HONEY if current else DIM)
	n.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	n.position.x -= 10
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _categories(parent: Control,counts: Dictionary,total: int) -> void:
	var col := UI.column(parent)
	sidebar = col.get_parent()
	var panel := sidebar.get_parent() as PanelContainer
	panel.size_flags_horizontal = Control.SIZE_FILL
	panel.custom_minimum_size.x = 243
	panel.add_theme_stylebox_override("panel",_box(Color("22251f"),4,5))
	col.add_theme_constant_override("separation",0)
	if app.tab=="Watch" and not d.searches.is_empty():
		_text(col,"  Saved searches",22,HONEY)
		for text in d.searches:
			var b := _link(col,text if text!="" else "All matching lots",_restore_search.bind(text))
			b.clip_text = true
	_text(col,"  Categories",24,HONEY)
	_category(col,"All categories",0,total)
	var i := 0
	for cat in ItemDB.CATEGORY_LABEL:
		i += 1
		if counts.has(cat) or mem.get("class_index",0)==i:
			var short_names := {"treatment":"Treatment","material":"Construction","book":"Training","maintenance":"Maintenance","vehicle":"Vehicle supplies"}
			_category(col,short_names.get(cat,ItemDB.CATEGORY_LABEL[cat]),i,counts.get(cat,0))
	_text(col,"  Simulated survivors",18,DIM)
	sidebar.set_deferred("scroll_vertical",mem.get("side_scroll",0))

func _tools(parent: Control,total: int) -> void:
	var row := _bar(parent,Color("191b16"),3,3)
	_text(row,"%d results   " % total,23)
	for key in KINDS:
		_link(row,KINDS[key],app.select.bind("kind",key),mem.get("kind","")==key,19)
	_spacer(row)
	_link(row,"Save search" if not d.searches.has(query.text) else "Unsave",_save_search,false,19)
	_link(row,"Filters",app.select.bind("filters",not mem.get("filters",false)),mem.get("filters",false),19)
	var sort := OptionButton.new()
	sort.name = "SortOffers"
	sort.add_theme_font_override("font",FACE)
	sort.add_theme_font_size_override("font_size",19)
	row.add_child(sort)
	var choices := {"Featured":"Featured","Price":"Lowest price","Ending":"Ending soon","Quality":"Best condition"}
	for key in choices:
		sort.add_item("Sort by   "+choices[key])
	sort.select(maxi(0,choices.keys().find(mem.get("sort","Featured"))))
	sort.item_selected.connect(func(i): app.select("sort",choices.keys()[i]))
	if mem.get("filters",false):
		row = _bar(parent,TOP,8,4)
		_text(row,"Minimum grade %  ",19)
		var low: LineEdit = app.input(row,mem.get("grade",""),"0")
		_text(row,"    Max price $  ",19)
		var high: LineEdit = app.input(row,mem.get("ceiling",""),"Any")
		high.name = "MaxPrice"
		var apply := func():
			mem.grade = str(clampi(int(low.text),0,100))
			mem.ceiling = str(maxi(0,int(high.text)))
			_search(query.text)
		low.text_submitted.connect(apply.unbind(1))
		high.text_submitted.connect(apply.unbind(1))
		_link(row,"Apply",apply,true).name = "ApplyFilters"
		_link(row,"Reset",home)

func _show(id: String) -> void:
	mem.catalog_scroll = results.scroll_vertical
	mem.side_scroll = sidebar.scroll_vertical
	mem.scroll = 0
	page.choose("lot",id)

func _watch(o: Dictionary) -> void:
	mem.catalog_scroll = results.scroll_vertical
	mem.side_scroll = sidebar.scroll_vertical
	app.send("watch",{"key":o.s.id,"amount":o.price})

func _clock(chosen := {}) -> void:
	var timer := Timer.new()
	add_child(timer)
	var price: int = chosen.get("price",0)
	var leader: String = chosen.get("high","")
	var balance := Profile.currency
	timer.timeout.connect(func():
		var now := int(Time.get_unix_time_from_system())
		if last_second==now:
			return
		last_second = now
		if countdown:
			countdown.text = _deadline(chosen,now)
			if not d.book.has(chosen.key):
				var outcome := "Auction ended"
				if chosen.high=="me":
					outcome = "Auction won • see Deliveries"
				elif chosen.owner=="":
					outcome = "No bids • collect in Deliveries" if chosen.high=="" else "Auction sold • see Inbox"
				page.svc.notify(outcome)
				page.shell.refresh()
			elif chosen.price!=price or chosen.high!=leader:
				page.svc.notify("Outbid • funds released" if leader=="me" and chosen.high!="me" else "Auction bid changed")
				page.shell.refresh()
			return
		var refresh := balance!=Profile.currency
		for card in auction_cards:
			if mem.get("sort","")=="Ending" and card.deadline!=DeCay.closing_time(card.lot):
				refresh = true
			if mem.get("sort","")=="Price" and card.original_price!=card.lot.price:
				refresh = true
			card.update_time(now)
			if not d.book.has(card.lot.key):
				refresh = true
		# Preserve a search or price being typed when another auction closes.
		if refresh and not page.get_viewport().gui_get_focus_owner() is LineEdit:
			mem.catalog_scroll = results.scroll_vertical
			mem.side_scroll = sidebar.scroll_vertical
			page.shell.refresh())
	timer.start(0.25)

func _deadline(lot: Dictionary,now: int) -> String:
	return "%s    /    %s" % [DeCay.eco.REGIONS[lot.r],Listing.time_left(lot,now)]

func browse() -> void:
	words = query.text.split(" ",false)
	var lots := []
	var counts := {}
	var total := 0
	var category: int = mem.get("class_index",0)
	for o in d.book.values():
		if not _matches(o):
			continue
		var cat := ItemDB.category(o.s.id)
		total += 1
		counts[cat] = counts.get(cat,0)+1
		if category==0 or ItemDB.CATEGORY_LABEL.keys().find(cat)+1==category:
			lots.append(o)
	_sort(lots)
	var chosen: Dictionary = d.book.get(mem.get("lot",""),{})
	if not chosen.is_empty() and chosen in lots:
		var bar := _bar(page,INK)
		_link(bar,"<  Back to results",page.choose.bind("lot",""),true).name = "BackToResults"
		_spacer(bar)
		countdown = _text(bar,_deadline(chosen,int(Time.get_unix_time_from_system())),22,HONEY)
		countdown.name = "TimeRemaining"
		if chosen.kind=="auction":
			_clock(chosen)
		app.columns()
		app.detail(chosen)
		return
	mem.erase("lot")
	var body := UI.row(page)
	UI.grow(body)
	body.add_theme_constant_override("separation",12)
	_categories(body,counts,total)
	var list := VBoxContainer.new()
	body.add_child(UI.grow(list))
	list.add_theme_constant_override("separation",6)
	_tools(list,lots.size())
	if lots.is_empty():
		var message := "No matching listings"
		if app.tab=="Watch" and d.watch.is_empty() and d.follow.is_empty():
			message = "Your watchlist is empty. Select a heart to watch an item."
		elif app.tab=="Mine":
			message = "No active listings match this search."
		_text(list,message,23,DIM)
		_link(list,"Browse all listings",home)
		return
	results = ScrollContainer.new()
	results.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.add_child(UI.grow(results))
	grid = GridContainer.new()
	grid.name = "Listings"
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	results.add_child(grid)
	for o in lots:
		var card := Listing.new()
		grid.add_child(card)
		card.setup(o,d.people.get(o.owner,{"name":"You"}).name,_show.bind(o.key),_watch.bind(o))
		if o.kind=="auction":
			auction_cards.append(card)
	if not auction_cards.is_empty():
		_clock()
	results.set_deferred("scroll_vertical",mem.get("catalog_scroll",0))
