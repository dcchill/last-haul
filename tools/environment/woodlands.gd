extends RefCounted
## Deployed Woodlands stations. Keep the original survey cameras where they
## exist. New positions use the same local metre frame as each building.
const ROUTE := ["forest","understory","stand","road","verge","valley","glade","gap","slope","ford","water","creek","height","bank","pasture","turn","shoulder","quarry","trace","grade","grove","track","plain","general_store_approach"]
const EXTRA := {
	# Offset by four metres for trunk or brush obstructions. Keep every
	# original sector camera and its obstruction in the comparison.
	"a7_path":[2001.,-2643.,1.63,2014.,-2648.],
	"a3_path":[-1999.,-2643.,1.63,-1986.,-2648.],
	"c3_path":[-1999.,-643.,1.63,-1986.,-648.],
	"b7_path":[2001.,-1643.,1.63,2014.,-1648.],
	"e2_lee":[-3009.,1357.,1.63,-3021.,1354.],
	"e2_path":[-2999.,1357.,1.63,-2986.,1352.],
	# The E2 eye station is inside a thicket. Check its footprint from
	# above and look back into the stand from across the slope.
	"e2_above":[-3007.,1354.,7.2,-3003.,1357.,.2],
	"e2_cross_slope":[-2996.,1342.,1.63,-3003.,1357.],
	"ridge_detail":[1632.47,-2608.2,1.62,1631.05,-2607.84,.35],
	"pasture_detail":[-265.,-107.,1.62,-265.62,-108.31,.19],
	"gravel_edge":[-401.56,-1877.29,1.62,-401.7,-1874.25,.18],
	"pasture_trunk":[-230.15,-129.86,1.62,-228.477,-130.953,1.42],
	"farm_hood":[-337.1,-269.22,1.57,-335.9,-270.52,1.18],
	"lookout":[1634.,-2609.,1.63,1617.,-2566.],
	"headwaters":[2351.,2219.,1.63,2346.,2224.],
	"cedar":[-2905.,-2069.,1.62,-2902.,-2064.],
	"ramp":[3458.,-392.,1.63,3460.,-414.],
	"floor":[-2905.,-2069.,1.62,-2903.91,-2067.86,.06],
	"shingle":[-2718.,1100.,1.62,-2716.,1098.,.08],
	"skyline":[-2881.,-2054.,1.65,-2882.,-2058.,8.54],
	"turnout":[-2139.,226.,1.65,-2144.,248.],
	"north_closure":[-156.,-3156.,1.64,-153.,-3165.],
	"south_closure":[-2565.,2789.,1.64,-2568.,2798.],
	"east_closure":[5429.,-512.,1.64,5438.,-509.],
	"mill_bridge":[627.,412.,1.64,650.,412.],
	"drying_yard":[704.,406.,1.64,719.,393.],
	"drying_shed":[705.,391.,1.64,716.,391.],
	"height":[1708.,-2700.,1.65,1668.,-2610.],
	"bank":[-2717.,1100.,1.63,-2713.,1094.],
	"pasture":[-346.,-228.,1.63,-330.,-251.],
	"turn":[-2144.,235.,1.63,-2143.,277.],
	"shoulder":[-216.,-2246.,1.63,-214.,-2245.],
	"quarry":[-2774.,-2050.,1.63,-2789.,-2040.],
	"trace":[473.,710.,1.62,490.,672.],
	"grade":[3163.,-557.,1.62,3095.,-556.],
	"grove":[-2906.,-2066.,1.62,-2899.,-2065.],
	"track":[-2188.,-199.,1.62,-2213.,-188.],
	"plain":[-265.,-107.,1.62,-323.,-230.],
}

static func _record(archive: Dictionary, id: String, lot: Node3D, at: Vector3, aim: Vector3) -> void:
	var a := lot.to_global(at)
	var b := lot.to_global(aim)
	archive[id] = [a.x,a.y,a.z,b.x,b.y,b.z]

