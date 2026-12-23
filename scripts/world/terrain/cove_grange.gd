extends RefCounted
## Woodlands farm joinery, handling gear and the neighbouring chapel.
## Work in each property's own metre frame. +Z faces the street.
var lot
var d: float
var w: float

func _init(site) -> void:
	lot = site
	d = site.d
	w = site.w

func sliders(height: float) -> void:
	var open: bool = lot.barn
	var repair: bool = lot.title=="Roadside Garage"
	var stock := "batten_red" if open else "batten_sage" if repair else "batten_aged"
	var trim := "cream" if open else "tar"
	var length := w*2.-.31 if not open else 9.03
	# Angle ledger behind two opposed running flanges, end stops and flash.
	lot.box("tar",0,height+.131,d+.12,length,.213,.15)
	lot.box("iron",0,height+.151,d+.25,length,.067,.12)
	lot.box("zinc",0,height+.187,d+.253,length,.012,.053)
	lot.box("rust",0,height+.36,d+.264,length+.19,.039,.619,false,Basis(Vector3.RIGHT,.19))
	for i in ceili(length):
		lot.box("iron",i-floorf(length*.5),height+.119,d+.128,.045,.246,.267)
	for side in [-1.,1.]:
		lot.box("iron",side*(length*.5-.074),height+.178,d+.25,.071,.212,.184)
		lot.box(trim,side*2.062,height*.5,d+.036,.148,height,.174)
		var x: float = side*(3.12 if open else 1.012)
		lot.solid("wood",Vector3(x,height*.5,d+.168),Vector3(2.02,height,.132))
		for i in 11:
			var u: float = x+(i-5)*.183
			var y := height-.032-.018*sin(i*2.19+x)
			lot.box(stock,u,y*.5+.008,d+.178,.181,y,.082)
			if i%3==0:
				lot.box("aged",u,y*.5,d+.12,.142,y,.044)
		for end in [-1.,1.]:
			lot.box(trim,x+end*.931,height*.5,d+.25,.141,height-.03,.063)
			lot.fitting("grange","slider",Vector3(x+end*.731,height+.25,d+.323))
		var mid := height*.52
		for y in [.107,mid,height-.106]:
			lot.box(trim,x,y,d+.25,1.738,.165,.063)
			for i in 5:
				var at := Vector3(x+(i-2)*.366,y,d+.282)
				lot.tube("iron",at,at+Vector3.BACK*.016,.017,-1,6)
		# Diagonal compression members bear on the stile at each rail.
		lot.beam(trim,Vector3(x-side*.854,.174,d+.25),Vector3(x+side*.854,mid-.079,d+.25),.124,.06)
		if not repair:
			lot.beam(trim,Vector3(x+side*.854,mid+.079,d+.25),Vector3(x-side*.854,height-.164,d+.25),.124,.06)
		else:
			lot.box("glass",x,1.954,d+.237,1.693,.754,.046)
			for i in 5:
				lot.box("cream",x+(i-2)*.418,1.954,d+.275,.049,.761,.05)
			for y in [1.569,1.952,2.331]:
				lot.box("aged",x,y,d+.279,1.733,.047,.05)
		lot.fitting("grange","pull",Vector3(x-side*.931,1.025,d+.289))
		lot.box("iron",side*2.187,.069,d+.207,.113,.091,.289)
	if not open:
		lot.box("rust",0,1.38,d+.309,.583,.083,.041)
		lot.box("iron",.083,1.322,d+.345,.109,.107,.078)
		var x := w-.954
		lot.conduit("zinc",[Vector3(x,.01,d+.123),Vector3(x,1.551,d+.123),Vector3(x-.23,1.551,d+.128)],.019)
		lot.box("slate",x-.23,1.653,d+.154,.361,.56,.155)
		lot.tube("zinc",Vector3(x-.23,1.697,d+.226),Vector3(x-.23,1.697,d+.327),.118)
		lot.tube("glass",Vector3(x-.23,1.697,d+.327),Vector3(x-.23,1.697,d+.354),.093)
		if repair:
			lot.prop("+tire_stack",-w+.879,lot.land(-w+.879,d+.624),d+.624)
			lot.box("green",0,3.311,d+.107,4.297,.633,.087)
			lot.lettering("TIRES   •   REPAIRS",3.31,d+.164,3.973,0)
		else:
			lot.prop("+garden_trellis",-w+.762,lot.land(-w+.762,d+.418),d+.418,.109)

