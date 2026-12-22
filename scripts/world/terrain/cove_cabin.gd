extends MeshKit
## Winterized cabins and cottages. Distances are in metres from the finished
## floor. The sheltered fuel rack and the hearth share the rear wall.
var lot
var w: float
var d: float
var ridge: bool
var garden: bool
var potter: bool
var random := RandomNumberGenerator.new()

func _init(site) -> void:
	lot = site
	w = site.w
	d = site.d
	ridge = site.title=="Ridge Cabin"
	garden = site.title=="Orchard Cottage"
	potter = site.title=="Potter House"
	random.seed = site.title.hash()

# Append bevels to the same triplanar PBR and distance batches as the shell.
# Keep exterior solids and near-only utensils in separate batches.
func _submit() -> void:
	for key: String in _surfaces:
		var surface: Dictionary = _surfaces[key]
		var mesh := SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in surface.v.size():
			var n: Vector3 = surface.n[i]
			var across := n.cross(Vector3.UP if absf(n.y)<.95 else Vector3.RIGHT).normalized()
			mesh.set_normal(n)
			mesh.set_tangent(Plane(across,1.))
			mesh.set_uv(Vector2.ZERO)
			mesh.add_vertex(surface.v[i])
		mesh.index()
		lot.emit(key,mesh.commit(),Vector3.ZERO,Vector3.ONE,Basis.IDENTITY)
	_surfaces.clear()

func exterior(h: float, pitch: float, across: bool, paint: String) -> void:
	# Maintain an open walk from the forest. The old shrub grew through the ramp.
	var at: Vector3 = lot.transform*Vector3(0,0,d+1.56)
	var end: Vector3 = lot.transform*Vector3(0,0,d+6.42)
	lot.terrain.wear_lane(Vector2(at.x,at.z),Vector2(end.x,end.z),.83)
	lot.terrain.reserve_plot(Rect2(lot.position.x-w-.88,lot.position.z-d-.48,2*w+1.76,2*d+.96))
	# Preserve the front approach, bed sightline and below-window service space.
	var rear: Vector3 = lot.transform*Vector3(-w+.03,0,-d-1.19)
	var far_end: Vector3 = lot.transform*Vector3(-.84,0,-d)
	lot.terrain.reserve_plot(Rect2(Vector2(rear.x,rear.z),Vector2.ZERO).expand(Vector2(far_end.x,far_end.z)))
	for side: int in [-1,1]:
		for j in 14:
			var p := Vector3(side*(w+random.randf_range(.18,1.9)),0,-d-random.randf_range(.14,2.67))
			if j<6:
				p = Vector3(side*random.randf_range(1.65,2.74),0,d+random.randf_range(2.18,4.4))
			p = lot.transform*p
			lot.terrain.add_regrowth(Vector2(p.x,p.z),[1,1,0,2,5][j%5],random.randf_range(.51,1.08),random.randf()*TAU)
	_gable_cladding(h,pitch,across,paint)
	_chimney(h,pitch,across)
	_porch()
	_fuel_rack()
	_submit()
	lot.near = true
	if not garden:
		_cordwood()
	_submit()
	lot.near = false

# Each course is cut at the rake, carrying the existing 184 mm lap up to
# the ridge. A shadowed louvre is set into a framed attic vent.
func _gable_cladding(h: float,pitch: float,across: bool,paint: String) -> void:
	var frame := Basis(Vector3.UP,PI/2 if across else 0.)
	var stock := paint if lot.published_cabin() else "lap_"+paint
	var length := w if across else d
	var peak := h+(d if across else w)*pitch
	for side: int in [-1,1]:
		push(Transform3D(frame*Basis(Vector3.UP,PI if side<0 else 0.),frame*Vector3(0,0,side*length)))
		var y := h
		while y<peak-.05:
			var next := minf(peak-.02,(floorf((y+.001)/.184)+1.)*.184)
			var start_span := (peak-y)/pitch
			var end_span := (peak-next)/pitch
			var a := Vector3(-start_span,y,.035)
			var b := Vector3(start_span,y,.035)
			var c := Vector3(end_span,next,.021)
			var e := Vector3(-end_span,next,.021)
			quad(stock,a,b,c,e,Vector3.BACK)
			quad(stock,a,b,b-Vector3.BACK*.035,a-Vector3.BACK*.035,Vector3.DOWN)
			y = next
		var middle := h+(peak-h)*.4
		box("tar",Vector3(0,middle,.043),Vector3(.59,.421,.022))
		for s: int in [-1,1]:
			box("aged",Vector3(.33*s,middle,.07),Vector3(.069,.45,.095),.003)
			box("aged",Vector3(0,middle+.231*s,.081),Vector3(.781,.063,.119),.003)
		box("zinc",Vector3(0,middle+.27,.103),Vector3(.816,.016,.177),.002,Vector3(8,0,0))
		pop()

