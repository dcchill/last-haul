extends "res://scripts/world/terrain/cove_frontage.gd"
## Main Street, revision 3. The building survey is authoritative for position,
## access and ID. These are the fitted fronts, in half extents and metres.
const PLANS := {
	"Cove Diner":[5.5,5.,true,4.09,"wash","red",0],
	"Pharmacy":[5.,5.,true,6.82,"umber","green",1],
	"Post Office":[4.5,5.,false,4.52,"brick","slate",2],
	"Hardware":[5.5,5.5,false,4.17,"brick","tar",3],
	"Mountain Hotel":[6.5,6.,false,9.7,"brick","tar",4],
	"Sheriff":[4.5,5.,false,6.76,"brick","green",5],
	"Barber":[4.,5.,false,3.94,"wash","red",6],
	"Valley Bank":[5.5,5.5,false,7.13,"stone","slate",7]}
const STORE := preload("res://scripts/world/terrain/cove_store.gd")
const SIDES := [-1,1]
const GLAZIER := "main_street"
const DINER := "lunch_room"
const SHOPS := "merchants"
const SIGNS := ["diner_sign","dispensary_sign","post_sign","tool_sign",
	"lodging_sign","county_sign","tonsorial_sign","loan_sign"]

static func accepts(title: String,half: Vector2,opened: bool) -> bool:
	if not title in PLANS:
		return false
	var plan: Array = PLANS[title]
	return half==Vector2(plan[0],plan[1]) and plan[2]==opened

