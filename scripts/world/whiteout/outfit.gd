extends RefCounted
## Near work in the local frame of a furnished room. +Z is the door.
## Repeated bench accessories are resident once, with one batch per sector.
const DARK := "steel_dark"
const ZINC := "metal_galv"
const WHITE := "metal_white"
const ORANGE := "paint_orange"
const SLATE := "metal_blue"
const WOOD := "wood_dark"
const COOL := "light_cool"
const WARM := "light_warm"
const Furniture := preload("res://scripts/world/whiteout/furniture.gd")
static var modules := {}
var m: MeshKit
var host: Node3D
var code: String
var powered: bool
var ink := preload("res://scripts/world/whiteout/paper.gd").new()
var serial := 0
var boards := 0
var role_name := ""

func _init(kit: MeshKit,group: Node3D,block: Node3D) -> void:
	m = kit
	host = group
	code = block.code
	powered = block.level=="B3" or not code.left(1) in block.get_parent().conditions.facility.disabled

func workstations(items: Dictionary) -> void:
	var groups := {}
	for kind in ["lab_bench","conference_table","rack_pallet","hospital_bed"]:
		if not items.has(kind):
			continue
		if kind!="lab_bench":
			groups[kind] = items[kind]
			continue
		# Retain the open microscope and sink between enclosed benches.
		# Only the enclosed fronts carry a transfer tag.
		for i in items[kind].size():
			var xf: Transform3D = items[kind][i]
			var key := "electronics" if code in ["C01","C03"] else "lab_bench"
			if i%2==1:
				key = "open_bench"
			elif code in ["C02","B2-04"]:
				_custody(xf,i)
			groups.get_or_add(key,[]).append(xf)
	for key in groups:
		if not modules.has(key):
			var source := MeshKit.new()
			match key:
				"lab_bench","electronics","open_bench": _instrument(source,key)
				"conference_table": _meeting(source)
				"rack_pallet": _freight(source)
				"hospital_bed": _bed(source)
			modules[key] = source.build()
			Mats.make_still(modules[key])
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = modules[key]
		batch.instance_count = groups[key].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,groups[key][i])
		var fixture := MultiMeshInstance3D.new()
		fixture.name = "Detail_"+key
		fixture.multimesh = batch
		fixture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fixture.visibility_range_end = 46
		fixture.visibility_range_end_margin = 4
		host.add_child(fixture)

func _custody(transform: Transform3D,index: int) -> void:
	# A signed release tag on the steel lip. One consignment is on hold.
	m.push(transform)
	var hold := index%5==0
	var p := Vector3(-.569,1.63,.421)
	m.box("medical_red" if hold else SLATE,p,Vector3(1.16,.088,.015))
	var label := Label3D.new()
	label.text = "HELIX    /    %03d    /    "%(index+1)+("TRANSFER HOLD" if hold else "RETURN TO B2")
	label.font_size = 56
	label.pixel_size = .00079
	label.outline_size = 0
	label.transform = m.xform*Transform3D(Basis.IDENTITY,p+Vector3.BACK*.012)
	label.visibility_range_end = 6.5
	host.add_child(label)
	if hold:
		m.push_at(Vector3(.64,.62,.411),Vector3(0,0,-16))
		m.box("medical_red",Vector3.ZERO,Vector3(.57,.058,.019))
		for j in 9:
			m.box("paper",Vector3((j-4)*.06,0,.011),Vector3(.017,.051,.006),0,Vector3(0,0,29))
		m.pop()
	m.pop()

func _instrument(kit: MeshKit,kind: String) -> void:
	# Counter depth is 800 mm. The shelf rests on the two corner uprights.
	for s in [-1,1]:
		kit.box(ZINC,Vector3(1.132*s,1.32,-.289),Vector3(.058,.78,.061),.008)
		kit.box(ZINC,Vector3(1.132*s,1.58,-.294),Vector3(.065,.078,.367))
	for j in 4:
		var p := Vector3(-.85+j*.57,.467,.38)
		kit.box(WHITE,p,Vector3(.471,.72,.024),.009)
		kit.box("rubber",p+Vector3(0,.238,.014),Vector3(.209,.052,.018),.006)
		kit.box(ZINC,p+Vector3(0,.249,.03),Vector3(.218,.018,.034),.004)
		kit.box(SLATE,p+Vector3(.124,.107,.017),Vector3(.139,.052,.01))
	kit.box(DARK,Vector3(0,1.679,-.287),Vector3(2.31,.138,.27),.025)
	kit.box(COOL,Vector3(0,1.612,-.128),Vector3(2.17,.042,.079))
	if kind=="open_bench":
		return
	if kind=="electronics":
		var p := Vector3(.086,1.325,-.221)
		kit.box(SLATE,p,Vector3(.94,.474,.24),.031)
		kit.box(DARK,p+Vector3(-.147,0,.139),Vector3(.557,.366,.065),.019)
		for j in 24:
			var pt := p+Vector3(-.39+j*.021,.073*sin(j*.7),.174)
			kit.box("screen",pt,Vector3(.018,.043,.012))
		for i in 3:
			for j in 3:
				kit.cyl(ZINC,p+Vector3(.207+i*.084,.105-j*.103,.151),.031,.053,12,Vector3.BACK)
		kit.box(ZINC,p-Vector3.UP*.284,Vector3(.734,.129,.106))
		return
	# Enclosed inspection head with a rolled lip, recessed face seal,
	# paired port rings and a separate control pod at the right jamb.
	kit.box("glass_blue",Vector3(0,1.273,.366),Vector3(2.26,.636,.029))
	kit.box("plastic_grey",Vector3(0,1.631,.015),Vector3(2.373,.108,.797),.022)
	for x in [-1.138,1.138]:
		kit.box(ZINC,Vector3(x,1.29,.324),Vector3(.075,.748,.114),.015)
		kit.box("glass_blue",Vector3(x,1.31,.012),Vector3(.023,.64,.64))
	kit.box(ZINC,Vector3(0,.986,.35),Vector3(2.37,.077,.099),.011)
	for x in [-.61,-.13,.34,.81]:
		var q := Vector3(x,1.251,.376)
		kit.cyl(ZINC,q,.141,.061,24,Vector3.BACK)
		kit.cyl("rubber",q+Vector3.BACK*.036,.114,.039,24,Vector3.BACK)
		for j in 8:
			kit.cyl(DARK,q+Vector3(cos(j*PI/4)*.127,sin(j*PI/4)*.127,.035),.009,.014,6,Vector3.BACK)
	kit.box(DARK,Vector3(-.91,1.316,.417),Vector3(.241,.366,.088),.015)
	kit.box(SLATE,Vector3(-.91,1.382,.464),Vector3(.184,.109,.019))
	for j in 5:
		var length := .013+j*.012
		kit.box("screen",Vector3(-.961+j*.026,1.349+length*.5,.476),Vector3(.013,length,.006))
	kit.box(ORANGE,Vector3(-.91,1.483,.464),Vector3(.221,.022,.012))
	for j in 16:
		kit.box(ZINC,Vector3(.443+.036*j,1.629,.416),Vector3(.012,.069,.015))
	for x in [-.61,-.13,.34,.81]:
		kit.cyl(DARK,Vector3(x,1.251,.437),.103,.017,20,Vector3.BACK)
		kit.cyl("rubber",Vector3(x,1.251,.448),.088,.014,20,Vector3.BACK)
		kit.box(ZINC,Vector3(x,1.168,.464),Vector3(.086,.039,.028),.005)
	for j in 3:
		kit.cyl(ZINC,Vector3(-.967+j*.057,1.235,.471),.021,.046,10,Vector3.BACK)