func _chimney(h: float,pitch: float,across: bool) -> void:
	var x := -w+.91
	var z := -d+.66
	var top := h+(d if across else w)*pitch+.19
	# Leave the open firebox below the tapered smoke chamber.
	lot.box("umber",x,(top+1.73)*.5,z,.795,top-1.73,.72,true)
	var roof := h+(.66 if across else .91)*pitch
	var slope := atan(pitch)
	var strip := Basis(Vector3.RIGHT,-slope) if across else Basis(Vector3.BACK,slope)
	lot.box("zinc",x,roof+.156,z,1.17,.023,1.03,false,strip)
	lot.box("iron",x,roof+.292,z,.865,.548,.786)
	lot.box("zinc",x,roof+.57,z,.921,.053,.836)
	box("brick",Vector3(x,top-.112,z),Vector3(.88,.114,.805),.012)
	box("stone",Vector3(x,top+.056,z),Vector3(1.01,.112,.92),.019)
	box("brick",Vector3(x,top+.186,z),Vector3(.463,.15,.409),.008)
	box("iron",Vector3(x,top+.26,z),Vector3(.388,.024,.356))
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			box("iron",Vector3(x+.219*s,top+.342,z+.185*t),Vector3(.027,.26,.027))
		box("slate",Vector3(x+.155*s,top+.49,z),Vector3(.332,.031,.58),.004,Vector3(0,0,-s*14))

func _porch() -> void:
	var half := w-.41
	var width := half*2.
	# Guard the leading fascia at the same interval as the carrying joists.
	for j in 11:
		var x := (j-5)*(width-.15)/10.
		lot.box("tar",x,-.144,d+.77,.083,.164,1.221)
	lot.solid("wood",Vector3(0,-.11,d+.78),Vector3(width,.21,1.56))
	for i in 10:
		box("aged" if i!=2 else "oak",Vector3(0,-.033,d+.078+i*.156),Vector3(width,.056,.15),.004)
	box("tar",Vector3(0,-.147,d+1.455),Vector3(width,.174,.181))
	box("tar",Vector3(0,-.147,d+.101),Vector3(width,.174,.181))
	var run := width+.34
	var panels := ceili(run/.65)
	var grade := .157
	var slope := Basis(Vector3.RIGHT,grade)
	box("tar",Vector3(0,2.76,d+.083),Vector3(width,.195,.135))
	box("aged",Vector3(0,2.385,d+1.44),Vector3(width,.171,.161),.006)
	for j in panels+1:
		var x := (float(j)/panels-.5)*run
		lot.box("aged",x,2.59,d+.87,.063,.124,1.74,false,slope)
		lot.box("iron",x,2.751,d+.87,.021,.039,1.78,false,slope)
	lot.box("tar",0,2.687,d+.87,run,.077,1.76,false,slope)
	lot.box("tin",0,2.736,d+.87,run,.028,1.78,false,slope)
	lot.box("zinc",0,2.887,d+.04,run,.183,.085)
	box("aged",Vector3(0,2.52,d+1.744),Vector3(run,.176,.067),.006)
	for side: int in [-1,1]:
		for x: float in [1.21*side,(half-.18)*side]:
			var floor_y: float = lot.land(x,d+1.44)
			var foot := minf(floor_y-.15,-.387)
			box("basalt",Vector3(x,(foot-.22)*.5,d+1.44),Vector3(.31,-.22-foot,.314),.021)
			box("aged",Vector3(x,1.147,d+1.44),Vector3(.149,2.306,.15),.005)
			lot.solid("wood",Vector3(x,1.145,d+1.44),Vector3(.155,2.31,.155))
			lot.fitting("sitework","shoe",Vector3(x,0,d+1.44))
			lot.beam("aged",Vector3(x,1.937,d+1.44),Vector3(x,2.646,d+.83),.107,.111)
			cyl("iron",Vector3(x,2.39,d+1.531),.029,.027,8,Vector3.BACK)
		var length := half-1.54
		var middle := side*(half+1.03)*.5
		lot.solid("wood",Vector3(middle,.481,d+1.44),Vector3(length,.921,.09))
		box("oak",Vector3(middle,.911,d+1.44),Vector3(length,.071,.13),.009)
		box("tar",Vector3(middle,.114,d+1.44),Vector3(length,.068,.078),.005)
		var count := ceili(length/.154)
		for i in count:
			box("aged",Vector3(middle+length*((i+.5)/count-.5),.511,d+1.44),Vector3(.045,.726,.046),.003)

