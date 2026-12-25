extends RefCounted
## Woodlands framing. A wall's local X follows its face, +Z points outside.
## Openings are [centre, sill, span, height] in metres from the floor.
const CABIN := preload("res://scripts/world/terrain/cove_cabin.gd")
const HOUSE := preload("res://scripts/world/terrain/cove_residence.gd")
var lot
var w: float
var d: float
var face := Transform3D.IDENTITY
var paint: String
# Only supplied by the sealed West End study compiler.
var study := -1

func _init(site) -> void:
	lot = site
	w = lot.w
	d = lot.d

func _face(x: float,z: float,turn: float) -> void:
	face = Transform3D(Basis(Vector3.UP,turn),Vector3(x,0,z))

func _clear(a: Vector2,b: Vector2) -> void:
	var start: Vector3 = lot.transform*(face*Vector3(a.x,0,a.y))
	var end: Vector3 = lot.transform*(face*Vector3(b.x,0,b.y))
	var bounds := Rect2(Vector2(start.x,start.z),Vector2.ZERO).expand(Vector2(end.x,end.z))
	lot.terrain.reserve_plot(bounds.grow(.32))

func _part(key: String,x: float,y: float,z: float,a: float,b: float,c: float,
		block := false,rotation := Basis.IDENTITY) -> void:
	var at := face * Vector3(x,y,z)
	lot.box(key,at.x,at.y,at.z,a,b,c,block,face.basis * rotation)

func _run(lo: float,hi: float,floor_y: float,top: float) -> void:
	if hi-lo < .001 or top-floor_y < .001:
		return
	var x := (lo+hi)*.5
	_part(paint,x,(floor_y+top)*.5,-.09,hi-lo,top-floor_y,.18,true)
	if lot.home:
		HOUSE.lining(self,lo,hi,floor_y,top)
	if paint in ["brick","umber","stone","wash"]:
		return
	# Split the lap boards against the same rough openings as the wall solids.
	var stock: String = paint if lot.published_cabin() else "lap_"+paint
	if lot.barn or lot.title in ["Equipment Shed","Roadside Garage"]:
		stock = "batten_"+paint
		var count := ceili((hi-lo)/.289)
		var width := (hi-lo)/count
		for i in count:
			var board := lo+width*(i+.5)
			_part(stock,board,(floor_y+top)*.5,.014,width-.004,top-floor_y,.035)
			_part(paint,board+width*.5,(floor_y+top)*.5,.045,.042,top-floor_y,.042)
		return
	var bottom := floor_y
	while bottom < top-.002:
		var next := minf(top,(floorf((bottom+.001)/.184)+1.)*.184)
		_part(stock,x,(bottom+next)*.5,.013,hi-lo,next-bottom,.024,false,Basis(Vector3.RIGHT,-.077))
		bottom = next

func _wall(half: float,bottom: float,top: float,openings: Array) -> void:
	var edge := -half
	for hole: Array in openings:
		var left: float = hole[0]-hole[2]*.5
		var right: float = left+hole[2]
		var sill: float = hole[1]
		var lintel: float = sill+hole[3]
		assert(left >= edge-.001 and right <= half+.001 and sill >= bottom and lintel <= top+.001)
		_run(edge,left,bottom,top)
		_run(left,right,bottom,sill)
		_run(left,right,lintel,top)
		if sill > bottom:
			_sash(hole[0],sill,hole[2],hole[3])
		elif not (face.origin.z == d and bottom == 0.):
			_jamb(hole[0],bottom,hole[2],hole[3])
		edge = right
	_run(edge,half,bottom,top)

func _jamb(x: float,y: float,a: float,b: float) -> void:
	for s in [-1,1]:
		_part("cream",x+s*a*.5,y+b*.5,-.059,.106,b,.32)
		_part("tar",x+s*(a*.5-.057),y+b*.5,.04,.029,b,.043)
		for level in [.23,1.19,2.11]:
			_part("iron",x+s*(a*.5-.036),y+level,.116,.054,.106,.046)
	_part("cream",x,y+b,-.05,a+.18,.146,.35)
	_part("tin",x,y+.01,.035,a,.021,.25)

func _sash(x: float,sill: float,a: float,b: float) -> void:
	if lot.home or lot.has_wash_station() or HOUSE.closed(lot):
		HOUSE.window(self,x,sill,a,b)
	var y := sill+b*.5
	var trim := "cream" if paint != "cream" else "sage"
	var casement := "cream"
	var through: bool = lot.opened and not (lot.town and sill>3.)
	var count := ceili(a/1.27)
	var span := a/count
	_part("pane" if through else "glass",x,y,-.08,a,b,.017)
	lot.solid("glass",face*Vector3(x,y,-.08),Vector3(a,b,.052),face.basis)
	for edge in [-1,1]:
		_part(trim,x+edge*a*.5,y,.052,.109,b+.134,.089)
		_part(casement,x+edge*(a*.5-.029),y,-.078,.061,b,.251)
		_part(casement,x,y+edge*(b*.5-.027),-.087,a,.058,.222)
		if through:
			_part("oak",x+edge*a*.5,y,-.193,.093,b+.147,.051)
			_part("oak",x,y+edge*b*.5,-.206,a+.15,.082,.084)
	_part(trim,x,sill-.042,.06,a+.221,.082,.249)
	_part("tin",x,sill-.004,.104,a+.229,.021,.225,false,Basis(Vector3.RIGHT,.114))
	_part(trim,x,sill+b+.043,.057,a+.217,.12,.123)
	_part("zinc",x,sill+b+.114,.073,a+.244,.022,.176,false,Basis(Vector3.RIGHT,.095))
	for col in count:
		var middle := x-a*.5+span*(col+.5)
		if col:
			_part(trim,middle-span*.5,y,-.047,.081,b,.227)
		_part(casement,middle,y,-.06,span,.069,.118)
		var panes := 3 if b > 1.36 else 2
		for i in range(1,panes):
			_part(casement,middle+span*(float(i)/panes-.5),y,-.08,.027,b-.05,.06)
		if b > 1.32:
			for k in [-1,1]:
				_part(casement,middle,y+k*b*.25,-.081,span,.025,.058)
	if study>=0:
		lot.shade(self,x,sill,a,b,study)
	elif not through and sill < 2. and lot.title!="Chapel":
		for j in 2:
			_part("aged",x,y-.29+j*.47,.13,a+.238,.172,.04,false,Basis(Vector3.BACK,.097-j*.18))