func _meeting(kit: MeshKit) -> void:
	for j in 4:
		for s in [-1,1]:
			var p := Vector3(-1.51+j,.775,.427*s)
			kit.box("leather",p,Vector3(.51,.012,.327),.005)
			if (s==1 and j!=1) or (s==-1 and j==2):
				kit.push_at(p+Vector3(.042,.016,.021),Vector3(0,11*j-14,0))
				kit.box("paper",Vector3.ZERO,Vector3(.29,.014,.209))
				for line in 5:
					kit.box("cardboard",Vector3(.015,.008,.062-line*.021),Vector3(.216,.002,.003))
				kit.tube(SLATE,Vector3(-.11,.016,.082),Vector3(-.09,.016,-.057),.006)
				kit.pop()
			var button: Vector3 = p-Vector3.BACK*.246*s
			kit.box(DARK,button,Vector3(.119,.031,.098),.013)
			var neck := button+Vector3(0,.154,s*.074)
			kit.tube(ZINC,button,neck,.006)
			kit.tube("rubber",neck,neck+Vector3(.028,.017,s*.04),.014)
	kit.box(DARK,Vector3(0,.783,0),Vector3(1.291,.027,.115),.007)
	kit.box(ZINC,Vector3(0,.801,0),Vector3(1.214,.013,.063))

func _bed(kit: MeshKit) -> void:
	for s in [-1,1]:
		var p := Vector3(.461*s,.64,.164)
		kit.box(ZINC,p,Vector3(.039,.073,1.34))
		kit.box(WHITE,p+Vector3.UP*.173,Vector3(.051,.073,1.36),.017)
		for j in 8:
			kit.box(ZINC,p+Vector3(0,.086,j*.181-.634),Vector3(.017,.17,.019))
		kit.box(SLATE,p+Vector3(.017*s,.142,.612),Vector3(.053,.151,.094),.011)

func _freight(kit: MeshKit) -> void:
	for y in [.34,1.84,3.33]:
		kit.box(ORANGE,Vector3(0,y,.56),Vector3(2.86,.1,.062))
		for x in [-1.17,1.17]:
			var p := Vector3(x,y,.605)
			kit.box("paper",p,Vector3(.241,.078,.021))
			for j in 9:
				kit.box(DARK,p+Vector3(-.091+j*.014,0,.013),Vector3(.004+j%3*.003,.047,.005))