func _fuel_rack() -> void:
	var x := -w+1.25
	var y: float = maxf(lot.land(x-.9,-d-1.),lot.land(x+.9,-d-1.))+.28
	var slope := Basis(Vector3.RIGHT,-.243)
	lot.box("tar",x,2.136,-d-.66,2.37,.094,1.3,false,slope)
	lot.box("tin",x,2.207,-d-.66,2.41,.051,1.35,false,slope)
	lot.box("zinc",x,2.403,-d-.053,2.43,.156,.093)
	lot.box("aged",x,2.135,-d-.102,2.241,.179,.119)
	lot.box("aged",x,1.896,-d-1.017,2.16,.155,.116)
	for j in 5:
		lot.box("aged",x+(j-2)*.516,2.039,-d-.65,.078,.119,1.26,false,slope)
	for side: int in [-1,1]:
		var px := x+side*.993
		var ground: float = lot.land(px,-d-1.017)
		lot.box("basalt",px,ground+.015,-d-1.017,.24,.239,.28,true)
		lot.box("aged",px,(ground+1.949)/2.,-d-1.017,.122,1.69-ground,.128,true)
		lot.beam("tar",Vector3(px,1.43,-d-1.017),Vector3(px,2.086,-d-.31),.108,.083)
		lot.box("tar",x,y-.072,-d-.581+.271*side,1.896,.144,.114)
		for j in 3:
			lot.box("aged",px,y+.194+j*.43,-d-.522,.058,.106,.91)
	lot.solid("wood",Vector3(x,y+.377,-d-.59),Vector3(1.83,1.07,.775))
	# The open slats and floor bear on the side posts and rear ledger.
	for s: int in [-1,1]:
		lot.box("tar",x+s*.991,y-.072,-d-.55,.127,.149,.959)
		lot.box("aged",x+s*.991,y+.562,-d-.097,.12,1.36,.117)
	if garden:
		for j in 5:
			box("aged",Vector3(x,y+.789,-d-.55+(j-2)*.164),Vector3(1.91,.053,.159),.004)
			box("oak",Vector3(x,y+.024,-d-.55+(j-2)*.151),Vector3(1.91,.048,.146),.003)
		for j in 3:
			box("tar",Vector3(x+(j-1)*.89,y+.708,-d-.545),Vector3(.078,.109,.793))
		lot.prop("+seedling_tray",x-.474,y+.8155,-d-.735,.137,false)
		lot.prop("+nursery_pot_stack",x+.398,y+.816,-d-.473,-.206,false)
		lot.prop("+broken_produce_crate",x+.412,y+.048,-d-.54,.153,false)
		lot.prop("+folded_burlap_sack",x-.419,y+.048,-d-.664,.1,false)

