extends Node
func _ready() -> void:
	Profile.save_path = "user://decay-probe-%d.json" % OS.get_process_id()
	Profile.new_profile()
	var m = DeCay
	var start := Time.get_ticks_msec()
	Profile.decay = m.eco.start(421)
	var initial := wealth(m.d)
	print("boot ",Time.get_ticks_msec()-start," ms ",m.d.book.size())
	var field_draws := 0
	var sold := 0
	var probe := RandomNumberGenerator.new()
	probe.seed = 20
	var items := ["med_bandage","med_kit","ammo_45","ammo_12buck"]
	for i in 100:
		var sample := ItemStack.create(items[i%items.size()])
		var odds := m.field_probability(sample,m.eco.value(sample.to_dict(),0),1,[])
		for j in 100:
			field_draws += 1
			sold += int(probe.randf()<odds)
	print("Population sample ",sold,"/",field_draws)
	assert(sold>=300 and sold<=800)
	var d = m.d
	start = Time.get_ticks_msec()
	for i in 720:
		m.step()
		if i%120==119:
			print(i+1," h • lots ",d.book.size()," sales ",d.sales," ms ",Time.get_ticks_msec()-start)
	for a in d.people.values():
		assert(a.cash>=0)
	assert(wealth(d)==initial)
	assert(d.sales>100 and d.book.size()>40)
	assert(Profile.save())
	assert(Profile.load_save())
	m.step()
	print("PASS reload ",m.d.hour)
	assert(m.offline_steps(3600)==12 and m.offline_steps(72*3600)==198 and m.offline_steps(730000)==198)
	assert(d.history.size()==120 and d.motors.size()>0)
	await transactions()
	deliveries()
	auctions()
	recovery()
	print("PASS recovery")
	get_tree().quit()


func deliveries() -> void:
	var m = DeCay
	Profile.decay = m.eco.start(42)
	var d = m.d
	var now := int(Time.get_unix_time_from_system())
	var hour: int = d.hour
	var item := ItemStack.create("med_bandage").to_dict()
	m.ship(item,3,"",0,false,0,now)
	var parcel: Dictionary = d.shipments.values()[0]
	assert(parcel.due_at==now+180)
	assert(not m.advance_shipments(now+179) and not parcel.ready)
	assert(m.advance_shipments(now+180) and parcel.ready and d.hour==hour)
	assert(not m.advance_shipments(now+181))
	d.shipments.legacy = {"s":item,"due":hour+1,"source":"","ready":false}
	var legacy_due: int = int(d.last)+m.HOUR
	assert(not m.advance_shipments(legacy_due-1))
	assert(m.advance_shipments(legacy_due) and d.shipments.legacy.ready)
	print("PASS minute deliveries and legacy shipments")