func treatment(role: String, title: String, width: float,depth: float,height: float,closed: bool) -> void:
	serial = Furniture.room_style(role,title,hash(code+title+str(m.xform.origin))%10007)
	boards = 0
	role_name = role
	var y := height-.28
	var x := width*.5
	var z := depth*.5
	if code=="C04":
		if title=="Dirty change":
			_aprons(.058,-z+.151,true)
		elif title=="Showers":
			_aprons(-1.16,-z+.151,false)
			# Soap and folded stock wait above the dry end, away from the hose.
			m.box(ZINC,Vector3(-1.19,2.163,-z+.259),Vector3(1.53,.041,.357),.007)
			for side: int in [-1,1]:
				m.tube(DARK,Vector3(-1.19+.671*side,1.98,-z+.055),
					Vector3(-1.19+.671*side,2.145,-z+.369),.016)
			for i in 3:
				m.box("pbr_fabric_white",Vector3(-1.47,2.219+.07*i,-z+.272),Vector3(.549,.071,.272),.026)
			for i in 2:
				var p := Vector3(-.958+.193*i,2.183,-z+.26)
				m.cyl("plastic_white",p+Vector3.UP*.103,.074,.209,22)
				m.tube("plastic_white",p+Vector3.UP*.206,p+Vector3.UP*.232,.074,.032,22)
				m.cyl(SLATE,p+Vector3.UP*.245,.036,.033,16)
				m.cyl("pbr_fabric_tan",p+Vector3.UP*.12,.075,.082,22)
	if code=="A01" and title=="Lockers":
		m.push_at(Vector3(-1.96,1.73,-z+.15))
		_pegs()
		m.pop()
	if code=="C03" and title=="Workshop":
		var rack := Vector3(2.29,1.91,-z+.167)
		m.box(SLATE,rack,Vector3(1.42,1.35,.14),.033)
		for j in 2:
			var pos := rack+Vector3(0,.41-.55*j,.093)
			m.box(DARK,pos,Vector3(1.33,.094,.116))
			for i in 7:
				if j==0 and i==3:
					continue
				var tool := pos+Vector3((i-3)*.181,.027,.091)
				m.cyl(ZINC,tool,.037+.005*i,.052,10,Vector3.BACK)
				m.cyl(DARK,tool+Vector3.BACK*.03,.024+.003*i,.024,8,Vector3.BACK)
				m.tube(ZINC,tool,tool-Vector3.UP*(.253+i*.024),.026)
				m.cyl(ORANGE if j==0 else "rubber",tool-Vector3.UP*(.174+i*.024),.043,.16,10)
		var p := Vector3(1.21,2.83,-z+1.01)
		for s in [-1,1]:
			m.tube(ZINC,p+Vector3(.89*s,0,0),Vector3(p.x+.89*s,y,p.z),.034)
		m.box(DARK,p,Vector3(2.11,.184,.41),.032)
		m.box(COOL if powered else DARK,p-Vector3.UP*.094,Vector3(1.87,.044,.34))
		var lamp := OmniLight3D.new()
		lamp.position = m.xform*(p+Vector3(0,-.22,.26))
		lamp.omni_range = 3.81
		lamp.light_color = Color(.89,.92,1)
		lamp.light_energy = 2.68 if powered else 0.0
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 21
		host.add_child(lamp)
	var tone := WARM if powered else "light_amber"
	var direction := -1 if hash(title)%2 else 1
	if role in ["suite","lounge","refuge","bedroom","twin","executive","conference","reception","office","staff","canteen"]:
		var lining := WOOD if code.left(1) in ["A","F"] else SLATE
		var panels := ceili(width/1.7)
		for j in panels:
			m.box(lining,Vector3(width*((j+.5)/panels-.5),y-.044,0),Vector3(.076,.099,depth-.24))
		for s in [-1,1]:
			m.box(lining,Vector3((x-.18)*s,y-.18,0),Vector3(.152,.37,depth-.24))
			m.box(lining,Vector3(0,y-.22,(z-.196)*s),Vector3(width-.24,.36,.136))
		if role in ["conference","executive","suite","lounge","twin","bedroom"]:
			for s in [-1,1]:
				m.box(tone,Vector3((x-.29)*s,y-.21,0),Vector3(.053,.027,depth-.71))
				m.box(lining,Vector3((x-.145)*s,.14,0),Vector3(.078,.244,depth-.27))
			if closed and role!="twin" and serial%3!=0:
				_picture(Vector3(0,1.82,-z+.17),minf(2.41,width*.47))
		if closed and role in ["reception","refuge"] and width>=3.2:
			_board(Vector3(0,1.81,-z+.18),true)
			for s in [-1,1]:
				m.box(lining,Vector3(s*1.41,1.76,-z+.174),Vector3(.17,2.33,.13))
				m.box(tone,Vector3(s*1.41,1.79,-z+.248),Vector3(.052,1.67,.033))
	elif role in ["lab","clinic","decon","triage","cold","ward","theatre","isolation","dispensary","kitchen","wash"]:
		for s in [-1,1]:
			m.box(WHITE,Vector3((x-.43)*s,y-.18,0),Vector3(.5,.37,depth-.26))
			m.box(SLATE,Vector3((x-.43)*s,y-.377,0),Vector3(.29,.041,depth-.27))
			for i in ceili(depth/2.2):
				m.box(COOL if powered else tone,Vector3((x-.43)*s,y-.402,(depth-.4)*((i+.5)/ceili(depth/2.2)-.5)),Vector3(.148,.028,.76))
		for j in ceili(depth/1.28):
			m.box("metal_grey",Vector3(0,y-.054,(depth-.25)*((j+.5)/ceili(depth/1.28)-.5)),Vector3(width-.53,.12,.037))
		if closed and role not in ["wash","cold","dispensary"] and serial%3!=1:
			_board(Vector3(0,1.94,-z+.181),true)
	elif role in ["custody","watch","hardware","control","links","compute","records"] or title=="Shift desk":
		var top := minf(y-.38,3.63)
		m.box(DARK,Vector3(0,top,-z+.34),Vector3(width-.26,.37,.47))
		for s in [-1,1]:
			m.tube(ZINC,Vector3(x*.81*s,top,-z+.31),Vector3(x*.81*s,y,-z+.31),.046)
		if closed and width>4.4 and role not in ["compute","hardware"] and serial%2==0:
			_board(Vector3(0,2.05,-z+.185),false)
		for j in range(1,int(depth),2):
			m.box(SLATE,Vector3((x-.23)*direction,y-.18,j-z),Vector3(.211,.34,.89))
	else:
		var beam := minf(y-.29,5.28)
		for i in ceili(depth/3.91):
			var at := Vector3(0,beam,depth*((i+.5)/ceili(depth/3.91)-.5))
			m.box(DARK,at,Vector3(width-.24,.26,.19))
			m.box(ZINC,at-Vector3.UP*.13,Vector3(width-.26,.046,.29))
			for s in [-1,1]:
				m.tube(DARK,at+Vector3(x*.82*s,0,0),at+Vector3(x*.82*s,y-beam,0),.034)
		var duct := Vector3((x-.85)*direction,beam-.34,0)
		m.box("metal_grey",duct,Vector3(.61,.41,depth-.24))
		for i in range(1,int(depth),2):
			m.box(DARK,duct+Vector3(0,0,i-z),Vector3(.66,.46,.083))
		if closed and width>4.31:
			m.box(SLATE,Vector3(0,2.64,-z+.158),Vector3(width-.25,.39,.058))
			m.box(ORANGE,Vector3(-x+.63,2.64,-z+.196),Vector3(.47,.39,.047))
	if height>=4.7 and width>=7.0 and title!="Shift desk":
		_upper(role,width,depth,y)
	if code in ["E03","E04","E05","F07","F05","D04","A02"] and closed and width>5.3:
		_station(width,depth,title)
	if title=="Shift desk":
		_shift(width,depth,y)
	if title=="Shift desk" or (width>7 and role in ["freight","thermal","lab","control","watch","links","power","cold","cooling","compute","water","fabrication","transit"]):
		var pos := Vector3(0,minf(2.86,y-.43),-.29*depth)
		m.box(DARK,pos,Vector3(3.04,.52,.086),.028)
		m.box(ORANGE,pos+Vector3(-1.39,0,.046),Vector3(.136,.44,.026))
		for side in [-1,1]:
			m.tube(ZINC,pos+Vector3(1.19*side,.23,0),pos+Vector3(1.19*side,y-pos.y,0),.015)
		var label := Label3D.new()
		label.text = ("HELIX" if code=="C02" else code)+"   /   "+title.to_upper()
		if role=="compute" and code.begins_with("B3-"):
			label.text = "EIDOS    /    "+title.to_upper()
		label.font_size = 80
		label.pixel_size = minf(.00242,.053/label.text.length())
		label.outline_size = 0
		label.shaded = true
		label.transform = m.xform*Transform3D(Basis.IDENTITY,pos+Vector3(.076,0,.058))
		label.visibility_range_end = 24
		host.add_child(label)