func _cordwood() -> void:
	var x := -w+1.25
	var base: float = maxf(lot.land(x-.9,-d-1.),lot.land(x+.9,-d-1.))+.28
	# The bark's axis runs along the log. On the crosscut face, use the
	# valley mill's end-grain study with a different rotation and ring spacing.
	var cuts := SurfaceTool.new()
	cuts.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 8:
		for i in (11-row%2):
			var p := Vector3(x+(i-5+.5*(row%2))*.164,base+.081+row*.141,-d-.577)
			var final_row := (5 if potter else 7) - int(i>5) - int(i>8) - int(not ridge and i<4)*3
			if row>final_row:
				continue
			var offset := Vector3.BACK*random.randf_range(.307,.404)
			var twist := random.randf()*TAU
			tube("bark",p-offset,p+offset,.082,.081,16,true,twist)
			var spread := random.randf_range(.28,.48)
			for k in 16:
				for j: int in [-1,k,k+1]:
					var pt := Vector2.ZERO if j==-1 else Vector2.from_angle((j+.5)*TAU/16.+twist)
					cuts.set_normal(Vector3.FORWARD)
					cuts.set_uv(Vector2(.47,.51)+spread*pt.rotated(twist))
					cuts.add_vertex(p-offset+Vector3(pt.x*.071,pt.y*.071,-.003))
	cuts.generate_tangents()
	cuts.index()
	lot.materials["endgrain"] = lot.fittings("valley_props").finish("endgrain")
	lot.emit("endgrain",cuts.commit(),Vector3.ZERO,Vector3.ONE,Basis.IDENTITY)

func interior() -> void:
	_hearth()
	_wash_station()
	if not garden and not potter:
		_bunk()
	if lot.published_cabin():
		_daylight()
	_submit()

func _daylight() -> void:
	# Short diffuse throws start inside actual openings. Use the same clock
	# as the sky. Keep this local to the meadow pilot with its deep canopy.
	for aperture in [
			[Vector3(-w+.267,1.67,d*.21),Vector3(1,-.09,-.38)],
			[Vector3(w-.267,1.66,-d*.51),Vector3(-1,-.18,.16)],
			[Vector3(0,1.74,-d+.376),Vector3(0,-.16,1)],
			[Vector3(-.27,1.47,d-.21),Vector3(-.47,.05,-1)]]:
		var light := SpotLight3D.new()
		light.position = aperture[0]
		light.basis = Basis.looking_at(aperture[1])
		light.spot_angle = 76.
		light.spot_angle_attenuation = .62
		light.spot_attenuation = .58
		light.spot_range = 4.68
		light.light_color = Color("dfecf5")
		light.light_energy = 0.
		light.light_specular = .035
		light.distance_fade_enabled = true
		light.distance_fade_begin = 24.
		light.distance_fade_length = 11.
		lot.add_child(light)
		lot.window_spill.append(light)

