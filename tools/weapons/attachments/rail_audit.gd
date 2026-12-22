extends RefCounted
## Exercise every catalog part on each host and rail provider. Run through
## test_attachments with LH_RAIL_REPORT set to an absolute CSV filename.
const Rails := WeaponParts.Rails

static func variants(id: String) -> Array:
	var factory := ItemStack.create(id)
	var variants_out := [factory]
	for key in ItemDB.items:
		var p: Dictionary = ItemDB.items[key].get("part",{})
		if not Rails.FURNITURE.has(key) or not WeaponParts.matches_host(factory.def().weapon,p):
			continue
		var s := ItemStack.create(id)
		if p.has("needs") and p.needs.has("barrel"):
			s.parts.barrel = ItemStack.create(p.needs.barrel[0])
		var part := ItemStack.create(key)
		var result := WeaponParts.evaluate(s,p.slot,part)
		if result.code == "ok":
			WeaponParts._commit(s,result.plan)
			variants_out.append(s)
	return variants_out

static func run(t, path: String) -> void:
	var f := FileAccess.open(path,FileAccess.WRITE) if not path.is_empty() else null
	if path!="":
		t.check(f!=null,"rail report is writable")
	if f:
		f.store_csv_line(["weapon","furniture","part","status","face","stop","forward_mm","height_mm","right_mm"])
	var builds := 0
	var stops := 0
	var hosts := 0
	var catalog := []
	for key in ItemDB.items:
		if ItemDB.items[key].has("part"):
			catalog.append(key)
	for id in ItemDB.items:
		if ItemDB.weapon(id).get("slots",[]).is_empty():
			continue
		hosts += 1
		for host: ItemStack in variants(id):
			var furniture := PackedStringArray()
			for k in ["mount","handguard","stock"]:
				if host.parts.has(k):
					furniture.append(host.parts[k].id)
			for key in catalog:
				var part := ItemStack.create(key)
				var p := WeaponParts.part_of(part)
				var s := ItemStack.from_dict(host.to_dict())
				if p.slot in ["optic","magnifier"]:
					s.parts.erase("rear")
				if p.slot=="magnifier":
					s.parts.optic = ItemStack.create("part_red_dot_micro")
				var result := WeaponParts.evaluate(s,p.slot,part)
				var why: String = result.message
				var prefix := PackedStringArray([id,"+".join(furniture),key])
				if why!="" or not Rails.CONTACT.has(key):
					if f:
						f.store_csv_line(prefix+PackedStringArray([why if why!="" else "fixed or paired","","","","",""]))
					continue
				WeaponParts._commit(s,result.plan)
				var rows := Rails.choices(s,p.slot)
				var r := Rails.rail(id,s.parts,p.slot)
				var foot: Array = Rails.CONTACT[key]
				t.check(not rows.is_empty(),id+" / "+key+" has a seat")
				builds += 1
				for row in rows:
					if row.blocked:
						continue
					var x: float = -row.seat.z*1000
					var ok: bool = x+float(foot[0])>=r[0]-0.01 and x+float(foot[1])<=r[1]+0.01
					t.check(ok and row.seat.is_finite(),id+" / "+key+" fully supported")
					stops += 1
					if f:
						f.store_csv_line(prefix+PackedStringArray(["available",row.key[0],str(row.key[1]),str(roundi(x)),str(snappedf(row.seat.y*1000,0.1)),str(roundi(row.seat.x*1000))]))
	print("RAIL AUDIT ",hosts," hosts / ",catalog.size()," parts / ",builds," rail fits / ",stops," stops")