# Rolled cork, narrow retaining lip, thumbtacks and separate sheets.
# Give each workplace a different mix of maps and live forms.
func _board(p: Vector3,clinical: bool) -> void:
	var variation := serial+boards*3
	boards += 1
	var survey := not clinical or (role_name=="office" and variation%2==0)
	var w := (1.73 if survey else 1.18)+.17*(variation%3)
	m.push_at(p)
	m.box("pbr_wood_dark" if survey else "pbr_metal_painted_blue",Vector3.ZERO,Vector3(w,.953,.062),.009)
	m.box("pbr_fabric_tan" if survey else "pbr_metal_painted_beige",Vector3.BACK*.033,Vector3(w-.064,.887,.013))
	m.box("pbr_stainless_brushed",Vector3(0,-.465,.049),Vector3(w-.021,.022,.067),.004)
	if survey:
		var sheet := Vector3(-w*.5+.473,.011,.046)
		m.box("pbr_paper_offwhite",sheet,Vector3(.796,.805,.006))
		var chart := {"A":0,"B":2,"F":3}.get(code.left(1),1) as int
		ink.sheet(m.xform,sheet+Vector3.BACK*.006,Vector2(.792,.801),chart)
		for x in [-.367,.367]:
			m.cyl(DARK,sheet+Vector3(x,.374,.011),.012,.015,8,Vector3.BACK)
	var count := 2+variation%2 if survey else 3+variation%3
	for j in count:
		var x := -w*.5+(.887 if survey else .062)+.163+(j%3)*.321
		var y := .188-.38*floorf(j/3.0)+.039*sin(variation+j*2.0)
		if j==2 and survey and w<1.95:
			x -= .354
			y -= .4
		m.push_at(Vector3(x,y,.056+j*.002),Vector3(0,0,4*sin(variation*2.0+j*5)))
		var form := 4+posmod(variation+j*3,8)
		m.box("pbr_paper_offwhite",Vector3.ZERO,Vector3(.244,.325,.006))
		ink.sheet(m.xform,Vector3.BACK*.005,Vector2(.243,.324),form)
		m.cyl("medical_red" if j==0 else DARK,Vector3(0,.143,.013),.012,.016,10,Vector3.BACK)
		m.pop()
	m.pop()

func _picture(p: Vector3,width: float) -> void:
	var pair := width>1.9 and serial%3==0
	var w := .81 if pair else minf(width,1.47)
	for j in (2 if pair else 1):
		var at := p+Vector3((j-.5)*.96 if pair else .0,0,0)
		var h := w*.5625
		m.box("pbr_wood_dark",at,Vector3(w,h,.071),.01)
		m.box("pbr_paper_offwhite",at+Vector3.BACK*.034,Vector3(w-.051,h-.052,.013))
		ink.photo(m.xform,at+Vector3.BACK*.045,w-.172,serial+j+boards)
	boards += 1

func _pegs() -> void:
	m.box("pbr_wood_oak",Vector3.ZERO,Vector3(1.26,.134,.043),.006)
	for j in 5:
		var p := Vector3(.248*(j-2),-.023,.021)
		m.box("pbr_stainless_brushed",p+Vector3.UP*.023,Vector3(.046,.082,.012),.005)
		m.tube(DARK,p,p+Vector3(0,.02,.079),.01)
		m.cyl(ZINC,p+Vector3(0,.046,.077),.014,.066)
		if j==serial%5:
			for s in [-1,1]:
				m.box("pbr_fabric_blue",p+Vector3(.03*s,-.236,.059+.017*s),Vector3(.117,.541,.019),.008)
				m.box("pbr_fabric_tan",p+Vector3(.03*s,-.46,.059+.017*s),Vector3(.118,.039,.024))

func _post_rack() -> void:
	# Letters lean against the back of shallow, labelled steel pockets.
	m.box(DARK,Vector3(0,-.113,.003),Vector3(1.962,1.244,.066),.012)
	m.box(SLATE,Vector3(0,.422,.053),Vector3(1.934,.146,.063),.01)
	var label := Label3D.new()
	label.text = "B O R E A L I S      /      "+code+"      /      I N T E R N A L    M A I L"
	label.shaded = true
	label.font_size = 52
	label.pixel_size = .00115
	label.outline_size = 0
	label.transform = m.xform.translated_local(Vector3(0,.422,.087))
	label.visibility_range_end = 10
	host.add_child(label)
	for j in 7:
		m.box(ZINC,Vector3((j-3)*.317,-.195,.089),Vector3(.017,1.073,.141))
	for row in 4:
		var y := .089-.266*row
		m.box(ZINC,Vector3(0,y,.089),Vector3(1.92,.018,.141))
		for col in 6:
			var x := (col-2.5)*.317
			var i := row*6+col+(2 if code=="F02" else 0)
			if i%5 in [0,2]:
				m.push_at(Vector3(x,y+.107,.091),Vector3(-18,0,(i%3-1)*4))
				m.box("cardboard" if i%3 else "paper",Vector3.ZERO,Vector3(.246,.191,.016),.003)
				m.box("paper",Vector3(-.042,.047,.01),Vector3(.113,.049,.005))
				m.box(SLATE,Vector3(.084,.058,.01),Vector3(.039,.04,.005))
				m.pop()
			var front := Vector3(x,y+.071,.152)
			m.box(SLATE,front,Vector3(.303,.135,.024),.006)
			m.box(ZINC,front+Vector3.BACK*.013,Vector3(.173,.067,.011),.005)
			m.box("paper",front+Vector3.BACK*.021,Vector3(.152,.049,.007))
			for j in 2:
				m.box(DARK,front+Vector3(-.013,.009-.017*j,.026),Vector3(.093-.007*(i%4)-.021*j,.006,.004))
			m.box(ZINC,front+Vector3(0,.063,.016),Vector3(.297,.009,.013))

func _drying_rail() -> void:
	# Clean boards hang by their grip slots, clear of the splash strip.
	m.box(WHITE,Vector3(0,-.18,.007),Vector3(1.864,1.013,.063),.014)
	m.box(SLATE,Vector3(0,-.658,.04),Vector3(1.834,.031,.013))
	for s in [-1,1]:
		m.box(ZINC,Vector3(s*.788,.223,.075),Vector3(.063,.138,.135),.008)
	m.cyl(DARK,Vector3(0,.232,.126),.018,1.73,12,Vector3.RIGHT)
	for i in 5:
		var x := (i-2)*.347
		m.cyl(ZINC,Vector3(x,.179,.126),.011,.141)
		m.cyl(ZINC,Vector3(x,.114,.148),.011,.065,10,Vector3.BACK)
		if i==3:
			continue
		var board: String = ["plastic_white",SLATE,WOOD,"",WHITE][i]
		var h := .482+.045*(i%3)
		m.box(board,Vector3(x,.084-h*.5,.151),Vector3(.298,h,.019),.013)
		for s in [-1,1]:
			m.box(board,Vector3(x+s*.104,.102,.151),Vector3(.09,.056,.019),.007)
		m.box(board,Vector3(x,.139,.151),Vector3(.298,.028,.019),.009)
		m.box(ZINC,Vector3(x,.025,.163),Vector3(.085,.028,.007))

