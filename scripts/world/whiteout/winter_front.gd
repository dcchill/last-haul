extends RefCounted
## Each wind baffle and snow keeper is fixed to a load-bearing member.
## Doors and laminated vision panels retain their working clearance.
const ZINC := "metal_galv"
const SLATE := "steel_dark"
const OAK := "wood_dark"
const ENAMEL := "metal_white"
const COIL := "pbr_rubber"
const Fabrication := preload("res://scripts/world/whiteout/fabrication.gd")
const LODGE := ["A02","F01","F02","F03","F05","F07"]
const SHED := ["C03","D01","D03","G01","G03","E02","G02","H02","H01","G05"]
const CLINIC := ["C02","F04","C04"]
var code: String
var skin: MeshKit
var rail: MeshKit
var close: MeshKit
var width: float
var depth: float
var height: float
var deck_count: int
var material: String

func fit(builder, top: float) -> void:
	code = builder.host.code
	width = builder.host.footprint.size.x*.5
	depth = builder.host.footprint.size.y*.5
	height = top
	deck_count = builder.host.decks.size()
	skin = builder.exterior
	rail = builder.intermediate
	close = builder.detail
	material = OAK if code in LODGE else ENAMEL if code in CLINIC else SLATE
	preload("res://scripts/world/whiteout/iceworks.gd").new().fit(self,builder)
	for direction: int in [1,-1]:
		for kit in [skin,rail,close]:
			kit.push_at(Vector3(0,0,direction*depth),Vector3(0,0 if direction>0 else 180,0))
		for deck in builder.host.decks:
			for wall in deck.walls:
				if wall[4]<.27 or wall[0]!=0 or signf(wall[1])!=direction:
					continue
				for gap in wall[5]:
					if gap[2]=="glass":
						_sash(gap[0]*direction,deck.y,gap[1])
					if gap[2]=="portal" and deck.y==0:
						_reveal(gap[1],direction>0)
		if code not in ["F06","F07","C04","B04","A01","D01"]:
			if direction>0:
				_shelter()
		# Place verticals at the end pilasters, clear of structural glazing.
		if code not in ["A01","D01"]:
			_collector(-1)
			_collector(1)
		for kit in [skin,rail,close]:
			kit.pop()

func _sash(x: float, y: float, span: float) -> void:
	# The existing replaceable laminate is recessed 140 mm from the face.
	# Head lights sit above the standing player's sight line.
	var half := span*.5
	var ledge := Vector3(x,y+1.039,.198)
	var bar := Vector3(x,y+2.412,-.087)
	rail.box(SLATE,bar,Vector3(span,.072,.109))
	rail.box(ZINC,bar+Vector3(0,.004,.061),Vector3(span,.024,.019))
	for side: int in [-1,1]:
		var at := Vector3(x+side*(half-.083),y+1.96,-.082)
		rail.box(SLATE,at,Vector3(.065,1.69,.113))
		close.box(COIL,at-Vector3(side*.036,0,.022),Vector3(.017,1.66,.045))
		if y==0:
			for off: float in [-.61,.27]:
				close.cyl(ZINC,at+Vector3(0,off,.064),.022,.115,10)
				close.box(SLATE,at+Vector3(-side*.028,off,.06),Vector3(.058,.071,.019))
		rail.box(material,ledge+Vector3(side*(half+.125),.057,.014),Vector3(.044,.185,.188))
	# Pressed apron and curled drip, with drained end dams.
	rail.box(ZINC,ledge,Vector3(span+.25,.026,.274),0,Vector3(12,0,0))
	rail.cyl(SLATE,ledge+Vector3(0,-.041,.128),.019,span+.26,8,Vector3.RIGHT)
	if code in LODGE:
		rail.box(OAK,Vector3(x,y+2.951,.19),Vector3(span+.74,.128,.319))
		for side: int in [-1,1]:
			rail.box("wood",Vector3(x+side*(half+.16),y+2.773,.239),Vector3(.164,.266,.184))
	elif code in SHED and y==0:
		# Security wire guards protect lights against a swinging pallet.
		for j in 2:
			rail.cyl(SLATE,Vector3(x,1.388+j*.205,.151),.022,span+.16,8,Vector3.RIGHT)
		for side: int in [-1,1]:
			rail.box(ZINC,Vector3(x+side*(half+.04),1.49,.143),Vector3(.048,.356,.08))