func house(h: float,cladding: String) -> void:
	paint = cladding
	var small := w<=3.
	var high := h>5.
	var side_gable: bool = lot.title in ["Farmhouse","Orchard Cottage","Potter House","Mill House",
		"Parsonage","Hunting Shack","Smokehouse","Riverside House","Orchard House"]
	if study in [1,3,5]:
		side_gable = true
	if side_gable and not high and not small:
		h = 3.24
	var low := 3. if high else h
	var front := [[0.,0.,1.6,2.48]]
	if not small:
		if study in [2,5] or lot.title in ["Orchard Cottage","Mill House","Tenant House"]:
			front.push_front([1.02-w,.98,1.06,1.19])
			front.append([.56*w,.88,2.03,1.32])
		elif study==3 or lot.title in ["Hollow Cabin","Joinery","Potter House","Boarding House"]:
			front.push_front([-.58*w,.91,2.25,1.36])
			front.append([w-1.19,.98,1.04,1.22])
		else:
			front.push_front([-.58*w,.87,1.35,1.34])
			front.append([.58*w,.87,1.35,1.34])
	_face(0,d,0.)
	_wall(w,0.,low,front)
	if high:
		if lot.home:
			_wall(w,3.,h,[[-3.22,3.85,2.38,1.47],[.12,3.94,1.09,1.38],[4.48,3.,1.38,2.31]])
		else:
			_wall(w,3.,h,[[-w*.57,3.94,1.12,1.28],[w*.44,3.94,1.13,1.28]])
	if not lot.opened:
		lot._board_door()
	_face(0,-d,PI)
	if lot.home:
		_wall(w,0.,3.,[[-4.25,1.16,1.33,1.08],[-.99,0.,1.44,2.34]])
		_wall(w,3.,h,[[-4.69,3.91,1.15,1.32],[-.02,3.91,1.22,1.32],[4.39,4.1,.91,1.09]])
	elif lot.has_wash_station():
		# Rear frame faces -Z. Leave a clear reveal between the fuel rack
		# and the relocated sash directly above the sink.
		_wall(w,0.,low,[[0.,1.133,1.63,1.124]])
	else:
		_wall(w,0.,low,[[0.,1.44,1.37,.72]] if small else [[-w*.51,1.36,1.11,.96]])
		if high:
			_wall(w,3.,h,[[-w*.39,3.96,1.97,1.2],[w*.43,3.96,1.12,1.2]])
	for s in [-1,1]:
		_face(s*w,0,s*PI/2)
		var cuts := []
		if lot.home:
			cuts = [[-2.62,1.01,1.32,1.37],[2.65,.94,1.66,1.44]] if s<0 else [[-3.5,.91,1.45,1.42],[.63,1.95,1.51,.91]]
		elif not small:
			var mid := .21*d if s<0 else .28*d
			cuts = [[mid,1.1,1.34,1.12]] if s<0 else [[-d*.51,1.,1.18,1.27],[d*.5,1.33,1.01,.94]]
		elif s>0:
			cuts = [[0.,1.25,1.31,.76]]
		_wall(d-.18,0.,low,cuts)
		if high:
			_wall(d-.18,3.,h,[[-d*.54,3.94,1.22,1.31],[d*.55,3.94,1.15,1.31]])
		for end in [-1,1]:
			_part("tar",end*(d-.08),h*.5,0,.197,h,.122)
			_part("tar",end*(d+.01),h*.5,-.07,.082,h,.224)
	var pitch := .61 if high else .55 if side_gable else .68 if small else .47
	_roof(h,pitch,side_gable)
	if not lot.has_wash_station():
		HOUSE.gable(lot,h,pitch,side_gable,paint)
		HOUSE.services(lot,h,pitch,side_gable)
	if lot.has_wash_station():
		CABIN.new(lot).exterior(h,pitch,side_gable,paint)
		HOUSE.entry(lot)
		_service()
		return
	if small:
		_service()
		return
	# Preserve the indoor flue beside the fireplace and account for roof direction.
	var stack := h+pitch*(.86 if side_gable else .58)+1.24
	lot.box("umber",-w+.58,stack*.5,-d+.86,.86,stack,.78,true)
	lot.box("stone",-w+.58,stack+.066,-d+.86,1.02,.132,.98)
	lot.box("brick",-w+.58,stack-.21,-d+.86,.92,.136,.84)
	if lot.home:
		_farmhouse()
		HOUSE.porch(lot)
		HOUSE.entry(lot)
	else:
		_face(0,d,0)
		_clear(Vector2(-w+.4,0),Vector2(w-.4,1.64))
		lot._porch()
		if HOUSE.closed(lot):
			HOUSE.veranda(lot)
		_service()