# Called only on continuous walls. Local origin is 1.64 m above the floor.
func return_wall(role: String,title: String,side: int) -> void:
	var left := side<0
	if title in ["Mail","Parcel"] and code in ["F01","F02"] and left:
		_post_rack()
	elif title=="Wash up" and code=="F03" and not left:
		_drying_rail()
	elif title=="Showers" and code=="F01" and not left:
		# Dry wall opposite the cubicles. The rolled towel ends hang at
		# different heights on the rail. Leave the hooks above free.
		for s in [-1,1]:
			m.box(SLATE,Vector3(s*.722,-.251,.057),Vector3(.043,.182,.155),.008)
		m.cyl(ZINC,Vector3(0,-.236,.122),.019,1.51,12,Vector3.RIGHT)
		m.box(WOOD,Vector3(0,.127,.021),Vector3(1.62,.12,.05),.007)
		for i in 5:
			var p := Vector3((i-2)*.347,.114,.04)
			m.tube(ZINC,p,p+Vector3(0,.038,.086),.014)
			m.cyl(DARK,p+Vector3(0,.052,.086),.021,.043)
		for i in 2:
			var p := Vector3(-.386+i*.536,-.236,.122)
			var cloth := "fabric_tan" if i else "fabric_blue"
			m.cyl(cloth,p,.041,.439,12,Vector3.RIGHT)
			for s in [-1,1]:
				var drop: float = .563+.07*s+.09*i
				m.box(cloth,p+Vector3(0,-drop*.5,s*.032),Vector3(.439,drop,.021),.009)
				m.box("fabric_grey",p+Vector3(0,.056-drop,s*.032),Vector3(.44,.042,.026))
	elif role in ["twin","bedroom"]:
		if left:
			match serial%5:
				0,3: _pegs()
				2,4: _picture(Vector3.UP*.22,1.37)
		else:
			match serial%5:
				0,3: _board(Vector3.UP*.112,true)
				1: _picture(Vector3.UP*.16,1.02)
				2: _pegs()
	elif role in ["suite","lounge","refuge","executive","canteen"]:
		if left:
			if boards==0 and serial%4!=1:
				_picture(Vector3.UP*.22,2.19)
			elif role=="refuge":
				_pegs()
		elif role in ["suite","refuge"]:
			if serial%3==0:
				_board(Vector3.UP*.112,true)
			elif serial%3==1:
				_picture(Vector3.UP*.16,1.02)
			elif boards>0:
				_pegs()
		elif role=="canteen":
			_board(Vector3.UP*.178,true)
		elif role=="executive" or serial%2==0:
			_board(Vector3.UP*.127,false)
	elif role in ["office","records","conference"]:
		if left and boards==0:
			_board(Vector3.UP*.154,role=="records")
		elif not left and serial%3==0:
			_picture(Vector3.UP*.314,1.81)
	elif role in ["watch","custody"] or title=="Interview":
		if left:
			# Reflective interview partition, two tracks and a protected speaker.
			m.box(DARK,Vector3(0,.16,0),Vector3(2.65,1.47,.102))
			m.box("glass_dirty",Vector3(0,.16,.045),Vector3(2.5,1.36,.041))
			for j in [-1,0,1]:
				m.box(ZINC,Vector3(j*1.24,.16,.086),Vector3(.033,1.38,.039))
			m.box(SLATE,Vector3(0,-.55,.084),Vector3(2.67,.076,.131))
			for j in 8:
				m.box(ZINC,Vector3(-.33+j*.047,-.549,.154),Vector3(.018,.054,.011))
		else:
			_board(Vector3.UP*.32,true)
	elif role in ["control","links","hardware","compute","power","cooling","thermal","water","fabrication","cold"]:
		if left:
			if boards==0 and serial%3!=1:
				_board(Vector3.UP*.275,false)
		else:
			var boxes := 1+serial%3
			for j in boxes:
				var p := Vector3((j-(boxes-1)*.5)*.764,.23,0)
				m.box(DARK,p,Vector3(.748,1.57,.127))
				m.box("metal_grey",p+Vector3.BACK*.064,Vector3(.691,1.45,.047),.013)
				m.box(ORANGE,p+Vector3(0,.584,.096),Vector3(.593,.082,.021))
				m.box(DARK,p+Vector3(-.237,-.03,.113),Vector3(.04,.34,.051))
				for i in 6:
					m.box(SLATE,p+Vector3(.023,-.38-i*.039,.101),Vector3(.476,.021,.028))
				m.box("rubber",p+Vector3(.053,.231,.091),Vector3(.37,.29,.039))
				m.box(COOL if powered else SLATE,p+Vector3(.053,.254,.114),Vector3(.252,.082,.014))
	elif role in ["lab","ward","clinic","triage","theatre","decon","isolation"]:
		if left:
			if boards==0:
				_board(Vector3.UP*.22,true)
		else:
			m.box(WHITE,Vector3.UP*.31,Vector3(2.65,.59,.106),.033)
			m.box(SLATE,Vector3(0,.48,.065),Vector3(2.58,.216,.033))
			for j in 6:
				var p := Vector3((j-2.5)*.413,.178,.076)
				m.cyl(ZINC,p,.107,.058,12,Vector3.BACK)
				m.cyl("medical_red" if j%2 else SLATE,p+Vector3.BACK*.04,.082,.036,12,Vector3.BACK)
	elif role=="transit" or title=="Ticketing":
		_board(Vector3.UP*.46,left)