func _hearth() -> void:
	var x := -w+.91
	var z := -d+.65
	push_at(Vector3(x,0,z))
	# Deep soot-lined firebox, lintel, corbelled shoulders and raised flagstones.
	lot.solid("concrete",Vector3(x,.712,z),Vector3(1.46,1.424,.974))
	box("umber",Vector3(0,.662,-.304),Vector3(1.46,1.324,.262))
	box("iron",Vector3(0,.541,-.161),Vector3(1.02,.851,.033))
	for side: int in [-1,1]:
		box("umber",Vector3(side*.595,.543,.148),Vector3(.27,1.086,.679),.005)
		box("basalt",Vector3(side*.449,.517,.144),Vector3(.039,.88,.615))
		box("iron",Vector3(side*.273,.182,.207),Vector3(.032,.051,.51),.006)
		for dr: float in [.015,.404]:
			box("iron",Vector3(side*.273,.135,dr),Vector3(.041,.127,.04),.004)
		tube("iron",Vector3(side*.273,.154,.443),Vector3(side*.273,.364,.443),.021,.018,16)
		sphere("iron",Vector3(side*.273,.378,.443),Vector3.ONE*.032,2)
		for j in 10:
			box("brick",Vector3(side*.593,.145+j*.094,.513),Vector3(.279,.089,.083),.005)
	box("iron",Vector3(0,1.013,.219),Vector3(1.288,.066,.719),.006)
	box("umber",Vector3(0,1.167,.038),Vector3(1.456,.253,.897),.005)
	for j in 9:
		box("brick",Vector3((j-4)*.121,1.16,.514),Vector3(.115,.228,.079),.006)
	box("oak",Vector3(0,1.358,.104),Vector3(1.66,.129,1.136),.011)
	box("tar",Vector3(0,1.294,.565),Vector3(1.561,.071,.099),.008)
	for side: int in [-1,1]:
		box("aged",Vector3(.634*side,1.175,.562),Vector3(.118,.213,.147),.01)
	push_at(Vector3(0,0,.01))
	extrude("umber",PackedVector2Array([Vector2(-.69,1.421),Vector2(.69,1.421),Vector2(.39,1.761),Vector2(-.39,1.761)]),.761)
	pop()
	for i in 3:
		box("basalt",Vector3((i-1)*.544,.052,.226),Vector3(.539,.104,1.287),.011)
	# Charred rounds nest in the grate. Three lengths and broken end grain.
	for i in 3:
		var a := Vector3(-.341,.296+.142*int(i==2),.106+i*.176 if i<2 else .194)
		var b := a+Vector3(.692-.013*i,0,.037-.028*i)
		tube("tar" if i<2 else "bark",a,b,.089,.084,14)
		tube("aged",b,b+Vector3.RIGHT*.004,.072,.071,14)
	for i in 4:
		box("iron",Vector3(0,.215+i*.047,.478),Vector3(.947,.012,.013),.003)
	pop()
	if ridge or lot.published_cabin():
		lot.prop("+portable_radio",x+.517,1.4225,z+.517,-.14,false)
	elif not potter:
		lot.prop("+chipped_ceramic_mug",x+.55,1.4225,z+.523,-.43,false)