func build() -> void:
	assert(accepts(lot.title,Vector2(w,d),lot.opened),"Unfitted Main Street elevation "+lot.title)
	var plan: Array = PLANS[lot.title]
	paint = plan[4]
	var trim: String = plan[5]
	var h: float = plan[3]
	var hotel: bool = lot.title=="Mountain Hotel"
	var bank: bool = lot.title=="Valley Bank"
	var levels := 2 if hotel else int(h>5.)
	_face(0,-d,PI)
	# Cast returns around a locked receiving leaf, even in accessible shops.
	var door := 1.49-w
	_wall(w,0.,3.67,[[door,0.,1.32,2.305]])
	_part("iron",door,1.153,-.07,1.32,2.306,.154,true)
	receiving(h)
	for s in SIDES:
		if lot.opened and (s==1 if lot.title=="Cove Diner" else s==-1):
			shop_side(s,paint,3.67)
		else:
			_face(s*w,0,s*PI/2)
			var cuts := []
			if lot.title in ["Barber","Hardware","Post Office"]:
				cuts = [[-.71,1.93,1.82,.69]]
			_wall(d-.18,0.,3.67,cuts)
		_face(0,d,0)
		_run(-w if s<0 else w-.76,-w+.76 if s<0 else w,0,2.51)
		_part("stone",s*(w-.38),.345,.008,.814,.69,.337)
		_part("stone",s*(w-.38),2.565,.069,.855,.186,.337)
		for y in [.19,.62,2.393]:
			_part("iron",s*(w-.38),y,.192,.382,.053,.038)
		if lot.title in ["Sheriff","Mountain Hotel","Valley Bank"]:
			lot.fitting(SHOPS,"lantern",Vector3(s*(w-.38),2.066,d))
		else:
			lot.fitting(GLAZIER,"bracket_lamp",Vector3(s*(w-.38),2.195,d+.049))
		if lot.opened:
			display(s,trim)
		else:
			_locked(s,trim,bank)
	if not lot.opened:
		lot.fitting(GLAZIER,"lockup",Vector3(0,0,d))
		lot.solid("wood",Vector3(0,1.245,d),Vector3(1.58,2.49,.17))
		lot.box(trim,0,2.464,d,1.644,.095,.237)
	_face(0,d,0)
	_run(-w,w,2.49,3.67)
	for wall in 4:
		var half := w if wall%2==0 else d-.18
		var rotation := wall*PI*.5
		_face(sin(rotation)*w,cos(rotation)*d,rotation)
		if not levels:
			_run(-half,half,3.67,h)
		for j in levels:
			var broken := hotel and wall==0 and j==1
			var bottom := 3.67+j*3
			var top := h if j==levels-1 else 6.67
			var cuts := []
			var count := 4 if wall==0 or (hotel and wall==2) else 3
			for n in count:
				var x := (n+.5-count*.5)*2.*half/count
				if broken and x>0.:
					continue
				var sill := bottom+(.62 if wall==0 else .46)
				var span := 1.48 if bank else 1.26 if hotel else 1.43
				cuts.append([x,sill,span,1.716])
				_part("stone",x,sill+1.854,.025,span+.396,.217,.253)
				_part("stone",x,sill-.059,.051,span+.332,.143,.302)
				if lot.title=="Sheriff" or (bank and wall!=0):
					for level in [.053,1.667]:
						_part("iron",x,sill+level,.139,span+.137,.039,.051)
						for side in SIDES:
							_part("iron",x+side*span*.5,sill+level,.092,.097,.083,.139)
					for k in range(-3,4):
						_part("iron",x+k*.178,sill+.86,.128,.026,1.79,.035)
			if broken:
				_face(-w*.5,d,0.)
				for hole in cuts:
					hole[0] += w*.5
				_wall(w*.5,bottom,top,cuts)
				_face(0,d,0.)
				for k in 17:
					var rise: float = lot.rng.randf_range(.142,.489)+(16-k)*.074
					_run(k*w/17,(k+1)*w/17,bottom,bottom+rise)
			else:
				_wall(half,bottom,top,cuts)
		var length := w if hotel and wall==0 else half*2.
		var pieces := ceili(length)
		for i in pieces:
			var x := -half+(i+.5)*length/pieces
			lot.fitting(GLAZIER,"pressed_cap",face*Vector3(x,h-.031,0),
				face.basis.scaled_local(Vector3(length/pieces,1,1)))
	lot._shop_sides(h)
	for s in SIDES:
		lot.fitting(SHOPS,"gutter_head",Vector3(s*w,h-.164,-d+.34),Basis(Vector3.UP,s*PI/2))
	street(h)
	# A sign belongs to its transom. The arch of the bank stays visible.
	var rise := 3.161 if not bank else 3.129
	var sign_z := 2.22 if hotel else 2.175 if bank else .069
	lot.fitting(SHOPS,SIGNS[plan[6]],Vector3(0,rise,d+sign_z))
	if bank or hotel:
		for s in SIDES:
			var bearing := 2.373 if bank else 1.458
			lot.box("iron",s*bearing,rise,d+sign_z-.11,.112,.392,.251)
	else:
		for y in [rise-.181,rise+.181]:
			lot.box("iron",0,y,d+.04,2*w-1.596,.057,.086)
	_service_lane()
	_shopfront()
	for y in [2.728,3.624]:
		lot.box("stone",0,y,d+.089,2*w+.138,.115,.341)
	if hotel or bank:
		for x in [-1.98,1.98]:
			lot.box("iron",x,3.55,d+sign_z,.059,.433,.09)
	if hotel:
		lot.box("tar",-w/2,h-.29,0,w,.18,2*d)
		for i in 8:
			var bearing := Vector3(.318+i*.771,h-.48,-d+.06)
			var end := Vector3(.241+i*.76,h-1.568-lot.rng.randf_range(.164,1.54),lot.rng.randf_range(-2.,2.))
			lot.beam("aged",bearing,end,.19,.25)
			lot.box("iron",bearing.x,bearing.y-.091,bearing.z,.237,.162,.364)
		lot.box("tin",w*.55,h-1.9,0,w-1,.13,d*1.6,false,Basis(Vector3.FORWARD,.47))
		lot.box("aged",0,h-3.128,0,w*2.-.36,.18,d*2.-.36)
		for j in 5:
			lot.box("tar",.68+j*1.243,h-3.311,0,.137,.213,d*2.-.36)
	else:
		_roof_deck(h)
	if levels or lot.opened:
		lot.box("lime",0,3.24,0,2*w-.36,.2,2*d-.36)
	if lot.opened:
		_lights(lot.title=="Cove Diner")
	lot._evacuation_notice()

# Slab centres and finished grade from cove_building._street. Stances are
# measured back from either curb end, independent of the lot's orientation.
func _slab(n: int,depth: float) -> Vector3:
	var x := (w-w/ceili(1.5*w)*(2*absi(n)-1))*signi(n)
	return Vector3(x,lot.land(x,d+1.125)+.066,d+depth)