func _shift(width: float,depth: float,y: float) -> void:
	var p := Vector3(0,4.32,-depth*.5+.23)
	m.box(SLATE,p,Vector3(width-.44,2.98,.237))
	for i in 5:
		var u := p+Vector3((i-2)*2.48,0,.157)
		m.box(DARK,u,Vector3(2.416,2.12,.097),.026)
		for j in 12:
			var dy := .36*cos((j+i*3.2)*.63)
			m.box(COOL if j<8 else ORANGE,u+Vector3(-.99+j*.175,dy,.068),Vector3(.165,.094,.027))
			m.box(SLATE,u+Vector3(-.99+j*.175,-.72,.068),Vector3(.163,.074,.027))
		m.box("metal_grey",u+Vector3(0,.81,.063),Vector3(2.19,.14,.024))
	for side in [-1,1]:
		var q := Vector3(side*4.35,3.56,-.79)
		m.box(DARK,q,Vector3(1.03,.31,5.53))
		for j in [-1,1]:
			var a := q+Vector3(0,0,j*2.32)
			m.tube(ZINC,a,Vector3(a.x,y,a.z),.047)
			m.box(WARM,a-Vector3.UP*.173,Vector3(.85,.041,.78))
		var task := OmniLight3D.new()
		task.position = m.xform*(q-Vector3.UP*.49)
		task.light_color = Color(1,.72,.45)
		task.light_energy = 4.86 if powered else 1.3
		task.omni_range = 6.5
		task.distance_fade_enabled = true
		task.distance_fade_begin = 21
		host.add_child(task)

func meal(xf: Transform3D,diners: int) -> void:
	if diners==0:
		return
	m.push(xf)
	if diners==1:
		m.box("paper",Vector3(-.286,.772,.135),Vector3(.176,.012,.109),0,Vector3(0,18,0))
		m.cyl(WHITE,Vector3(-.493,.817,.182),.055,.104,16)
		m.cyl(WOOD,Vector3(-.493,.869,.182),.049,.004,16)
		m.pop()
		return
	# The base table already has a small place setting to the right.
	m.box(DARK,Vector3(-.368,.777,.154),Vector3(.549,.024,.349),.01)
	m.box(SLATE,Vector3(-.368,.791,.154),Vector3(.517,.009,.316))
	m.cyl(WHITE,Vector3(-.479,.806,.168),.13,.026,18)
	m.cyl(WOOD,Vector3(-.479,.822,.168),.097,.009,16)
	m.box(ZINC,Vector3(-.262,.806,.174),Vector3(.023,.011,.228),.004)
	m.box("paper",Vector3(-.196,.806,.151),Vector3(.074,.014,.184),0,Vector3(0,-6,0))
	var p := Vector3(.52,.817,-.221)
	m.cyl("metal_grey",p,.067,.104,14)
	m.cyl(WOOD,p+Vector3.UP*.053,.056,.006,14)
	if diners==3:
		var q := Vector3(-.322,.921,-.243)
		m.cyl("metal_blue",q,.084,.312,16)
		m.cyl(ZINC,q+Vector3.UP*.13,.088,.054,14)
		m.cyl("rubber",q+Vector3.UP*.19,.069,.066,14)
	else:
		m.box("paper",Vector3(.33,.805,.135),Vector3(.176,.018,.069),0,Vector3(0,18,0))
	m.pop()

func _upper(role: String,width: float,depth: float,y: float) -> void:
	var cold := role in ["cold","lab","triage","clinic","isolation","ward","decon"]
	var data := role in ["links","compute","control","hardware"]
	var works := role in ["freight","fabrication","thermal","water","cooling","power","tool","waste"]
	if not (cold or data or works):
		return
	# Service band above the windows. Mount on the room face of the wall.
	var height := minf(y-.56,4.61)
	var rear := Vector3(0,height,-depth*.5+.18)
	var length := width-.42
	var skin := WHITE if cold else (SLATE if data else DARK)
	m.box(skin,rear,Vector3(length,.74,.187))
	m.box(ORANGE if works else "metal_grey",rear-Vector3.UP*.324,Vector3(length,.069,.216))
	for j in ceili(length/3.7):
		var u := rear+Vector3(length*((j+.5)/ceili(length/3.7)-.5),.032,.108)
		m.box(DARK,u,Vector3(1.73,.492,.067))
		for i in 5:
			m.box("metal_grey",u+Vector3(0,-.181+i*.089,.052),Vector3(1.61,.03,.072),0,Vector3(22,0,0))
		m.box(ZINC,u+Vector3(-1.05,-.018,.025),Vector3(.072,.712,.117))
		if powered:
			m.box(WARM if works else COOL,u+Vector3(0,-.296,.056),Vector3(1.46,.041,.069))
	if data or works:
		for s in [-1,1]:
			var p := Vector3(width*.22*s,height-.079,0)
			m.box(DARK,p,Vector3(.59,.151,depth-.52))
			for j in 3:
				var a := p+Vector3((j-1)*.16,.133,-depth*.5+.29)
				m.tube(ORANGE if j==0 else ZINC,a,a+Vector3.BACK*(depth-.44),.054,-1,6)
			for j in ceili(depth/2.9):
				var at := p+Vector3(0,0,depth*((j+.5)/ceili(depth/2.9)-.5))
				m.box(ZINC,at+Vector3.UP*(y-p.y)*.5,Vector3(.051,y-p.y,.067))
				m.box("metal_grey",at-Vector3.UP*.089,Vector3(.648,.046,.125))

func _station(width: float,depth: float,title: String) -> void:
	var pos := Vector3(0,2.78,-depth*.5+.186)
	var housing := WOOD if code.begins_with("F") else DARK
	m.box(housing,pos,Vector3(width-.33,.44,.158))
	m.box(ORANGE,pos+Vector3(-width*.5+.46,0,.092),Vector3(.438,.44,.043))
	var label := Label3D.new()
	label.text = code+"    /    "+title.to_upper()
	label.pixel_size = .00194
	label.font_size = 72
	label.outline_size = 0
	label.transform = m.xform*Transform3D(Basis.IDENTITY,pos+Vector3.BACK*.093)
	label.visibility_range_end = 16
	host.add_child(label)
	for s in [-1,1]:
		var p := pos+Vector3(s*(width*.5-1.01),-1.41,0)
		m.box(ZINC,p,Vector3(.7,1.87,.111),.027)
		m.box(housing,p+Vector3.BACK*.061,Vector3(.629,1.78,.054),.014)
		m.box("paper",p+Vector3(0,.463,.098),Vector3(.38,.52,.011))
		m.box(ORANGE,p+Vector3(0,.62,.108),Vector3(.372,.079,.011))
		for j in 7:
			m.box("rubber",p+Vector3(0,-.43-.056*j,.103),Vector3(.45,.028,.026))
		m.box(ZINC,p+Vector3(-.198,-.065,.14),Vector3(.055,.287,.072))

