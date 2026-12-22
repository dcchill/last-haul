extends "res://scripts/world/terrain/cove_frontage.gd"
## Main Street, revision 2. The building survey is authoritative for position,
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
	street(h)
	# A sign belongs to its transom. The arch of the bank stays visible.
	var rise := 3.161 if not bank else 3.129
	var sign_z := 2.22 if hotel else 2.175 if bank else .069
	lot.fitting(GLAZIER,"fascia"+str(plan[6]),Vector3(0,rise,d+sign_z),
		Basis.from_scale(Vector3(.643 if bank else (w-.55)/4.,.88 if bank else 1.,1.)))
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
	lot._identity(trim)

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
	lot.fitting(GLAZIER,"chair_rail1",face*Vector3(0,0,.005),face.basis.scaled_local(Vector3(span,1,1)))

func _lights(lunch: bool) -> void:
	var strip := STORE.fluorescent()
	for i in 11:
		lot.box("tin",0,3.126,i*.952-4.76,2*w-.38,.024,.025)
	for j in 10:
		lot.box("tin",(j-4.5)*.959,3.126,0,.024,.024,2*d-.38)
	for z in [-3.162,-.89,1.128,3.09]:
		for x in [-2.59,.294,2.852]:
			if lunch and x>2.:
				continue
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

func fixtures() -> void:
	var lunch: bool = lot.title=="Cove Diner"
	lot.fitting(GLAZIER,"lunch_counter" if lunch else "script_counter",Vector3(-2.23,0,-.76))
	lot.solid("wood",Vector3(-2.23,.515,-.76),Vector3(1.052,1.036,4.52))
	lot.fitting(GLAZIER,"point_of_sale",Vector3(-2.23,.06,-.461))
	lot.fitting(GLAZIER,"entry_mat",Vector3(0,.001,d-setback(lot.title)-.498))
	if lunch:
		lot.fitting(GLAZIER,"kitchen_rack",Vector3(-5.082,1.767,2.832),Basis(Vector3.UP,PI/2))
		lot.fitting(GLAZIER,"break_room",Vector3(-2.105,1.045,-2.583),Basis(Vector3.UP,PI/2))
		for j in 3:
			var z := (j-1)*2.6
			lot.prop("diner_booth",3.5,0,z)
			lot.fitting(GLAZIER,"table_set",Vector3(3.981,.757,z))
			if j!=1:
				lot.fitting(GLAZIER,"breakfast",Vector3(3.455,.757,z),Basis(Vector3.UP,.06*j))
			if j!=0:
				lot.fitting(GLAZIER,"ticket",Vector3(3.139,.758,z+.129),Basis(Vector3.UP,-.28))
		for z in [-2.31,-1.284,-.244,.816]:
			lot.furniture("bar_chair_round_01",Vector3(-1.164,0,z),1.,.31*z)
		lot.fitting(GLAZIER,"table_set",Vector3(-1.921,1.045,-1.13))
	else:
		lot.fitting(GLAZIER,"cupboard",Vector3(0,0,-4.496))
		lot.solid("wood",Vector3(0,1.046,-4.496),Vector3(2.635,2.092,.481))
		for i in 3:
			var z := (i-1)*2.4
			lot.prop("store_shelf",w-.79,0,z,-PI/2)
			_stock(z,i)

func _stock(z: float,section: int) -> void:
	var stock := RandomNumberGenerator.new()
	stock.seed = lot.title.hash()+section
	for row in 4:
		var front := w-.79-(.435-row*.09)
		for column in 16:
			var product := stock.randi_range(0,7) if column%4==0 else (section+row+column/4)%8
			var bottle := (column/4+section+row)%2==0
			var size := stock.randf_range(.89,1.28)
			for copy in stock.randi_range(0,3):
				if stock.randf()<.174:
					continue
				var id := "jar"+str(product%3) if bottle else "remedy"+str(product)
				var p := Vector3(front+.085+copy*.104,.371+row*.302,
					z+(column-7.5)*.142+stock.randf_range(-.004,.004))
				lot.fitting(GLAZIER,id,p,Basis(Vector3.UP,-PI/2+stock.randf_range(-.063,.063)).scaled_local(Vector3(1,size,1)))