func _roof(h: float,pitch: float,across: bool) -> void:
	_face(0,0,PI/2 if across else 0.)
	var half := d if across else w
	var length := w if across else d
	var ridge := h+half*pitch
	var run := half+.44
	var span := run*sqrt(1.+pitch*pitch)
	var gable := PrismMesh.new()
	gable.size = Vector3(half*2.,half*pitch,.18)
	var panels := ceili((length*2.+.88)/.70)
	var step := (length*2.+.88)/panels
	var metal := "tin" if paint!="red" else "slate"
	if lot.title in ["Mill House","Hunting Shack","Riverside House","Tenant Cottage"]:
		metal = "oxide"
	if lot.title in ["Creek Cabin","Parsonage","Pump House","Boarding House"]:
		metal = "slate"
	for s in [-1,1]:
		lot.emit(paint,gable,face*Vector3(0,(ridge+h)*.5,s*(length-.09)),Vector3.ONE,face.basis)
		for i in 7:
			_part("tar",0,h+(ridge-h)*.4+(i-3)*.059,s*(length+.04),.58,.046,.113,false,Basis(Vector3.RIGHT,s*.52))
		var slope := Basis(Vector3.BACK,-s*atan(pitch))
		var mid := Vector3(s*run*.5,ridge-run*pitch*.5,0)
		_part("tar",mid.x,mid.y,0,span,.129,2*length+.88,false,slope)
		for i in panels:
			var z := (i+.5)*step-length-.44
			var repair: bool = i==panels-3 and s<0 and not lot.home
			if not lot.has_wash_station():
				repair = s==1 and i==2+(absi(lot.title.hash())%(panels-4)) and lot.title in ["Tenant House","Orchard House","Forestry Shack","Smokehouse"]
			var color := "rust" if repair else metal
			var p := mid+slope.y*.088
			_part(color,p.x,p.y,z,span,.051,step,false,slope)
			p += slope.y*.042
			_part(color,p.x,p.y,z-step*.5,span,.037,.031,false,slope)
		for end in [-1,1]:
			_part("cream" if lot.home else "aged",mid.x,mid.y,end*(length+.448),span,.22,.095,false,slope)
		var eave := h-.44*pitch
		_part("tar",s*run,eave-.038,0,.102,.205,length*2+.901)
		_part("zinc",s*(run+.09),eave-.018,0,.144,.119,length*2+.92)
		var x: float = s*(half+.09)
		var z := length-.26
		_part("zinc",x,eave*.5,z,.087,eave-.26,.087)
		lot.beam("zinc",face*Vector3(x,eave-.13,z),face*Vector3(s*(run+.09),eave-.047,z),.089,.085)
		lot.beam("zinc",face*Vector3(x,.145,z),face*Vector3(x+s*.31,.041,z),.091,.09)
		for i in ceili(eave/1.64):
			_part("iron",x,.53+i*1.64,z,.142,.055,.123)
	_part("iron",0,ridge+.086,0,.226,.158,length*2+.99)

func _service() -> void:
	# Weather head and cast cutout at the dry side of the service entrance.
	lot.prop("electrical_box",w-.65,1.11,-d-.185,PI,false)
	lot.box("iron",w-.65,.49,-d-.098,.051,1.26,.042)
	lot.box("iron",w-.65,2.39,-d-.098,.051,.99,.042)
	lot.box("zinc",w-.65,1.964,-d-.16,.742,.073,.344,false,Basis(Vector3.RIGHT,-.161))

# Frame a shed roof along a wall. Its high edge is carried by a ledger.
func _shed(x: float,width: float,depth: float,y: float,pitch: float) -> void:
	var tilt := Basis(Vector3.RIGHT,atan(pitch))
	var count := ceili(width/.56)
	var length := (depth+.22)*sqrt(1.+pitch*pitch)
	var mid := (depth+.22)*.5
	_part("tar",x,y-.132,.089,width,.173,.157)
	_part("aged",x,y-depth*pitch-.16,depth-.074,width,.181,.17)
	_part("tin",x,y-mid*pitch,mid,width+.28,.088,length,false,tilt)
	_part("zinc",x,y+.049,.066,width+.29,.157,.081)
	_part("zinc",x,y-mid*2*pitch-.055,mid*2,width+.299,.119,.136)
	for i in range(count+1):
		var col := x+(float(i)/count-.5)*width
		_part("iron",col,y-mid*pitch+.057,mid,.034,.04,length,false,tilt)
		_part("aged",col,y-mid*pitch-.096,mid,.073,.115,length,false,tilt)

func _rail(start: Vector3,end: Vector3) -> void:
	lot.beam("oak",start+Vector3.UP*.949,end+Vector3.UP*.949,.102,.111)
	lot.beam("aged",start+Vector3.UP*.145,end+Vector3.UP*.145,.084,.074)
	var count := ceili(start.distance_to(end)/.166)
	for i in range(1,count):
		var p := start.lerp(end,float(i)/count)
		lot.box("sage",p.x,p.y+.545,p.z,.047,.759,.046)
	lot.solid("wood",(start+end)*.5+Vector3.UP*.5,(end-start).abs()+Vector3(.091,1.,.091))