func inspection(depth: float) -> void:
	# Only the wall opposite the stair opening is continuous in this bay.
	m.push_at(Vector3(0,0,-depth*.5+.187))
	m.box(SLATE,Vector3(0,3.92,0),Vector3(19.04,1.12,.141))
	m.box(ORANGE,Vector3(0,3.58,.079),Vector3(19.04,.096,.091))
	for j in 3:
		var p := Vector3(-5+j*5,2.27,.024)
		_board(p,j==1)
		m.box(DARK,p+Vector3(0,.941,.139),Vector3(2.77,.107,.41))
		m.box(WARM,p+Vector3(0,.881,.289),Vector3(2.18,.043,.071))
	m.pop()

func drapes(width: float,depth: float,height: float,executive: bool) -> void:
	var z := -depth*.5+.27
	var top := height-.62
	m.box(WOOD,Vector3(0,top,z),Vector3(width-.29,.14,.36))
	m.box("brass",Vector3(0,top-.052,z+.19),Vector3(width-.33,.026,.038))
	var fabric := "fabric_tan" if executive else "fabric_blue"
	var span := .856 if executive else .579
	var count := 40 if executive else 28
	for s: int in [-1,1]:
		var previous := PackedVector3Array()
		for i in count+1:
			var u := float(i)/count
			var column := PackedVector3Array()
			var levels := [.216,1.01,1.16,1.38,top-.32,top-.062]
			var mix_width := [1.,.59,.53,.59,.92,.98]
			for j in levels.size():
				var spread: float = mix_width[j]
				var wave := sin(i*PI*.5+.34*j+.89*sin(u*8.94))
				var x := (width*.5-.229-u*span*spread)*s
				var at := Vector3(x,levels[j]+(.027*wave if j==0 else 0.),z+.071+wave*.077*spread)
				column.append(at)
				if j>0 and i>0:
					m.quad(fabric,previous[j-1],previous[j],column[j],column[j-1],Vector3.BACK)
			previous = column
			if i%4==0:
				m.cyl("brass",column[-1],.021,.091,10)
		var tie := Vector3((width*.5-.235-.261*span)*s,1.16,z+.134)
		m.box("brass",tie,Vector3(span*.598,.062,.037),.009)
		m.cyl(ZINC,tie+Vector3.BACK*.027,.021,.019,10,Vector3.BACK)
		if executive:
			var p := Vector3((width*.5-1.326)*s,top-.27,z)
			m.tube("brass",p,p+Vector3.UP*.281,.012)
			m.tube(WOOD,p-Vector3.UP*.27,p,.169,.07,12)
			m.cyl(WARM if powered else "metal_grey",p-Vector3.UP*.27,.146,.032,12)

func department(title: String,width: float,depth: float,height: float) -> void:
	var z := depth*.5
	var ceiling := height-.29
	var lights := WARM if powered else "light_amber"
	var care := title=="Research lab" or title=="Hardware lab"
	var works := title in ["Backup hall","Turbine governor","Loading"]
	if code=="F04" and title.begins_with("Ward"):
		for s in [-1,1]:
			var p := Vector3((width*.5-1.17)*s,ceiling-.71,0)
			m.box(WHITE,p,Vector3(.14,.139,depth-.38))
			for i in 3:
				var u := p+Vector3(0,0,(i-1)*depth*.31)
				m.tube(ZINC,u,u+Vector3.UP*.74,.027)
				m.box(WHITE,u-Vector3.UP*.121,Vector3(1.46,.107,.191))
				m.box(COOL if powered else DARK,u-Vector3.UP*.184,Vector3(1.37,.027,.128))
				for j in 5:
					m.box(ZINC,u+Vector3((.32+.084*j)*s,-.206,0),Vector3(.039,.173,.062))
					m.box("fabric_blue",u+Vector3((.32+.084*j)*s,-.473,(j%2)*.041),Vector3(.087,.436,.109),.019)
				m.box(SLATE,u+Vector3(0,-.364,0),Vector3(.659,.254,.067))
				m.box("medical_red",u+Vector3(.241,-.366,.044),Vector3(.11,.209,.033))
		return
	if code=="F03" and title.begins_with("Dining"):
		for s in [-1,1]:
			for j in 3:
				var p := Vector3(width*.274*s,ceiling-.96,(j-1)*depth*.247)
				m.tube("brass",p,p+Vector3.UP*.96,.024)
				m.tube(WOOD,p,p-Vector3.UP*.331,.104,.409,20)
				m.cyl("brass",p-Vector3.UP*.317,.421,.049,20)
				m.cyl(lights,p-Vector3.UP*.347,.36,.041,20)
			m.box(WOOD,Vector3(s*(width*.5-.414),.006,0),Vector3(.069,.011,depth-.59))
		_timetable("DINING   /   NIGHT SHIFT","LAST SERVICE      06.40",ceiling,z)
	if code=="G03" and title=="Dispatch":
		_timetable("G01      /      INBOUND","G02      /      REPAIR",ceiling,z)
	if care or works:
		# The carrier over each work island takes power and bench lights.
		var high := minf(ceiling-.64,3.48)
		for s in [-1,1]:
			var p := Vector3(s*(width*.5-1.45),high,0)
			m.box(WHITE if care else ORANGE,p,Vector3(.73,.259,depth-.61))
			for j in ceili(depth/2.56):
				var at := p+Vector3(0,0,(depth-.85)*((j+.5)/ceili(depth/2.56)-.5))
				m.box(ZINC,at+Vector3.UP*(ceiling-high)*.5,Vector3(.103,ceiling-high,.096))
				m.box(DARK,at,Vector3(.791,.323,.139))
				if j<ceili(depth/2.56)-1:
					m.box(COOL if powered else DARK,at+Vector3(0,-.147,.79),Vector3(.46,.046,1.21))
			for j in 4:
				m.box("metal_grey",Vector3(p.x,.012,(j-1.5)*depth*.203),Vector3(.085,.015,depth*.191))
		if works:
			for j in 2:
				var row := Vector3(0,high+.38+j*.32,-z+.476)
				m.cyl(ZINC if j else ORANGE,row,.124,width-.46,14,Vector3.RIGHT)
				for i in 5:
					m.cyl(DARK,row+Vector3.RIGHT*(i-2)*width*.19,.181,.162,10,Vector3.RIGHT)
			return
	if title in ["Dining west","Dining east","Ticketing","Dispatch","Operations","Radio watch","Interview"] or care:
		var clinical := title in ["Operations","Interview","Radio watch"] or care
		for end in [-1,1]:
			var at := Vector3(0,ceiling-.32,end*depth*.29)
			m.box(DARK if clinical else WOOD,at,Vector3(width-.18,.17,.24))
			for s in [-1,1]:
				var c := at+Vector3(s*(width*.5-.151),0,0)
				m.box(SLATE if clinical else WOOD,Vector3(c.x,at.y*.5,c.z),Vector3(.132,at.y,.238))
				m.box(COOL if clinical and powered else lights,c+Vector3(-.08*s,-.69,0),Vector3(.052,.94,.111))
				m.box(ZINC,c+Vector3(0,-1.38,0),Vector3(.176,.17,.297))
		if title in ["Operations","Ticketing","Dispatch","Interview"]:
			var p := Vector3(0,2.61,-z*.56)
			var skin := SLATE if clinical else DARK
			m.box(skin,p,Vector3(3.53,.59,.113),.029)
			m.box(ORANGE,p+Vector3(0,-.204,.059),Vector3(3.52,.077,.036))
			for s in [-1,1]:
				m.tube(ZINC,p+Vector3(1.49*s,.27,0),Vector3(1.49*s,ceiling,p.z),.02)
			var label := Label3D.new()
			label.text = code+"     /     "+("SOUTH LINE    06.40" if title=="Ticketing" else title.to_upper())
			label.pixel_size = .00263
			label.font_size = 76
			label.outline_size = 0
			label.transform = m.xform*Transform3D(Basis.IDENTITY,p+Vector3(0,.035,.071))
			label.visibility_range_end = 18
			host.add_child(label)
	if code=="H05" and title=="Operations":
		# The gauge strip lives under the 1.12 m sill on the outer wall.
		var p := Vector3(0,.71,-z+.097)
		m.box(SLATE,p,Vector3(width-.31,.68,.136),.027)
		m.box(ZINC,p+Vector3(0,.31,.108),Vector3(width-.28,.064,.135))
		var case_at := p+Vector3(0,.96,.021)
		m.box(SLATE,case_at,Vector3(1.04,1.24,.17),.039)
		for side in [-1,1]:
			var face := case_at+Vector3(0,side*.274,.105)
			m.box(DARK,face,Vector3(.912,.513,.088),.02)
			for i in 22:
				var amp := .141+.094*sin(.29*i+side)+.077*cos(.84*i)
				m.box("screen" if powered else SLATE,face+Vector3((i-10.5)*.035,amp*.5-.166,.047),Vector3(.024,amp+.061,.009))
			m.box(ORANGE,face+Vector3(0,.095,.056),Vector3(.84,.017,.008))
		for j in 5:
			var u := p+Vector3((j-4)*.71,0,.081)
			m.box(DARK,u,Vector3(.66,.48,.089),.02)
			m.cyl(ZINC,u+Vector3(-.066,.024,.051),.183,.061,18,Vector3.BACK)
			m.cyl("paper",u+Vector3(-.066,.024,.086),.151,.016,18,Vector3.BACK)
			m.cyl(DARK,u+Vector3(-.066,.024,.119),.027,.029,10,Vector3.BACK)
			m.tube("medical_red",u+Vector3(-.066,.024,.114),u+Vector3(-.066+.09*sin(j),.117,.114),.014)
			m.box(ORANGE if j==3 or not powered else COOL,u+Vector3(.216,.014,.061),Vector3(.046,.139,.024))
			for i in 9:
				var v := Vector3(sin((i-4)*.53),cos((i-4)*.53),0)
				var pivot := u+Vector3(-.066,.024,.108)
				m.tube(DARK,pivot+.109*v,pivot+.147*v,.009,-1,5,false)

