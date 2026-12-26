extends Node
const Economy := preload("res://scripts/decay/economy.gd")
const HOUR := 300
const EXTENSION := 30
const MINUTE := 60
var eco := Economy.new()
var d: Dictionary:
	get: return Profile.decay
var poll := 0.0
var auction_poll := 0.0
var field := {}
var flyover_raid := -1

func pc() -> bool:
	for i in Profile.bunker.instances.values():
		if i.def=="personal_computer" and i.phase=="completed":
			return true
	return false

func allowed() -> bool:
	return Coop.authority() and not Profile.coop_pending and pc()

func online(svc) -> bool:
	if not allowed() or (not d.is_empty() and d.events[0]=="Outage"):
		return false
	if svc.computer():
		return true
	return svc.raid!=null and not svc.jammed and not svc.underground and (svc.online() or svc.gain()>=0.5)

func _process(dt: float) -> void:
	poll -= dt
	auction_poll -= dt
	if poll>0 and auction_poll>0:
		return
	auction_poll = 0.5
	if d.is_empty() or not allowed():
		poll = 2
		auction_poll = poll
		return
	eco.d = d
	var now := int(Time.get_unix_time_from_system())
	var elapsed := now-int(d.last)
	if elapsed>=HOUR and d.get("backlog",0)==0:
		d.backlog = offline_steps(elapsed)
		# Replay each simulated hour at its own timestamp, including auctions posted offline.
		d.last = now-elapsed%HOUR-d.backlog*HOUR
	var save_needed := false
	if d.get("backlog",0)>0:
		var sales: int = d.sales
		step()
		d.backlog -= 1
		if d.backlog>0:
			poll = 0
			return
		save_needed = true
		if sales<d.sales:
			ambient()
	var auctions_changed := advance_auctions(now)
	var shipments_changed := advance_shipments(now)
	if auctions_changed or shipments_changed or save_needed:
		Profile.checkpoint_market()
	if poll>0:
		return
	poll = 2
	if not Profile.raid_in_progress and not d.jobs.is_empty():
		assemble()
	if not field.is_empty():
		check_field()

func offline_steps(elapsed: int) -> int:
	var hours := clampi(elapsed/HOUR,0,864)
	return mini(12,hours)+mini(66,maxi(0,hours-12)/2)+maxi(0,hours-144)/6

func note(msg: String) -> void:
	d.messages.push_front("%d  /  %s" % [d.hour,msg])
	if d.messages.size()>100:
		d.messages.pop_back()

func freight(o: Dictionary,fast := false,insured := false) -> int:
	var weight := ItemStack.from_dict(o.s).total_weight()
	return ceili((8+o.r*9+weight*2+(25 if o.dark else 0))*(2 if fast else 1)*(1.1-d.level*0.1))+ (ceili(o.price*0.08) if insured else 0)

func eta(o: Dictionary,fast := false) -> int:
	return maxi(1,2+int(o.r)*2-int(d.level)+(4 if d.events[o.r] in ["Storm","Horde","Redline blockade"] else 0)+(3 if ItemDB.is_bulky(o.s.id) else 0))/(2 if fast else 1)+1

func ship(s: Dictionary,minutes: int,source := "",paid := 0,insured := false,gross := 0,dispatched_at := 0) -> void:
	if dispatched_at == 0:
		dispatched_at = int(Time.get_unix_time_from_system())
	d.shipments[eco.key()] = {"s":s,"due_at":dispatched_at+minutes*MINUTE,"source":source,"paid":paid,"gross":maxi(paid,gross),"insured":insured,"ready":minutes==0}

func shipment_due_at(parcel: Dictionary) -> int:
	if parcel.has("due_at"):
		return int(parcel.due_at)
	return int(d.last)+(int(parcel.due)-int(d.hour))*HOUR

func shipment_minutes_left(parcel: Dictionary) -> int:
	return maxi(1,ceili((shipment_due_at(parcel)-Time.get_unix_time_from_system())/MINUTE))

func reputation(a: Dictionary,msg: String,change := 1) -> void:
	a.rep = clampi(a.rep+change,0,100)
	a.log.push_front(msg)
	if a.log.size()>6:
		a.log.pop_back()

func closing_time(o: Dictionary) -> int:
	if o.has("closes_at"):
		return int(o.closes_at)
	var seconds := (int(o.end)-int(d.hour))*HOUR
	# Legacy saves used market hours for every listing. Keep earlier deadlines and escrow.
	if o.kind=="auction":
		seconds = mini(seconds,Economy.AUCTION_MINUTES.back()*60)
	return int(d.last)+seconds

