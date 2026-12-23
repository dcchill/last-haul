extends RefCounted
## Fixed service fittings. Work off the existing bearings and leave every
## ground-level route and breakable opening on its surveyed clearance.
const Shop := preload("res://scripts/world/whiteout/fabrication.gd")
const ZINC := "metal_galv"
const IRON := "steel_dark"
const BONE := "metal_white"
const FIRE := "paint_orange"
const OAK := "wood_dark"
const ICE := "concrete_white"
const BLACK := "rubber"
var shell: MeshKit
var mid: MeshKit
var close: MeshKit
var code: String
var width: float
var height: float
var depth: float
var powered: bool

func fit(front, builder) -> void:
	code = front.code
	shell = front.skin
	mid = front.rail
	close = front.close
	width = front.width
	depth = front.depth
	height = front.height
	powered = not code.left(1) in builder.host.get_parent().conditions.facility.disabled
	_push(Vector3.BACK*depth,0)
	match code:
		"A01":
			_gallery()
		"D01":
			_headers()
		"F01","F02":
			_timber()
		"C02","F04":
			_drip(Vector3(0,3.49,4.74),12.13,.218)
			for side: int in [-1,1]:
				_diagonal(Vector3(side*5.81,3.56,.39),Vector3(side*5.81,3.14,4.52),BONE)
		"C03","G01","G03","G02","H02","E02":
			for x: float in [-3.92,3.92]:
				_disconnect(Vector3(x,1.564,2.375),true)
				var top := height-.94
				mid.box(FIRE,Vector3(x,top-.56,2.271),Vector3(.42,1.128,.364))
				for j in 4:
					mid.box(BONE,Vector3(x,top-.166-.264*j,2.461),Vector3(.383,.105,.025),0,Vector3(0,0,19))
	_pop()
	_push(-Vector3.BACK*depth,180)
	if code not in ["F06","C04"]:
		_rear()
	_pop()
	if code in ["B03","E03","E04","E05","G05","H05"]:
		for side: int in [-1,1]:
			_push(Vector3(width*side,0,0),side*90)
			_watch(side,builder)
			_pop()
	# Most service returns have no punched openings. The cable gallery,
	# helicopter crane and exposed stairs already occupy their own faces.
	if code in ["C02","C01","A01","D01","G01","G02","C03","G03","H02","F03","F05","E02","F04","D03","H01"]:
		var side := -1 if code in ["C01","D01","E02","F03","H02"] else 1
		var bay := -depth*.698
		if code=="D01":
			bay = -11.8
		elif code in ["C01","C02"]:
			bay = depth*.732
		elif code=="A01":
			bay = -13.4
		_push(Vector3(width*side,0,-bay*side),side*90)
		_riser(code in ["D01","H01","H02","D03"])
		_pop()

func _push(p: Vector3, yaw: int) -> void:
	for m: MeshKit in [shell,mid,close]:
		m.push_at(p,Vector3(0,yaw,0))

func _pop() -> void:
	for m: MeshKit in [shell,mid,close]:
		m.pop()

func _diagonal(a: Vector3,b: Vector3,mat: String) -> void:
	mid.tube(mat,a,b,.078,-1,12)
	var aim := a.direction_to(b)
	for end: Vector3 in [a,b]:
		mid.cyl(ZINC,end,.107,.195,12,aim)
		mid.box(IRON,end,Vector3(.271,.308,.243),.018)
		for x: int in [-1,1]:
			close.cyl(ZINC,end+Vector3.RIGHT*(.142*x),.057,.026,6,Vector3.RIGHT)

# A wind-scoured ridge forms along the plate and rolls over on the lee
# side. The three continuous folds share all their edge vertices.
func _drip(center: Vector3, length: float, rise: float) -> void:
	var count := ceili(length/.307)
	var prev := PackedVector3Array()
	for i in count+1:
		var u := float(i)/count
		var x := (u-.5)*length
		var wave := .51+.27*sin(x*2.19+center.x)+.21*sin(x*4.38+center.z)+.09*sin(x*13.303)
		var h := rise*clampf(wave,.097,1.)*smoothstep(.0,.08,minf(u,1.-u))
		var p := center+Vector3.RIGHT*x
		var strip := PackedVector3Array([p+Vector3(0,-.084,-.51),p+Vector3(0,.059+h,-.131),p+Vector3(0,h*.27,.054+h*.415),p+Vector3(0,-.067-h*.736,-.019)])
		if i>0:
			for j in 3:
				shell.quad(ICE,prev[j],prev[j+1],strip[j+1],strip[j],Vector3.UP if j<2 else Vector3.BACK)
		if h>.114 and i%3!=0:
			var tip := p+Vector3(0,-.021,.018)
			mid.tube(ICE,tip,tip+Vector3(.018,-h*(1.06+.65*cos(i)),.022),h*.253,.004,8)
		prev = strip

