extends RefCounted
## Discrete seats in the imported weapon's side frame, in millimetres.
## [rear edge, front edge, height, preferred centre, optional side distance].
## Positive side distance exposes both faces. Zero is a lower accessory socket.
const BASE := {
	# Both 5.45 AKs have railed covers.
	"rifle_ak105":{"optic":[-70,100,49.1,0]},
	"rifle_aks74u":{"optic":[-45,91,44,25]},
	"rifle_m16_service":{"optic":[-64,146,38,62]},
	"rifle_mcx":{"optic":[-81,298,43.9,68],"under":[139,301,-26,219],"side":[179,301,0,235,24],"cover":[170,298,43.9,226]},
	"rifle_meridian":{"optic":[-52,215,29.67,30],"under":[193,440,-35.26,257],"cover":[253,419,29.67,336]},
	"rifle_slr":{"optic":[-64,145,29.8,65],"under":[143,326,-27,230],"side":[279,346,0,312,26],"cover":[164,269,35,216]},
	"rifle_qbz191":{"optic":[-24,300,44.5,90],"under":[176,362,-20,233],"side":[299,363,5,330,24],"cover":[165,300,44.5,230]},
	"rifle_qbz97":{"optic":[-113,154,72,42],"under":[86,166,-29,128]},
	"rifle_galil":{"optic":[-45,145,41,60]},
	"rifle_rem700":{"optic":[7,148,16,40]},
	"rifle_l115a3":{"optic":[14,188,19,110]},
	"rifle_m200":{"optic":[-18,222,38,58]},
	"rifle_parallax":{"under":[65,150,-56,115],"side":[85,151,-35.7,119,37]},
	"smg_hornet":{"optic":[-56,186,46,50],"under":[194,351,-33,250],"side":[168,318,0,240,20]},
	"smg_vektor_m45":{"optic":[-43,145,50,50],"under":[158,291,-36,230],"side":[170,268,-6,230,38]},
	"smg_ghm9":{"optic":[-146,170,26,18],"side":[88,169,0,129,18]},
	"smg_fmg9":{"optic":[-65,162,42,59]},
	"shotgun_farmhand":{"optic":[-28,146,23,40]},
	"pistol_p9":{"side":[51,99,-25.4,75,0]},
	"lmg_m249_field":{"optic":[-135,103,25,3],"under":[159,269,-91,220]},
	"lmg_m249_para":{"optic":[-135,103,33,3],"under":[155,268,-88,214]},
}
const FURNITURE := {
	"part_ak105_handguard":{"under":[179,346,-26.5,250]},
	"part_ak105_railed":{"under":[180,324,-32,255]},
	"part_ak_side_mount":{"optic":[-46,61,72,0]},
	"part_ak_railed_cover":{"optic":[-73,114,55,30]},
	"part_ak_zenit_b13":{"optic":[-108,76,56,0]},
	"part_ak_handguard_short":{"under":[175,319,-32,250],"side":[211,319,0,250,22],"cover":[207,318,33,265]},
	"part_ak_handguard_long":{"under":[175,363,-32,280],"side":[173,362,0,300,22],"cover":[207,361,33,269]},
	"part_ak_zenit_liderhg":{"under":[180,395,-20,235],"side":[246,421,0,300,19],"cover":[211,425,40,270]},
	"part_handguard_ris":{"under":[179,322,-35,252],"side":[179,322,0,273,35],"cover":[179,322,36,252]},
	"part_handguard_slim":{"under":[179,469,-25,345],"side":[179,446,1,390,25],"cover":[179,446,38,370]},
	"part_handguard_light":{"under":[179,354,-24,250],"side":[179,325,0,270,24],"cover":[179,322,30,240]},
	"part_galil_handguard_modern":{"under":[222,390,-29,318],"side":[204,391,0,318,31],"cover":[204,388,52,268]},
	"part_galil_handguard_long":{"under":[203,412,-26,340],"side":[202,412,0,340,30],"cover":[202,412,41,300]},
	"part_smg_handguard_short":{"under":[229,331,-44,280],"side":[211,331,0,250,25],"cover":[215,339,45,270]},
	"part_smg_handguard_long":{"under":[231,357,-44,290],"side":[211,341,0,290,25],"cover":[215,339,45,270]},
	"part_vektor_handguard_compact":{"under":[158,291,-36,230],"side":[194,284,0,230,37],"cover":[157,284,51,215]},
	"part_vektor_handguard_long":{"under":[158,311,-36,240],"side":[194,321,0,270,37],"cover":[157,311,51,215]},
	"part_bolt_chassis_precision":{"under":[234,350,-53,300]},
	"part_bolt_chassis_skeleton":{"under":[151,292,-59,256]},
}
## Rear and front offsets of the contact surface, followed by the front of
## the housing for clearance above an adjacent top rail. Unlisted catalog
## parts (including dedicated bipods, hinged optics and trim) use fixed seats.
const CONTACT := {
	"part_meridian_reflex":[-28,33,46],
	"part_slr_bcm":[-25,26], "part_slr_peq15":[-28,28],
	"part_slr_edc1":[-15,15], "part_slr_peq_edc":[-28,28],
	"part_ar_sentinel":[-28,28,52], "part_ar_spectre":[-28,28,52],
	"part_holo_compact":[-52,30,53], "part_vzor4":[-35,20,39],
	"part_m249_optic":[-7,58,76], "part_m249_para_optic":[-8,57,75],
	"part_red_dot_micro":[-40,13,40], "part_reflex_open":[-25,25,25],
	"part_scope_6x":[-19,81,170], "part_scope_1_4x":[-37,37,56],
	"part_prism_3x":[-5,60,106], "part_combat_4x":[-72,12,72],
	"part_scope_1_8x":[-50,50,117], "part_scope_8_16x":[-66,66,156],
	"part_scope_nv":[-37,37,138], "part_scope_thermal_exp":[-37,37,100],
	"part_magnifier_compact":[-21,34,38],
	"part_grip_vertical":[-23,23], "part_grip_angled":[-46,53],
	"part_hand_stop":[-32,36], "part_galil_grip_vertical":[-22,22],
	"part_grip_stubby":[-18,19], "part_grip_skeleton":[-61,61],
	"part_grip_folding":[-23,23], "part_bipod":[-28,28],
	"part_afg_futuristic":[-61,61], "part_afg_gwh":[-22,54],
	"part_afg_hera":[-76,86], "part_afg_jrc3":[-67,67], "part_afg_keymod":[-42,65],
	"part_vfg_minimal":[-23,23], "part_vfg_freeman":[-20,29],
	"part_vfg_heretic":[-23,23], "part_vfg_ridged":[-23,22],
	"part_vfg_rvg":[-24,24], "part_vfg_bcm":[-26,28],
	"part_slr_angled":[-57,58], "part_rail_covers":[-52,52],
	"part_laser_sight":[-30,30], "part_weapon_light":[-18,18],
	"part_light_improvised":[-40,16], "part_light_high":[-40,16],
	"part_laser_light":[-32,32], "part_ir_module":[-32,32],
}
## Legacy editor spacing and clearance weights. Never apply to artwork.
const PAIR := {
	"part_m249_optic":[85,1.0], "part_m249_para_optic":[85,1.0],
	"part_ar_sentinel":[82,1.0], "part_ar_spectre":[82,1.0],
	"part_holo_compact":[105,1.166], "part_reflex_open":[60,0.76],
	"part_red_dot_micro":[77,0.79], "part_vzor4":[71,0.70],
}
## Offset from the socket plane to the part pivot. The lamp heel
## and electronics shoe are recessed into their respective housings.
const OUTWARD := {
	"part_slr_peq15":0, "part_slr_edc1":0, "part_slr_peq_edc":0,
	"part_light_improvised":4, "part_light_high":4, "part_laser_light":13,
	"part_ir_module":13, "part_laser_sight":11, "part_weapon_light":3,
}
const STEP := 10
const SLOTS := ["optic","cover","under","side"]