func _migrate_auction(o: Dictionary) -> void:
	o.closes_at = closing_time(o)
	o.next_bid_at = int(d.last)+Economy.BID_INTERVAL
	o.erase("end")

func bid(o: Dictionary,buyer: String,limit: int,now: int) -> void:
	if limit<=o.cap:
		o.price = mini(o.cap,limit+1)
	else:
		if o.high=="me":
			note("Outbid on %s • $%d released" % [ItemDB.display_name(o.s.id),o.cap+o.get("reserved",0)])
			Profile.currency += o.cap+o.get("reserved",0)
			o.reserved = 0
		elif o.high!="":
			d.people[o.high].cash += o.cap
		if buyer=="me":
			Profile.currency -= limit
		else:
			d.people[buyer].cash -= limit
		o.price = maxi(o.price,o.cap+1)
		o.high = buyer
		o.cap = limit
	if o.closes_at-now<=EXTENSION:
		o.closes_at += EXTENSION

func settle(o: Dictionary,buyer: String,fast := false,insured := false) -> void:
	d.book.erase(o.key)
	var refund: int = o.cap-o.price if o.kind=="auction" else -int(o.price)
	var net := floori(o.price*(0.91+0.01*d.level))
	d.sink += o.price-net
	if buyer=="me":
		Profile.currency += refund+o.get("reserved",0)-freight(o,fast,insured)
		ship(o.s,eta(o,fast),o.owner,net,insured,o.price,int(o.closes_at) if o.kind=="auction" else 0)
		receipt("Buy",o.s,-o.price-freight(o,fast,insured),o.owner)
		d.shipments[str(d.serial)].exchange = o.get("exchange",[])
		d.shipments[str(d.serial)].misleading = o.get("claim",0.0)-eco.quality(o.s)>0.1
		if o.kind=="auction":
			note("Won %s • $%d with shipping • see Deliveries" % [ItemDB.display_name(o.s.id),o.price+freight(o)])
		else:
			note("Ordered %s • $%d" % [ItemDB.display_name(o.s.id),o.price])
	else:
		var b: Dictionary = d.people[buyer]
		b.cash += refund
		b.bag.append(o.s)
		if o.owner=="":
			Profile.currency += net
			receipt("Sale",o.s,net,buyer)
			d.rep += 1
			note("Sold %s • +$%d" % [ItemDB.display_name(o.s.id),net])
		else:
			var a: Dictionary = d.people[o.owner]
			a.cash += net
			reputation(a,"Delivered "+o.s.id)
	var product: String = str(o.r)+o.s.id
	var bought: Dictionary = d.get_or_add("bought",{})
	bought[product] = bought.get(product,0)+1
	d.sales += 1
	d.volume[o.s.id] = d.volume.get(o.s.id,0)+o.s.count

func expire(o: Dictionary) -> void:
	if o.high!="":
		settle(o,o.high)
		return
	d.book.erase(o.key)
	if o.kind=="order":
		Profile.currency += o.price*o.s.count
	elif o.owner=="":
		ship(o.s,0)
		note("Returned to Deliveries • "+ItemDB.display_name(o.s.id))
	elif o.get("consigned", false):
		# Unsold special lots return to service, never the automatic repost queue.
		d.lost += o.s.count
	else:
		d.people[o.owner].bag.append(o.s)

func fill(order: Dictionary,dispatched_at := 0) -> void:
	for a in d.people.values():
		if d.get("away",{}).get(a.key,0)>d.hour or a.region!=order.r or d.shipments.size()>=d.level*6:
			continue
		for s in a.bag:
			if s.id!=order.s.id or eco.quality(s)<order.get("minimum",0.75) or eco.value(s,a.region)>order.price*s.count:
				continue
			var terms := eco.optic_terms(s)
			if terms.reserve > order.price * s.count or (terms.prototype and not underground()):
				continue
			var n := mini(s.count,order.s.count)
			var parcel: Dictionary = s.duplicate(true)
			parcel.count = n
			s.count -= n
			if s.count>0:
				parcel.market_id = "relay-"+eco.key()
			if s.count==0:
				a.bag.erase(s)
			order.s.count -= n
			ship(parcel,eta(order),a.key,order.price*n,false,0,dispatched_at)
			receipt("Order",parcel,-order.price*n,a.key)
			if order.s.count==0:
				d.book.erase(order.key)
			return