func _farmhouse() -> void:
	# Original low porch, later sleeping gallery above the right bay. Keep
	# existing ramp, sill datum and route from stairs to the gallery door.
	_face(0,d,0)
	_clear(Vector2(-6.,0.),Vector2(6.,1.91))
	_part("aged",0,-.104,.95,11.94,.208,1.9,true)
	_part("oak",3.64,2.881,.95,4.66,.238,1.9,true)
	_shed(-2.36,7.16,1.9,3.08,.208)
	_shed(3.64,4.54,1.9,5.61,.165)
	for x in [-5.82,-3.52,-1.21,1.4,3.63,5.82]:
		var ceiling := 5.15 if x>1 else 2.53
		var footing: float = lot.land(x,d+1.817)-.21
		_part("stone",x,(footing-.184)/2,1.817,.396,-.184-footing,.383,true)
		_part("aged",x,ceiling*.5,1.817,.166,ceiling,.166,true)
		for h in ([0.,3.] if x>1 else [0.]):
			_part("cream",x,h+.16,1.817,.226,.325,.223)
			_part("tar",x,h+.351,1.817,.246,.061,.237)
			lot.fitting("sitework","shoe",Vector3(x,h,d+1.817))
		lot.beam("aged",Vector3(x,ceiling-.53,d+1.82),Vector3(x,ceiling+.11,d+1.16),.109,.134)
	for pair in [[-5.82,-1.21],[1.4,5.82]]:
		_rail(Vector3(pair[0],0,d+1.82),Vector3(pair[1],0,d+1.82))
	_rail(Vector3(1.4,3,d+1.82),Vector3(5.82,3,d+1.82))
	for x in [1.4,5.82]:
		_rail(Vector3(x,3,d+.055),Vector3(x,3,d+1.82))
	# A pair of vines and a worn trail connect the approach to the driveway.
	lot.prop("bench",-3.34,0,d+.52)
	lot.prop("+folded_camp_chair",2.13,0,d+.31,-.21)
	for j in 2:
		var x := 3.18+j*1.46
		lot.prop("+garden_trellis",x,lot.land(x,d+2.23),d+2.23)
	for point in [Vector2(-14.5,13.7),Vector2(0,d+3.44)]:
		var p: Vector3 = lot.transform*Vector3(point.x,0,point.y)
		var q: Vector3 = lot.transform*Vector3(-.61,0,10.95)
		lot.terrain.wear_lane(Vector2(p.x,p.z),Vector2(q.x,q.z),.84)
	# A three-bay working porch faces the yard. It is an exterior deck, with
	# an open path from the kitchen to the back steps beside the potting bench.
	_face(2.6,-d,PI)
	_clear(Vector2(-3.04,0.),Vector2(3.04,2.85))
	_clear(Vector2(-.8,2.81),Vector2(.8,3.92))
	_part("aged",0,-.103,1.41,6.06,.206,2.82,true)
	_shed(0.,6.06,2.82,3.13,.201)
	for x in [-2.91,-.79,.77,2.91]:
		var base: float = lot.land(2.6-x,-d-2.73)-.29
		_part("stone",x,(base-.2)*.5,2.73,.372,-base-.2,.39,true)
		_part("aged",x,1.186,2.73,.151,2.372,.151,true)
		_part("iron",x,.13,2.73,.177,.26,.177)
		lot.beam("oak",face*Vector3(x,1.81,2.73),face*Vector3(x,2.51,2.09),.108,.132)
	# Low windbreak behind the worktop, open toward the kitchen.
	_part("sage",-1.84,1.178,2.73,2.02,2.356,.12,true)
	for j in 10:
		_part("aged",-2.74+j*.20,1.11,2.805,.031,2.223,.048)
	_part("sage",-2.925,1.171,1.331,.129,2.342,2.66,true)
	_part("oak",-1.83,.885,2.31,1.956,.082,.647,true)
	for x in [-2.59,-1.05]:
		_part("tar",x,.426,2.09,.127,.847,.123)
	lot.prop("+seedling_tray",4.82,.926,-d-2.31,PI)
	lot.prop("+watering_can",3.97,.926,-d-2.27,-.17,false)
	lot.prop("+nursery_pot_stack",4.42,0,-d-2.19,PI,false)
	lot.prop("electrical_box",-1.54,1.1,-d-.174,PI,false)
	lot.box("iron",-1.54,.51,-d-.08,.047,1.173,.048)
	lot.box("iron",-1.54,2.61,-d-.08,.047,1.41,.048)
	lot.box("zinc",-1.54,3.34,-d-.081,.141,.107,.155)
	lot.prop("+wheelbarrow",6.48,lot.land(6.48,-d-1.17),-d-1.17,.33)
	var drop := maxf(.12,-lot.land(2.6,-d-3.82)+.035)
	var tilt := Basis(Vector3.RIGHT,atan(drop))
	_part("aged",0,-drop*.5-.052,3.32,1.34,.101,sqrt(1+drop*drop),true,tilt)

func _fixture(kind: String,x: float,y: float,z: float,angle := 0.) -> void:
	var piece := Props.place(lot,kind,Vector3(x,y,z),angle)
	PbrRemat.apply(piece,"weathered")
	DistanceFade.settle(piece.get_child(0),52.,8.)

func _worktable(x: float,y: float,z: float) -> void:
	lot.box("oak",x,y+.781,z,1.7,.056,.715)
	lot.box("aged",x,y+.702,z,1.53,.115,.55)
	for side in [-1,1]:
		for end in [-1,1]:
			lot.box("aged",x+side*.728,y+.35,z+end*.247,.082,.70,.083)
		lot.box("oak",x+side*.367,y+.704,z+.283,.699,.092,.036)
		lot.box("iron",x+side*.367,y+.699,z+.322,.128,.026,.05)
	lot.solid("wood",Vector3(x,y+.401,z),Vector3(1.651,.801,.69))

func _runner(x: float,y: float,z: float,width: float,length: float) -> void:
	if lot.home or lot.title in ["Ridge Cabin","Potter House"]:
		lot.fitting("homestead","braid",Vector3(x,y,z),Basis.from_scale(Vector3(width,1.,length)))
		return
	lot.box("duck",x,y+.011,z,width,.014,length)
	for s in [-1,1]:
		for i in 3:
			lot.box("stripe" if i!=1 else "slate",x,y+.019,z+s*(length*.5-.072-i*.058),width-.02,.005,.027)