func _gallery() -> void:
	# Ash screens wrap the cheek walls of the executive porte-cochère.
	# Slimmer bronze fins above let the boardroom lights read through.
	for side: int in [-1,1]:
		var p := Vector3(side*4.92,0,4.55)
		shell.box(IRON,p+Vector3.UP*.294,Vector3(.788,.605,.213),.036)
		for i in 7:
			var slat := p+Vector3((i-3)*.097,2.1,.106)
			shell.box("wood",slat,Vector3(.051,3.117,.25),.006,Vector3(0,-19*side,0))
		for i in 23:
			var slat := Vector3(side*4.485,1.987,.24+i*.19)
			mid.box(OAK,slat,Vector3(.168,3.327,.122),.007,Vector3(0,14*side,0))
		for y: float in [.369,1.72,3.63]:
			mid.box(IRON,Vector3(side*4.467,y,2.37),Vector3(.219,.083,4.39))
		var lamp := Vector3(side*4.92,2.752,4.799)
		mid.box(IRON,lamp,Vector3(.274,1.224,.177),.034)
		mid.box("light_warm" if powered else ZINC,lamp+Vector3.BACK*.084,Vector3(.174,1.093,.041),.008)
		for j in 7:
			close.box(ZINC,lamp+Vector3(0,.134*(j-3),.124),Vector3(.236,.017,.051))
		var bracket := Vector3(side*4.94,3.804,7.24)
		_diagonal(p+Vector3(0,2.652,.19),bracket,"wood")
		shell.box(OAK,p+Vector3(0,3.788,1.492),Vector3(.326,.311,3.086),.018)
		for j in 3:
			# Steel inside a timber glulam saddle, two bolts per strap.
			var stop := bracket-Vector3.BACK*(j*1.217)
			mid.box(IRON,stop,Vector3(.351,.397,.126))
			for s: int in [-1,1]:
				close.cyl(ZINC,stop-Vector3.UP*.188+Vector3.RIGHT*.114*s,.022,.052,6)
		for off: float in [2.91,3.67,4.43,5.19]:
			mid.box("wood",Vector3(side*off,4.517,7.702),Vector3(.047,.689,.126))
	_drip(Vector3(0,5.02,7.659),12.46,.417)
	_drip(Vector3(-13.61,8.35,6.596),43.19,.314)
	_drip(Vector3(-13.61,16.372,7.022),43.19,.641)
	for x: float in [-34.49,-28.1,-11.12,7.4]:
		for i in 3:
			var fin := Vector3(x+(i-1)*.362,12.437,4.94)
			shell.box(OAK,fin,Vector3(.132,6.817,.54),.007,Vector3(0,-14,0))
			for y: float in [9.11,11.72,15.24]:
				shell.box(ZINC,Vector3(fin.x,y,4.72),Vector3(.197,.092,.792))

func _timber() -> void:
	var staff := code=="F01"
	var z := 1.45 if staff else 1.68
	var x := 4. if staff else 6.
	for side: int in [-1,1]:
		var pillar := Vector3(x*side,0,z)
		for y: float in [.223,3.516,7.121]:
			shell.box(IRON,pillar+Vector3.UP*y,Vector3(.472,.339,.468))
			for i: int in [-1,1]:
				close.cyl(ZINC,pillar+Vector3(.125*i,y,.251),.031,.043,6,Vector3.BACK)
		for i in 2:
			var at := pillar+Vector3(0,2.194+i*3.6,.038)
			var end := at+Vector3(1.431*side,1.194,0)
			mid.box(OAK,at.lerp(end,.5),Vector3(1.966,.214,.26),.009,Vector3(0,0,39.852*side))
			mid.box(IRON,end,Vector3(.362,.243,.324))
	_drip(Vector3(0,3.713,1.973 if staff else 2.836),2*width+.5,.217)

func _headers() -> void:
	for side: int in [-1,1]:
		var post := Vector3(5.9*side,0,1.26)
		for i in 2:
			var riser := post+Vector3((.41+.49*i)*side,0,.081)
			Shop.line(shell,FIRE if i==0 else ZINC,[riser-Vector3.BACK*1.45+Vector3.UP*.574,riser+Vector3.UP*.574,riser+Vector3.UP*9.142,riser+Vector3.UP*9.142-Vector3.BACK*1.42],.166)
			for y: float in [1.178,4.337,7.831]:
				Shop.flange(mid,close,riser+Vector3.UP*y,Vector3.UP,.166,10)
		for y: float in [1.487,4.607,8.223]:
			mid.box(IRON,post+Vector3(.58*side,y,-.186),Vector3(1.28,.122,.26))
		_diagonal(Vector3(side*3.851,5.575,.247),Vector3(side*3.851,3.74,4.177),FIRE)
	_drip(Vector3(0,3.86,4.404),8.09,.284)