func consider_offer(o: Dictionary,now: int) -> void:
	if d.events[o.r]=="Outage":
		return
	var a: Dictionary = d.people[str(eco.rng.randi()%d.people.size())]
	if d.away.get(a.key,0)>d.hour or a.key==o.owner or a.key==o.high or a.bag.size()>=9 or eco.quality(o.s)<a.quality:
		return
	var cat := ItemDB.category(o.s.id)
	var need: bool = cat==a.need or (cat in ["armor","weapon","medical","food","ammo"] and a.gear<0.6)
	var trust: float = minf(100,55+d.rep) if o.owner=="" else d.people[o.owner].rep
	var ceiling := mini(a.cash,roundi(eco.value(o.s,a.region)*(1.32 if need else 0.86)*(0.8+trust/400.0))-absi(a.region-o.r)*8)
	if ceiling<o.price or (o.high!="" and ceiling<=o.price):
		return
	if o.kind=="auction":
		bid(o,a.key,ceiling,now)
		return
	if o.kind=="swap":
		var payment := barter(a.bag,o.want)
		var worth := 0
		for lot in payment:
			worth += eco.value(lot,a.region)
		if payment.is_empty() or worth>ceiling-o.price:
			return
		for lot in payment:
			a.bag.erase(lot)
			if o.owner=="":
				ship(lot,eta(o),"",0,false,0,now)
			else:
				d.people[o.owner].bag.append(lot)
	settle(o,a.key)

## Run the same bidder checks while the tablet is closed and during offline catch-up.
func advance_auctions(now: int) -> bool:
	eco.d = d
	eco.rng.state = int(d.state)
	var changed := false
	for o in d.book.values():
		if o.kind!="auction":
			continue
		if not o.has("closes_at"):
			_migrate_auction(o)
			changed = true
		while o.next_bid_at<=now and o.next_bid_at<o.closes_at:
			var high: String = o.high
			var price: int = o.price
			consider_offer(o,o.next_bid_at)
			o.next_bid_at += Economy.BID_INTERVAL
			if high!=o.high or price!=o.price:
				changed = true
		if o.closes_at<=now:
			expire(o)
			changed = true
	d.state = str(eco.rng.state)
	return changed

func step() -> void:
	advance_auctions(int(d.last)+HOUR)
	d.last += HOUR
	eco.tick(world_events())
	for o in d.book.values():
		if o.kind!="auction" and o.end<=d.hour:
			expire(o)
			continue
		if o.kind=="order":
			if d.events[o.r]!="Outage":
				fill(o,int(d.last))
			continue
		if d.watch.has(o.s.id) and o.owner!="" and accessible(o) and o.price<d.watch[o.s.id]:
			d.watch[o.s.id] = o.price
			note("Price drop / %s $%d" % [ItemDB.display_name(o.s.id),o.price])
		if o.kind!="auction":
			consider_offer(o,d.last)
	d.state = str(eco.rng.state)
	advance_shipments(int(d.last))

func advance_shipments(now: int) -> bool:
	eco.d = d
	eco.rng.state = int(d.state)
	var changed := false
	for id in d.shipments.keys():
		var p: Dictionary = d.shipments[id]
		if p.ready or shipment_due_at(p)>now:
			continue
		changed = true
		if p.source!="":
			var a: Dictionary = d.people[p.source]
			var dispute: bool = p.get("misleading",false)
			if dispute or eco.rng.randf()<((0.12 if a.job=="Redline" else 0.01)+(100-a.rep)*0.001)/d.level:
				if dispute or p.insured or a.job=="Redline":
					Profile.currency += p.get("gross",p.paid)
					d.sink -= p.get("gross",p.paid)-p.paid
					a.bag.append(p.s)
					for lot in p.get("exchange",[]):
						ship(lot,0)
					reputation(a,"Dispute • refund",-6)
					note("Delivery failed • refunded $%d" % p.get("gross",p.paid))
					d.shipments.erase(id)
					continue
				p.due_at = now+2*MINUTE
				reputation(a,"Delayed",-2)
				note("Route delayed • "+p.s.id)
				continue
			d.delivered = d.get("delivered",0)+1
			a.bag.append_array(p.get("exchange",[]))
			a.cash += p.paid
			reputation(a,"Delivered "+p.s.id)
		p.ready = true
		note("At bunker • "+ItemDB.display_name(p.s.id))
	d.state = str(eco.rng.state)
	return changed

func transact(svc,op: String,args := {}) -> String:
	if not allowed() or (op!="install" and (d.is_empty() or not online(svc))):
		return "Relay unavailable"
	var before := d.duplicate(true)
	var previous := field.duplicate()
	var cash := Profile.currency
	var garage := Profile.vehicles.duplicate(true)
	var stash := Profile.stash.to_dict() if not Profile.raid_in_progress else {}
	eco.d = d
	var problem := change(op,args)
	if problem!="":
		if op=="basket":
			Profile.decay = before
			eco.d = before
			Profile.currency = cash
		return problem
	if not Profile.checkpoint_market():
		field = previous
		Profile.decay = before
		eco.d = before
		Profile.currency = cash
		Profile.vehicles = garage
		if not stash.is_empty():
			Profile.stash = InvGrid.from_dict(stash)
			Profile.stash.allow_bulky = true
		return "Save failed • transaction reversed"
	Profile.changed.emit()
	return ""

