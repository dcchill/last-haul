extends RefCounted
## Repeatable inspection of the actual streamed map. Coordinates in metres.
## The survey includes open plants, door cameras and rooms on all three decks.
const PRIMARY := ["A01","B01","B02","C01","C02","C03","D01","D02","E01","F01","F02","F03","F04","G01","G03","G04","H01","H02","H05"]
const SERVICE := ["B04","C04","F06","F07"]
const WORKSHOPS := ["D04","E02","G02"]
const SERVICE_SAMPLE := ["B04_street","C04_quarter","F06_front","F06_door","F06_laundry","F07_street"]
const ROOMS := {
	"A01":"Boardroom","B01":"Radio watch","C01":"Hardware lab","C02":"Research lab",
	"C03":"Workshop","D01":"Shift desk","E01":"Interview","F01":"Twin 03",
	"F02":"Living 1","F03":"Dining west","F04":"Ward 1","G01":"Loading",
	"G03":"Dispatch","G04":"Ticketing","H01":"Turbine governor","H02":"Backup hall",
	"H05":"Operations","B2-04":"Freezer hall","B3-06":"Compute G01",
}
const DETAILS := {
	"A01_apron":[-213,195.4,-294,-223,202,-317],
	"D01_apron":[25,89.49,204,17,96,184],
	"D01_stair":[-10,89.61,148,-2,92,151],
	"A01_briefing":[-226,203.7,-303,-226,203.7,-286],
	"D01_plant":[2.61,89.83,176.45,3.6,89.93,176.5],
	"D01_rear_clear":[-54,116,176,0,99,184],
	"D01_service":[37.26,96.7,154,37,96.9,168],
	"A01_arrival":[-211,196,-324,-222,198,-314],
	"D01_nave":[13,89.78,184,-8,94,164],
	"D01_gallery":[-1,96.76,200,0,90,182],
	"D01_flange":[.5,89.68,175.2,5,90.15,175.2],
	"A01_lobby":[-224,195.68,-318,-244,195.9,-318],
	"B1_crossing":[0,73.76,184,-9,73,187],
	"B2_crossing":[0,65.76,184,0,66,137],
	"B3_gallery":[-39,57.76,149,-33,57,149],
	"B3_aisle":[-49,57.76,124,-53,57.6,115.8],
	"C01_link":[-57,155.9,-221,-70,157,-224],
	"C01_wing":[-102,160,-181,-80,159,-178],
	"C02_clean":[-96,156,-234,-68,159,-267],
	"B01_summit":[-315,227,-56,-384,225,-68],
	"B02_yoke":[-345,215.68,17,-347,223,5],
	"G01_freight":[262,18.75,369,262,15.7,356],
	"G04_drive":[13,108,348,-11,110,334],
	"H01_intake":[427,20,-180,417,12,-209],
	"E01_tower":[43,118,-49,12,114,-21],
	"D02_fan":[86,85.7,181,76,88,182],
	"F02_terrace":[314,12,157,335,16,145],
	"C02_bench":[-63.6,156.71,-288.82,-64,156.41,-290.1],
	"B3_trays":[-49.5,57.73,124,-49.5,59.26,116],
	"B3_drawers":[-55.6,57.42,121.2,-54.3,57.54,120.6],
	"H03_transformer":[298,22.68,-243,306,24,-247],
	"H04_gallery":[459,6.68,-323,455,9,-335],
	"H01_headworks":[435,19,-202,417,12,-224],
	"G01_dock":[267,14.72,362,263,14.66,356],
	"G04_sheaves":[-23,117.4,344,-12,111,328],
	"D02_branch":[62.5,85.78,172.52,67.2,88.6,172.52],
	"C02_label":[-63.3,156.68,-288.39,-64,156.56,-290.48],
	"D02_transfer":[38,99,153,68,89,172],
	"B02_service":[-328,222.5,26,-351,222.3,10],
	"E01_gate":[32,108.8,-8,19,109.3,-20],
	"F03_dining":[276,12.72,167,282,12.57,173],
	"H05_return":[385.35,19.76,-426.73,380.2,21.44,-426.73],
	"D01_lift":[7.4,89.76,181.5,8,89.6,186],
	"B3_row":[-54.7,57.71,122.91,-56.65,57.6,121],
	"D01_switch":[10.75,89.61,212,10.3,91,216.5],
	"A01_crest":[-141,223,-266,-240,203,-320],
	"D01_crest":[93,118,205,-2,94,183],
	"C02_archive":[-115,188,-224,-66,159,-241],
	"A01_ridge":[-131,223,-225,-239,204,-319,23],
	"B01_ridge":[-291,240,-147,-376,227,-60,32],
	"C02_ridge":[-195,203,-210,-68,161,-229,35],
	"D01_ridge":[112,124,249,3,101,181,29],
	"E01_ridge":[85,141,-72,7,113,-14,29],
	"F02_ridge":[183,64,131,287,21,120,36],
	"H01_ridge":[346,32,-132,418,15,-225,29],
	"D01_vessels":[-2.11,89.72,174.22,5.8,90.4,177.03,49],
	"A01_directory":[-223.87,195.73,-317.78,-227.06,195.54,-319.15],
}
const SAMPLE := ["A01_street","A01_room","D01_street","D01_nave","B3_aisle","F01_street","H01_quarter","B01_quarter","C02_street","G01_street"]
const PORTFOLIO := ["A01_crest","A01_apron","A01_front","A01_arrival","A01_lobby","A01_briefing","A01_left","B01_front","B01_summit","B02_service","C01_link","C01_front","C02_archive","C02_street","C02_bench","D01_crest","D01_front","D01_apron","D01_service","D01_plant","D01_nave","D01_lift","D02_transfer","E01_tower","F01_street","F02_terrace","F03_street","F04_front","G01_freight","G04_sheaves","H01_headworks","H02_front","H03_transformer","H04_gallery","H05_return","B3_aisle","B3_drawers"]