func _shopfront() -> void:
	match lot.title:
		"Pharmacy":
			_dispensary_front()
		"Barber":
			lot.fitting(SHOPS,"barber_awning",Vector3(0,2.712,d+.071))
			lot.fitting(SHOPS,"pole",Vector3(-w+.383,1.361,d))
			lot.fitting(SHOPS,"walk_ins",Vector3(1.318,1.486,d+.028))
		"Hardware":
			lot.fitting(SHOPS,"bay_roof",Vector3(0,2.735,d+.013))
			lot.fitting(SHOPS,"keys",Vector3(-3.673,1.386,d+.194))
		"Post Office":
			var box := _slab(-2,.588)
			lot.fitting(SHOPS,"collection_box",box)
			lot.solid("metal",box+Vector3.UP*.631,Vector3(.583,1.262,.493))
		"Sheriff":
			for s in SIDES:
				# A wall plate and two crossbars tie the grille back to the
				# masonry instead of ending individual bars in free space.
				for y in [.702,2.519]:
					lot.box("iron",s*2.286,y,d+.317,2.596,.062,.071)
					for x in [1.071,3.521]:
						lot.box("iron",s*x,y,d+.164,.091,.106,.351)
				var p := _slab(s*2,1.663)
				lot.fitting(SHOPS,"bollard",p)
				lot.solid("metal",p+Vector3.UP*.414,Vector3(.198,.828,.198))
		"Mountain Hotel":
			lot.fitting(SHOPS,"bell_plate",Vector3(.43,1.374,d+.083))
			lot.fitting(SHOPS,"service_cooler",Vector3(-4.875,4.285,d+.131))
		"Valley Bank":
			lot.fitting(SHOPS,"cage_light",Vector3(0,3.829,d+1.213))
			lot.spill(Vector3(0,3.557,d+1.213),1.114,4.155)
			for s in SIDES:
				lot.fitting(SHOPS,"bollard",_slab(s*2,.237))
				lot.solid("metal",_slab(s*2,.237)+Vector3.UP*.414,Vector3(.198,.828,.198))
		"Cove Diner":
			lot.fitting(SHOPS,"pie",Vector3(-2.127,1.392,d-.014))
	# Give the existing opal brackets a short throw over the closed bays.
	# The lit lunch room and dispensary already have their own threshold.
	if not lot.opened:
		for s in SIDES:
			var post: bool = lot.title in ["Valley Bank","Sheriff","Mountain Hotel"]
			lot.spill(Vector3(s*(w-.38),2.086,d+(.395 if post else .609)),.726,3.576)
		if lot.title in ["Sheriff","Post Office"]:
			lot.fitting(SHOPS,"cage_light",Vector3(0,2.543,d+.859))
			lot.spill(Vector3(0,2.329,d+.859),.947,2.883)

func _service_lane() -> void:
	# No pipes over receiving, electrical switchgear or meter access. Fall
	# toward the far curb for the grating, aligned with the pavement slabs.
	var staff: bool = lot.title in ["Sheriff","Pharmacy","Valley Bank"]
	lot.fitting(SHOPS,"staff_plate" if staff else "delivery_plate",
		Vector3(w-1.49,.73,-d-.114),Basis(Vector3.UP,PI))
	if lot.title in ["Cove Diner","Hardware","Pharmacy","Mountain Hotel"]:
		var meter_x := 1.763-w if lot.title=="Hardware" else -.719
		lot.fitting(SHOPS,"gas_service",Vector3(meter_x,.964,-d),Basis(Vector3.UP,PI))
		lot.fitting(SHOPS,"curb_drain",_slab(2,1.938))
		lot.conduit("iron",[Vector3(meter_x+.511,.637,-d-.173),
			Vector3(meter_x+.511,-.585,-d-.173)],.026)
	else:
		lot.fitting(SHOPS,"service_bell",Vector3(w-2.744,1.363,-d),Basis(Vector3.UP,PI))
		lot.conduit("iron",[Vector3(w-2.744,1.501,-d-.021),Vector3(w-2.744,1.786,-d-.021),
			Vector3(w-2.267,1.786,-d-.021)],.015)
	var outlet := -1.725 if lot.title in ["Hardware","Mountain Hotel","Cove Diner"] else 1.737
	lot.fitting(SHOPS,"vent",Vector3(-w+1.913,2.831,-d),Basis(Vector3.UP,PI))
	# The caged lamp sits under the existing sloped delivery canopy.
	var canopy := Vector3(w-1.49,2.873,-d-.737)
	lot.box("aged",canopy.x,2.814,canopy.z,.619,.092,.196)
	lot.fitting(SHOPS,"cage_light",canopy-Vector3.UP*.092)
	if staff or lot.title=="Cove Diner":
		lot.spill(canopy-Vector3.UP*.354,.809,3.079)
	var side := -1. if lot.title=="Cove Diner" else 1.
	lot.fitting(SHOPS,"vent",Vector3(side*w,2.781,outlet),Basis(Vector3.UP,side*PI/2))
	if staff or lot.title=="Mountain Hotel":
		lot.fitting(SHOPS,"pipe_switch",Vector3(side*w,1.538,d-1.414),Basis(Vector3.UP,side*PI/2))
		var at := side*(w+.056)
		lot.conduit("zinc",[Vector3(at,1.827,d-1.414),Vector3(at,3.213,d-1.414),
			Vector3(at,3.213,-d+1.08),Vector3(at,1.707,-d+1.08)],.021)
		for j in 5:
			lot.box("iron",at,3.213,-d+1.711+j*1.479,.126,.095,.037)