func slots() -> int:
	return 3*int(d.level)+mini(4,int(d.rep)/5)

func underground() -> bool:
	return d.level>=3 and d.rep>=5 and d.get("delivered",0)>=3

func restricted(id: String) -> bool:
	return ItemDB.category(id)=="biological" or ItemDB.get_def(id).get("rarity","")=="experimental"

func accessible(o: Dictionary) -> bool:
	return Trading.locked(o.s.id)=="" and o.r<d.level and (not o.dark or underground()) and d.events[o.r]!="Outage"

func change(op: String,x: Dictionary) -> String:
	var raid := Profile.raid_in_progress
	if op=="install":
		var level: int = d.get("level",0)
		var cost := 350*(level+1)
		if raid or level>=3 or Profile.currency<cost:
			return "Requires bunker access and $%d" % cost
		Profile.currency -= cost
		if level==0:
			Profile.decay = eco.start(randi())
		else:
			d.level += 1
		return ""
	var id: String = x.get("key","")
	var amount := int(x.get("amount",0))
	if op=="withdraw" and d.has("pickup") and d.pickup.buyer=="":
		d.erase("pickup")
		field.clear()
		return ""
	if op=="basket":
		var quote := basket(id,x.r,x.n,x.minimum,x.maximum)
		if x.n<1 or x.n>100 or quote!=x.quote or quote.units!=x.n or quote.total>Profile.currency:
			return "Quote changed or insufficient stock"
		for line in quote.lines:
			var op_name := "buy" if line.n==d.book[line.key].s.count else "partial"
			var why := change(op_name,line)
			if why!="":
				return why
		return ""
	if op=="haul":
		if not d.get("motors",{}).has(id) or not VehicleGarage.service_ready(Profile):
			return "Requires garage dispatch desk"
		var lot: Dictionary = d.motors[id]
		if lot.due>0 or lot.r>=d.level or lot.price!=x.quote or Profile.currency<lot.price or d.events[lot.r]=="Outage":
			return "Check quote, region and funds"
		Profile.currency -= lot.price
		lot.due = d.hour+12+lot.r*4-d.level
		note("Transport reserved / "+lot.type)
		return ""
	if op=="park":
		if raid or not VehicleGarage.service_ready(Profile) or not d.get("motors",{}).has(id):
			return "Requires garage dispatch desk"
		var lot: Dictionary = d.motors[id]
		if lot.due==0 or lot.due>d.hour or VehicleGarage.store(Profile,lot.type,lot.data,id)=="":
			return "Check ETA and bay capacity"
		VehicleGarage.record(Profile,id).data.state.get_or_add("service",{}).get_or_add("source","relay")
		var seller: Dictionary = d.people[lot.owner]
		seller.cash += floori(lot.price*0.85)
		reputation(seller,"Vehicle delivered")
		d.motors.erase(id)
		return ""
	if op=="claim":
		if raid or not d.shipments.has(id) or not d.shipments[id].ready:
			return "Bunker collection only"
		var item := ItemStack.from_dict(d.shipments[id].s)
		if d.shipments[id].get("source","")!="":
			preload("res://scripts/inventory/service_record.gd").received(item, "relay")
		var space := Profile.stash.find_space(item)
		if space.is_empty() or not Profile.stash.place(item,space.pos,space.rot):
			return "Make space in stash"
		d.shipments.erase(id)
		return ""
	if op in ["watch","follow","searches"]:
		if d[op].has(id):
			d[op].erase(id)
		elif d[op].size()<60:
			d[op][id] = x.get("filters",amount)
		return ""
	if op in ["post","order","edit","bid"] and (amount<(0 if op=="post" and x.kind=="swap" else 1) or amount>1000000):
		return "Enter $1–1,000,000"
	if op in ["post","order"]:
		var auction: bool = op=="post" and x.kind=="auction"
		var duration := int(x.get("minutes" if auction else "hours",0))
		if auction and duration not in Economy.AUCTION_MINUTES:
			return "Choose a 5, 10 or 15 minute auction"
		var count := 0
		for row in d.book.values():
			if row.owner=="":
				count += 1
		if count>=slots() or x.r<0 or x.r>=d.level or (not auction and duration not in [6,24,72]):
			return "Check region, duration and listing slots"
		if op=="order":
			if not ItemDB.has(id) or Trading.locked(id)!="" or (restricted(id) and not underground()) or x.n<1 or x.n>100 or Profile.currency<amount*x.n+10:
				return "Check funds and quantity"
			Profile.currency -= amount*x.n+10
			var request := eco.offer("",{"id":id,"count":x.n},x.r,amount,"order",x.hours)
			request.minimum = clampf(x.get("minimum",75)/100.0,0,1)
			return ""
		var s: ItemStack = x.item
		if not s or (restricted(s.id) and not underground()) or x.kind not in ["sale","auction","swap"]:
			return "Invalid lot"
		var terms := eco.optic_terms(s.to_dict())
		if terms.prototype and not underground():
			return "Underground access required for the fitted prototype."
		if amount < terms.reserve:
			return "Minimum optic price is $%d." % terms.reserve
		if x.kind=="swap":
			var wanted: PackedStringArray = x.want.split(",")
			if wanted.size()>4:
				return "Up to four requested items"
			for token in wanted:
				if not ItemDB.has(token) or Trading.locked(token)!="" or (restricted(token) and not underground()):
					return "Check requested items"
		if raid:
			return list_field(s,amount)
		var fee := maxi(1,ceili(amount*0.02))
		if Profile.currency<fee or not Profile.stash.remove(s):
			return "Check stash and fee"
		Profile.currency -= fee
		if s.market_id=="":
			s.market_id = Coop.random_id()
		eco.offer("",s.to_dict(),x.r,amount,x.kind,duration,x.get("want",""))
		return ""
	if not d.book.has(id):
		return "Offer closed"
	var o: Dictionary = d.book[id]
	var now := int(Time.get_unix_time_from_system())
	if o.kind=="auction":
		if closing_time(o)<=now:
			return "Auction closed • check Inbox and Deliveries"
		if not o.has("closes_at"):
			_migrate_auction(o)
	if o.owner=="":
		if o.high!="":
			return "Bid committed"
		if op=="cancel":
			expire(o)
			return ""
		if op=="edit" and o.kind!="order":
			if amount < o.get("reserve", 0):
				return "Minimum optic price is $%d." % o.reserve
			if o.kind=="auction" and (x.has("hours") or x.get("minutes",0)!=0):
				if x.get("minutes",0) not in Economy.AUCTION_MINUTES:
					return "Choose a 5, 10 or 15 minute auction"
				o.closes_at = now+int(x.minutes)*60
			o.price = amount
			if o.kind!="auction" and x.get("hours",0) in [6,24,72]:
				o.end = d.hour+x.hours
			return ""
		return "Own listing"
	if not accessible(o) or x.get("quote",0)!=o.price or d.shipments.size()>=6*d.level:
		return "Refresh quote or clear deliveries"
	if op=="bid" and o.kind=="auction":
		if o.high=="me":
			return "You already have the highest bid"
		if amount<o.price+int(o.high!=""):
			return "Bid at least $%d" % (o.price+int(o.high!=""))
		if Profile.currency<amount+freight(o):
			return "Need $%d available for bid and shipping" % (amount+freight(o))
		bid(o,"me",amount,now)
		if o.high=="me":
			Profile.currency -= freight(o)
			o.reserved = freight(o)
		return ""
	if op=="partial" and o.kind=="sale":
		var n := int(x.get("n",0))
		if n<=0 or n>=o.s.count or ItemStack.from_dict(o.s).max_stack()<=1:
			return "Invalid quantity"
		var cut := portion(o,n)
		if Profile.currency<cut.price+freight(cut):
			return "Check available balance"
		o.s.count -= n
		o.price = maxi(1,o.price-cut.price)
		cut.key = eco.key()
		cut.s.market_id = "relay-"+cut.key
		settle(cut,"me")
		return ""
	if op!="buy" or o.kind not in ["sale","swap"] or Profile.currency<o.price+freight(o,x.fast,x.insured):
		return "Check price and available balance"
	if o.kind=="swap":
		if raid:
			return "Barter from bunker"
		var stacks := Profile.stash.stacks()
		var payment := barter(stacks,o.want)
		if payment.is_empty():
			return "Place each requested item in stash as a single loose unit"
		for lot in payment:
			Profile.stash.remove(lot)
		o.exchange = payment.map(func(item): return item.to_dict())
	settle(o,"me",x.fast,x.insured)
	return ""

