extends Node
const Optic := preload("res://scripts/inventory/ar_optic.gd")
const Order := preload("res://scripts/gunsmith/order.gd")
const UI := preload("res://scripts/field_os/ui.gd")
const Storefront := preload("res://scripts/decay/storefront.gd")
const Preview := preload("res://scripts/field_os/preview.gd")
var page
var mem: Dictionary
var d: Dictionary
var left
var right
var region: int
var tab: String

func button(c,title: String,fn: Callable,on := false) -> Button:
	var b := UI.button(c,title,fn,on)
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = title
	return b

func input(c,value,hint: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = str(value)
	e.placeholder_text = hint
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(e)
	return e

func send(op: String,x := {}) -> void:
	var why := DeCay.transact(page.svc,op,x)
	# Keep the selected sale type, time and amount when a correctable input fails.
	if why!="" and op=="post" and is_same(d,Profile.decay) and DeCay.online(page.svc):
		page.svc.notify(why)
		return
	if why=="" and op=="post":
		mem.erase("item")
		mem.tab = "Mine"
	if why=="" and op=="bid":
		var lot: Dictionary = d.book[x.key]
		if lot.high=="me":
			page.svc.notify("Leading • $%d held with shipping" % (lot.cap+lot.reserved))
		else:
			page.svc.notify("Outbid by an automatic bid • no funds held")
	page.report(why)

func select(key: String,value) -> void:
	mem.erase("lot")
	mem.catalog_scroll = 0
	mem.scroll = 0
	if key=="tab":
		for field in ["query","kind","class_index","filters","grade","ceiling","side_scroll"]:
			mem.erase(field)
	page.choose(key,value)

func columns() -> void:
	page.split()
	left = page.left
	right = page.right
	left.get_parent().get_parent().add_theme_stylebox_override("panel",UITheme.surface(Color("30291b96"),UI.GOLD,20,14))

func open(p) -> void:
	page = p
	mem = p.mem
	d = Profile.decay
	if not DeCay.online(p.svc) or d.is_empty():
		columns()
		page.head(left,"deCay   /   Commerce after civilization.")
		page.Art.add(left,"deCay",Color("90cebe"),278)
		page.body(left,"A pre-collapse storefront kept online by independent relay crews. Purchases route to your bunker.")
		page.head(right,"RELAY  /  OFFLINE")
		page.body(right,"Build a personal computer in the bunker and install a relay. Field access needs radio coverage or a live uplink.")
		if p.svc.computer() and d.is_empty() and DeCay.allowed():
			button(right,"Install relay   $350",send.bind("install"))
		elif not d.is_empty():
			page.body(right,"Local route  /  "+d.events[0])
			button(right,"Reconnect",p.shell.refresh)
		return
	DeCay.eco.d = d
	region = clampi(mem.get("region",0),0,d.level-1)
	tab = mem.get("tab","Browse")
	var held := 0
	for o in d.book.values():
		if o.high=="me":
			held += o.cap+o.get("reserved",0)
		if o.kind=="order":
			held += o.price*o.s.count
	var store := Storefront.new()
	add_child(store)
	store.header(self,held)
	if tab in ["Browse","Watch","Mine"] or (tab=="Dark" and DeCay.underground()):
		store.browse()
		return
	columns()
	if tab=="Depot" or tab=="Inbox":
		page.head(right,"RELAY %d   /   %s" % [d.level,d.events[region]])
		if d.level<3 and not Profile.raid_in_progress:
			button(right,"Expand network   $%d" % (350*(d.level+1)),send.bind("install"))
		page.body(right,"Access %d regions • %d listings • %d inbound slots" % [d.level,DeCay.slots(),d.level*6])
		var parcel_buttons := {}
		for id in d.shipments:
			var b := button(left,"",send.bind("claim",{"key":id}))
			update_parcel(b,d.shipments[id])
			if not d.shipments[id].ready:
				parcel_buttons[id] = b
		if not parcel_buttons.is_empty():
			var timer := Timer.new()
			add_child(timer)
			timer.timeout.connect(func():
				for id in parcel_buttons.keys():
					var b: Button = parcel_buttons[id]
					var parcel: Dictionary = d.shipments.get(id,{})
					if parcel.is_empty():
						b.queue_free()
					else:
						update_parcel(b,parcel)
					if parcel.is_empty() or parcel.ready:
						parcel_buttons.erase(id)
				if parcel_buttons.is_empty():
					timer.queue_free())
			timer.start(1.0)
		for id in d.get("motors",{}):
			var lot: Dictionary = d.motors[id]
			if lot.r>=d.level and lot.due==0:
				continue
			var text := "%s / %d km / %s" % [VehicleDB.get_def(lot.type).name,lot.data.state.km,d.people[lot.owner].name]
			page.body(left,text)
			if lot.due==0:
				button(left,"Reserve transport   $%d" % lot.price,send.bind("haul",{"key":id,"quote":lot.price}))
			else:
				button(left,"Park in garage" if lot.due<=d.hour else "Transport / %dh"%(lot.due-d.hour),send.bind("park",{"key":id})).disabled = lot.due>d.hour
		if tab=="Inbox":
			page.head(left,"RECEIPTS")
			for rec in d.get("records",[]):
				page.body(left,"%dh  /  %s %s x%d  /  $%d  /  %s" % [rec.hour,rec.kind,ItemDB.display_name(rec.item),rec.qty,rec.cost,d.people[rec.party].name])
		for msg in d.messages:
			page.body(right,msg)
		return
	if tab=="Sell":
		var stacks := []
		if Profile.raid_in_progress:
			for g in p.player.loadout.carried_grids():
				stacks.append_array(g.stacks())
		else:
			stacks = Profile.stash.stacks()
		for s in stacks:
			button(left,"%s ×%d" % [ItemDB.display_name(s.id),s.count],select.bind("item",s),mem.get("item")==s)
		if mem.get("item") in stacks:
			sell(mem.item)
		else:
			page.body(right,"Choose a carried lot." if Profile.raid_in_progress else "Choose a stash lot. Contents and fitted parts are included.")
		return
	if tab=="Dark" and not DeCay.underground():
		page.body(right,"Private relay contract / Upgrade to level 3, sell five lots and receive three deliveries. %d sales / %d deliveries." % [d.rep,d.get("delivered",0)])
		return
	var q := store.query
	if tab=="Orders":
		page.head(left,"My buy orders")
		for lot in d.book.values():
			if lot.kind!="order" or lot.owner!="":
				continue
			button(left,"%s x%d / $%d each" % [ItemDB.display_name(lot.s.id),lot.s.count,lot.price],page.choose.bind("lot",lot.key))
			if lot.key==mem.get("lot"):
				button(left,"Cancel order",send.bind("cancel",{"key":lot.key}))
		if left.get_child_count()==1:
			page.body(left,"Search for an item above to place a buy order.")
		page.head(right,"REQUEST STOCK   /   24h")
		var minimum := input(right,"75","Minimum grade %")
		var qty := input(right,"1","Quantity")
		var amount := input(right,"","USD per unit • $10 fee")
		if q.text.length()>=2:
			for id in ItemDB.items:
				if ItemDB.display_name(id).findn(q.text)>=0 and ItemDB.get_def(id).get("value",0)>0:
					button(right,ItemDB.display_name(id),func(): send("order",{"key":id,"amount":int(amount.text),"r":region,"hours":24,"n":int(qty.text),"minimum":int(minimum.text)}))
		else:
			page.body(right,"Search for at least two letters to request an item.")

func update_parcel(b: Button,parcel: Dictionary) -> void:
	var status := "Collect at bunker" if Profile.raid_in_progress else "Collect"
	if not parcel.ready:
		status = "Arrives in %d min" % DeCay.shipment_minutes_left(parcel)
	b.text = "%s ×%d   /   %s" % [ItemDB.display_name(parcel.s.id),parcel.s.count,status]
	b.tooltip_text = b.text
	b.disabled = not parcel.ready or Profile.raid_in_progress

func pickup_status(strip: Control) -> void:
	var status = UI.label(strip,"Air collection / "+d.pickup.state)
	var timer := Timer.new()
	add_child(timer)
	timer.timeout.connect(func():
		if not d.has("pickup"):
			page.shell.refresh()
			return
		status.text = "Air collection / "+d.pickup.state
		if is_instance_valid(DeCay.field.get("drone")):
			var drone = DeCay.field.drone
			status.text += " / %dm" % drone.global_position.distance_to(page.player.global_position))
	timer.start(1.0)
	if d.pickup.buyer=="":
		button(strip,"Withdraw lot",send.bind("withdraw"))

func _packed_optics(item: ItemStack, panel: Control) -> void:
	var unit := item if Optic.is_ar(item.id) else Optic.fitted(item)
	if unit:
		page.body(panel, ItemDB.display_name(unit.id) + "   /   " + Order.condition(unit))
	for grid: InvGrid in item.storage_grids():
		for nested in grid.stacks():
			_packed_optics(nested, panel)

func inspect(s: ItemStack,panel: Control) -> void:
	page.head(panel,ItemDB.display_name(s.id)+" ×"+str(s.count))
	var frame := ColorRect.new()
	frame.color = Color("dbd8c9")
	frame.custom_minimum_size.y = 254
	if tab=="Sell":
		frame.custom_minimum_size.y = 176 if Profile.raid_in_progress else 158
	panel.add_child(frame)
	var view := Preview.new()
	frame.add_child(view)
	view.inspect(s)
	# Redraw once after the tablet has applied the model's centering transform.
	RenderingServer.frame_post_draw.connect(view._refresh,CONNECT_ONE_SHOT)
	view.mouse_default_cursor_shape = Control.CURSOR_DRAG
	var data := s.to_dict()
	page.body(panel,"%.1f kg    /    Grade %s    /    Estimate $%d" % [s.total_weight(),DeCay.eco.grade(data),DeCay.eco.value(data,region)])
	if Optic.is_ar(s.id):
		page.body(panel, "Battery   /   " + Optic.percent(s.battery))
	for grid: InvGrid in s.storage_grids():
		for item in grid.stacks():
			page.body(panel,"Inside • %s ×%d" % [ItemDB.display_name(item.id),item.count])
			_packed_optics(item, panel)
	for part in s.parts.values():
		var detail := "   /   " + Order.condition(part) if Optic.is_ar(part.id) else ""
		page.body(panel,"Fitted • "+ItemDB.display_name(part.id) + detail)
	var line := PackedStringArray()
	for span in [24,168,720]:
		var n := 0
		var total := 0.0
		for sample in d.history:
			if sample.hour>d.hour-span:
				total += sample.prices.get(str(region)+ItemDB.category(s.id),1)*sample.get("products",{}).get(str(region)+s.id,1)
				n += 1
		line.append("%dd  %s" % [span/24,"%d%%" % (100*total/n) if n else "—"])
	UI.label(panel,"Price index   /   "+"    ".join(line),18,UI.DIM)

func sell(s: ItemStack) -> void:
	inspect(s,right)
	if Profile.raid_in_progress and ItemDB.has_tag(s.id,"wildlife"):
		page.body(right,"List wildlife specimens from your bunker stash.")
		return
	var price_row := UI.row(right)
	var label := UI.label(price_row,"Lot price $",20,UI.DIM)
	var amount := input(price_row,DeCay.eco.value(s.to_dict(),region),"Lot USD")
	amount.name = "LotPrice"
	if Profile.raid_in_progress:
		page.body(right,"Listing $5 / One collection attempt per raid • 22% commission. Keep carrying the lot until pickup.")
		button(right,"List for air pickup",func(): send("post",{"r":region,"kind":"sale","hours":6,"amount":int(amount.text),"item":s}))
		return
	var kind := _choices(UI.row(right),["Buy now","Auction","Barter"],0)
	var regular := UI.row(right)
	var hours := _choices(regular,[6,24,72],1,"h")
	var timed := UI.row(right)
	var minutes := _choices(timed,DeCay.Economy.AUCTION_MINUTES,1," min")
	var swap := VBoxContainer.new()
	right.add_child(swap)
	page.body(swap,"Request up to four item IDs, separated by commas. Set cash to $0 for a direct trade.")
	var wanted := input(swap,"med_bandage","Barter item IDs")
	var fees: Label = page.body(right,"")
	var publish := _primary("",func():
		var mode: String = ["sale","auction","swap"][kind.get_pressed_button().get_index()]
		var request := {"r":region,"kind":mode,"amount":int(amount.text),"item":s}
		if mode=="auction":
			request.minutes = minutes.get_pressed_button().get_meta("choice")
		else:
			request.hours = hours.get_pressed_button().get_meta("choice")
		if mode=="swap":
			request.want = wanted.text
		send("post",request))
	publish.name = "PublishLot"
	var update := func():
		var index := kind.get_pressed_button().get_index()
		label.text = ["Lot price $","Opening bid $","Cash requested $"][index]
		regular.visible = index!=1
		timed.visible = index==1
		swap.visible = index==2
		var fee := maxi(1,ceili(int(amount.text)*0.02))
		fees.text = "$%d listing fee now • %d%% commission on sale" % [fee,9-d.level]
		var duration: String = minutes.get_pressed_button().text if index==1 else hours.get_pressed_button().text
		publish.text = "%s   •   %s" % [["Publish sale","Start auction","Publish barter"][index],duration]
		publish.tooltip_text = publish.text
	for group in [kind,hours,minutes]:
		group.pressed.connect(update.unbind(1))
	amount.text_changed.connect(update.unbind(1))
	update.call()

# Change the selection in place so an edited price survives duration changes.
func _choices(row: Control,options: Array,selected: int,suffix := "") -> ButtonGroup:
	var group := ButtonGroup.new()
	for i in options.size():
		var b := button(row,str(options[i])+suffix,func(): pass)
		b.set_meta("choice",options[i])
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_color_override("font_pressed_color",Storefront.INK)
		b.add_theme_color_override("font_hover_pressed_color",Storefront.INK)
		b.button_pressed = i==selected
	return group

func detail(o: Dictionary) -> void:
	inspect(ItemStack.from_dict(o.s),left)
	var row_price := UI.row(right)
	row_price.add_theme_constant_override("separation",18)
	UI.label(row_price,Storefront.Listing.dollars(o.price),42,UI.GOLD)
	var mode_name: String = {"auction":"Opening bid" if o.high=="" else "Current bid","swap":"Cash + trade","sale":"Buy now","order":"Per unit"}[o.kind]
	UI.label(row_price,mode_name,25,UI.DIM)
	var x := {"key":o.key,"quote":o.price}
	if o.owner=="":
		if o.kind=="auction" and o.high!="":
			page.body(right,"Bid received. This auction can no longer be edited or cancelled.")
			return
		button(right,"Cancel listing",send.bind("cancel",x))
		if o.kind=="auction":
			var row := UI.row(right)
			UI.label(row,"Opening bid $",20,UI.DIM)
			var edit := input(row,o.price,"New USD")
			page.body(right,"Keep the current deadline or restart from now.")
			var duration := _choices(UI.row(right),["Keep","5 min","10 min","15 min"],0)
			button(right,"Update auction",func():
				var index := duration.get_pressed_button().get_index()
				send("edit",{"key":o.key,"amount":int(edit.text),"minutes":0 if index==0 else DeCay.Economy.AUCTION_MINUTES[index-1]}))
		elif o.kind!="order":
			var duration := input(right,"","Extend from now / 6, 24 or 72 hours")
			var edit := input(right,o.price,"New USD")
			button(right,"Update price",func(): send("edit",{"key":o.key,"amount":int(edit.text),"hours":int(duration.text)}))
		return
	var a: Dictionary = d.people[o.owner]
	page.body(right,o.get("description","")+" / Advertised grade "+DeCay.eco.grade(o.s, o.get("claim",1.0)))
	page.body(right,"%s  •  %s  •  %d/100" % [a.name,a.job,a.rep])
	if o.kind=="swap":
		for token in o.want.split(","):
			page.body(right,"Also trades one loose "+ItemDB.display_name(token))
	if o.kind=="auction":
		var shipping := DeCay.freight(o)
		if o.high=="me":
			page.head(right,"You're leading")
			page.body(right,"$%d held • $%d maximum bid + $%d shipping" % [o.cap+o.reserved,o.cap,o.reserved])
		else:
			var row_bid := UI.row(right)
			UI.label(row_bid,"Maximum bid $",21,UI.DIM)
			var limit := input(row_bid,o.price+int(o.high!=""),"Automatic maximum")
			limit.name = "BidLimit"
			var bid := _primary("",func():
				x.amount = int(limit.text)
				send("bid",x))
			bid.name = "PlaceBid"
			var quote := func(value: String):
				bid.text = "Place bid   •   Hold %s incl. $%d shipping" % [Storefront.Listing.dollars(int(value)+shipping),shipping]
				bid.tooltip_text = bid.text
			limit.text_changed.connect(quote)
			quote.call(limit.text)
		page.body(right,"Automatic bids stop at your maximum. Unused funds return when outbid or at close.")
		page.body(right,"Bids in the final 30 seconds add 30 seconds.")
	else:
		var cost := DeCay.freight(o)
		page.body(right,"Bunker delivery  /  $%d shipping  /  %d min" % [cost,DeCay.eta(o)])
		var label := "Accept trade" if o.kind=="swap" else "Buy now"
		_primary(label+"     "+Storefront.Listing.dollars(o.price+cost)+" delivered",send.bind("buy",{"key":o.key,"quote":o.price,"fast":false,"insured":false}))
		var alternatives := UI.row(right)
		for mode in ["Express","Insured"]:
			var fast: bool = mode=="Express"
			var insured: bool = mode=="Insured"
			var alternative := button(alternatives,"%s  %s  /  %d min" % [mode,Storefront.Listing.dollars(o.price+DeCay.freight(o,fast,insured)),DeCay.eta(o,fast)],send.bind("buy",{"key":o.key,"quote":o.price,"fast":fast,"insured":insured}))
			alternative.add_theme_font_override("font",UI.Design.FACE)
			alternative.add_theme_font_size_override("font_size",20)
	var row := UI.row(right)
	UI.label(row,"Alert below $",19,UI.DIM)
	var target := input(row,o.price,"USD")
	button(row,"Unwatch" if d.watch.has(o.s.id) else "Watch",func(): send("watch",{"key":o.s.id,"amount":int(target.text)}),d.watch.has(o.s.id))
	button(row,"Follow",send.bind("follow",{"key":o.owner}),d.follow.has(o.owner))
	if mem.get("compare","") in d.book and mem.compare!=o.key:
		var other: Dictionary = d.book[mem.compare]
		if DeCay.accessible(other):
			var pair := UI.row(left)
			for lot in [other,o]:
				var col := VBoxContainer.new()
				col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pair.add_child(col)
				col.add_child(ItemIcons.rect(lot.s.id,Vector2(92,60),ItemStack.from_dict(lot.s)))
				page.body(col,"%s / $%d / %s" % [ItemDB.display_name(lot.s.id),lot.price,DeCay.eco.grade(lot.s)])
	button(left,"Unpin" if mem.get("compare")==o.key else "Pin for comparison",page.choose.bind("compare","" if mem.get("compare")==o.key else o.key))
	if ItemDB.category(o.s.id)=="part":
		var fits := PackedStringArray()
		var candidate := ItemStack.from_dict(o.s)
		for gun in Order.weapons():
			if WeaponParts.refusal(gun,candidate) == "":
				fits.append(ItemDB.display_name(gun.id))
		page.body(left,"Fits current builds / "+(", ".join(fits) if fits.size() else "None owned"))
	if o.kind=="sale" and not o.dark:
		var bulk := input(right,"","Source quantity across sellers")
		button(right,"Quote bulk",func():
			var request := {"key":o.s.id,"r":region,"n":clampi(int(bulk.text),1,100),"minimum":int(mem.get("grade","0")),"maximum":1000000}
			request.quote = DeCay.basket(request.key,region,request.n,request.minimum,request.maximum)
			if request.quote.units!=request.n:
				page.body(right,"Only %d available" % request.quote.units)
			else:
				button(right,"Confirm %d / $%d delivered" % [request.n,request.quote.total],send.bind("basket",request)))
	if o.kind=="sale" and o.s.count>1:
		var n := input(right,"1","Split quantity")
		var buy := button(right,"Quote partial lot",func():
			send("partial",{"key":o.key,"quote":o.price,"n":int(n.text)}))
		var update := func(t):
			buy.disabled = not t.is_valid_int() or int(t)<1 or int(t)>=o.s.count
			if buy.disabled:
				buy.text = "Enter 1–%d units" % (o.s.count-1)
			if not buy.disabled:
				var cut := DeCay.portion(o,int(t))
				buy.text = "Buy %d / $%d delivered" % [int(t),cut.price+DeCay.freight(cut)]
		n.text_changed.connect(update)
		update.call(n.text)
	page.body(right,"Joined "+Time.get_date_string_from_unix_time(int(a.joined))+" / "+DeCay.eco.REGIONS[a.region])
	for msg in a.log:
		page.body(right,msg)

func _primary(title: String,callback: Callable) -> Button:
	var action := button(right,title,callback)
	action.alignment = HORIZONTAL_ALIGNMENT_CENTER
	action.custom_minimum_size.y = 54
	action.add_theme_font_override("font",UI.Design.FACE)
	action.add_theme_font_size_override("font_size",24)
	for state in ["normal","hover","pressed"]:
		var box := UI.box(Storefront.HONEY if state=="normal" else Color("ffdb8e"),8)
		box.set_corner_radius_all(5)
		action.add_theme_stylebox_override(state,box)
		action.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Storefront.INK)
	return action