func _dispensary_front() -> void:
	for s in SIDES:
		lot.fitting(SHOPS,"script_awning",Vector3(s*2.686,2.703,d+.068))
	lot.fitting(SHOPS,"rx_disc",Vector3(w-.497,3.866,d+.097))
	lot.fitting(SHOPS,"hours",Vector3(-1.556,1.425,d-.014))
	lot.fitting(SHOPS,"service_cooler",Vector3(-3.75,4.286,d+.131))
	lot.fitting(SHOPS,"service_cooler",Vector3(w+.131,4.13,.0),Basis(Vector3.UP,PI/2))
	# Pressed bracket under the display shelf, outboard of the entry return.
	for s in SIDES:
		var x: float = 3.451*s
		lot.box("oak",x,.897,d-.186,.86,.046,.287)
		for t in SIDES:
			lot.beam("iron",Vector3(x+t*.321,.597,d-.113),Vector3(x+t*.321,.881,d-.289),.019,.021)
		lot.fitting(SHOPS,"display_pedestal",Vector3(x,.92,d-.187))
		for n in 4:
			lot.fitting(SHOPS,"sundry"+str([4,7,12,11][n] if s<0 else [2,1,1,2][n]),
				Vector3(x+(n-1.5)*.151,1.03,d-.194))

func _roof_deck(h: float) -> void:
	lot.box("tar",0,h-.371,0,2*w-.32,.165,2*d-.31)
	for n in range(1,ceili(w*2.)):
		lot.box("iron",n-w,h-.289,0,.038,.017,2*d-.367)
	lot.box("brick",-w+1,h+.283,-d+1,.761,1.218,.81)
	lot.box("stone",-w+1,h+.92,-d+1,.912,.11,.942)
	for i in 2:
		var p := Vector3(-w+.847+i*.316,h+.966,-d+1)
		lot.tube("oxide",p,p+Vector3.UP*.267,.118)
		lot.tube("tar",p+Vector3.UP*.265,p+Vector3.UP*.269,.099)
	if lot.title in ["Pharmacy","Cove Diner","Sheriff"]:
		for s in SIDES:
			lot.box("iron",2+s*.59,h-.19,-2,.094,.216,1.17)
		lot.box("tin",2,h+.323,-2,1.51,.811,1.078)
		for i in 10:
			lot.box("iron",2,h+.021+i*.069,-1.445,1.384,.042,.069,false,Basis(Vector3.RIGHT,.45))
		lot.box("zinc",2,h+.745,-2,1.56,.086,1.117)
		lot.conduit("iron",[Vector3(2,h+.24,-2.45),Vector3(2,h+.24,-3),Vector3(2,h-.3,-3)],.092)