const Courier := preload("res://scripts/decay/courier.gd")

func portion(o: Dictionary,n: int) -> Dictionary:
	var cut := o.duplicate(true)
	cut.price = ceili(float(o.price)*n/o.s.count)
	cut.s.count = n
	return cut

func signature(s: ItemStack) -> String:
	var info := s.to_dict()
	for k in ["tc","wet"]:
		info.erase(k)
	return JSON.stringify(info)

func eligible(raid: Raid,s: ItemStack) -> bool:
	# An abandoned aircraft can return a specimen to the field with the
	# found-in-raid flag cleared. Only the bunker can dispatch wildlife.
	if ItemDB.has_tag(s.id,"wildlife"):
		return false
	if s.total_weight()>5 or s.footprint(false).x>3 or s.footprint(false).y>3 or s.storage_grids() or ItemDB.is_bulky(s.id):
		return false
	for g in raid.player.loadout.carried_grids():
		if g.contains(s):
			return true
	return false

func list_field(s: ItemStack,price: int) -> String:
	var raid: Raid = Game.raid
	if not raid or raid.finished or not eligible(raid,s) or not raid.inventory_ui:
		return "Requires a loose carried lot up to 3 × 3 and 5 kg"
	if d.get("attempt",-1)==Profile.raid_counter or d.has("pickup"):
		return "Collection allowance used"
	if Profile.currency<5 or price<10:
		return "Minimum $10 • listing fee $5"
	Profile.currency -= 5
	d.attempt = Profile.raid_counter
	d.pickup = {"price":price,"buyer":"","lot":signature(s),"state":"Listed"}
	field = {"raid":raid,"item":s,"when":raid.elapsed+randf_range(25,100)}
	return ""