func belfry() -> void:
	# Collar steps down over the ridge seam. The four louver faces drain
	# onto a projecting sill. Barn cap and chapel spire share that framing.
	var chapel: bool = not lot.barn
	var center := Vector3(0,8.72,d-1.26) if chapel else Vector3(0,9.91,-.74)
	var a := 1.126 if chapel else .714
	var b := 1.671 if chapel else 1.214
	var height := 3.22 if chapel else 1.03
	var finish := "cream" if chapel else "batten_cream"
	lot.box(finish,0,center.y-.391,center.z,a*2,.928,a*2)
	lot.box("tar",0,center.y+b*.5,center.z,1.87*a,b,1.87*a)
	for level in [0.,b]:
		lot.box("cream",0,center.y+level,center.z,a*2+.237,.157,a*2+.237)
		lot.box("tin",0,center.y+level+.106,center.z,a*2+.287,.056,a*2+.287)
	for i in 4:
		var face := Basis(Vector3.UP,i*PI*.5)
		for j in 9:
			var at := center+face*Vector3(0,(j+1)*b/10,a)
			lot.emit("sage" if chapel else "cream",lot.cube,at,Vector3(1.78*a,b/15,.184),face*Basis(Vector3.RIGHT,.54))
		var post := center+face*Vector3(a*.92,b*.5,a*.92)
		lot.box("cream",post.x,post.y,post.z,.193,b,.193)
		var corner := center+face*Vector3(a+.166,b+.135,a+.166)
		lot.tube("zinc",corner,center+Vector3.UP*(b+height+.16),.024,-1,8)
	var roof := CylinderMesh.new()
	roof.radial_segments = 4
	roof.bottom_radius = (a+.161)*sqrt(2.)
	roof.top_radius = .047
	lot.emit("slate",roof,center+Vector3.UP*(b+.139+height*.5),Vector3(1,height*.5,1),Basis(Vector3.UP,PI/4))
	var tip := center+Vector3.UP*(b+height+.12)
	lot.tube("zinc",tip,tip+Vector3.UP*.173,.082,.049)
	if chapel:
		lot.box("cream",0,tip.y+.676,center.z,.114,1.21,.114)
		lot.box("cream",0,tip.y+.864,center.z,.814,.114,.114)
		for i in 12:
			var x := (i-5.5)*.212
			lot.box("batten_cream",x,7.872,d+.028,.209,1.759,.074)
		for s in [-1.,1.]:
			lot.box("cream",s*1.184,4.98,d+1.348,.148,4.404,.16)
			for y in [.638,2.603,3.131,7.044]:
				lot.box("cream",s*1.184,y,d+1.114,.471,.111,.47)
			lot.box("cream",s*.943,5.439,d+1.412,.128,2.133,.109)
		lot.box("cream",0,3.743,d+1.309,.086,1.211,.092)
		lot.box("cream",0,3.883,d+1.31,.82,.089,.094)
		lot.box("stone",0,.011,d+.674,2.29,.146,1.49,true)
		lot.box("stone",0,-.059,d+1.612,2.79,.152,.426,true)
		for j in 6:
			var x := 6.67+(j%2)*2.02
			var z := -4.+floorf(j*.5)*3.
			var up := Basis(Vector3.BACK,sin(j*13.61)*.094)
			var size := up.scaled_local(Vector3(1.,.87+.251*cos(j*3.412),1.))
			var at := Vector3(x,lot.land(x,z),z)
			lot.fitting("grange","slate_marker",at,size)
			lot.solid("concrete",at+Vector3.UP*.36,Vector3(.63,.92,.17),up)

func hay_door() -> void:
	var ridge := 9.875
	for side in [-1.,1.]:
		for j in 23:
			var x: float = side*(.162+j*.307)
			var top := ridge-absf(x)*.53-.09
			if top<=5.91:
				continue
			lot.box("batten_red",x,(top+5.9)*.5,d+.027,.304,top-5.89,.064)
			lot.box("aged",x+side*.152,(top+5.9)*.5,d+.081,.046,top-5.89,.055)
		lot.box("cream",side*1.145,7.201,d+.137,.137,2.728,.155)
		for j in 6:
			lot.box("batten_aged",side*(j+.5)*.175,7.212,d+.147,.17,2.415,.08)
		lot.beam("cream",Vector3(side*1.018,6.164,d+.215),Vector3(side*.074,8.339,d+.215),.114,.076)
		for y in [6.071,8.395]:
			lot.box("cream",side*.535,y,d+.215,1.071,.154,.084)
			lot.box("iron",side*.864,y,d+.274,.568,.071,.044)
		lot.box("rust",side*.706,8.881,d+.493,1.621,.084,1.849,false,Basis(Vector3.BACK,-side*.371))
		lot.beam("aged",Vector3(side*1.166,7.914,d+.164),Vector3(side*1.166,8.621,d+1.284),.114,.112)
		lot.box("aged",side*1.166,8.579,d+.688,.133,.162,1.293)
	lot.box("cream",0,5.907,d+.125,2*w,.19,.131)
	lot.box("tar",0,9.062,d+.641,.178,.19,2.736)
	lot.tube("iron",Vector3(0,9.018,d+1.827),Vector3(0,8.746,d+1.827),.037)
	lot.fitting("grange","tackle",Vector3(0,8.482,d+1.827))
	for side in [-1.,1.]:
		lot.conduit("straw",[Vector3(side*.157,8.498,d+1.827),Vector3(side*.16,6.841,d+1.711),
			Vector3(-1.051+.044*side,5.822,d+.383),Vector3(-2.26+.032*side,4.58,d+.274)],.014)
	belfry()