static func _frame(views: Dictionary, key: String, a: Vector3, b: Vector3) -> void:
	views[key] = [a.x,a.y,a.z,b.x,b.y,b.z]

static func compose(zone, args: PackedStringArray) -> Dictionary:
	if args.has("aftermath"):
		return _aftermath(zone)
	if args.has("checkpoints"):
		return preload("res://tools/maps/whiteout/layouts.gd").checkpoint_views(zone)
	var views := {}
	var heroes := args.has("heroes")
	var tour := SERVICE if args.has("service") else (WORKSHOPS if args.has("workshops") else [])
	if args.has("wet_sites"):
		tour = ["C04","F06"]
	for code: String in zone.terrain.plan.sites:
		if code=="A03" or (heroes and code not in ["A01","D01"]):
			continue
		var b: Node3D = zone.get_node_or_null(code)
		var site: Dictionary = zone.terrain.plan.sites[code]
		var yard := b==null
		if yard:
			b = zone.get_node("Plant/"+code)
		var w := float(site.width)*.5
		var d := float(site.depth)*.5
		var h: float = site.pitch*site.programme.size()
		if yard:
			h = {"B02":22.0,"D02":11.0,"H03":9.0,"H04":9.0}[code]
		var focus := b.to_global(Vector3.UP*h*.6)
		if code=="B01" and not args.has("sample"):
			focus.y+=13.4
		var eye := b.to_global(Vector3(w*.31,0,d+minf(w*.73,17)))
		eye.y = zone.terrain.height_at(eye.x,eye.z)+1.68
		_frame(views,code+"_street",eye,b.to_global(Vector3(0,h*.39,d-.7)))
		_frame(views,code+"_quarter",b.to_global(Vector3(w*1.75,h+maxf(w*.83,9),d+w*.98+6)),focus)
		if (code in PRIMARY or args.has("all_sites") or code in tour) and not args.has("summary"):
			for sign_x: int in [-1,1]:
				var a := b.to_global(Vector3(0,h*.75+4,sign_x*(d+w*1.16+7)))
				var s := b.to_global(Vector3(sign_x*(w+d*1.16+8),h*.8+4,0))
				if code=="B01":
					a += Vector3(sign_x*20,9,0)
					s += Vector3(0,9,-sign_x*14)
				if code in ["C01","C02","G01","G03","F01","F02","F04"]:
					s = b.to_global(Vector3(sign_x*(w+d+5.8),h*.62+5.1,-d*.34))
				if code in ["E01","H01","C01","D01","G03"]:
					a.y+=12.7
					a.z+=6.4
				if code in ["C02","C03","F04","G01","D02"] and sign_x<0:
					a.y+=13.1
					a.x+=6.8
				if code=="C02" and sign_x>0:
					a.y+=10.2
				if code=="C03" and sign_x<0:
					s.x+=7.68
				if code=="D02" and sign_x<0:
					s = Vector3(41,97,193)
				if code=="G01" and sign_x<0:
					s = Vector3(264,27,281)
				if code=="G01" and sign_x>0:
					s = Vector3(256,24,373.5)
				if code=="G02" and sign_x<0:
					s = Vector3(258,24,359)
				if code=="F04" and sign_x>0:
					s = Vector3(331,23,111.9)
				if code=="E01" and sign_x<0:
					a.z-=13.4
				a.y = maxf(a.y,zone.terrain.height_at(a.x,a.z)+3)
				s.y = maxf(s.y,zone.terrain.height_at(s.x,s.z)+3)
				_frame(views,code+("_front" if sign_x>0 else "_rear"),a,focus)
				_frame(views,code+("_right" if sign_x>0 else "_left"),s,focus)
			if not yard:
				_frame(views,code+"_door",b.to_global(Vector3(1.85,1.68,d+5.1)),b.to_global(Vector3(-.7,1.82,d)))
	for key: String in DETAILS:
		if not heroes or key.left(3) in ["A01","D01"]:
			views[key] = DETAILS[key]
	for code: String in zone.plans:
		if heroes and code not in ["A01","D01"]:
			continue
		var b: Node3D = zone.get_node(code)
		for deck in b.decks:
			for r in deck.rooms:
				var operations: bool = r[0] in ["Operations","Operations director"] and code!="H05"
				var view: String = code+("_director" if r[0]=="Operations director" else "_operations") if operations else code+"_room"
				if (not operations and ROOMS.has(code) and r[0]!=ROOMS[code]) or r[0]=="Riser service" or views.has(view):
					continue
				for gate in zone.bulkheads:
					if gate.get_parent()==b and gate.label==r[0] and absf(gate.position.y-deck.y)<.5:
						_frame(views,view,gate.to_global(Vector3(gate.width*.5,1.6,.72*gate.inside)),
							b.to_global(Vector3((r[1]+r[3])*.5,deck.y+1.19,(r[2]+r[4])*.5)))
						break
	if args.has("sample") and not args.has("service"):
		for key in views.keys():
			if key not in SAMPLE:
				views.erase(key)
	if args.has("portfolio"):
		for key in views.keys():
			if key not in PORTFOLIO and not key.ends_with("_ridge") and not key in ["D01_vessels","A01_directory"]:
				views.erase(key)
	if args.has("workplaces"):
		for key in views.keys():
			if not key.ends_with("_room") and not DETAILS.has(key):
				views.erase(key)
	if args.has("interiors"):
		for key in views.keys():
			if not key.ends_with("_room") and key not in ["C02_bench","C02_label","F03_dining"]:
				views.erase(key)
	if args.has("annexes"):
		for key in views.keys():
			if key.left(3) not in ["C03","F03","F04","G03","H05"] and key not in ["A01_operations","A01_director","B3-07_operations","B3-07_room","E01_operations"]:
				views.erase(key)
	if not tour.is_empty():
		for key in views.keys():
			if key.left(3) not in tour or key.ends_with("_room"):
				views.erase(key)
		if args.has("workshops"):
			const Layouts := preload("res://tools/maps/whiteout/layouts.gd")
			views.merge(Layouts.views(zone,{"F02_linen":["F02",1,"Linen",0,2.65,0,1.16,-1.61]}))
			for title in ["Watch","Control","Incident room","Telemetry"]:
				var name: String = "D04_"+title.to_snake_case().replace(" ","_")
				views.merge(Layouts.views(zone,{name:["D04",1,title,0,2.15,0,1.16,-1.61]}))
		for code in tour:
			var block: Node3D = zone.get_node(code)
			for r in block.decks[0].rooms:
				var center := Vector3((r[1]+r[3])*.5,0,(r[2]+r[4])*.5)
				var axis := int(r[5])
				var along := Vector3.RIGHT if axis==1 else Vector3.BACK
				var eye := center+along*float(r[6])*(float(r[4-axis]-r[2-axis])*.5-.61)
				_frame(views,code+"_"+r[0].to_snake_case().replace(" ","_"),
					block.to_global(eye+Vector3.UP*1.63),block.to_global(center+Vector3.UP*1.28))
		if args.has("wet_sites"):
			_wet_sites(zone,views,args)
		if args.has("sample"):
			for key in views.keys():
				if key not in SERVICE_SAMPLE:
					views.erase(key)
	return views