static func survey(zone, archive: Dictionary, args: PackedStringArray) -> Array:
	var order := ROUTE.duplicate()
	if args.has("fidelity-recheck"):
		order.clear()
		for id in ["east_cary_wick", "main_1793", "main_1795", "main_1799", "franklin_pot", "cary_bonded"]:
			var pose: Transform3D = zone.lots[id].inverse.affine_inverse()
			for side in [-1.,1.]:
				var eye := pose * Vector3(side*2.6,1.65,4.7)
				var aim := pose * Vector3(0.,2.4,0.)
				var key: String = id + ("_left" if side < 0. else "_right")
				archive[key] = [eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
				order.append(key)
		return order
	if args.has("district-rooms"):
		return _room_views(zone,archive)
	if args.has("site-fronts"):
		order.clear()
		for id: String in zone.district.Data.data.grey:
			var site: Dictionary = zone.district.Data.data.sites[id]
			var p := Vector2(site.front[0],site.front[1])
			var street := Vector2(site.entry[1][0],site.entry[1][1])
			var eye := p.move_toward(street,11.5)
			archive[id] = [eye.x,zone.terrain.height_at(eye.x,eye.y)+1.83,eye.y,
				p.x,zone.terrain.height_at(p.x,p.y)+2.6,p.y]
			order.append(id)
		return order
	if args.has("district-fronts"):
		order.clear()
		for id: String in zone.lots:
			var pose: Transform3D = zone.lots[id].inverse.affine_inverse()
			var eye := pose * Vector3(1.8,1.47,12.)
			var aim := pose * Vector3(0.,3.1,0.)
			archive[id] = [eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
			order.append(id)
		return order
	if args.has("district"):
		var poses := {
			"verge_west":[-2259,228.2,104,-2241,228.,129],
			"north":[-2271,229.4,67,-2272,224.,192],
			"mill_ruin":[-2519,229.,182,-2560,227.,154],
			"warehouse_ruin":[-2188,228.65,77,-2192,227.,42],
			"shops_ruin":[-2408,228.35,122,-2437,229.,129],
			"franklin":[-2393,225.22,217,-2394,224.,286],
			"east_row":[-2275,224.4,249,-2256,225.,231],
			"approach":[-2269,222.64,376,-2272,224.,284],
			"overview":[-2260,528,219,-2260,220,203],
			"join":[-2169,223.55,245,-2192,223.,203],
			"deane":[-2272,224.55,204,-2285,225.,220],
			"juniper":[-2277,223.2,277,-2285,223.,277],
			"counter":[-2289,223.25,277,-2293,223.,274],
			"service":[-2325,224.16,268,-2303,224.,248],
			"crossing":[-2270,223.63,303,-2270,223.,193],
			"core":[-2143,223.5,325,-2144,223.,266]
		}
		if args.has("town"):
			# Fixed world stations through the two shopping streets and the
			# adjoining properties. Follow local grade when it changes.
			if args.has("sites"):
				var street := {
					"west_cary":[-2160,195,-2207,202], "orchard":[-2215,195,-2227,184],
					"optician":[-2196,195,-2205,206], "church":[-2220,221,-2209,197],
					"courthouse":[-2272,179,-2260,202], "market_east":[-2224,100,-2187,109],
					"hotel_turn":[-2179,326,-2218,301], "tenant":[-2411,103,-2429,119],
					"rear_lane":[-2294,123,-2299,151], "loading_bay":[-2170,171,-2161,149],
					"works_yard":[-2468,150,-2450,168], "pine":[-2489,210,-2498,240],
					"heights":[-2422,-64,-2387,-70], "porch_walk":[-2491,235,-2500,237],
					"bend":[-2547,246,-2574,214], "meadow":[-2445,378,-2408,378],
					"bottom":[-2317,411,-2280,405], "bank_south":[-2362,423,-2355,449],
					"north_gate":[-2339,-110,-2341,-62], "service_road":[-2136,74,-2152,100],
					"cary_east":[-2328,196,-2255,197], "south_walk":[-2317,306,-2290,316],
				}
				for key: String in street:
					var a: Array = street[key]
					poses[key] = [a[0],zone.terrain.height_at(a[0],a[1])+1.84,a[1],
						a[2],zone.terrain.height_at(a[2],a[3])+1.58,a[3]]
				poses["valley_plan"] = [-2340,460,171,-2340,221,160]
				poses["cary_plan"] = [-2228,329,217,-2228,221,207]
				for key: String in ["franklin_view","franklin_orchard"]:
					var pose: Transform3D = zone.lots[key].inverse.affine_inverse()
					var u := -5.802 if key=="franklin_view" else -5.106
					var service_eye := Vector3(-6.9,1.3,-8.) if key=="franklin_view" else Vector3(-7.8,1.38,-19.7)
					var service_aim := Vector3(.8,1.53,-6.6) if key=="franklin_view" else Vector3(-5.,1.55,-11.7)
					for view: Array in [
						["_door",Vector3(u+1.8,1.13,4.1),Vector3(u,1.35,0.)],
						["_sales",Vector3(u+.14,1.54,-1.4),Vector3(0.,1.28,-4.)],
						["_rear",service_eye,service_aim],
					]:
						var eye: Vector3 = pose * view[1]
						var aim: Vector3 = pose * view[2]
						poses[key+view[0]] = [eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
			poses.merge({
				"town_plan":[-2340,608,168,-2340,221,155],
				"deane_corner":[-2334,227.34,99,-2345,227.9,116],
				"shops":[-2336,226.5,144,-2345,226.,168],
				"cafe":[-2337,226.3,171,-2345,226.7,171],
				"inside":[-2349,226.41,171,-2353,226.1,168],
				"delivery":[-2385,226.9,141,-2363,227.,130],
				"avenue":[-2334,225.1,196,-2334,226.,115],
				"tjunction":[-2140,223.7,195,-2220,223.,196],
				"ridge":[-2534,231.5,52,-2487,233.,2],
				"arrival":[-2337,222.8,388,-2334,222.,299],
				"historic":[-2141,223.7,240,-2145,223.,300],
				"upper":[-2349,230.28,169,-2340,228.1,171],
				"housing":[-2274,222.8,305,-2287,224.,321],
				"street":[-2280,224.2,100,-2334,226.,99],
				"court":[-2269,224.9,134,-2272,223.,194],
				"rear":[-2383,226.3,154,-2369,227.,155],
				"western":[-2495,223.55,196,-2410,224.,196],
				"works":[-2355,228.65,25,-2374,230.,48],
			},true)
			# The road deck sits slightly above the four-metre ground grid.
			for key in ["street","court","western","works","rear","housing","arrival","ridge","tjunction"]:
				var v: Array = poses[key]
				v[1] = zone.terrain.height_at(v[0],v[2])+1.88
				v[4] = zone.terrain.height_at(v[3],v[5])+1.6
			for key in ["Mill","Warehouse","Shops"]:
				var centre: Array = zone.district.Data.data.ruins[key]
				var x: float = centre[0]+(34 if key=="Mill" else -27)
				var z: float = centre[1]+17
				poses[key.to_lower()+"_site"] = [x,zone.terrain.height_at(x,z)+1.65,z,
					centre[0],zone.terrain.height_at(centre[0],centre[1])+2.,centre[1]]
			# Off-axis views of portals hidden by a vehicle, tree or wide facade
			# in the systematic central frontage survey.
			var entries := {"main_1795":-1.42,"east_cary_wick":-1.56,"franklin_pot":-4.14,
				"east_main_davis":19.16,"east_main_freshet":-22.7,"east_s13_finch":-11.31,"main_1809":3.82}
			for key: String in entries:
				var pose: Transform3D = zone.lots[key].inverse.affine_inverse()
				var eye := pose * Vector3(entries[key]-1.5,1.23,4.1)
				var aim := pose * Vector3(entries[key],1.49,0.)
				poses[key+"_door"] = [eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
			for key: String in ["cary_moss","cary_bonded"]:
				if not zone.lots.has(key):
					continue
				var pose: Transform3D = zone.lots[key].inverse.affine_inverse()
				var u := -4.57 if key=="cary_moss" else -9.67
				var eye := pose * Vector3(u+.15,1.61,-1.5)
				var aim := pose * Vector3(0.,1.23,-6.5)
				poses[key+"_sales"] = [eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
				eye = pose * Vector3(u+1.,1.55-(1.044 if key=="cary_moss" else 1.864),7.2)
				aim = pose * Vector3(u,.95,0.)
				poses[key+"_ramp"] = [eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
			var dispatch: Transform3D = zone.lots.main_1809.inverse.affine_inverse()
			var at := dispatch * Vector3(-4.55,1.29,-16.4)
			var to := dispatch * Vector3(-3.27,1.,-11.3)
			poses["dispatch"] = [at.x,at.y,at.z,to.x,to.y,to.z]
		archive.merge(poses,true)
		order.append_array(poses.keys())
	for id: String in EXTRA:
		var v: Array = EXTRA[id]
		var ground = zone.terrain
		archive[id] = [v[0],ground.height_at(v[0],v[1])+v[2],v[1],v[3],ground.height_at(v[3],v[4])+(v[5] if v.size()>5 else 1.15),v[4]]
		if id not in order and (args.has(id) or args.has("all_views")):
			order.append(id)
	if args.has("regional-roads"):
		# Fixed stations can be replayed with the pre-correction road files.
		var stations := {
			"north_in":[-2282,-180,-2321,-163],
			"north_out":[-2338,-100,-2337,-134],
			"historic_in":[-2128,-135,-2133,-5],
			"south_in":[-2308,510,-2306,475],
			"south_out":[-2294,431,-2303,465],
			"relay_join":[-1945,1349,-1909,1361],
			"fork_in":[-1964,1127,-1956,1143],
			"fork_out":[-1952,1174,-1958,1138],
			"relay_turn":[-2085,1275,-2090,1294],
			"east_join":[4430,-810,4475,-799],
			"east_grade":[4585,-810,4625,-798],
			"north_departure":[-157,-3150,-121,-3202],
			"south_departure":[-2565,2785,-2577,2829],
			"east_departure":[5418,-519,5463,-496],
			"north_reverse":[-154,-3156,-174,-3106],
			"south_reverse":[-2569,2802,-2558,2760],
			"east_reverse":[5443,-506,5400,-532],
			"station_utility":[-190.5,-2245.05,-167.21,-2249.9],
			"station_utility_reverse":[-151.54,-2258.65,-184.52,-2245.4],
		}
		for id: String in stations:
			var p: Array = stations[id]
			archive[id] = [p[0],zone.terrain.height_at(p[0],p[1])+1.84,p[1],
				p[2],zone.terrain.height_at(p[2],p[3])+1.6,p[3]]
			order.append(id)
		archive["regional_plan"] = [506,4400,-135,506,240,-182]
		archive["valley_context"] = [-1530,1700,790,-1900,230,-150]
		archive["north_plan"] = [-2310,560,-90,-2300,235,-95]
		archive["fork_plan"] = [-1950,345,1170,-1950,238,1156]
		order.append_array(["regional_plan","valley_context","north_plan","fork_plan"])
	if args.has("redevelopment"):
		# The same survey poses run on the unchanged base and the installed
		# street/parcel layout. Each ground camera follows its local grade.
		var district_stations := {
			"ridge_lane":[-2407,-121,-2470,-142],
			"ridge_grade_up":[-2468,-142,-2504,-160],
			"ridge_grade_down":[-2503,-157,-2468,-142],
			"county_arrival":[-1831,-338,-1817,-278],
			"county_grade_up":[-1821,-300,-1830,-349],
			"county_grade_down":[-1830,-346,-1817,-278],
			"county_porch":[-1995,-81,-1998,-70],
			"county_gable":[-1988,-70,-1996,-66],
			"county_garden":[-2003,-55,-1995,-67],
			"county_return":[-2006,-89,-1979,-84],
			"county_blue":[-1978,-89,-1973,-100],
			"county_shop":[-2031,-110,-2011,-104],
			"station_bay":[-2018,13,-2020,26],
			"station_dock":[-2035,11,-2042,1],
			"works_return":[-2050,16,-1996,13],
			"works_west":[-2109,26,-2113,9],
			"hotel_walk":[-2148,321,-2166,319],
			"hotel_side":[-2144,309,-2154,319],
			"lots":[-2336,190,-2322,161],
			"deane_north":[-2332,87,-2340,111],
			"service_court_detail":[-2372,138,-2369,135],
			"service_entry":[-2371,130,-2364,137],
			"mill_layby":[-2039,11,-2033,1],
			"field_pickup":[-2224,553,-2226,562],
			"county_wheel":[-2002,-80,-2000,-75],
			"works_tires_detail":[-2018,22,-2019,25],
			"deane_stand":[-2341,118,-2345,120],
			"county_homes":[-1980,-81,-2035,-93],
			"county_close":[-2026,-119,-2055,-173],
			"works_approach":[-2136,24,-2048,18],
			"works_street":[-2005,12,-2056,28],
			"works_freshet":[-1917,89,-1960,73],
			"field_lane":[-2271,549,-2180,558],
			"field_reverse":[-2180,558,-2271,549],
			"bridge_north":[-2291,420,-2302,448],
			"bridge_south":[-2306,479,-2295,429],
			"bridge_bank":[-2315,444,-2301,441],
			"north_services":[-2242,-184,-2221,-175],
			"utility_box":[-1931,94,-1934.506,90.708],
			"hydrant":[-2052,-96,-2054.253,-92.525],
			"utility_box_detail":[-1932.9,91.3,-1934.506,90.708],
			"hydrant_detail":[-2052.8,-92.8,-2054.253,-92.525]
		}
		for id: String in district_stations:
			var p: Array = district_stations[id]
			var detail := id.ends_with("_detail")
			archive[id] = [p[0],zone.terrain.height_at(p[0],p[1])+(1.4 if detail else 1.75),p[1],
				p[2],zone.terrain.height_at(p[2],p[3])+(.55 if detail else 1.1),p[3]]
			order.append(id)
		archive["redevelopment_plan"] = [-2200,905,130,-2200,230,120]
		archive["redevelopment_oblique"] = [-2430,670,470,-2140,235,50]
		archive["redevelopment_county"] = [-1970,490,-175,-1970,235,-165]
		archive["redevelopment_fields"] = [-2210,400,595,-2210,220,565]
		order.append_array(["redevelopment_plan","redevelopment_oblique","redevelopment_county","redevelopment_fields"])
	if args.has("fidelity"):
		var details := {
			"market_front":["main_1801",Vector3(1.,1.35,12.),Vector3(0.,2.,0.)],
			"market_loading":["main_1801",Vector3(13.,1.4,-16.),Vector3(7.,1.2,-10.)],
			"market_in":["main_1801",Vector3(1.18,1.61,-.61),Vector3(.6,1.,-6.)],
			"market_out":["main_1801",Vector3(.65,1.61,-6.93),Vector3(1.1,1.36,0.)],
			"market_till":["main_1801",Vector3(2.97,1.61,-2.1),Vector3(4.55,.87,-5.)],
			"market_aisles":["main_1801",Vector3(-1.86,1.61,-7.95),Vector3(1.35,1.,-4.45)],
			"market_glass":["main_1801",Vector3(-2.,1.61,-7.2),Vector3(5.5,2.7,-3.)],
			"market_prep":["main_1801",Vector3(-1.,1.61,-10.32),Vector3(-1.5,1.,-14.)],
			"market_office":["main_1801",Vector3(-5.25,1.61,-10.67),Vector3(-5.5,1.,-14.)],
			"market_stock":["main_1801",Vector3(3.22,1.61,-10.17),Vector3(4.,1.,-14.)],
			"market_side":["main_1801",Vector3(9.3,1.48,1.8),Vector3(7.,1.2,-12.)],
			"market_reverse":["main_1801",Vector3(1.,1.35,4.),Vector3(2.,1.4,26.)],
			"market_close":["main_1801",Vector3(.7,1.61,-5.5),Vector3(-.6,.56,-4.1)],
			"market_deli":["main_1801",Vector3(-1.87,1.61,-1.6),Vector3(-4.25,1.,-5.)],
			"deane_wall":["main_1801",Vector3(6.8,1.65,4.2),Vector3(4.6,2.1,0.)],
			"freshet_wall":["east_main_freshet",Vector3(-10.2,1.8,4.7),Vector3(-12.2,2.5,-.15)],
			"davis_wall":["east_main_davis",Vector3(3.2,1.64,6.1),Vector3(.7,2.35,-.15)],
			"hicks_wall":["east_cary_hicks",Vector3(2.0,1.64,4.3),Vector3(.1,2.15,-.15)],
			"deane_leader":["main_1801",Vector3(5.6,1.65,-18.3),Vector3(6.66,2.9,-15.48)],
			"freshet_leader":["east_main_freshet",Vector3(-21.8,1.65,-49.0),Vector3(-23.176,2.75,-46.22)],
			"davis_leader":["east_main_davis",Vector3(-18.4,1.65,-17.),Vector3(-19.642,2.75,-14.368)]
		}
		for id: String in details:
			var view: Array = details[id]
			var pose: Transform3D = zone.lots[view[0]].inverse.affine_inverse()
			var a: Vector3 = pose*view[1]
			var b: Vector3 = pose*view[2]
			archive[id] = [a.x,a.y,a.z,b.x,b.y,b.z]
			order.append(id)
		for id_view in [["cary_pavement",-2334.,99.,-2340.,99.7],
			["county_verge",-1980.,-81.,-1980.,-86.],
			["works_apron",-1917.,89.,-1920.,83.]]:
			var p: Array = id_view
			archive[p[0]] = [p[1],zone.terrain.height_at(p[1],p[2])+1.63,p[2],
				p[3],zone.terrain.height_at(p[3],p[4])+.08,p[4]]
			order.append(p[0])
	if args.has("roads"):
		# Face down the centre section of every surveyed ribbon.
		var ground = zone.terrain
		for road in ground._roads.roads:
			var id := "road_%02d"%int(road.id)
			var line: PackedVector3Array = road.pts
			var mid := (line.size()-1)/2
			var p := line[mid]
			var q := line[mini(line.size()-1,mid+5)]
			archive[id] = [p.x,ground.height_at(p.x,p.z)+1.63,p.z,q.x,ground.height_at(q.x,q.z)+1.17,q.z]
			order.append(id)
	if args.has("sectors"):
		# Same 1 km grid as Photoreal/sectors.csv. An independent oblique
		# eye-level traverse, with a fixed position computed before rendering.
		var ground = zone.terrain
		for row in 6:
			for col in 10:
				var id := "sector_"+char(97+row)+str(col+1)
				var p := DemTerrain.PLAY.position+Vector2(col*1000+433,row*1000+529)
				var q := p+Vector2.RIGHT.rotated(1.19*row+2.65*col)*17.
				var y: float = ground.height_at(p.x,p.y)+1.63
				var aim := clampf(ground.height_at(q.x,q.y)+1.1,y-5.,y+4.)
				archive[id] = [p.x,y,p.y,q.x,aim,q.y]
				order.append(id)
	var station := zone.get_node("Station07") as Node3D
	var positions := {"station_rear": Vector3(5.,1.62,7.),
		"station_side":Vector3(-5.,1.62,2.8),"station_approach":Vector3(3.81,1.62,-5.59),
		"station_roof":Vector3(-4.42,8.821,1.668)}
	for id: String in positions:
		if args.has("all_views") or args.has(id):
			_record(archive,id,station,positions[id],Vector3(0.,1.96,0.))
			order.append(id)
	for ins in zone.insertions:
		var tag: String = ins.id.replace("woodlands_","post_")
		if args.has("all_views") or args.has(tag):
			var post := zone.get_node("Survey_"+ins.id) as Node3D
			var at := Vector3(.63,1.582,2.34)
			var world := post.to_global(at)
			at.y += zone.terrain.height_at(world.x,world.z)-post.global_position.y
			_record(archive,tag,post,at,Vector3(0.,1.254,.11))
			order.append(tag)
	var lot = zone.get_node("Settlements/General Store")
	print("LIVE BENCHMARK ",lot.get_node("MillCreek/Shell__brick").mesh.get_surface_count(), " supports ",lot.storage_locations.size())
	for parent in ["Settlements","Valley"]:
		for site in zone.get_node(parent).get_children():
			var key := str(site.name).to_snake_case()
			if not "w" in site or site==zone.school or site.w<=0:
				continue
			var w: float = site.w
			var d: float = site.d
			var eye := Vector3(0,1.61,0)
			var center := Vector3(0,1.37,0)
			var views := {
				"approach":[Vector3(w+3.,1.64,d+8.),Vector3(0,2.2,d*.6)],
				"rear":[Vector3(-w-3.,1.63,-d-6.),Vector3(0,2.,-d*.54)],
				"side":[Vector3(w+6.,1.65,-d*.75),Vector3(w,1.93,0)],
				"roof":[Vector3(w+3.,maxf(w,d)+12.,d+1.),Vector3(0,2.,0)],
				"jamb":[Vector3(1.2,1.6,d+2.),Vector3(0,1.26,d-.48)]}
			if site.town and parent=="Settlements":
				# Party gaps are often only two metres. The generic side station
				# would stand behind a neighbour's locked shutters.
				views.erase("side")
				views.alley = [Vector3(w+.726,1.61,d+1.49),Vector3(w,1.89,d-3.38)]
				views.evening = [Vector3(w*.75,1.64,d+5.48),Vector3(0,2.02,d)]
			if site.opened or key in ["industrial_sawmill","small_town","motor_service","quarantine_zone","relay_station","eidolon_bunker"]:
				views.inside = [eye+Vector3.BACK*(d-1.2),center]
				views.reverse = [eye+Vector3.FORWARD*(d*.54),center+Vector3(1.,-.31,d*.59)]
				views.detail = [eye+Vector3.BACK*.32,Vector3(-w*.77,.93,-1.)]
			match key:
				"eidolon_bunker":
					views.erase("side")
					views.erase("rear")
					views.return_west = [Vector3(-12.,1.68,16.4),Vector3(-8.1,2.12,9.72)]
					views.berm = [Vector3(4.34,6.094,-1.613),Vector3(-3.12,5.,-4.72)]
					views.bank = [Vector3(19.,2.451,10.83),Vector3(4.1,2.785,2.45)]
					views.bank_rear = [Vector3(-3.47,site.land(-3.47,-24.42)+1.64,-24.42),Vector3(0.,4.71,-7.28)]
				"cove_diner":
					views.table = [Vector3(2.14,1.57,.44),Vector3(3.55,.78,0)]
					views.kitchen = [Vector3(-3.36,1.6,2.83),Vector3(-4.27,1.12,-1.24)]
				"pharmacy":
					views.stock = [Vector3(2.65,1.57,.61),Vector3(4.12,.92,-.25)]
					views.return_lane = [Vector3(-3.58,1.61,1.61),Vector3(-3.53,1.26,-2.79)]
				"farmhouse":
					views.sofa = [Vector3(-2.06,1.63,3.22),Vector3(-4.75,.79,2.51)]
					views.kitchen = [Vector3(-1.31,1.65,-1.02),Vector3(-3.27,1.17,-4.33)]
					views.fields = [Vector3(-39.,1.69,18.),Vector3(-48.,.86,5.)]
					views.tractor = [Vector3(-17.,1.64,8.),Vector3(-21.,1.23,4.)]
				"hardware":
					views.pickup = [Vector3(-4.19,1.64,12.249),Vector3(0,.96,9.07)]
				"barber":
					views.pickup = [Vector3(4.126,1.59,11.81),Vector3(0,.91,8.57)]
				"small_town":
					views.van = [Vector3(16.687,1.58,8.93),Vector3(12.72,1.083,6)]
				"quarantine_zone":
					views.van = [Vector3(8.92,1.61,17.517),Vector3(12.24,.982,13.47)]
					views.truck = [Vector3(18.253,1.55,-15.711),Vector3(15.32,1.43,-10)]
					views.liftgate = [Vector3(19.2,1.58,-4.09),Vector3(15.32,1.37,-10)]
				"motor_service":
					views.car = [Vector3(5.77,1.58,3.58),Vector3(2.38,1.22,0)]
					views.nose = [Vector3(3.15,1.61,-3.86),Vector3(2.38,1.135,-1.87)]
					views.old = [Vector3(-3.483,1.53,12.317),Vector3(-7.22,.81,8.67)]
					views.gear = [Vector3(.86,1.57,-3.33),Vector3(.81,1.247,-4.74)]
					views.crane = [Vector3(-2.58,1.59,.061),Vector3(-3.67,.949,-.67)]
					views.lift = [Vector3(-.84,1.61,3.89),Vector3(2.69,.72,0)]
				"industrial_sawmill":
					views.erase("detail")
					views.pickup = [Vector3(-10.57,1.51,26.66),Vector3(-15.23,.98,23.34)]
					views.infeed = [Vector3(2.73,1.61,8.81),Vector3(-.92,1.,5.84)]
				"hay_barn":
					views.gear = [Vector3(.83,1.58,4.89),Vector3(2.728,.767,3.537)]
					views.manger = [Vector3(-2.,1.63,4.14),Vector3(-4.5,1.7,-1.8)]
			if key in ["farmhouse","hay_barn","henhouse","orchard_house","meadow_cabin","tenant_house","mill_house","roadside_garage","orchard_cottage","parsonage","hill_cottage","joinery","potter_house","riverside_house","tenant_cottage","boarding_house"]:
				views.drive = [Vector3(1.2,1.66,d+14.21),Vector3(0,1.19,d+1.61)]
			if key in ["potter_house","orchard_cottage","ridge_cabin","meadow_cabin","hollow_cabin"]:
				var t: Vector2 = {"potter_house":Vector2(-3.46,1.57),"orchard_cottage":Vector2(2.342,.881),
					"ridge_cabin":Vector2(-2.11,.856),"meadow_cabin":Vector2(-w+1.38,.57),
					"hollow_cabin":Vector2(-2.54,.722)}[key]
				views.table = [Vector3(t.x-signf(t.x)*1.39,1.55,t.y+.47),Vector3(t.x,.876,t.y)]
			# Supplemental rake checks keep all five original overheads.
			if key in ["ridge_cabin","hunting_shack","forestry_shack","old_homestead","burned_homestead"]:
				views.rake = [Vector3(w+.32,5.84,d*.31),Vector3(-.31,3.482,-d*.06)]
			if key in ["forestry_shack","burned_homestead"]:
				views.pitch = [Vector3(-w-.45,7.,d*.44),Vector3(0.,2.61,0.)]
			if key=="small_town":
				views.stock = [Vector3(5.18,1.62,-2.36),Vector3(6.97,1.13,-1.38)]
			for suffix in views:
				var name: String = key+"_"+suffix
				if not archive.has(name):
					_record(archive,name,site,views[suffix][0],views[suffix][1])
				if not name in order and (suffix in ["approach","inside"] or args.has("all_views") or args.has(name)):
					order.append(name)
	for key in ["office","door","reverse","vault","mill","relay","farmhouse_study","farmhouse_washroom","general_store_inside","general_store_jamb","general_store_stock","hardware_service"]:
		if not key in order:
			order.append(key)
	archive.general_store_stock = [-2155.4,223.5,264.75,-2156.2,223.08,262.9]
	if args.has("drying_yard_pickup"):
		_record(archive,"drying_yard_pickup",zone.get_node("Valley/Drying Yard"),
			Vector3(13.53,1.56,12.49),Vector3(9.81,.95,9.3))
		order.append("drying_yard_pickup")
	for side in ["pickup","van"]:
		var id: String = "school_"+side
		if args.has(id):
			var x := 12.973 if side=="pickup" else 21.693
			_record(archive,id,zone.school,Vector3(x-3.69,1.6,22.16),Vector3(x,.91,17.47))
			order.append(id)
	for id in ["school_approach","school_side","school_rear","school_roof","school_jamb","school_hall"]:
		var p: Vector3 = {"school_approach":Vector3(16,1.64,31),"school_side":Vector3(33,1.64,7),
			"school_rear":Vector3(-25,1.64,-26),"school_roof":Vector3(12,47,20),"school_jamb":Vector3(1.2,1.64,13),"school_hall":Vector3(-19,1.64,0)}[id]
		_record(archive,id,zone.school,p,Vector3(0,1.42,0))
		order.append(id)
	const Layout := preload("res://scripts/world/terrain/school/layout.gd")
	for room: Array in Layout.NORTH+Layout.SOUTH:
		var id := "school_"+str(room[4]).get_slice(" ",0).to_lower()
		_record(archive,id,zone.school,Vector3(room[3][0],1.6,signf(room[2])*1.96),Vector3((room[0]+room[1])*.5,1.08,room[2]*.76))
		if args.has("all_views") or args.has(id):
			order.append(id)
	for key in ["farmhouse_front","farmhouse_clapboard","general_store_service"]:
		if args.has(key) and not key in order:
			order.append(key)
	return order


# One screening view per declared reachable room. Start just inside a
# usable portal and aim toward the interior. Keep occlusions in the record.
static func _room_views(zone,archive: Dictionary) -> Array:
	var order := []
	for id: String in zone.district.Data.data.properties:
		var path := "res://assets/puas/downtown/"+("east/" if id.begins_with("east_") else "")+id+".json"
		var plan: Dictionary = load(path).data
		var pose: Transform3D = zone.lots[id].inverse.affine_inverse()
		for room: Dictionary in plan.rooms:
			if not room.reachable:
				continue
			var level: float = plan.floors.filter(func(f): return f.id==room.floor)[0].y
			var r: Array = room.rect
			var aim := Vector3((r[0]+r[2])*.5,level+1.16,(r[1]+r[3])*.5)
			var eye := Vector3(aim.x,level+1.61,r[3]-.49)
			for o: Dictionary in plan.openings:
				if room.id not in [o.a,o.b] or o.state not in ["open","conditional","operable"]:
					continue
				eye.x = clampf(o.at[0],r[0]+.61,r[2]-.61)
				eye.z = clampf(o.at[2],r[1]+.61,r[3]-.61)
				break
			if Vector2(eye.x-aim.x,eye.z-aim.z).length()<.38:
				aim.z = r[1]+.08
			var key := id+"__"+str(room.id)
			var a := pose*eye
			var b := pose*aim
			archive[key] = [a.x,a.y,a.z,b.x,b.y,b.z]
			order.append(key)
	return order