func _rear() -> void:
	_drip(Vector3(0,3.377,1.809),4.11,.233)
	# Redundant de-icing loops feed a signed, lockable isolator. The
	# discharge grille points down below the service canopy.
	var side := -1 if code in ["B01","F03","H02","D03","E01"] else 1
	var start := Vector3(side*1.824,1.572,.237)
	_disconnect(start,code in ["D01","H01","H02","C03","G01","G02","E02"])
	for i in 2:
		var a := start+Vector3(.117*(i-.5),.186,-.134)
		Shop.line(mid,ZINC,[a,Vector3(a.x,2.784,a.z),Vector3(a.x,2.784,1.192),Vector3(a.x,3.,1.192)],.026,8)
		var b := start+Vector3(.117*(i-.5),-.18,-.13)
		Shop.line(mid,IRON,[b,Vector3(b.x,.472,.107),Vector3(b.x,.472,-.096)],.034,9)
	var lodge := code in ["F01","F02","F03","F05","F07","A02","A01"]
	var freight := code.left(1) in ["G","D","H"] or code in ["C03","E02"]
	var medical := code in ["C02","F04","C01"]
	var tone := OAK if lodge else IRON
	if freight or lodge or medical:
		for end: int in [-1,1]:
			var x := 1.782*end
			var at := Vector3(x,2.697,1.593)
			if lodge:
				mid.box("wood",at+Vector3(0,-.072,-.034),Vector3(.959,.568,.177),.025)
				for i in 6:
					mid.box(OAK,at+Vector3(.148*(i-2.5),-.078,.048),Vector3(.04,.526,.049))
				mid.box(IRON,at+Vector3(0,-.364,.03),Vector3(.977,.059,.161))
				mid.box(OAK,at+Vector3(0,.491,.184),Vector3(1.28,.328,.158),.015)
				mid.tube(OAK,at+Vector3(-end*.41,.03,-1.314),at+Vector3(.31*end,.202,.054),.116,-1,8)
			elif freight:
				mid.box(FIRE,at,Vector3(1.138,.617,.187),.026)
				for i in 4:
					mid.box(IRON,at+Vector3(.247*(i-1.5),0,.104),Vector3(.136,.527,.047),0,Vector3(0,0,23*end))
				mid.box(IRON,at+Vector3(0,.521,.01),Vector3(1.271,.292,.422),.031)
				mid.box("light_amber" if powered else ZINC,at+Vector3(0,.511,.232),Vector3(.924,.113,.032),.018)
			else:
				mid.box(BONE,at,Vector3(1.171,.664,.163),.053)
				mid.box(IRON,at+Vector3(0,0,.092),Vector3(.491,.491,.096),.041)
				for j in 2:
					mid.box("light_cool" if powered else BONE,at+Vector3.BACK*.157,Vector3(.333,.098,.048),.008,Vector3(0,0,90*j))
	for s: int in [-1,1]:
		var bar := Vector3(1.942*s,2.899,.823)
		mid.box(tone,bar,Vector3(.13,.133,1.634))
		mid.tube(tone,bar+Vector3(0,-.603,-.677),bar+Vector3(0,-.019,.624),.053,-1,12)
		mid.box(IRON,bar+Vector3(0,-.625,-.75),Vector3(.155,.214,.151))
	if width>13 and height>=5 and code not in ["F02","G04","H01"]:
		# Return-air raceway above the lower-bank windows.
		var y := 3.499 if height<6 or code in ["F01","A01"] else 3.963
		if code=="D01":
			y = 6.148
		var span := minf(width-5.76,15.05)
		var x := side*(3.843+span*.5)
		var duct := Vector3(x,y,.577)
		shell.box(ZINC,duct,Vector3(span,.553,.946),.054)
		_drip(duct+Vector3(0,.263,.46),span,.19)
		var n := ceili(span/1.63)
		for j in n:
			var rib := duct+Vector3.RIGHT*(span*((j+.5)/n-.5))
			mid.box(IRON,rib,Vector3(.082,.624,1.01))
			mid.tube(IRON,rib+Vector3(0,-.284,.33),rib+Vector3(0,-.634,-.572),.049,-1,9)
		for s: int in [-1,1]:
			var vent := duct+Vector3(s*(span*.5-.76),0,.508)
			mid.box(IRON,vent,Vector3(1.308,.512,.108))
			for k in 5:
				mid.box(ZINC,vent+Vector3(0,.086*(k-2),.085),Vector3(1.192,.037,.131),0,Vector3(-19,0,0))