func chance(price: int,fair: int,grade: float,gain: float,activity: float) -> float:
	return clampf(0.055*pow(float(fair)/price,1.5)*(0.55+grade*0.45)*minf(1.2,gain)*activity,0,0.22)

## Shared with field notices. Individual listing and radio checks stay
## with the owner. This gate never cancels a flight already in progress.
func collection_interrupted(raid: Raid) -> bool:
	return raid.redline_alert or d.events[0] in ["Outage","Horde","Storm","Redline blockade"] or raid.conditions.get("weather","") in ["storm","blizzard"]

func check_field() -> void:
	if not d.has("pickup") or not is_instance_valid(field.raid) or field.raid!=Game.raid or field.raid.finished:
		field.clear()
		return
	var raid: Raid = field.raid
	var q: Dictionary = d.pickup
	if field.has("drone"):
		if not is_instance_valid(field.drone):
			resolve(false)
		elif not field.drone.carrying and (not eligible(raid,field.item) or signature(field.item)!=q.lot):
			field.drone.finish(false)
		else:
			q.state = field.drone.phase
		return
	if not eligible(raid,field.item) or signature(field.item)!=q.lot:
		resolve(false)
		return
	if raid.elapsed<field.when or q.state!="Listed":
		return
	var svc = raid.inventory_ui.svc
	if not online(svc) or svc.underground or collection_interrupted(raid):
		return
	var candidates := []
	var probability := field_probability(field.item,q.price,svc.gain(),candidates)
	q.state = "No bid"
	if probability>0 and randf()<probability:
		dispatch(candidates.pick_random())

func field_probability(item: ItemStack,price: int,gain: float,candidates: Array) -> float:
	var s := item.to_dict()
	var fair := eco.value(s,0)
	for a in d.people.values():
		if d.get("away",{}).get(a.key,0)<=d.hour and a.cash>=price and a.bag.size()<9 and (a.need==ItemDB.category(s.id) or a.job=="Merchant") and a.quality<=eco.quality(s):
			candidates.append(a)
	var activity := clampf(candidates.size()/12.0,0.45,1.2)
	var supply := 0
	for lot in d.book.values():
		if lot.r==0 and lot.s.id==s.id:
			supply += 1
	var rare: bool = ItemDB.get_def(s.id).get("rarity","") in ["rare","epic","exceptional","legendary","experimental"]
	activity *= (1.35 if rare else 1.0)*clampf(1.06-0.035*supply,0.7,1.0)
	activity *= clampf(1.08-item.total_weight()*0.06,0.75,1.05)
	return 0.0 if candidates.is_empty() else chance(price,fair,eco.quality(s),gain,activity)