func _locked(s: int,trim: String,bank: bool) -> void:
	var span := w-1.56
	_face(s*(.8+span*.5),d,0)
	_run(-span*.5,span*.5,0,.787)
	_part("glass",0,1.64,-.072,span,1.709,.037,true)
	_display_trim(span,trim,bank)
	if lot.title in ["Hardware","Mountain Hotel"]:
		for j in 3:
			_part("aged" if j!=2 else "oak",0,1.1+j*.43,.14,span+.179,.172,.036,false,
				Basis(Vector3.BACK,lot.rng.randf_range(-.118,.118)))
	elif lot.title in ["Barber","Post Office"]:
		for k in 16:
			_part("duck",0,1.97-k*.071,-.038,span-.118,.054,.044,false,Basis(Vector3.RIGHT,.378))

func _display_trim(span: float,trim: String,bank: bool) -> void:
	var count := ceili(span/(.784 if bank else 1.32))
	for i in count+1:
		_part(trim,(float(i)/count-.5)*span,1.61,.014,.081,1.808,.17)
	for y in [.804,2.11,2.447]:
		_part(trim,0,y,0,span+.08,.09,.188)
		_part("zinc",0,y+.047,.068,span+.09,.019,.146)
	for j in count*2:
		_part(trim,span*((j+.5)/(count*2)-.5),2.271,.011,.028,.311,.041)
	var casing: String = {"Barber":"bulkhead","Post Office":"base","Sheriff":"plinth",
		"Hardware":"spandrel","Mountain Hotel":"spandrel","Valley Bank":"socle"}[lot.title]
	var panels := ceili(span/1.122)
	for j in panels:
		var x := span*((j+.5)/panels-.5)
		lot.fitting(SHOPS,casing,face*Vector3(x,0,.005),face.basis.scaled_local(Vector3(span/panels,1,1)))

func _lights(lunch: bool) -> void:
	var strip := STORE.fluorescent()
	for i in 11:
		lot.box("tin",0,3.126,i*.952-4.76,2*w-.38,.024,.025)
	for j in 10:
		lot.box("tin",(j-4.5)*.959,3.126,0,.024,.024,2*d-.38)
	for z in [-3.162,-.89,1.128,3.09]:
		for x in ([-3.55,.294] if lunch else [-2.59,.294,2.852]):
			if lunch and x>0. and (z>2. or z< -2.):
				continue
			lot.fitting(DINER,"housing",Vector3(x,3.061,z))
			for side in SIDES:
				if not lot.prop_batches.has(strip):
					lot.prop_batches[strip] = []
				lot.prop_batches[strip].append(Transform3D(Basis.IDENTITY,Vector3(x,3.061,z+side*.058)))
			var spot := SpotLight3D.new()
			spot.position = Vector3(x,2.954,z)
			spot.rotation.x = -PI/2
			spot.spot_range = 5.65
			spot.spot_angle = 72.
			spot.spot_attenuation = .72
			spot.spot_angle_attenuation = .51
			spot.light_color = Color("fff1d4") if lunch else Color("fff9ed")
			spot.light_energy = 1.78 if lunch else 1.63
			spot.light_specular = .17
			spot.shadow_enabled = (x>0. and z<2. and x<1.) or (x>2. and z>0.)
			spot.shadow_opacity = .78
			spot.light_size = .092
			spot.distance_fade_enabled = true
			spot.distance_fade_begin = 25.
			spot.distance_fade_shadow = 21.
			lot.add_child(spot)
		lot.spill(Vector3(.44,2.316,z),.52,5.74)
	lot.spill(Vector3(0,2.13,d-.38),.86,3.54)
	if lunch:
		for z in [-2.6,0.,2.6]:
			lot._pendant(3.5,3.14,z,.97,true)
		for z in [-2.46,-.93,.82]:
			lot._pendant(-1.93,3.14,z,.84,true)