func _timetable(top: String,bottom: String,ceiling: float,z: float) -> void:
	var p := Vector3(0,minf(ceiling-.82,3.62),-.59*z)
	m.box(WOOD if code=="F03" else ZINC,p,Vector3(3.93,.816,.151),.028)
	m.box(DARK,p+Vector3.BACK*.077,Vector3(3.81,.73,.041))
	m.box(ORANGE,p+Vector3.BACK*.101,Vector3(3.7,.029,.016))
	for side in [-1,1]:
		var u := p+Vector3(1.56*side,0,0)
		m.tube(DARK,u,Vector3(u.x,ceiling,u.z),.024)
		var label := Label3D.new()
		label.text = top if side>0 else bottom
		label.font_size = 68
		label.pixel_size = .00271
		label.outline_size = 0
		label.transform = m.xform*Transform3D(Basis.IDENTITY,p+Vector3(0,.178*side,.113))
		label.visibility_range_end = 17
		host.add_child(label)

# Recessed wet return alongside the drying racks. Corrosion-resistant
# hangers hold rubber aprons clear of the inlet and the continuous bench.
func _aprons(x: float, z: float, double: bool) -> void:
	m.push_at(Vector3(x,1.893,z))
	m.box(DARK,Vector3.ZERO,Vector3(1.448,.122,.057),.006)
	m.box(ZINC,Vector3(0,.061,.024),Vector3(1.474,.016,.082),.003)
	for i in 4:
		var hook := Vector3((i-1.5)*.36,0,.021)
		m.tube(ZINC,hook,hook+Vector3.BACK*.135,.014,-1,10)
		m.cyl(ZINC,hook+Vector3(0,.014,.132),.016,.052,12)
		m.cyl(DARK,hook+Vector3(0,.046,.132),.019,.018,10)
	for j in (2 if double else 1):
		var at := Vector3((.5 if j==1 else -1.5)*.36,.019,.134)
		var cloth := "pbr_fabric_tan" if j==1 else "pbr_fabric_blue"
		for s: int in [-1,1]:
			m.tube(cloth,at,at+Vector3(.145*s,-.231,.016),.013,-1,8)
		var prev := []
		for i in 21:
			var v := i*.05
			var row := []
			for k in 17:
				var u := (k-8)*.125
				var wave := sin(11*u+3*v+j)*.027+.009*cos(21*u-3*v)
				var p := at+Vector3(u*(.156+.126*smoothstep(.13,.38,v)),
					-.228-v*1.051+.021*v*sin(7*u+j),.015+wave+.051*v)
				if i and k:
					m.quad("pbr_fabric_grey" if i==20 or k in [1,16] else cloth,
						prev[k-1],prev[k],p,row[k-1],Vector3.BACK)
				row.append(p)
			prev = row
	m.pop()