static func optic_lift(parts: Dictionary) -> float:
	if parts.has("riser"):
		return 0.027
	# The Field housing has a recessed foot relative to the PARA.
	return -0.002 if parts.optic.id == "part_m249_optic" else 0.0

## The low holo leaves the back of the rail free for the hinge.
static func pairing(parts: Dictionary) -> Array:
	var id: String = parts.optic.id
	if id in ["part_m249_optic", "part_m249_para_optic"] and not parts.has("riser"):
		return [55, 1.0] if parts.magnifier.id == "part_magnifier_3x" else [48, 1.0]
	return PAIR.get(id, [])

static func rail(id: String, parts: Dictionary, slot: String) -> Array:
	for key in ["mount","handguard","stock"]:
		if parts.has(key):
			var offers: Dictionary = FURNITURE.get(parts[key].id,{})
			if offers.has(slot):
				return offers[slot]
	return BASE.get(id,{}).get(slot,[])

static func movable(parts: Dictionary, slot: String) -> bool:
	return parts.has(slot) and CONTACT.has(parts[slot].id)

## Enumerate only for an edit, build or audit. A stop is a signed index
## relative to the authored centre. Keep faces distinct from inventory slots.
static func options(id: String, parts: Dictionary, slot: String) -> Array:
	if not movable(parts,slot):
		return []
	var r := rail(id,parts,slot)
	if r.is_empty():
		return []
	var key: String = parts[slot].id
	var foot: Array = CONTACT[key]
	if slot == "optic" and parts.has("riser"):
		foot = [-51,46,maxi(83,foot.back())]
	var low: float = r[0]-foot[0]
	var high: float = r[1]-foot[1]
	if slot == "optic":
		var dot := PAIR.has(key)
		if parts.has("magnifier"):
			if not dot:
				return []
			var pair := pairing(parts)
			# The raised hinge has a forward shoe. Only the generic
			# magnifier extends its rail contact behind the pivot.
			var rear: float = pair[0]
			if parts.magnifier.id == "part_magnifier_3x":
				rear += 44 * pair[1]
			low = maxf(low, r[0] + rear)
			# Favour a centred pair when room at the rear is limited.
			dot = false
		var centre := clampf(r[3],low,maxf(low,high))
		low = maxf(low,centre-(65 if dot else 20))
		high = minf(high,centre+(110 if dot else 40))
	elif slot == "under":
		low = maxf(low,r[3]-60)
		high = minf(high,r[3]+60)
	var faces := ["top" if slot=="optic" else slot]
	if slot == "side":
		faces = ["left","right"] if r[4]>0 else ["lower"]
	var out := []
	if low > high:
		return out
	# Narrow mounting surfaces may have just one supported position.
	var origin := clampi(r[3],ceili(low),floori(high))
	for face in faces:
		for i in range(ceili((low-origin)/STEP),floori((high-origin)/STEP)+1):
			var x := origin+i*STEP
			var side := 0.0
			var height: float = r[2]
			if face=="lower":
				height -= OUTWARD[key]
			elif slot == "side":
				side = (r[4]+OUTWARD[key])*(1 if face=="right" else -1)
			out.append({"key":[face,i],"seat":Vector3(side,height,-x)*0.001,
				"rear":x+foot[0],"front":x+foot.back(),"blocked":false})
	return out

