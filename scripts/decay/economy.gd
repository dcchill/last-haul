extends RefCounted
## One simulated hour. Money and items held in offers leave the owner's free balance.
const REGIONS := ["Woodlands","Badlands","Everglades"]
const TABLES := [["house_kitchen","weapon_crate","medical_cabinet","locker"],["vehicle","military_crate","tool_cabinet","loose_ammo"],["research_case","lab_bench","server_rack","pharmacy_shelf"]]
const JOBS := ["Scav","Veteran","Collector","Merchant","Gunsmith","Reseller","Salvager","Medic","Mechanic","Raider","JCC","Redline"]
const NEED := ["food","armor","valuable","ammo","part","weapon","industrial","medical","vehicle","weapon","helmet","biological"]
const EVENTS := ["Clear","Cold","Bloom","Storm","Horde","JCC convoy","Redline blockade","Eidolon salvage","Outage"]
const POPULATION := 240
const LIMIT := 320
const AUCTION_MINUTES := [5,10,15]
const BID_INTERVAL := 30
var rng := RandomNumberGenerator.new()
var d: Dictionary
var parts := []

func start(seed_value: int) -> Dictionary:
	rng.seed = seed_value
	d = {"version":1,"level":1,"hour":0,"serial":0,"last":int(Time.get_unix_time_from_system()),
		"people":{},"book":{},"pressure":{},"events":["Clear","Clear","Clear"],"history":[],
		"shipments":{},"messages":[],"rep":0,"watch":{},"follow":{},"searches":{},"sales":0,
		"produced":0,"lost":0,"mint":0,"sink":0,"volume":{},"bought":{},"scarcity":{},"jobs":[],"motors":{},"delivered":0,"away":{},"difficulty":1.0}
	for i in POPULATION:
		var job := i % JOBS.size()
		var name: String = ["dead","Silt","xCold","BRASS","tin","out","moss","No","quiet","West","Low","Rust"][job]
		name += ["Wire","_actual","Road","Fox","Bucket","bound","Pilot","Dog","Rush","signal","Cat","Man","Relay","__","Fall","Driver","pack","99","Side","Snake"][i/12]
		var a := {"key":str(i),"name":name+str(rng.randi_range(1,99)),"job":JOBS[job],"need":NEED[job],
			"risk":rng.randf() * 0.7 + (0.3 if job in [9,11] else 0.0),"xp":rng.randi_range(1,70),
			"region":rng.randi_range(0,2),"rep":rng.randi_range(40,95),"gear":0.6,"bag":[],
			"cash":rng.randi_range(500,4500),"joined":d.last-rng.randi_range(1,800)*86400,"log":[],
			"markup":rng.randf_range(0.82,1.31),"shift":rng.randi_range(0,23),"quality":rng.randf_range(0.2,0.8)}
		d.people[a.key] = a
		for j in 3:
			scavenge(a)
		post(a,d.last)
	d.state = str(rng.state)
	return d