# Keep the normal field of view for both the threshold sequence and service
# inspections. Front is local +Z on both blocks, including the rotated laundry.
static func _wet_sites(zone: Node3D, views: Dictionary, args: PackedStringArray) -> void:
	const Layouts := preload("res://tools/maps/whiteout/layouts.gd")
	views.merge(Layouts.views(zone,{
		"C04_bay":["C04",0,"Showers",1.61,.93,3.57,1.24,-.42],
		"C04_mix":["C04",0,"Showers",1.48,-.95,1.21,1.37,-2.64],
		"C04_dry":["C04",0,"Dirty change",.14,-.92,.68,1.47,-2.72],
		"F06_control":["F06",0,"Laundry",-.91,-1.73,-.97,1.57,-3.14],
		"F06_sink":["F06",0,"Soiled intake",-.68,-.49,-2.39,1.07,-.4],
		"F06_iron":["F06",0,"Sorting",-.38,-1.28,.33,1.03,-2.78],
	}))
	for code in ["C04","F06"]:
		var b: Node3D = zone.get_node(code)
		var d := float(b.footprint.size.y)*.5
		var at := b.to_global(Vector3(0,1.6,d))
		for i in 4:
			var eye := b.to_global(Vector3(.28,1.62,d+4.3-1.95*i))
			_frame(views,code+"_walk_"+str(i),eye,at-b.global_basis.z*5.8)
		_frame(views,code+"_wind",b.to_global(Vector3(2.95,1.62,d+4.34)),
			b.to_global(Vector3(8.94,1.42,d+1.52)))
		_frame(views,code+"_load",b.to_global(Vector3(-.13,1.62,-d-5.56)),
			b.to_global(Vector3(-5.72,1.53,-d-1.24)))
		_frame(views,code+"_return",b.to_global(Vector3(-3.13,1.62,-d-2.64)),
			b.to_global(Vector3(-7.51,1.48,-d-1.39)))
		var reach := 2.14 if code=="C04" else 1.7
		var w := float(b.footprint.size.x)*.5
		_frame(views,code+"_scoops",b.to_global(Vector3(w-1.77,1.62,d+reach+.41)),
			b.to_global(Vector3(w-.49,1.01,d+reach)))
		_frame(views,code+"_cage",b.to_global(Vector3(-w+2.47,1.62,-d-3.84)),
			b.to_global(Vector3(-w+1.17,.77,-d-1.91)))
		for kind in zone.fitout.interiors[code]:
			for xf: Transform3D in zone.fitout.interiors[code][kind]:
				print("FIXTURE ",code," ",kind," ",xf.origin," yaw ",rad_to_deg(xf.basis.get_euler().y))
	if args.has("fittings"):
		for key in views.keys():
			if key.substr(4) not in ["scoops","cage"]:
				views.erase(key)
		for id in zone.fitout.interiors:
			var block := zone.get_node(id) as Node3D
			var index := 0
			for stall: Transform3D in zone.fitout.interiors[id].get("shower_bay",[]):
				var frame := block.global_transform*stall
				_frame(views,"%s_stall_%02d" % [id,index],frame*Vector3(.11,1.62,1.21),
					frame*Vector3(-.16,1.17,0))
				index += 1
	for shot: Array in views.values():
		shot.append(Game.settings.fov)
	print("SURVEY CAMERAS ",JSON.stringify(views))