func fixtures() -> void:
	var lunch: bool = lot.title=="Cove Diner"
	lot.fitting(GLAZIER,"lunch_counter" if lunch else "script_counter",Vector3(-2.23,0,-.76))
	lot.solid("wood",Vector3(-2.23,.515,-.76),Vector3(1.052,1.036,4.52))
	lot.fitting(GLAZIER,"point_of_sale",Vector3(-2.23,.06,-.461))
	lot.fitting(GLAZIER,"entry_mat",Vector3(0,.001,d-setback(lot.title)-.498))
	if lunch:
		_lunch_room()
	else:
		_script_wall()
		lot.solid("wood",Vector3(0,1.046,-4.496),Vector3(2.635,2.092,.481))
		lot.fitting(SHOPS,"fill_shelf",Vector3(-2.239,1.045,-2.42),Basis(Vector3.UP,PI/2))
		lot.fitting(SHOPS,"drop_tray",Vector3(-2.338,1.045,-.907),Basis(Vector3.UP,PI/2))
		lot.fitting(SHOPS,"counter_pickup",Vector3(-1.859,1.045,-1.219),Basis(Vector3.UP,1.231))
		for n in 3:
			lot.fitting(SHOPS,"paper_bag",Vector3(-2.375+.159*n,1.045,-1.847+.069*n),
				Basis(Vector3.UP,.966+.315*n))
		lot.fitting(DINER,"wall_clock",Vector3(-4.81,2.146,.254),Basis(Vector3.UP,PI/2))
		for i in 3:
			var z := (i-1)*2.4
			lot.prop("store_shelf",w-.79,0,z,-PI/2)
			_stock(z,i)

func _script_wall() -> void:
	# Hand-outs and bulk cartons on the actual board tops. The upper run
	# stays clear of the sign and no parcels bridge the cupboard shelves.
	lot.fitting(SHOPS,"pill_drawers",Vector3(0,0,-4.496))
	for row in 3:
		var y := 1.189+row*.301
		for n in [0,1,2]:
			if n+row<3:
				lot.fitting(SHOPS,"supply_carton",Vector3(-1.063+n*.329,y,-4.456))
		for k in 10:
			if (k+row*6)%7==4:
				continue
			var item := "paper_bag" if row==0 and k%2==0 else "sundry"+str([14,5,13][(k/4+row)%3])
			if row==0 and k%2:
				continue
			lot.fitting(SHOPS,item,Vector3(.01+k*.122,y,-4.392+.027*sin(k)),Basis(Vector3.UP,.095*sin(k*4)))
	var across := Basis(Vector3.UP,PI/2)
	lot.fitting(SHOPS,"work_station",Vector3(-4.8,0,-1.18),across)
	lot.solid("wood",Vector3(-4.594,.445,-1.18),Vector3(.394,.89,2.633))
	lot.fitting(SHOPS,"drop_tray",Vector3(-4.592,.896,-.238),across)
	lot.fitting(SHOPS,"supply_carton",Vector3(-4.594,.896,-1.434),across)
	for i in 4:
		lot.fitting(SHOPS,"paper_bag",Vector3(-4.586,.896,-1.094+i*.173),
			Basis(Vector3.UP,1.522+.072*sin(i)))
	# The lid is recessed 25 mm below the corner stiles on the 1.22 m crate.
	var lid := Transform3D(Basis(Vector3.UP,.14),Vector3(2.4,1.175,2.7))
	for n in 3:
		var x := -.361+n*.337
		lot.fitting(SHOPS,"supply_carton",lid*Vector3(x,0,.237),lid.basis)
		lot.fitting(SHOPS,"sundry"+str([9,1,2][n]),lid*Vector3(x,0,-.139),Basis(Vector3.UP,-1.11-.42*n))