func scavenge(a: Dictionary) -> void:
	var region: int = a.region
	var hazard := 0.16 if d.events[region] in ["Storm","Horde","Redline blockade"] else 0.0
	var win: float = 0.55-(d.get("difficulty",1.0)-1.0)*0.12 + minf(a.xp/300.0,0.2) + a.gear*0.22 - a.risk*0.24 - hazard
	a.gear = maxf(0,a.gear-0.09)
	for s in a.bag:
		if ItemDB.category(s.id) in ["food","medical","ammo","armor","weapon"]:
			a.bag.erase(s)
			a.gear = minf(1,a.gear+0.35)
			d.lost += s.count
			break
	if rng.randf() > win:
		a.gear *= 0.25
		var loss := mini(65,a.cash)
		a.cash -= loss
		d.sink += loss
		return
	a.xp += 1
	var income := mini(48,maxi(0,3500-a.cash))
	a.cash += income
	d.mint += income
	var table: String = TABLES[region][rng.randi()%4]
	if rng.randf()<0.35:
		table = {"Medic":"medical_cabinet","Mechanic":"vehicle","Gunsmith":"gun_safe","JCC":"military_crate","Collector":"safe_valuables","Redline":"high_security"}.get(a.job,table)
	if d.events[region]=="JCC convoy":
		table = "military_crate"
	elif d.events[region]=="Eidolon salvage":
		table = "research_case"
	for s in ItemDB.roll_table(table,rng,1+a.risk):
		if a.bag.size() >= 9 or s.total_value()<=0 or s.count>s.max_stack():
			continue
		s.found_in_raid = false
		if s.def().has("armor"):
			s.durability *= rng.randf_range(0.18,1)
		if s.def().has("weapon"):
			s.fouling = rng.randf_range(0.05,0.91)
			if a.job=="Gunsmith" and WeaponParts.moddable(s):
				for payload in a.bag:
					if ItemDB.category(payload.id)!="part":
						continue
					var component := ItemStack.from_dict(payload)
					var bench := InvGrid.new(16,16)
					if bench.add_auto(component) and WeaponParts.fit(s,component,[bench])=="":
						a.bag.erase(payload)
						for removed in bench.stacks():
							a.bag.append(removed.to_dict())
						break
			if a.job!="Gunsmith" and not s.parts.is_empty() and rng.randf()<0.25:
				var result := WeaponParts.evaluate(s,s.parts.keys().back(),null,"remove")
				if result.code == "ok":
					WeaponParts._commit(s,result.plan)
		s.market_id = "relay-"+key()
		a.bag.append(s.to_dict())
		d.produced += s.count
	if a.job=="Mechanic" and d.get_or_add("motors",{}).size()<4 and a.cash>600 and rng.randf()<0.12:
		var ids := VehicleDB.ids()
		var type: String = ids[rng.randi()%ids.size()]
		var spec := VehicleDB.get_def(type)
		var vehicle := VehicleState.new(spec)
		var grade := rng.randf_range(0.44,0.88)
		for component in vehicle.parts.values():
			component.condition = clampf(grade+rng.randf_range(-0.18,0.1),0.2,1)
		vehicle.odometer_km = (1-grade)*210000
		vehicle.fuel_l *= 0.15
		a.cash -= 600
		d.sink += 600
		d.motors["dc-"+key()] = {"owner":a.key,"type":type,"r":a.region,"due":0,
			"price":roundi(1600+spec.mass*grade*3),"data":{"state":vehicle.to_dict(),"type":type,"cargo":InvGrid.new().to_dict()}}
	if a.job=="Gunsmith" and a.bag.size()<9:
		if parts.is_empty():
			for id in ItemDB.items:
				if ItemDB.category(id)=="part" and ItemDB.get_def(id).get("value",0)>0:
					parts.append(id)
		if not parts.is_empty():
			var part := ItemStack.create(parts[rng.randi()%parts.size()])
			part.market_id = "relay-"+key()
			a.bag.push_front(part.to_dict())
			d.produced += 1

func quality(s: Dictionary) -> float:
	var spec := ItemDB.get_def(s.id)
	var full: float = spec.get("armor",spec.get("part",{})).get("durability",0)
	if full>0:
		return clampf(s.get("dur",full)/full,0,1)
	return 1.0-float(s.get("foul",0))*0.55

func value(s: Dictionary,r: int) -> int:
	var base := ItemStack.from_dict(s).total_value()
	var factor: float = d.pressure.get(str(r)+ItemDB.category(s.id),1.0)
	var rarity: float = {"rare":1.04,"epic":1.07,"legendary":1.12,"experimental":1.16}.get(ItemDB.get_def(s.id).get("rarity",""),1.0)
	return maxi(1,roundi(base*factor*rarity*d.get("scarcity",{}).get(str(r)+s.id,1.0)*(0.3+quality(s)*0.7)))

func key() -> String:
	d.serial += 1
	return str(d.serial)

func offer(owner: String,s: Dictionary,r: int,price: int,kind: String,duration: int,want := "",now := 0) -> Dictionary:
	var row := {"key":key(),"owner":owner,"s":s,"r":r,"price":price,"kind":kind,
		"want":want,"high":"","cap":0,"dark":(owner!="" and d.people[owner].job=="Redline") or ItemDB.category(s.id)=="biological" or ItemDB.get_def(s.id).get("rarity","")=="experimental"}
	if kind=="auction":
		# Unix seconds persist through a save, independent of the slower market clock.
		if now==0:
			now = int(Time.get_unix_time_from_system())
		row.closes_at = now+duration*60
		row.next_bid_at = now+BID_INTERVAL
	else:
		row.end = d.hour+duration
	d.book[row.key] = row
	return row