func _reveal(span: float, front: bool) -> void:
	# Paired compression gaskets, bolted channels and warm-air curtain.
	# All fasteners remain on the wall side of the existing opening.
	for side: int in [-1,1]:
		var at := Vector3(side*(span*.5+.074),1.39,.071)
		rail.box(SLATE,at,Vector3(.159,2.808,.146),.012)
		close.box(COIL,at+Vector3(-side*.07,0,.082),Vector3(.017,2.793,.028))
		close.box(ZINC,at+Vector3(0,0,.074),Vector3(.051,2.751,.021))
		for i in 6:
			close.cyl(SLATE,at+Vector3(0,-1.25+.5*i,.091),.014,.016,6,Vector3.BACK)
	var at := Vector3(0,2.829,.169)
	rail.box(SLATE,at,Vector3(span+.242,.165,.266),.023)
	close.box(ZINC,at+Vector3(0,.032,.132),Vector3(span+.147,.083,.035))
	for i in 3:
		close.box(ZINC,at+Vector3(0,-.069,.044*i-.032),Vector3(span-.094,.054,.017),0,Vector3(-22,0,0))
	for side: int in [-1,1]:
		var x := side*(span*.5-.046)
		close.cyl(ZINC,at+Vector3(x,.037,.155),.016,.014,6,Vector3.BACK)
	if front:
		var plate := Vector3(-1.91,1.53,.333)
		# A bank of stamped push-buttons occupies the free cheek of the
		# existing gate phone. One key has worn through to bare metal.
		for i in 9:
			var p := plate+Vector3(.068+.029*(i%3),-.174-.03*floorf(i/3.),.044)
			close.box(SLATE if i!=4 else ZINC,p,Vector3(.024,.023,.022),.004)
		for s: int in [-1,1]:
			for t: int in [-1,1]:
				close.cyl(SLATE,plate+Vector3(s*.189,t*.324,.04),.011,.016,6,Vector3.BACK)
		close.box(SLATE,plate+Vector3(0,.412,.029),Vector3(.532,.043,.344),.009,Vector3(9,0,0))

func _collector(side: int) -> void:
	# Cranked shoe below the existing corner leader, restrained above
	# grade. Twin trace lines enter the return below the roof cap.
	var x := (width-.157)*side
	var foot := Vector3(x,.36,.328)
	Fabrication.line(rail,ZINC,[foot,foot-Vector3.UP*.177,foot+Vector3(0,-.177,.187)],.078,12)
	rail.cyl(SLATE,foot+Vector3(0,-.177,.196),.063,.009,12,Vector3.BACK)
	var head := Vector3(x,height-.12,.332)
	rail.box(SLATE,head,Vector3(.304,.319,.272),.027)
	rail.box(ZINC,head+Vector3(0,.099,0),Vector3(.344,.056,.311))
	for row in ceili(height/2.1):
		var clip := foot+Vector3(0,.26+2.1*row,0)
		rail.box(SLATE,clip-Vector3(0,0,.122),Vector3(.209,.048,.25))
		for s: int in [-1,1]:
			close.cyl(ZINC,clip+Vector3(.101*s,0,.019),.018,.066,6,Vector3.BACK)
	if code in LODGE and code!="F07":
		# Snow rails sit on the roof slope, one frame beyond the fascia.
		var staff := code=="F01"
		var reach := 3.26 if staff or code=="F02" else 1.72
		var p := Vector3(x+side*1.22,height+.537,reach-.245)
		var count := ceili(width/1.75)
		for j in count:
			var shoe := p-Vector3.RIGHT*(side*(j+.5)*(width+1.055)/count)
			rail.box(SLATE,shoe,Vector3(.068,.549,.078))
			rail.box(ZINC,shoe-Vector3.UP*.151,Vector3(.106,.067,.431))
		for offset: float in [.041,.218]:
			skin.cyl(SLATE,Vector3(side*(width+1.055)*.5,p.y+offset,p.z),.036,width+1.055,8,Vector3.RIGHT)

func _shelter() -> void:
	# The cold face is a serviceable steel beam with bolted outriggers,
	# five pressure battens and an insulated infill over the old datum.
	var x := minf(width*1.34,8.23)*.5
	var reach := 3.41
	if code in CLINIC:
		x = minf(width*1.52,12.1)*.5
		reach = 4.7
	elif code in LODGE:
		reach = 3.18 if code not in ["F01","F02"] else 1.93 if code=="F01" else 2.82
	elif code in ["E01","E03","E04","E05","H05"]:
		reach = 2.33
	elif code in SHED:
		x = minf(width,6.74)*.5
		reach = 2.17
	var y := 3.21 if code in ["F01","F02"] else 3.
	for s: int in [-1,1]:
		var brace := Vector3(s*(x-.167),y-.082,reach*.5)
		for dy: float in [-.081,.081]:
			skin.box(material,brace+Vector3.UP*dy,Vector3(.177,.037,reach))
		skin.box(material,brace,Vector3(.041,.169,reach))
		var shoe := Vector3(s*1.46,y-.01,.241)
		var bearing := Vector3(s*1.46,2.225,.311)
		rail.box(SLATE,bearing,Vector3(.245,.381,.209),.013)
		if code not in LODGE and code not in CLINIC:
			rail.tube(material,bearing,shoe+Vector3.BACK*(reach*.71),.047,-1,12)
		for i in 2:
			close.cyl(ZINC,bearing+Vector3(0,.145-.29*i,.116),.023,.031,6,Vector3.BACK)
		var rail_edge := Vector3(s*(x-.515),y-.146,.12)
		rail.box(ZINC,rail_edge,Vector3(.253,.427,.267))
		rail.tube(SLATE,rail_edge-Vector3.UP*.19,Vector3(rail_edge.x,y-.015,reach*.87),.049,-1,12)
	var n := maxi(6,roundi(reach/.32))
	for i in n:
		rail.box(ZINC if code not in LODGE else OAK,Vector3(0,y-.022,(i+.5)*reach/n),Vector3(2*x-.27,.049,.069))