func stalls() -> void:
	# Existing walk lane and 4 m structural grid. Boards notch into the
	# aisle posts, with pegged knee braces, sill shoes and feed rails.
	for j in 5:
		var z := -8.+j*4.
		lot.box("aged",0,5.73,z,2*w,.3,.231)
		lot.box("oak",0,7.678,z,.165,3.714,.186)
		for side in [-1.,1.]:
			var x: float = side*3.23
			lot.box("oak",x,2.86,z,.24,5.72,.24,true)
			lot.box("iron",x,.134,z,.272,.268,.273)
			lot.box("rust",x,.027,z,.342,.041,.349)
			lot.box("iron",x,4.236,z,.283,.174,.277)
			lot.beam("oak",Vector3(x,4.2,z),Vector3(side*1.76,5.63,z),.19,.17)
			lot.beam("aged",Vector3(side*w,5.72,z),Vector3(0,9.64,z),.2,.19)
			lot.beam("oak",Vector3(0,5.821,z),Vector3(side*3.412,7.872,z),.139,.149)
			lot.box("aged",side*7.071,1.097,z,.17,2.193,.168)
			for y in [.171,4.237,5.57]:
				var p := Vector3(x,y,z)
				lot.tube("iron",p-Vector3.BACK*.154,p+Vector3.BACK*.156,.032,-1,6)
				lot.tube("zinc",p-Vector3.RIGHT*.15,p+Vector3.RIGHT*.151,.019,-1,6)
			for k in 6:
				lot.box("tar" if k<2 else "aged",side*5.27,.156+k*.22,z,4.04,.198,.089)
				for u in [3.43,6.909]:
					var p := Vector3(side*u,.156+k*.22,z)
					lot.tube("iron",p-Vector3.BACK*.063,p+Vector3.BACK*.062,.014,-1,6)
			var divider: CollisionShape3D = lot.solid("wood",Vector3(side*5.27,.71,z),Vector3(4.04,1.42,.11))
			divider.set_meta("ar_scan_material", "wood")
			lot.beam("oak",Vector3(side*3.344,.156,z+.087),Vector3(side*7.,1.293,z+.087),.127,.074)
			# Open half bay alongside the aisle. The trough projects into
			# the stall, leaving the other 2.4 m accessible.
			if j==4 or (j==3 and side<0):
				continue
			var end := z+1.397
			lot.box("oak",x,.697,end,.14,1.398,.148,true)
			for k in 9:
				lot.box("batten_aged",x,.632,z+.197+.134*k,.074,1.183,.128)
			for y in [.122,.935,1.203]:
				lot.box("tar",x-side*.065,y,z+.718,.072,.11,1.34)
			for k in 10:
				lot.tube("iron",Vector3(x,1.251,z+.165+k*.131),Vector3(x,1.682,z+.165+k*.131),.014)
			lot.box("oak",x,1.692,z+.731,.147,.069,1.417)
			lot.box("aged",x+side*.29,.486,z+.741,.497,.059,1.196)
			for k in [-1.,1.]:
				lot.box("oak",x+side*(.29+.242*k),.591,z+.741,.041,.227,1.197,false,Basis(Vector3.BACK,-.204*k*side))
				lot.box("aged",x+side*.29,.591,z+.741+.586*k,.514,.227,.04)
			lot.solid("wood",Vector3(x+side*.231,.646,z+.737),Vector3(.676,1.278,1.263))
	for side in [-1.,1.]:
		for i in 8:
			var x: float = .71+i*.899
			lot.box("aged",side*x,9.64-.522*x,0,.138,.138,2*d-.29)
		for i in 19:
			lot.box("aged",side*(w-.21),2.78,i-9,.12,5.56,.083)
		for j in 3:
			lot.box("oak",side*(w-.31),1.55+j*1.72,0,.14,.17,d*2-.4)
	lot.box("oak",-3.248,2.961,0,.286,.34,d*2-.3)
	lot.box("aged",-7.161,2.961,0,.178,.34,d*2-.3)
	for i in 26:
		lot.box("oak",-5.24,2.914,-9.009+i*.72,4.13,.195,.099)
	for i in 21:
		lot.box("aged" if i%3 else "oak",-3.28-i*.196,3.063,0,.193,.114,d*2-.39)
	lot.solid("wood",Vector3(-5.24,3,0),Vector3(4.13,.24,d*2-.4))
	for s in [-1,1]:
		lot.box("oak",-3.02,1.79,5+s*.29,.086,3.58,.09)
		lot.box("iron",-3.066,3.019,5+s*.29,.272,.061,.121)
	for j in 12:
		lot.box("aged",-3.02,.2+j*.29,5,.08,.06,.59)