func dispatch(a: Dictionary) -> void:
	if field.is_empty() or not d.has("pickup") or d.pickup.buyer!="" or not allowed() or not d.people.has(a.key) or a.cash<d.pickup.price:
		return
	var q: Dictionary = d.pickup
	var raid: Raid = field.raid
	var svc = raid.inventory_ui.svc
	a.cash -= q.price
	q.buyer = a.key
	q.state = "Inbound"
	if not Profile.checkpoint_market():
		resolve(false)
		return
	var drone := Courier.new()
	field.drone = drone
	drone.raid = raid
	drone.ended.connect(resolve)
	drone.origin = raid.player.global_position+Vector3(385,65,70)
	raid.add_child(drone)
	drone.global_position = drone.origin
	svc.notify("deCay • Payment held. Stand still outdoors on arrival.")

func take_cargo() -> bool:
	if not d.has("pickup") or field.is_empty() or d.pickup.buyer=="" or field.has("cargo"):
		return false
	var raid: Raid = field.raid
	var item: ItemStack = field.item
	if not Coop.authority() or Profile.coop_pending or not eligible(raid,item) or signature(item)!=d.pickup.lot or not raid.player.loadout.remove_stack(item):
		return false
	if item.market_id=="":
		item.market_id = Coop.random_id()
	field.cargo = item
	d.pickup.state = "Outbound"
	return true

func resolve(success: bool) -> void:
	if not d.has("pickup") or field.is_empty():
		return
	var q: Dictionary = d.pickup
	var raid: Raid = field.raid
	d.erase("pickup")
	var msg := "Collection cancelled"
	if q.buyer!="":
		var a: Dictionary = d.people[q.buyer]
		if success and field.has("cargo"):
			a.bag.append(field.cargo.to_dict())
			receipt("Air",field.cargo.to_dict(),floori(q.price*0.78),a.key)
			Profile.currency += floori(q.price*0.78)
			d.rep += 1
			msg = "Collection complete • +$%d" % floori(q.price*0.78)
		else:
			a.cash += q.price
			if field.has("cargo") and not raid.finished and is_instance_valid(field.drone):
				raid.spawn_loose_item(field.cargo,field.drone.global_position)
	field.clear()
	note(msg)
	if not raid.finished and raid.inventory_ui:
		raid.inventory_ui.svc.notify(msg)
	Profile.checkpoint_market()


func part_offer(id: String,excluded: Array) -> Dictionary:
	var best := {}
	var cost := 100000000
	if not allowed() or d.is_empty() or Profile.raid_in_progress or d.events[0]=="Outage":
		return best
	for o in d.book.values():
		if o.owner=="" or o.kind!="sale" or o.s.id!=id or o.key in excluded or not accessible(o) or o.s.count!=1:
			continue
		if o.price+freight(o)<cost:
			best = o
			cost = o.price+freight(o)
	return best

func build_blocker(gun: ItemStack, parcels := 0) -> String:
	if not pc():
		return "Complete the bunker PC to use deCay."
	if not allowed() or Profile.raid_in_progress:
		return "Order from the bunker as the host."
	if d.is_empty():
		return "Install the relay in FIELD OS > deCay."
	for job in d.jobs:
		if gun.market_id != "" and job.weapon == gun.market_id:
			return "Awaiting parts for this weapon. Track them in deCay > Deliveries."
	if d.events[0] == "Outage":
		return "deCay outage. Retry when service returns."
	var available: int = 6*d.level - d.shipments.size()
	if parcels > available:
		return "Need %d delivery slots (%d free). Collect parcels in deCay > Deliveries." % [parcels,available]
	return ""

func order_build(order,gun: ItemStack,design: Dictionary,quote: Dictionary,budget: int) -> String:
	var blocker := build_blocker(gun,quote.get("lots",[]).size())
	if blocker != "":
		return blocker
	var live: Dictionary = order.plan([gun],design,budget,false,true)
	if live.error!="" or live.lots.is_empty() or live.ticket!=quote.ticket:
		return "Quote changed"
	var before := d.duplicate(true)
	var balance := Profile.currency
	var old := gun.market_id
	if old=="":
		gun.market_id = Coop.random_id()
	var job := {"weapon":gun.market_id,"bench":order.iid,"design":design.duplicate(true),"packages":[],"original":order.design(gun)}
	eco.d = d
	for key in live.lots:
		settle(d.book[key],"me")
		job.packages.append(str(d.serial))
	d.jobs.append(job)
	if not Profile.save():
		Profile.decay = before
		eco.d = before
		Profile.currency = balance
		gun.market_id = old
		return "Storage unavailable"
	return "Parts ordered • $%d paid • Track in deCay > Deliveries" % live.total