# Counter surrounds a recessed stainless tub. The front half is left open
# for access to the drain and the shelf on the dry side.
func _wash_station() -> void:
	var z := -d+.554
	lot.solid("wood",Vector3(0,.452,z),Vector3(1.969,.904,.634))
	push_at(Vector3(0,0,z))
	for x: float in [-.942,-.037,.946]:
		for s: int in [-1,1]:
			box("aged",Vector3(x,.432,s*.265),Vector3(.071,.864,.072),.004)
	box("sage",Vector3(0,.447,-.287),Vector3(1.84,.821,.05),.004)
	box("tar",Vector3(0,.084,0),Vector3(1.862,.061,.494),.004)
	for s: int in [-1,1]:
		box("sage",Vector3(s*.949,.45,0),Vector3(.041,.792,.47),.004)
	# Cut a through hole in the left worktop. Front and back rails are
	# continuous, the bowl below the lip can be seen from a standing pose.
	box("oak",Vector3(.451,.883,0),Vector3(1.134,.054,.673),.006)
	box("oak",Vector3(-.895,.883,0),Vector3(.246,.054,.673),.006)
	box("oak",Vector3(-.444,.883,-.247),Vector3(.656,.054,.179),.004)
	box("oak",Vector3(-.444,.883,.28),Vector3(.656,.054,.113),.004)
	box("sage",Vector3(0,.818,.267),Vector3(1.843,.077,.068),.005)
	box("oak",Vector3(.446,.451,.002),Vector3(.911,.046,.558),.004)
	for x: float in [.196,.579]:
		box("slate",Vector3(x,.15,.092),Vector3(.276,.071,.294),.007)
		box("farm_tin",Vector3(x,.193,.092),Vector3(.282,.028,.304),.008)
	# Pressed rim, recessed well, drain strainer and bent waste line.
	var basin := Vector3(-.444,.91,.031)
	push_at(basin)
	box("farm_tin",Vector3(0,-.214,0),Vector3(.614,.022,.361),.01)
	for s: int in [-1,1]:
		box("farm_tin",Vector3(s*.311,-.105,0),Vector3(.014,.224,.382),.004,Vector3(0,0,-s*5))
		box("farm_tin",Vector3(0,-.105,s*.181),Vector3(.61,.224,.014),.004,Vector3(s*5,0,0))
		box("zinc",Vector3(s*.328,.004,0),Vector3(.038,.019,.406),.006)
		box("zinc",Vector3(0,.004,s*.192),Vector3(.633,.019,.03),.006)
	cyl("iron",Vector3(0,-.202,0),.041,.008,28)
	cyl("farm_tin",Vector3(0,-.196,0),.03,.008,28)
	for i in 8:
		cyl("iron",Vector3(.022*cos(i*PI/4),-.191,.022*sin(i*PI/4)),.0035,.003,8)
	pop()
	lot.conduit("zinc",[Vector3(-.444,.69,z+.031),Vector3(-.444,.382,z+.031),Vector3(-.444,.382,z-.129),
			Vector3(-.444,.504,z-.129),Vector3(-.444,.504,z-.39)],.026)
	for y: float in [.631,.436]:
		cyl("iron",Vector3(-.444,y,.031),.039,.038,8)
	# Two taps and a gooseneck with a rolled aerator.
	for x: float in [-.632,-.444,-.256]:
		cyl("farm_tin",Vector3(x,.92,-.248),.039,.022,24)
		cyl("zinc",Vector3(x,.952,-.248),.024,.061,24)
		if x!=-.444:
			box("enamel",Vector3(x,.994,-.248),Vector3(.093,.022,.024),.007)
			box("enamel",Vector3(x,.994,-.248),Vector3(.024,.022,.093),.007)
			cyl("oxide" if x<-.444 else "slate",Vector3(x,1.006,-.248),.01,.005,20)
	lot.conduit("farm_tin",[Vector3(-.444,.978,z-.248),Vector3(-.444,1.249,z-.248),
			Vector3(-.444,1.249,z+.006),Vector3(-.444,1.168,z+.006)],.014)
	cyl("iron",Vector3(-.444,1.154,.006),.02,.031,22)
	box("sage",Vector3(.443,.795,.292),Vector3(.899,.112,.058),.006)
	lot.conduit("iron",[Vector3(.364,.79,z+.314),Vector3(.364,.79,z+.358),
			Vector3(.524,.79,z+.358),Vector3(.524,.79,z+.314)],.009)
	# Enamel cooking pot, rolled rim, lid and bail. Standing crock on the shelf.
	if not garden and not potter:
		_pot(Vector3(.364,.91,.084),.133,"green" if ridge else "oxide")
	_pot(Vector3(.227,.474,-.026),.096,"enamel")
	_pot(Vector3(.591,.474,.057),.111,"slate")
	pop()
	lot.prop("+wash_bottle",-.922,.91,z-.205,.53,false)
	if garden:
		lot.prop("+seedling_tray",.317,.91,z+.063,.117,false)
		lot.prop("+wash_bottle",.754,.91,z-.105,-.81,false)
	elif potter:
		lot.prop("+nursery_pot_stack",.333,.911,z-.048,.132,false)
		lot.prop("+chipped_ceramic_mug",.813,.91,z+.126,-.52,false)
	elif lot.published_cabin():
		lot.prop("+coffee_maker",.747,.91,z-.092,-.14,false)
		lot.prop("+chipped_ceramic_mug",.693,.91,z+.184,.81,false)
	elif ridge:
		lot.prop("+crushed_food_tin",.719,.91,z+.173,.14,false)
		lot.prop("+camp_lantern",.841,.91,z-.155,0,false)
	else:
		lot.prop("+chipped_ceramic_mug",.746,.91,z+.181,1.11,false)
		lot.prop("+crushed_food_tin",.67,.91,z-.116,1.34,false)
	lot._pendant(-.31,2.809,z+.39,.461,true)
	_curtain()
	# Dish towels are looped through a separate rail to the right of the sink.
	lot.conduit("zinc",[Vector3(.938,1.33,z-.382),Vector3(.938,1.33,z-.238),
			Vector3(1.412,1.33,z-.238),Vector3(1.412,1.33,z-.382)],.012)
	_fabric(Vector3(1.173,1.346,z-.218),.264,.451,.009,false)