func feed() -> void:
	var i := 0
	# Two-string bales, laid in courses with a broken face where the feed
	# has been taken out and a free landing off the ladder.
	for bay in 4:
		for row in 4:
			var z := -7.528+bay*4.+row*.714
			var layers := 1+(3*row+bay*5)%3
			if z>3.64 and z<5.45:
				continue
			for tier in layers:
				i += 1
				lot._bale(Vector3(-4.072-.116*sin(i*3.43),3.359+tier*.465,z),true,i)
				if tier==0:
					lot._bale(Vector3(-5.437,3.359,z),true,i+1)
	for col in 3:
		for row in 2:
			for tier in 3 if col or row==0 else 2:
				var at := Vector3(-4.263-col*1.157,.241+tier*.465,-7.449+row*.746)
				lot._bale(at,false,i)
				i += 1
	lot.solid("wood",Vector3(-5.445,.691,-7.062),Vector3(3.589,1.381,1.527))
	for s in [-1.,1.]:
		for j in 3:
			if s>0 and j==2:
				continue
			var p := Vector3(s*(5.079+sin(j*1.41)*.71),.242,-5.522+j*3.76)
			lot._bale(p,false,i+j)
			lot.solid("wood",p,Vector3(1.115,.472,.68))
	lot.fitting("grange","feed_buggy",Vector3(2.611,0,3.25),Basis(Vector3.UP,1.296))
	lot.solid("metal",Vector3(2.611,.442,3.25),Vector3(1.144,.862,.527),Basis(Vector3.UP,1.296))
	for side in [-1.,1.]:
		var at := Vector3(side*2.862,.003,4.082 if side>0. else .071)
		lot.fitting("grange","hay_fork",at,Basis(Vector3.BACK,-side*.151))
	lot.prop("+fertilizer_sacks",4.5,0,6)
	lot.prop("barrel",-4.4,0,6)
	lot.prop("crate",2.1,0,-7)
	# End-wall staging. The wheeled cart runs between the loft landing and
	# the right-hand trough. Keep the main lane free for a trailer.
	for side in [-1.,1.]:
		for x in [1.76,3.031]:
			lot.box("oak",side*x,2.036,-d+.268,.124,3.912,.148)
		lot.box("aged",side*2.417,2.211,-d+.488,1.587,.063,.536)
		lot.beam("tar",Vector3(side*1.759,1.832,-d+.263),Vector3(side*1.759,2.192,-d+.685),.064,.081)
		lot.beam("tar",Vector3(side*3.032,1.832,-d+.263),Vector3(side*3.032,2.192,-d+.685),.064,.081)
		lot.prop("+folded_burlap_sack",side*2.36,2.252,-d+.479,.042,false)
	for j in 3:
		lot.box("aged",0,1.86+j*.926,-d+.213,2*w-.43,.154,.079)
	lot.prop("+wheelbarrow",-5.223,0,2.428,.418)
	lot.prop("+fertilizer_sacks_split",4.717,0,-2.65,-.24,false)
	for n in 4:
		var spread := Vector3(-4.33-(n%2)*1.157,.232+(n/2)*.463,1.126)
		lot._bale(spread,false,8+n)
	lot.solid("wood",Vector3(-4.78,.455,1.126),Vector3(1.97,.914,.689))
	lot.prop("+mooring_rope_coil",2.42,0,5,0,false)
	lot.prop("+watering_can",4.36,0,1.1,0,false)
	lot.prop("+industrial_workbench",0,0,-8.42)
	lot.prop("+stepladder",-1.96,0,-5.32,.45)
	lot.prop("+folded_burlap_sack",2.35,0,1.1,0,false)
	lot.emit("hay",preload("res://scripts/world/terrain/cove_hay.gd").chaff(),Vector3.ZERO,Vector3.ONE,Basis.IDENTITY)