func _lunch_room() -> void:
	# The register, coffee and pass fit the original 4.64 m run. Keep
	# the serving side and the aisle to the receiving door unobstructed.
	lot.box("aged",-5.158,1.063,.456,.225,2.057,2.435)
	lot.fitting(GLAZIER,"kitchen_rack",Vector3(-5.082,1.767,2.832),Basis(Vector3.UP,PI/2))
	lot.fitting(GLAZIER,"break_room",Vector3(-2.105,1.045,-2.583),Basis(Vector3.UP,PI/2))
	lot.fitting(DINER,"dish_drain",Vector3(-4.725,.904,.787),Basis(Vector3.UP,PI/2))
	lot.fitting(DINER,"cook_pot",Vector3(-4.39,.938,-2.177))
	lot.fitting(DINER,"pass",Vector3(-2.23,1.045,-1.008))
	lot.fitting(DINER,"counter_stock",Vector3(-2.041,1.045,-1.562))
	lot.fitting(DINER,"napkins",Vector3(-1.789,1.045,.553))
	lot.fitting(DINER,"cruet",Vector3(-1.929,1.045,-1.127))
	lot.fitting(DINER,"cruet",Vector3(-1.865,1.045,-2.035))
	lot.fitting(DINER,"menu_board",Vector3(-1.597,1.973,-4.815))
	lot.fitting(DINER,"wall_clock",Vector3(-3.309,2.329,-4.815))
	lot.fitting(DINER,"hills",Vector3(1.487,2.318,-4.815))
	for s in SIDES:
		lot.fitting(DINER,"home" if s<0 else "away",Vector3(1.487+s*1.499,2.26,-4.815))
	for z in [-2.474,-1.601,-.728,.145,1.018]:
		lot.fitting(DINER,"stool",Vector3(-1.164,0,z))
		lot.solid("metal",Vector3(-1.164,.395,z),Vector3(.359,.79,.359))
	for j in 3:
		var z := (j-1)*2.6
		lot.prop("diner_booth",3.5,0,z)
		lot.fitting(DINER,"shade",Vector3(5.143,2.667,z),Basis(Vector3.UP,-PI/2))
		lot.fitting(DINER,"cruet",Vector3(3.997,.757,z-.11),Basis(Vector3.UP,.06*(j-1)))
		lot.fitting(DINER,"napkins",Vector3(4.,.757,z+.151))
		lot.fitting(DINER,["clean_setting","last_check","closed_menu"][j],Vector3(3.5,.757,z))
	# Two movable two-tops, pulled to different angles, leave 1.9 m from
	# the counter stools and at least a metre to the window booths.
	for s in SIDES:
		var p := Vector3(1.322,0.,s*1.683)
		lot.fitting(DINER,"two_top",p)
		lot.solid("metal",p+Vector3.UP*.378,Vector3(.757,.757,.757))
		lot.fitting(DINER,"napkins",p+Vector3(.258,.757,.023))
		lot.fitting(DINER,"closed_menu" if s>0 else "cruet",p+Vector3(-.099,.757,.014),Basis(Vector3.UP,.43*s))
		for end in SIDES:
			var axis := Basis(Vector3.UP,(PI if end>0 else 0.)+.083*s+.119*end)
			var stool := p+Vector3(.047*s,0,end*(.523+.057*s))
			lot.fitting(DINER,"cafe_chair",stool,axis)
			lot.solid("metal",stool+Vector3.UP*.41,Vector3(.434,.82,.438),axis)

# Facing widths in metres. Two 1.13 m bays flank the original upright.
# Wide cotton cartons and pump heads have different centres than tape or floss.
const STOCK_WIDTH := [.13,.115,.142,.105,.096,.084,.074,.104,.082,.133,.074,.114,.114,.098,.074,.074]
const DEPARTMENTS := [
	[[9,1,0,2],[2,0,0,9],[1,1,0,0],[9,2,0,1]],
	[[13,11,5,2],[4,12,7,4],[11,5,12,13],[8,6,15,6]],
	[[14,3,8,10],[3,15,10,5],[14,8,6,15],[7,10,14,3]]]

func _stock(z: float,section: int) -> void:
	var stock := RandomNumberGenerator.new()
	stock.seed = lot.title.hash()+section
	lot.fitting(SHOPS,"department"+str(section),Vector3(w-.18,2.067,z),Basis(Vector3.UP,-PI/2))
	for row in 4:
		var front := w-.79-(.435-row*.09)
		for bay in 4:
			var product: int = DEPARTMENTS[section][row][bay]
			var count := floori(.558/(STOCK_WIDTH[product]+.012))
			var run := stock.randi_range(1,3)
			var end := stock.randi_range(maxi(1,count-3),count)
			if section==0 and row==1 and bay==2:
				continue
			for column in end:
				if stock.randf()<.129:
					continue
				var size := stock.randf_range(.951,1.044)
				var lane := (bay-1.5)*.567+(column+.5-.5*count)*.552/count
				for copy in stock.randi_range(1,run):
					var p := Vector3(front+.106+copy*.112+stock.randf_range(-.005,.009),
						.371+row*.302,z+lane+stock.randf_range(-.002,.002))
					var a := Basis(Vector3.UP,-PI/2+stock.randf_range(-.074,.074))
					lot.fitting(SHOPS,"sundry"+str(product),p,a.scaled_local(Vector3(1,size,1)))