func assemble() -> void:
	var job: Dictionary = d.jobs.front()
	var incoming := []
	for id in job.packages:
		if not d.shipments.has(id):
			note("Assembly paused • missing parcel. Review at workbench.")
			d.jobs.pop_front()
			return
		if not d.shipments[id].ready:
			return
		var g := InvGrid.new(20,20)
		var part := ItemStack.from_dict(d.shipments[id].s)
		preload("res://scripts/inventory/service_record.gd").received(part, "relay")
		if not g.add_auto(part):
			return
		incoming.append([g,part])
	var order = load("res://scripts/gunsmith/order.gd").new(job.bench)
	for gun in order.weapons():
		if gun.market_id != job.weapon or order.design(gun) != order.migrate_design(job.original):
			continue
		var plan: Dictionary = order.plan([gun],job.design,0,false,false,incoming)
		if plan.error!="" or plan.total!=0:
			break
		var before := d.duplicate(true)
		for id in job.packages:
			d.shipments.erase(id)
		d.jobs.pop_front()
		note("Assembly complete • "+ItemDB.display_name(gun.id))
		if order._apply(plan)!="":
			Profile.decay = before
			eco.d = before
			break
		return
	d.jobs.pop_front()
	note("Assembly needs review • collect parts in Deliveries.")


func world_events() -> Dictionary:
	var raid: Raid = Game.raid
	if not raid or not raid.started or raid.finished:
		return {}
	var region: int = {"badlands":1,"everglades":2}.get(raid.conditions.get("zone",""),0)
	var effects := {}
	if raid.thermal and raid.thermal.state.ambient_c<0:
		effects[region] = "Cold"
	if raid.conditions.get("weather","") in ["storm","blizzard"]:
		effects[region] = "Storm"
	if raid.redline_alert:
		effects[region] = "Redline blockade"
	if raid.world_events:
		for event in raid.world_events.active.values():
			match event.id:
				"convoy": effects[region] = "Redline blockade"
				"checkpoint": effects[region] = "JCC convoy"
				"research","tech_recovery": effects[region] = "Eidolon salvage"
				"containment","quarantine": effects[region] = "Bloom"
				"horde","migration": effects[region] = "Horde"
	return effects

func ambient() -> void:
	var raid: Raid = Game.raid
	if not raid or not raid.started or not raid.world_events or raid.finished or raid.redline_alert or not field.is_empty():
		return
	if flyover_raid==Profile.raid_counter or randf()>0.035:
		return
	flyover_raid = Profile.raid_counter
	var drone := Courier.new()
	drone.raid = raid
	drone.ambient = true
	drone.origin = raid.player.global_position+Vector3(-400,48,70)
	raid.world_events.add_child(drone)
	drone.global_position = drone.origin


func wholesale(item: ItemStack,paid: int) -> void:
	if d.is_empty() or not allowed() or paid<=0 or Profile.raid_in_progress:
		return
	for a in d.people.values():
		if a.job=="Merchant" and a.cash>=paid and a.bag.size()<8:
			a.cash -= paid
			if item.market_id=="":
				item.market_id = Coop.random_id()
			a.bag.append(item.to_dict())
			return

func basket(id: String,r: int,target: int,minimum: int,maximum: int) -> Dictionary:
	var offers := []
	for o in d.book.values():
		if o.r!=r or o.owner=="" or o.kind!="sale" or o.s.id!=id or not accessible(o) or o.dark:
			continue
		if eco.quality(o.s)*100>=minimum and o.price<=maximum*o.s.count:
			offers.append(o)
	offers.sort_custom(func(a,b): return (a.price+freight(a))*b.s.count<(b.price+freight(b))*a.s.count)
	var result := {"total":0,"units":0,"lines":[]}
	for o in offers:
		if result.units>=target or result.lines.size()+d.shipments.size()>=6*d.level:
			break
		var n := mini(target-result.units,o.s.count)
		var cut := portion(o,n)
		result.total += cut.price+freight(cut)
		result.units += n
		result.lines.append({"key":o.key,"quote":o.price,"n":n,"fast":false,"insured":false})
	return result

func receipt(kind: String,item: Dictionary,cost: int,counterparty: String) -> void:
	var records: Array = d.get_or_add("records",[])
	records.push_front({"hour":d.hour,"kind":kind,"item":item.id,"qty":item.count,"cost":cost,"party":counterparty})
	if records.size()>500:
		records.pop_back()

func barter(bag: Array,wanted: String) -> Array:
	var out := []
	var available := bag.duplicate()
	for id in wanted.split(","):
		var matched := false
		for s in available:
			if s.id!=id or s.count!=1:
				continue
			var payload: Dictionary = s.to_dict() if s is ItemStack else s
			if payload.has("contents") or payload.get("modules",{}) or not payload.get("parts",{}).is_empty():
				continue
			out.append(s)
			available.erase(s)
			matched = true
			break
		if not matched:
			return []
	return out