func _disconnect(p: Vector3,heavy: bool) -> void:
	mid.box(IRON,p-Vector3.BACK*.107,Vector3(.432,.689,.262),.026)
	mid.box(FIRE if heavy else BONE,p+Vector3.BACK*.029,Vector3(.394,.649,.056),.016)
	mid.box(IRON,p+Vector3(0,.141,.067),Vector3(.286,.214,.031),.006)
	for j in 5:
		close.box(ZINC,p+Vector3(0,.14+.035*(j-2),.097),Vector3(.245,.017,.041),0,Vector3(-27,0,0))
	close.cyl(IRON,p+Vector3(0,-.116,.082),.097,.047,20,Vector3.BACK)
	close.box(FIRE,p+Vector3(0,-.116,.124),Vector3(.048,.152,.083),.012,Vector3(0,0,27))
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			close.cyl(ZINC,p+Vector3(.162*s,.282*t,.067),.011,.021,6,Vector3.BACK)

func _riser(heavy: bool) -> void:
	var d := .941 if heavy else .711
	var r := .261 if heavy else .142
	var shift := .745 if heavy else .518
	var top := height+(2.35 if heavy else 1.34)
	for j in (3 if heavy else 2):
		var p := Vector3((j-1)*shift,0,d)
		Shop.line(shell,FIRE if heavy and j==0 else ZINC,[p+Vector3(0,.662,-d-.11),p+Vector3.UP*.662,p+Vector3.UP*top,p+Vector3(0,top,-2.11),p+Vector3(0,height-.061,-2.11)],r)
		for y: float in [1.48,height-1.03,top-.659]:
			Shop.flange(mid,close,p+Vector3.UP*y,Vector3.UP,r,9)
		shell.cyl(ICE,p+Vector3(0,top+r,-1.1),r*.37,1.314,10,Vector3.BACK)
	var n := ceili(height/2.67)
	for j in n:
		var p := Vector3(0,1.19+j*(height-1.76)/n,.46)
		mid.box(IRON,p,Vector3(2.276 if heavy else 1.493,.177,.997))
		for s: int in [-1,1]:
			var x := 1.014*s if heavy else .655*s
			mid.tube(IRON,p+Vector3(x,0,.413),p+Vector3(x,-.55,-.383),.066,-1,10)

# The small outstations have blind sides. Wall sleeves feed the rooftop
# weather head, traced sample inlet and defrost cabinet at the cargo shed.
func _watch(side: int,builder) -> void:
	var base := Vector3(-1.085 if code=="H05" else -depth*.483,2.061,.297)
	var intake := code in ["B03","E04","G05"]
	shell.box(IRON,base,Vector3(2.286,1.372,.391),.043)
	mid.box(ZINC,base+Vector3.BACK*.189,Vector3(2.212,1.284,.107),.019)
	if side>0 and code!="G05":
		var plate := base+Vector3.BACK*.263
		mid.box("metal_blue",plate,Vector3(2.131,1.182,.069))
		builder.label_at(code,mid.xform*(plate+Vector3.BACK*.051),deg_to_rad(90*side),.684,89.)
	else:
		for j in 2:
			var at := base+Vector3(.982*(j-.5),0,.26)
			mid.box(IRON,at,Vector3(.919,1.055,.075))
			for i in 9:
				mid.box(ZINC,at+Vector3(0,(i-4)*.107,.109),Vector3(.892,.049,.186),0,Vector3(-24,0,0))
	_drip(base+Vector3(0,.692,.232),2.245,.139)
	for j in 2:
		var root := Vector3(.49+.335*j,0,.375)
		var top := height+(.923 if intake and j==0 else .627)
		Shop.line(shell,FIRE if intake and j==1 else ZINC,[root+Vector3(0,.544,-.433),root+Vector3.UP*.544,root+Vector3.UP*top,root+Vector3(0,top,-1.27),root+Vector3(0,height,-1.27)],.092)
		for y: float in [.937,2.773]:
			mid.box(IRON,root+Vector3(0,y,-.147),Vector3(.185,.096,.473))
			mid.cyl(IRON,root+Vector3.UP*y,.123,.101,12)
	_disconnect(Vector3(depth*.556,1.632,.274),code in ["E04","G05"])