func farm_rooms() -> void:
	HOUSE.parlor(lot)
	# Enclose the previously empty dead end behind the stair. Washroom access
	# faces the entry from the yard, beyond the dining table and fridge.
	lot.box("lime",4.076,1.41,-2.907,3.48,2.82,.134,true)
	lot.box("lime",2.39,1.41,-4.981,.12,2.82,.67,true)
	lot.box("lime",2.39,1.41,-3.123,.12,2.82,.46,true)
	lot.box("lime",2.39,2.56,-4.,.12,.52,1.31,true)
	_face(2.39,-4.,-PI/2)
	_jamb(0.,0.,1.299,2.29)
	_fixture("bathroom_sink",2.999,0.,-4.95)
	_fixture("toilet",4.36,0.,-4.87)
	_fixture("washer",5.268,0.,-3.49,180)
	lot._pendant(4.01,2.82,-4.13,.423,true)
	# Pipe chase, laundry ledge and shelf brackets on the east wall.
	lot.box("oak",5.653,1.364,-3.713,.293,.037,1.22)
	for z in [-3.326,-4.095]:
		lot.box("zinc",5.78,1.243,z,.03,.217,.046)
		lot.box("zinc",5.664,1.33,z,.242,.028,.046)
	lot.prop("+wash_bottle",5.615,1.3825,-3.369,1.97,false)
	lot.prop("+chipped_ceramic_mug",5.643,1.3825,-3.987,.42,false)
	lot.box("lime",5.722,.63,-4.781,.159,1.26,.442)
	lot.box("oak",5.701,1.282,-4.781,.209,.044,.481)
	lot.prop("+folded_burlap_sack",4.575,.006,-3.438,.3,false)
	lot.prop("+curled_floor_mat",1.,.01,-4.64,0,false)
	# Kitchen task light, range extraction, family breakfast, parlor and schoolwork.
	lot.box("tin",-4.428,1.773,-5.011,.832,.164,.591)
	lot.box("zinc",-4.428,2.332,-5.045,.346,.98,.323)
	lot.box("bulb",-2.691,1.42,-4.562,2.281,.035,.049)
	lot.box("lime",-2.696,1.187,-5.271,2.423,.512,.044)
	lot.prop("+coffee_maker",-3.58,.919,-4.826,0,false)
	lot.prop("+chipped_ceramic_mug",-3.18,.919,-4.727,-.62,false)
	lot.prop("+folded_burlap_sack",-2.79,.919,-4.799,.13,false)
	_runner(-3.65,0,2.405,3.38,2.55)
	lot._pendant(-2.6,2.82,2.41,.59,true)
	_fixture("bookshelf",-2.372,0,.497)
	lot.furniture("modern_arm_chair_01",Vector3(-4.13,0,4.23),.91,2.49)
	lot.furniture("painted_wooden_cabinet_02",Vector3(-5.41,0,-1.09),.88,PI/2)
	lot.prop("+camp_lantern",-1.32,3.563,-4.75,.32,false)
	_worktable(-3.25,3,4.859)
	lot.furniture("painted_wooden_chair_02",Vector3(-3.14,3,3.844),.82,.15)
	lot.prop("+portable_radio",-3.75,3.809,4.822,PI,false)
	lot.prop("+torn_shipping_envelope",-3.06,3.809,4.735,.08,false)
	lot.fitting("main_street","coffee",Vector3(-2.665,3.809,4.891))
	lot._pendant(-3.44,5.84,4.338,.682,true)
	lot._panel(-3.912,4.583,.092,1.26,.83)
	_fixture("bookshelf",-5.28,3,1.217,90)
	_runner(-1.67,3,2.11,2.65,1.828)

func cabin_rooms() -> void:
	lot.box("aged",0.,2.86,0.,w*2.-.365,.11,d*2.-.365)
	# Distinct arrangements share a fireplace but keep the front-to-back aisle.
	match lot.title:
		"Potter House":
			lot.prop("bed_single",3.65,0,-2.41)
			lot.prop("dining_table",-3.46,0,1.57)
			lot._pendant(-3.47,2.81,1.58,.73,true)
			lot.prop("+torn_shipping_envelope",-3.854,.764,1.648,.23,false)
			lot.prop("+portable_radio",-3.051,.764,1.298,-.11,false)
			lot.fitting("main_street","coffee",Vector3(-3.682,.764,1.269))
			lot.box("lime",3.32,1.395,-.69,2.99,2.79,.128,true)
			lot.prop("+industrial_workbench",4.24,0,1.58,-PI/2)
			lot.prop("+nursery_pot_stack",3.38,0,.12,.35,false)
			lot.prop("+folded_camp_chair",2.47,0,-.45,.1)
			lot.prop("shelf_metal",-2.19,0,-3.38)
			lot.prop("+camp_lantern",-3.53,1.4225,-3.49,.32,false)
		"Orchard Cottage":
			lot.prop("bed_single",2.399,0,-2.601,PI/2)
			lot.prop("dining_table",2.342,0,.881,.12)
			lot.prop("+nursery_pot_stack",1.966,.764,.831,-.12,false)
			lot.prop("+wash_bottle",2.831,.764,.735,1.04,false)
			lot.prop("+chipped_ceramic_mug",2.747,.764,1.089,-.42,false)
			_worktable(-2.66,0,2.661)
			lot.prop("+seedling_tray",-2.781,.809,2.66,.029,false)
			lot.prop("+watering_can",-1.411,0,2.837,.072)
			lot.prop("+garden_trellis",-2.4,lot.land(-2.4,d+1.858),d+1.858)
			lot.furniture("painted_wooden_chair_02",Vector3(-2.95,0,1.89),.81,-.53)
		"Hollow Cabin":
			lot.prop("bed_single",2.962,0,-1.522)
			lot.prop("dining_table",-2.54,0,.722,PI/2)
			lot.prop("+camp_lantern",-2.673,.764,1.144,-.62,false)
			lot.fitting("main_street","coffee",Vector3(-2.261,.764,1.071))
			lot.prop("bench",2.381,0,2.288,PI)
			lot.prop("+tackle_box",2.3,0,1.68,-.23,false)
			lot.prop("+mooring_rope_coil",3.255,0,1.34,0,false)
		"Meadow Cabin":
			lot.prop("bed_single",w-1,0,-d+1.49)
			lot.prop("dining_table",-w+1.38,0,.57,PI/2)
			lot.fitting("main_street","break_room",Vector3(-w+1.36,.764,.971),Basis(Vector3.UP,1.456))
			lot.prop("+chipped_ceramic_mug",-w+1.141,.764,.278,1.15,false)
			# The dining set already includes four chairs. Leave the entry
			# clear of the former isolated office chair and unpack by the bench.
			_worktable(2.923,0,2.24)
			lot.prop("+tackle_box",3.295,.809,2.209,.118,false)
			lot.prop("+dry_bag",2.207,0,1.691,.284,false)
			lot.prop("+camp_lantern",2.599,.809,2.269,0,false)
			lot.prop("+folded_camp_chair",3.54,0,.82,-1.3)
		"Ridge Cabin":
			lot.prop("bed_single",2.329,0,-1.471)
			lot.prop("dining_table",-2.11,0,.856)
			lot.prop("+portable_radio",-2.533,.764,.723,-.14,false)
			lot.fitting("main_street","coffee",Vector3(-2.405,.764,1.087))
			lot.prop("+torn_shipping_envelope",-1.768,.764,.664,-.41,false)
			lot.prop("+steel_locker",2.998,0,1.31,-PI/2)
			lot.prop("+dry_bag",2.07,0,1.633,.376,false)
			lot.prop("+folded_camp_chair",2.32,0,2.534,.097)
	if lot.has_wash_station():
		CABIN.new(lot).interior()
		HOUSE.cabin(lot)
	_runner(.041,0.,.65,1.271,2.46)