func transactions() -> void:
	var m = DeCay
	Profile.new_profile()
	Profile.currency = 50000
	var svc = preload("res://scripts/field_os/service.gd").new()
	svc.hub = self
	assert(m.transact(svc,"install")!="")
	Profile.bunker.instances.pc = {"def":"personal_computer","phase":"completed","container":"","upgrade":{}}
	assert(m.transact(svc,"install")=="")
	Profile.decay = m.eco.start(42)
	var d = m.d
	d.book.clear()
	var types := VehicleDB.ids()
	var v := VehicleState.new(VehicleDB.get_def(types.front()))
	var motor := {"type":types.front(),"data":{"state":v.to_dict(),"cargo":InvGrid.new().to_dict()},"price":2000,"r":0,"owner":"1","due":0}
	d.motors["dc-test"] = motor
	assert(m.change("haul",{"key":"dc-test","quote":2000})!="")
	Profile.bunker.instances.garage = {"def":VehicleGarage.cfg().bay_item,"phase":"completed","container":"","upgrade":{}}
	assert(m.change("haul",{"key":"dc-test","quote":2000})=="")
	assert(m.change("park",{"key":"dc-test"})!="")
	d.hour = motor.due
	assert(m.change("park",{"key":"dc-test"})=="")
	assert(VehicleGarage.find(Profile,"dc-test")>=0 and m.change("park",{"key":"dc-test"})!="")
	var sample := ItemStack.create("med_kit")
	sample.market_id = "relay-22"
	assert(preload("res://scripts/coop/manifest.gd").item(sample.to_dict(),0))
	var bulk = m.eco.offer("0",ItemStack.create("ammo_45",20).to_dict(),0,100,"sale",24)
	assert(m.change("partial",{"key":bulk.key,"quote":100,"n":5})=="")
	assert(bulk.s.count==15 and bulk.price==75 and d.shipments.values()[0].s.count==5)
	m.eco.offer("1",ItemStack.create("ammo_45",10).to_dict(),0,55,"sale",24)
	var bundle = m.basket("ammo_45",0,22,0,100)
	assert(bundle.lines.size()==2)
	assert(m.change("basket",{"key":"ammo_45","r":0,"n":22,"minimum":0,"maximum":100,"quote":bundle})=="")
	assert(d.shipments.size()==3 and d.book.size()==1)
	assert(m.change("partial",{"key":bulk.key,"quote":100,"n":5})!="")
	d.shipments.clear()
	d.book.clear()
	var s := Profile.stash.stacks()[0] as ItemStack
	assert(m.change("post",{"item":s,"amount":140,"kind":"sale","hours":24,"r":0,"want":""})=="")
	assert(not Profile.stash.contains(s))
	var key = d.book.keys()[0]
	assert(m.change("cancel",{"key":key})=="")
	assert(m.change("cancel",{"key":key})!="")
	key = d.shipments.keys()[0]
	assert(m.change("claim",{"key":key})=="")
	assert(m.change("claim",{"key":key})!="")
	var now := int(Time.get_unix_time_from_system())
	var o = m.eco.offer("0",ItemStack.create("med_kit").to_dict(),0,100,"auction",5,"",now-290)
	var balance := Profile.currency
	assert(m.change("bid",{"key":o.key,"quote":100,"amount":200})=="")
	assert(o.closes_at==now+40)
	m.bid(o,"1",240,now)
	assert(Profile.currency==balance and o.price==201)
	m.expire(o)
	o = m.eco.offer("0",ItemStack.create("med_bandage").to_dict(),0,45,"sale",24)
	var args := {"key":o.key,"quote":45,"fast":false,"insured":false}
	assert(m.transact(svc,"buy",args)=="")
	assert(m.transact(svc,"buy",args)!="")
	assert(d.shipments.size()==1)
	key = d.shipments.keys()[0]
	assert(m.change("claim",{"key":key})!="")
	Profile.stash.add_auto(ItemStack.create("med_kit"))
	o = m.eco.offer("0",ItemStack.create("ammo_45",3).to_dict(),0,5,"swap",24,"med_kit")
	assert(m.change("buy",{"key":o.key,"quote":5,"fast":false,"insured":false})=="")
	var bag: Array = d.people["0"].bag
	assert(d.shipments.values().back().exchange[0].id=="med_kit")
	balance = Profile.currency
	assert(m.change("order",{"key":"ammo_45","amount":500,"n":6,"hours":24,"r":0})=="")
	o = d.book.values()[0]
	d.people["0"].region = 0
	d.people["0"].bag = [ItemStack.create("ammo_45",2).to_dict()]
	m.fill(o)
	assert(o.s.count==4)
	m.expire(o)
	assert(Profile.currency==balance-1010)
	d.shipments.clear()
	Profile.bunker.instances.bench = {"def":"gunsmith_1","phase":"completed","container":"","upgrade":{}}
	var smith := preload("res://scripts/gunsmith/order.gd").new("bench")
	var gun := ItemStack.create("rifle_slr")
	assert(Profile.stash.add_auto(gun))
	var design := smith.design(gun)
	design.parts.optic = "part_red_dot_micro"
	design.parts.erase("rear")
	o = m.eco.offer("0",ItemStack.create(design.parts.optic).to_dict(),0,75,"sale",24)
	var quote := smith.plan([gun],design,0,false,true)
	assert(quote.error=="" and quote.lots.size()==1,quote.error)
	assert(quote.total == 75 + quote.freight and quote.last_eta == m.eta(o))
	assert(quote.lines.front().contains("deCay"))
	assert(m.build_blocker(gun,6*d.level+1).contains("Deliveries"))
	d.events[0] = "Outage"
	assert(m.build_blocker(gun).contains("outage"))
	d.events[0] = "Clear"
	var piece := BuildPiece.new()
	piece.iid = "bench"
	add_child(piece)
	var panel := preload("res://scripts/gunsmith/panel.gd").new()
	panel.setup(piece,func(): pass)
	add_child(panel)
	panel.picker.select(panel.guns.find(gun))
	panel._select(panel.picker.selected)
	panel._load(design)
	balance = Profile.currency
	panel.relay.pressed.emit()
	assert(panel.relay_ticket == quote.ticket and not panel.action.visible)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		frame.resize(1280,roundi(1280.0*frame.get_height()/frame.get_width()),Image.INTERPOLATE_LANCZOS)
		frame.save_jpg("user://gunsmith_quote.jpg")
	panel.relay.pressed.emit()
	panel._buy_parts(quote)
	assert(panel.action.visible and Profile.currency == balance and d.jobs.is_empty())
	panel._relay()
	o.price += 1
	panel._buy_parts(quote)
	assert(panel.status.text == "Quote changed" and Profile.currency == balance)
	o.price -= 1
	panel._relay()
	for child in panel.summary.get_children():
		if child is Button and child.text.begins_with("Buy"):
			child.pressed.emit()
	assert(panel.status.text.contains("Deliveries") and Profile.currency == balance - quote.total)
	panel._relay()
	assert(panel.relay_ticket == "" and panel.status.text.contains("Awaiting parts"))
	panel.free()
	piece.free()
	assert(not gun.parts.has("optic"))
	for i in 6:
		m.step()
	m.assemble()
	assert(gun.parts.has("optic") and d.jobs.is_empty())
	# A delivery quoted before a factory component became a removable part.
	var legacy := ItemStack.create("rifle_mcx")
	assert(Profile.stash.add_auto(legacy))
	legacy.market_id = "existing-order"
	var original := smith.design(legacy)
	original.erase("parts_version")
	original.parts.erase("muzzle")
	var old_target := original.duplicate(true)
	old_target.parts.optic = "part_red_dot_micro"
	d.jobs.append({"weapon":legacy.market_id, "bench":"bench", "design":old_target,
			"original":original, "packages":["legacy"]})
	d.shipments.legacy = {"ready":true, "s":ItemStack.create(old_target.parts.optic).to_dict()}
	var current_muzzle: ItemStack = legacy.parts.muzzle
	m.assemble()
	assert(d.jobs.is_empty() and not d.shipments.has("legacy"))
	assert(legacy.parts.optic.id == old_target.parts.optic and legacy.parts.muzzle == current_muzzle)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var sales := 0
	for i in 10000:
		if rng.randf()<m.chance(100,100,1,1,1):
			sales += 1
	print("PASS transactions, assembly, fair-price draws ",sales,"/10000")
	assert(sales>=300 and sales<=800)