static func nearest(rows: Array, wanted: Array) -> Dictionary:
	var best := {}
	var cost := INF
	for row in rows:
		if row.blocked:
			continue
		var distance := absf(row.key[1]-wanted[1]) if not wanted.is_empty() else absf(row.key[1])
		if not wanted.is_empty() and row.key[0]!=wanted[0]:
			distance += 100
		if distance < cost:
			cost = distance
			best = row
	return best

static func conflicts(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and not b.is_empty() and a.front+2 > b.rear

static func choices(s: ItemStack, slot: String) -> Array:
	var rows := options(s.id,s.parts,slot)
	if slot in ["optic","cover"]:
		var other := "cover" if slot=="optic" else "optic"
		var occupied: Dictionary = resolve(s.id,s.parts,s.rail_positions).seats.get(other,{})
		for row in rows:
			row.blocked = conflicts(row,occupied) if slot=="optic" else conflicts(occupied,row)
	return rows

## Keep only overrides, so a factory build has the same representation as
## before. Prefer a saved position over an unpositioned neighbouring part.
static func resolve(id: String, parts: Dictionary, positions: Dictionary) -> Dictionary:
	var seats := {}
	var saved := {}
	var missing := []
	# Avoid stranding a cover when a large optic can move one or two
	# stops rearward. Reserve enough space for the other end first.
	var limits := {}
	if movable(parts,"optic") and movable(parts,"cover"):
		var optics := options(id,parts,"optic")
		var covers := options(id,parts,"cover")
		if not optics.is_empty() and not covers.is_empty() and not conflicts(optics.front(),covers.back()):
			limits = {"optic":optics.front(),"cover":covers.back()}
	var order := SLOTS.duplicate()
	if positions.has("cover") and not positions.has("optic"):
		order[0] = "cover"
		order[1] = "optic"
	for slot in order:
		if not movable(parts,slot):
			continue
		var rows := options(id,parts,slot)
		if slot in ["optic","cover"]:
			for row in rows:
				if slot=="optic":
					row.blocked = conflicts(row,seats.get("cover",limits.get("cover",{})))
				else:
					row.blocked = conflicts(seats.get("optic",limits.get("optic",{})),row)
		var chosen := nearest(rows,positions.get(slot,[]))
		if chosen.is_empty():
			missing.append(slot)
			continue
		seats[slot] = chosen
		if chosen.key[1]!=0 or chosen.key[0]=="right":
			saved[slot] = chosen.key
	if seats.has("optic"):
		if parts.has("riser"):
			seats.riser = seats.optic.duplicate()
		seats.optic.seat += Vector3.UP * optic_lift(parts)
	return {"seats":seats,"positions":saved,"missing":missing}

static func well_formed(data) -> bool:
	if not data is Dictionary or data.size()>SLOTS.size():
		return false
	for slot in data:
		var value = data[slot]
		if slot not in SLOTS or not value is Array or value.size()!=2 or not value[0] is String:
			return false
		if not (value[1] is int or value[1] is float) or not is_finite(value[1]) or absf(value[1])>100 or value[1]!=int(value[1]):
			return false
	return true

static func valid(id: String, parts: Dictionary, data) -> bool:
	if not well_formed(data):
		return false
	var result := resolve(id,parts,data)
	if not result.missing.is_empty():
		return false
	for slot in data:
		if result.seats.get(slot,{}).get("key",[]) != [data[slot][0],int(data[slot][1])]:
			return false
	return true

static func move(s: ItemStack, slot: String, target: Array, expected: String) -> String:
	if not well_formed({slot:target}) or WeaponParts.signature(s)!=expected or WeaponParts.validate_build(s)!="":
		return "The weapon changed"
	var row := nearest(choices(s,slot),target)
	if row.is_empty() or row.key!=target:
		return "That rail position is blocked"
	var positions := s.rail_positions.duplicate()
	positions[slot] = target
	var result := resolve(s.id,s.parts,positions)
	if not result.missing.is_empty() or result.seats[slot].key!=target:
		return "That rail position is blocked"
	s.rail_positions = result.positions
	return ""