static func setback(title: String) -> float:
	return 1.49 if title=="General Store" else .94 if title=="Pharmacy" else .65

func shop_side(side: int,wall: String,h: float) -> void:
	paint = wall
	_face(w*side,0,side*PI/2)
	var cuts := []
	if lot.title=="Cove Diner":
		for z in [-2.6,0.,2.6]:
			cuts.append([z,1.34,2.155,1.279])
	else:
		cuts = [[-1.15,1.564,2.11,.952],[1.66,1.564,2.11,.952]]
	_wall(d-.22,0.,h,cuts)

func display(s: int,trim: String) -> void:
	# Canted glass returns to the recessed entry. Sill and pane follow the
	# same corner coordinates as the collision, keeping the central aisle clear.
	var recess: float = setback(lot.title)
	var turn := .31 if lot.title=="Pharmacy" else .878
	var knee := .513 if lot.title=="General Store" else .828
	var angle := atan2(recess,turn)
	var run := Vector2(turn,recess).length()
	var split := .80+turn
	var width := w-.76-split
	_face(s*(split+width*.5),d,0)
	_display_bay(trim,knee,width)
	_face(s*(.8+turn*.5),d-recess*.5,-s*angle)
	_display_bay(trim,knee,run)
	lot.box(trim,s*split,1.248,d,.127,2.496,.166,true)
	lot.box("stone",s*(.8+turn*.5),2.588,d-recess*.5,1.60+turn,.179,recess+.017)
	lot.box("tar",s*.742,1.201,d-recess,.129,2.402,.131,true)

func _display_bay(trim: String,knee: float,span: float) -> void:
	_part(trim,0,knee*.5,-.053,span,knee,.122,true)
	var rev := 0 if lot.title=="Cove Diner" else 1
	if lot.title!="General Store":
		var panels := ceili(span/1.058)
		for i in panels:
			var x := span*((i+.5)/panels-.5)
			lot.fitting("main_street","chair_rail"+str(rev),face*Vector3(x,0,.023),
				face.basis.scaled_local(Vector3(span/panels,1.,1.)))
	var height := 2.49-knee
	_part("pane",0,knee+height*.5,0,span,height,.02)
	lot.solid("glass",face*Vector3(0,knee+height*.5,0),Vector3(span,height,.053),face.basis)
	for level in [knee,2.103,2.471]:
		_part(trim,0,level,0.,span,.082,.148)
	_part("tin",0,knee+.048,.041,span,.027,.213,false,Basis(Vector3.RIGHT,.062))
	var rows := ceili(span/.465)
	for j in range(1,rows):
		_part("aged",span*(float(j)/rows-.5),2.281,0,.039,.358,.059)
	if span>2.:
		_part(trim,0,1.051+knee*.5,0,.064,2.104-knee,.074)