func auctions() -> void:
	Profile.new_profile()
	Profile.bunker.instances.pc = {"def":"personal_computer","phase":"completed","pos":[0,0,0],"container":"","upgrade":{}}
	Profile.decay = DeCay.eco.start(421)
	var d := Profile.decay
	var now := int(d.last)
	var found := 0
	for lot in d.book.values():
		if lot.kind=="auction":
			found += 1
			assert(lot.closes_at-now in [300,600,900])
		else:
			assert(lot.end>=8 and lot.end<=36)
	assert(found>0)
	d.book.clear()
	var s: ItemStack = Profile.stash.stacks()[0]
	var post := {"kind":"auction","amount":123,"r":0,"item":s,"minutes":24}
	assert(DeCay.change("post",post)!="" and Profile.stash.contains(s))
	post.minutes = 5
	assert(DeCay.change("post",post)=="")
	var own: Dictionary = d.book.values()[0]
	assert(own.price==123 and absi(own.closes_at-now-300)<=1)
	assert(DeCay.change("edit",{"key":own.key,"amount":150,"hours":72})!="")
	assert(DeCay.change("edit",{"key":own.key,"amount":150,"minutes":10})=="")
	assert(absi(own.closes_at-now-600)<=1)
	var end: int = own.closes_at
	d.events[0] = "Outage"
	DeCay.advance_auctions(end-1)
	assert(d.book.has(own.key) and d.hour==0)
	DeCay.advance_auctions(end)
	assert(d.book.is_empty() and d.shipments.size()==1 and d.shipments.values()[0].ready)
	d.shipments.clear()
	d.events[0] = "Clear"
	var lot := DeCay.eco.offer("0",ItemStack.create("med_kit").to_dict(),0,100,"auction",5,"",now)
	var bid := {"key":lot.key,"quote":100,"amount":150}
	var balance := Profile.currency
	var shipping := DeCay.freight(lot)
	lot.closes_at = now-1
	assert(DeCay.change("bid",bid)!="" and Profile.currency==balance)
	lot.closes_at = now+300
	assert(DeCay.change("bid",bid)=="" and Profile.currency==balance-150-shipping)
	assert(DeCay.change("bid",bid)!="")
	d.events[0] = "Outage"
	assert(Profile.save() and Profile.load_save())
	d = Profile.decay
	assert(d.book[lot.key].closes_at==now+300)
	DeCay.advance_auctions(now+299)
	assert(d.shipments.is_empty())
	DeCay.advance_auctions(now+300)
	DeCay.advance_auctions(now+301)
	assert(d.book.is_empty() and d.shipments.size()==1 and Profile.currency==balance-100-shipping)
	var legacy := DeCay.eco.offer("0",lot.s,0,100,"auction",5)
	legacy.erase("closes_at")
	legacy.erase("next_bid_at")
	legacy.end = d.hour+36
	DeCay.advance_auctions(now)
	assert(legacy.closes_at==now+900)
	d.events[0] = "Clear"
	legacy.price = 1
	DeCay.advance_auctions(now+270)
	assert(legacy.high!="" and d.hour==0)
	# Resume between hour ticks. An already committed win must settle once even
	# if the local relay is down, without ticking deliveries or ordinary listings.
	d.book.clear()
	d.shipments.clear()
	d.events[0] = "Outage"
	var sale := DeCay.eco.offer("0",lot.s,0,100,"sale",24)
	var elapsed := DeCay.eco.offer("0",lot.s,0,100,"auction",5,"",now-310)
	DeCay.bid(elapsed,"me",150,now-310)
	d.last = now-20
	assert(Profile.save() and Profile.load_save())
	assert(DeCay.allowed())
	DeCay._process(3)
	DeCay._process(3)
	assert(Profile.decay.hour==0 and Profile.decay.shipments.size()==1)
	assert(Profile.decay.book.has(sale.key) and not Profile.decay.book.has(elapsed.key))
	assert(Profile.load_save() and Profile.decay.shipments.size()==1)
	Profile.decay.last = now-2*DeCay.HOUR-10
	DeCay._process(3)
	DeCay._process(3)
	assert(Profile.decay.hour==2 and Profile.decay.backlog==0 and Profile.decay.last==now-10)
	assert(Profile.decay.book[sale.key].end==24)
	print("PASS timed auctions, NPC bidding, legacy migration and offline settlement")

func wealth(d: Dictionary) -> int:
	var cash := 0
	for a in d.people.values():
		cash += a.cash
	for lot in d.book.values():
		cash += lot.cap
	return cash+d.sink-d.mint

func recovery() -> void:
	for outcome in ["mia","died","extracted"]:
		Profile.new_profile()
		Profile.decay = DeCay.eco.start(701)
		Profile.begin_raid()
		var wallet := Profile.currency
		var actor: Dictionary = Profile.decay.people["1"]
		var cash: int = actor.cash
		actor.cash -= 100
		Profile.decay.pickup = {"buyer":"1","price":100,"state":"Inbound"}
		assert(Profile.checkpoint_market())
		if outcome=="mia":
			assert(Profile.load_save())
		else:
			Profile.apply_raid_result({"outcome":outcome,"kills":{},"duration":1.0})
		assert(not Profile.decay.has("pickup"))
		assert(Profile.decay.people["1"].cash==cash and Profile.currency==wallet)
		assert(Profile.load_save())
		assert(Profile.decay.people["1"].cash==cash)