func _curtain() -> void:
	var z := -d+.344
	tube("iron",Vector3(-1.136,2.405,z),Vector3(1.136,2.405,z),.013,.013,16)
	for side: int in [-1,1]:
		tube("iron",Vector3(side*1.048,2.405,z),Vector3(side*1.048,2.405,z-.171),.018,.018,16)
		sphere("oak",Vector3(side*1.146,2.405,z),Vector3.ONE*.033,2)
		var width := .247 if side>0 else .311
		var x := .857*side
		for i in 6:
			var ring := TorusMesh.new()
			ring.outer_radius = .033
			ring.inner_radius = .026
			ring.rings = 18
			ring.ring_segments = 6
			lot.emit("zinc",ring,Vector3(x+(i-2.5)*width*.192,2.405,z),Vector3.ONE,Basis(Vector3.BACK,PI/2))
		_fabric(Vector3(x,2.382,z),width,1.215,.032,true)

# Folded cloth, with a wider hem and visible selvage. Construct the reverse
# for window views too, leaving both material and culling defaults alone.
func _fabric(p: Vector3,width: float,drop: float,depth: float,flared: bool) -> void:
	var prev: Array[Vector3] = []
	var scale_x := random.randf_range(.93,1.06)
	for k: float in [0.,.018,.24,.5,.74,.929,.951,.982,1.]:
		var row: Array[Vector3] = []
		var paint := "duck" if ridge or garden else "linen"
		if k==.951 or k==1.:
			paint = "green" if garden else "stripe" if ridge else "slate"
		for j in 36:
			var t := j/35.
			var wave := t*TAU*5*scale_x + k*.55*cos(t*9.+p.x)
			var x := (t-.5)*width*(1.+(.33 if flared else .03)*k)
			var y := -drop*k+.013*k*k*sin(wave+1.)
			var z := cos(wave)*depth*(.72+sin(k*PI*.6)*.34)
			row.append(p+Vector3(x,y,z))
			if j and k>0.:
				var n: Vector3 = (row[j]-prev[j]).cross(row[j]-row[j-1])
				quad(paint,prev[j-1],row[j-1],row[j],prev[j],n)
				quad(paint,prev[j-1],row[j-1],row[j],prev[j],-n)
		prev = row

func _pot(p: Vector3,r: float,key: String) -> void:
	push_at(p)
	tube(key,Vector3.ZERO,Vector3.UP*r*1.21,r*.86,r,36)
	cyl("iron",Vector3.UP*r*1.198,r+.004,.009,36)
	tube("enamel",Vector3.UP*r*1.222,Vector3.UP*r*1.389,r,r*.53,36)
	cyl("iron",Vector3.UP*r*1.446,.022,.025,24)
	for s: int in [-1,1]:
		box("iron",Vector3(s*(r+.017),r*.874,0),Vector3(.058,.021,.059),.008)
	pop()

func _bunk() -> void:
	# Dry gear and tackle remain beside the entrance, separated from bedding
	# by a braced half-height end panel and narrow shelf.
	var x := w-1.077
	box("tar",Vector3(x,.51,-.19),Vector3(1.49,1.02,.062),.004)
	lot.solid("wood",Vector3(x,.542,-.19),Vector3(1.51,1.084,.098))
	for i in 10:
		box("sage" if ridge else "aged",Vector3(x+(i-4.5)*.148,.535,-.147),Vector3(.144,1.043,.032),.004)
	for s: int in [-1,1]:
		box("oak",Vector3(x+s*.761,.539,-.183),Vector3(.086,1.078,.11),.007)
	box("oak",Vector3(x,1.096,-.18),Vector3(1.648,.053,.222),.009)
	if ridge:
		lot.prop("+chipped_ceramic_mug",x-.511,1.1225,-.153,-1.36,false)
	elif lot.published_cabin():
		lot.prop("+chipped_ceramic_mug",x+.452,1.1225,-.159,.45,false)
	else:
		lot.prop("+camp_lantern",x+.403,1.1225,-.168,-1.07,false)