# Rear wall, looking in from the lane. Upper rooms and deliveries remain
# sealed. Keep all brackets above head height on the clear door side.
func receiving(h: float) -> void:
	_face(0,-d,PI)
	var door := 1.49-w
	var goods: bool = lot.title in ["General Store","Hardware","Cove Diner"]
	var secure: bool = lot.title in ["Sheriff","Valley Bank","Pharmacy"]
	var width := 4.72 if goods else 2.86 if lot.title=="Mountain Hotel" else 2.19
	var depth := 1.61 if goods else 1.1
	var centre := door+width*.5-1.03
	_clear(Vector2(door-1.13,.04),Vector2(centre+width*.5+.22,depth+.96))
	_shed(centre,width,depth,3.04,.183)
	# Triangular knee brackets bolt through a steel plate into the masonry.
	for s: float in [-1.,1.]:
		var x := centre+s*(width*.5-.14)
		_part("iron",x,2.35,.061,.134,1.1,.112)
		lot.beam("iron",face*Vector3(x,1.94,.084),
			face*Vector3(x,2.88-depth*.183,depth-.092),.079,.082)
		for y in [1.87,2.64]:
			_part("zinc",x,y,.127,.052,.052,.026)
	# Sealed fire door, pressed stiles, wired light or armoured vent, kick,
	# latch keeper and a pull with space behind it.
	_part("tar",door,1.16,.035,1.398,2.32,.07)
	_part("green" if goods else "iron",door,1.15,.079,1.302,2.27,.068)
	for sign_: float in [-1.,1.]:
		_part("iron",door+sign_*.694,1.18,.087,.081,2.36,.122)
	_part("iron",door,2.36,.095,1.48,.103,.138)
	_part("zinc",door,.183,.12,1.276,.302,.019)
	_part("zinc",door,.016,.168,1.412,.039,.369)
	_part("tar",door,1.64,.122,.51,.43,.028)
	_part("glass",door,1.64,.14,.456,.373,.016)
	for j in (8 if secure else 3):
		_part("iron",door,1.477+j*(.047 if secure else .157),.165,.497,.027,.037,false,Basis(Vector3.RIGHT,.4))
	for y in [.33,1.17,2.02]:
		_part("zinc",door-.629,y,.146,.125,.119,.046)
	_part("zinc",door+.509,1.06,.132,.106,.339,.035)
	for y in [.953,1.167]:
		_part("zinc",door+.509,y,.174,.031,.032,.084)
	_part("iron",door+.509,1.06,.222,.035,.249,.036)
	# The apron runs down from the sill to the measured rear grade.
	var fall := maxf(.025,-lot.land(-door,-d-2.32)+.016)
	var ramp := Basis(Vector3.RIGHT,atan2(fall,2.32))
	var size := Vector3(1.83,.136,Vector2(fall,2.32).length())
	var at := Vector3(door,-fall*.5,1.16)-ramp.y*.068
	_part("stone",at.x,at.y,at.z,size.x,size.y,size.z,true,ramp)
	for s: float in [-1.,1.]:
		_part("stone",door+s*.846,-.5*fall-.34,1.16,.14,.53,size.z,false,ramp)
	if goods:
		_receiving_bench(door+2.41)
	# The meter and conduit stay out of the unloading space.
	lot.prop("electrical_box",-w+.83,1.23,-d-.163,PI,false)
	_part("iron",w-.83,.64,.064,.062,1.28,.052)
	_part("zinc",w-.83,(h+2.)*.5,.058,.055,h-2.,.052)
	for j in floori(h-2.):
		_part("iron",w-.83,2.32+j,.073,.152,.046,.061)

func _receiving_bench(x: float) -> void:
	# Bolted slatted return bench. The front edge remains behind the
	# canopy drip. The cargo and shelf share one collision envelope.
	_part("tar",x,.816,.546,2.11,.126,.899,true)
	for j in 6:
		_part("oak" if j%3 else "aged",x,.902,.17+j*.152,2.14,.05,.143)
	for s: float in [-1.,1.]:
		var post := x+.857*s
		var grade: float = lot.land(-post,-d-.86)
		_part("aged",post,(.78+grade)*.5,.86,.108,.82-grade,.111,true)
		_part("zinc",post,grade+.068,.86,.13,.175,.13)
		lot.beam("aged",face*Vector3(post,.33,.123),face*Vector3(post,.749,.856),.069,.071)
		_part("aged",post,.543,.095,.118,.587,.11)
	match lot.title:
		"General Store":
			lot.prop("+fertilizer_sacks",-x-.39,.927,-d-.539,.01)
			lot.prop("+folded_burlap_sack",-x+.44,.927,-d-.515,.19,false)
		"Cove Diner":
			lot.prop("+broken_produce_crate",-x+.368,.927,-d-.482,.12)
		"Hardware":
			lot.prop("+tackle_box",-x-.49,.927,-d-.58,-.12)

func street(h: float) -> void:
	_face(0,d,0)
	match lot.title:
		"General Store","Mountain Hotel","Valley Bank":
			var bank: bool = lot.title=="Valley Bank"
			var hotel: bool = lot.title=="Mountain Hotel"
			var depth := 1.783 if not hotel else 2.041
			var half := w-.41 if not bank else 2.373
			var key := "stone" if bank else "aged"
			var top := 3.85 if hotel or bank else 2.63
			var col := .453 if bank else .185
			for side in [-1,1]:
				for offset in ([half,1.458] if not bank else [half]):
					var x: float = side*offset
					var grade: float = lot.land(x,d+depth)
					_part("stone",x,(grade+.478)*.5,depth,col+.174,.508-grade,col+.169,true)
					_part(key,x,(top+.42)*.5,depth,col,top-.42,col,true)
					for y in [.499,top-.244]:
						_part("stone",x,y,depth,col+.086,.122,col+.092)
					lot.beam(key,face*Vector3(x,top-.723,depth),face*Vector3(x,top-.117,depth-.63),.121,.127)
			_part(key,0,top-.092,depth,half*2.+.6,.196,col+.054)
			_part("tin",0,top+.041,depth*.5+.119,half*2.+.671,.139,depth+.315)
			if hotel:
				_rail(Vector3(-half,top+.113,d+depth),Vector3(half,top+.113,d+depth))
				for side in [-1,1]:
					_rail(Vector3(half*side,top+.113,d),Vector3(half*side,top+.113,d+depth))
			elif bank:
				var pediment := PrismMesh.new()
				pediment.size = Vector3(half*2.+.656,1.018,depth+.25)
				lot.emit("stone",pediment,face*Vector3(0,top+.621,depth*.5+.121),Vector3.ONE,Basis.IDENTITY)
		"Cove Diner":
			# Canopy on suspended tie rods. Exhaust riser follows the cook line.
			_part("enamel",0,2.643,.712,w*2.-.188,.175,1.61)
			_part("oxide",0,2.644,1.519,w*2.-.188,.082,.047)
			for j in [-1,0,1]:
				lot.beam("iron",Vector3(j*4.36,3.63,d+.12),Vector3(j*4.36,2.71,d+1.42),.033,.045)
			lot.box("zinc",-4.57,1.89,-1.989,.88,.233,1.681)
			lot.box("tin",-4.57,(h+2.858)*.5,-1.987,.532,h-1.129,.658)
			lot.box("iron",-4.57,h+.854,-1.987,.828,.167,.902)
			lot.box("zinc",-4.57,h+1.021,-1.987,.89,.167,.97)
		"Post Office","Sheriff":
			_part("stone",0,2.61,.672,3.91,.169,1.441)
			for s in [-1,1]:
				_part("brick",s*1.612,1.22,1.127,.318,2.671,.333,true)
				_part("stone",s*1.612,.219,1.127,.481,.614,.49)
				if lot.title=="Sheriff":
					for j in 9:
						_part("iron",s*(1.12+j*.291),1.61,.339,.029,1.902,.038)