# Revisit the front and service doors at eye height, including the snow
# surface underfoot. Follow the same route inside with the room cameras.
static func _aftermath(zone) -> Dictionary:
	const Layouts := preload("res://tools/maps/whiteout/layouts.gd")
	var views := {}
	for code in ["A01","C02","D01","F01","G01","E03"]:
		var b: Node3D = zone.get_node(code)
		var d: float = b.footprint.size.y*.5
		for side in [1,-1]:
			if side<0 and code not in ["F01","G01"]:
				continue
			var eye := b.to_global(Vector3(1.56,0,(d+5.6)*side))
			eye.y = zone.terrain.height_at(eye.x,eye.z)+1.65
			_frame(views,code+("_entry" if side>0 else "_service"),eye,b.to_global(Vector3(-.24,1.23,d*side)))
		if code in ["A01","F01","C02"]:
			_frame(views,code+"_sill",b.to_global(Vector3(-1.15,1.54,d+2.22)),b.to_global(Vector3(-2.62,.88,d+.51)))
	var rooms := {"pharmacy":["F04",0,"Pharmacy",0,2.58,0,.88,-1.8]}
	for key in ["personnel","files","records","lockers","latch","twin01","twin03","lab","ward","docket","sleep"]:
		rooms[key] = Layouts.INTERIORS[key]
	rooms["open_bay"] = ["A01",0,"Lockers",.06,-2.18,.32,1.02,-3.71]
	rooms["bedding"] = ["F01",0,"Twin 03",0,-.34,.89,.68,-1.64]
	rooms["freight"] = ["G01",0,"Loading",0,3.1,2.36,.85,-1.54]
	views.merge(Layouts.views(zone,rooms))
	var plant: Node3D = zone.get_node("D01")
	var front: float = plant.footprint.size.y*.5
	_frame(views,"D01_panel",plant.to_global(Vector3(-2.49,1.55,front+1.74)),plant.to_global(Vector3(-3.42,1.58,front+.21)))
	return views