func post(a: Dictionary,now: int) -> void:
	if a.bag.is_empty() or d.book.size()>=LIMIT:
		return
	var s: Dictionary = a.bag.pop_front()
	var ask := maxi(1,roundi(value(s,a.region)*a.markup*(0.72 if a.cash<300 or a.xp<8 else 1.0)))
	var roll := rng.randf()
	var kind := "auction" if roll<0.12 else ("swap" if roll<0.18 and ask>100 else "sale")
	ask = maxi(1,roundi(ask*d.get("difficulty",1.0)))
	var duration: int = AUCTION_MINUTES[rng.randi_range(0,AUCTION_MINUTES.size()-1)] if kind=="auction" else rng.randi_range(8,36)
	var row := offer(a.key,s,a.region,ask-50 if kind=="swap" else ask,kind,duration,"med_bandage" if kind=="swap" else "",now)

	row.claim = quality(s)
	if row.claim<0.95 and rng.randf()<(100-a.rep)/350.0:
		row.claim = minf(1,row.claim+0.2)
	row.description = ("Clearing stock after a bad run." if a.cash<300 else ("Pulled from a field kit. Check the wear." if row.claim<0.6 else "Surplus from "+REGIONS[a.region]+"."))
	if s.get("parts",{}).size()>0:
		row.description += " Fitted parts included."

func tick(world := {}) -> void:
	rng.state = int(d.state)
	d.hour += 1
	var supply := {}
	var stock := {}
	var sold: Dictionary = d.get_or_add("bought",{})
	var scarcity: Dictionary = d.get_or_add("scarcity",{})
	var demand := {}
	for r in 3:
		if int(d.hour)%6==0:
			d.events[r] = EVENTS[rng.randi_range(1,8)] if rng.randf()<0.42 else "Clear"
	for r in world:
		d.events[r] = world[r]
	for o in d.book.values():
		var k: String = str(o.r)+ItemDB.category(o.s.id)
		var product: String = str(o.r)+o.s.id
		if o.kind!="order":
			stock[product] = stock.get(product,0)+1
		var counts := demand if o.kind=="order" else supply
		counts[k] = counts.get(k,0)+1
		if o.kind!="auction" and o.owner!="" and o.high=="" and rng.randf()<0.045:
			o.price = maxi(1,int(o.price*0.93))
			if rng.randf()<0.2:
				o.end = d.hour
	for product in sold:
		scarcity[product] = minf(1.45,scarcity.get(product,1.0)+0.055*sold[product])
	sold.clear()
	for product in stock:
		if stock[product]>2:
			scarcity[product] = maxf(0.78,scarcity.get(product,1.0)-0.012*stock[product])
	for product in scarcity.keys():
		scarcity[product] = lerpf(scarcity[product],1.0,0.16)
		if absf(scarcity[product]-1)<0.005:
			scarcity.erase(product)
	for i in 24:
		var a: Dictionary = d.people[str((int(d.hour)*24+i)%d.people.size())]
		if d.get_or_add("away",{}).get(a.key,0)>d.hour:
			continue
		if rng.randf()<0.018:
			d.away[a.key] = d.hour+rng.randi_range(12,168)
			continue
		if (int(d.hour)+24-int(a.shift))%24>17:
			continue
		var k: String = str(a.region)+a.need
		demand[k] = demand.get(k,0)+2
		if a.bag.size()<4:
			scavenge(a)
		post(a,d.last)
	for r in 3:
		for cat in ItemDB.CATEGORY_LABEL:
			var k: String = str(r)+cat
			var event: String = d.events[r]
			var shock := 0.0
			if (event=="Cold" and cat in ["food","clothing","industrial"]) or (event=="Bloom" and cat in ["treatment","medical","armor"]):
				shock = 0.65
			elif event in ["Horde","Storm","Redline blockade"]:
				shock = 0.25
			# Freight receipts affect new quotes only. Essential medicines,
			# food, ammunition and existing escrow keep their ordinary rules.
			if cat in ["material","industrial","electronics","vehicle"]:
				shock += clampf(d.get("freight",{}).get(str(r),0.0),-0.12,0.255)
			var target := clampf(1.0+shock+0.09*demand.get(k,0)-0.035*supply.get(k,0),0.65,1.95)
			d.pressure[k] = lerpf(d.pressure.get(k,1.0),target,(0.35 if cat in ["medical","ammo"] else 0.14)*d.get("difficulty",1.0))
	for key in d.get("freight",{}).keys():
		d.freight[key] *= 0.82
		if absf(d.freight[key])<0.005:
			d.freight.erase(key)
	if int(d.hour)%6==0:
		d.history.append({"hour":d.hour,"prices":d.pressure.duplicate(),"products":scarcity.duplicate(),"demand":demand})
		if d.history.size()>120:
			d.history.pop_front()
	d.state = str(rng.state)