func counter() -> void:
	match lot.title:
		"Cove Diner":
			lot.prop("kitchen_counter",-4.76,0,.456,PI/2)
			lot.prop("bench",1.49,0,-4.397)
			lot.prop("+torn_shipping_envelope",-2.34,1.048,-.427,.163,false)
		"Pharmacy":
			lot.prop("+medical_cabinet",-4.413,0,-3.515,PI/2)
			lot.prop("+field_wash_station",-4.381,0,1.019,PI/2)
			lot.prop("+wristband_tray",-2.21,1.045,-.371,.123,false)
			lot.prop("+privacy_screen",-3.817,0,2.475,0.)
			lot.prop("bench",1.969,0,4.26,PI)
		"General Store":
			lot.prop("+seed_packet_display",3.762,0,3.86)
			lot.prop("shelf_metal",-4.399,0,-1.762,PI/2)
			lot.prop("+industrial_workbench",-4.31,0,1.088,PI/2)
			lot.prop("+tackle_box",-2.12,1.045,-2.208,-.18,false)

func outbuilding(garage: bool) -> void:
	if lot.barn or garage:
		# A ventilated pole shed off the livestock bays shelters the implements.
		var length := d-.701
		var depth := 3.521 if lot.barn else 2.725
		_face(w,0,PI/2)
		_clear(Vector2(-length,0),Vector2(length,depth))
		_shed(0.,2*length,depth,4.028 if lot.barn else 3.01,.233)
		var count := ceili(2*length/3.74)
		for i in range(count+1):
			var x := (2.*i/count-1.)*length
			var floor_y: float = lot.land(w+depth,-x)
			var top := (4.028 if lot.barn else 3.01)-depth*.233-.131
			_part("aged",x,(top+floor_y)*.5,depth-.076,.189,top-floor_y,.181,true)
			_part("stone",x,floor_y+.11,depth-.076,.333,.451,.331,true)
			lot.beam("aged",face*Vector3(x,top-.688,depth-.076),face*Vector3(x,top+.142,depth-.871),.093,.129)
		var x := w+1.184
		lot.prop("+wheelbarrow" if lot.barn else "+tire_stack",x,lot.land(x,1.59),1.59,.064)
		lot.prop("+fertilizer_sacks" if lot.barn else "+jack_stands",x,lot.land(x,-1.566),-1.566,.165)
		if lot.barn:
			lot.prop("+industrial_workbench",x,lot.land(x,5.481),5.481,PI/2)
			lot.prop("+bent_corrugated_offcuts",x,lot.land(x,-5.352),-5.352,.197)
			# Closed feed doors behind the tool bench. The original entrance
			# remains the sole traversable opening in the barn.
			_face(0,-d,PI)
			_part("iron",0,3.64,.144,8.34,.129,.108)
			_part("tin",0,3.86,.372,8.67,.085,.866,false,Basis(Vector3.RIGHT,.184))
			for s in [-1,1]:
				_part("aged",s*1.043,1.773,.078,2.067,3.546,.143)
				_part("cream",s*2.017,1.77,.17,.12,3.54,.068)
				_part("cream",s*1.023,1.86,.17,2.036,.139,.068)
				lot.beam("cream",face*Vector3(s*.11,.074,.182),face*Vector3(s*1.988,1.818,.182),.126,.081)
				_part("iron",s*.174,1.27,.201,.052,.35,.092)
				for k in 2:
					_part("iron",s*(.38+k*1.31),3.449,.225,.111,.515,.079)
				for j in 9:
					var z: float = s*(2.25+j*.568)
					_part("red" if j%3 else "aged",z,2.939,.023,.049,5.878,.063)
	else:
		# Keep the nave sealed. The belfry descends to a porch with a masonry plinth.
		_face(0,d,0)
		for side in [-1,1]:
			_part("cream",side*1.18,3.54,1.116,.329,7.414,.353,true)
			_part("stone",side*1.18,.21,1.116,.5,.68,.486,true)
			_part("cream",side*1.18,4.993,.51,.308,4.244,1.021)
		_part("cream",0,4.997,1.113,2.06,4.242,.315)
		_part("tar",0,2.777,.617,2.751,.218,1.535)
		_part("aged",0,7.164,.617,2.751,.233,1.535)
		_part("tar",0,5.462,1.292,1.771,1.968,.077)
		for j in 10:
			_part("sage",0,4.637+j*.183,1.368,1.63,.111,.126,false,Basis(Vector3.RIGHT,.263))
