extends RefCounted
## Local metres. +Z faces the approach. Keep skyline, access steel and
## hand-scale work in separate distance bands. Only footings meet the route.
var k
var m: MeshKit
var t: MeshKit
var n: MeshKit
var code: String
var w: float
var d: float
var h: float
var powered: bool
const DARK := "steel_dark"
const ZINC := "metal_galv"
const SKIN := "metal_blue"
const FLUTE := "metal_black"
const CAST := "concrete_panel"
const BASE := "concrete_dark"
const ICE := "concrete_white"
const FIRE := "paint_orange"
const GLASS := "glass_dirty"
const WARM := "light_warm"
const COLD := "light_cool"

func setup(builder, id: String, half: Vector2, height: float) -> void:
	k = builder
	code = id
	w = half.x
	d = half.y
	h = height
	m = k.exterior
	t = k.intermediate
	n = k.detail
	powered = not code.left(1) in k.host.get_parent().conditions.facility.disabled

func turn(at: Vector3, degrees: float) -> void:
	for kit in [m,t,n]:
		kit.push_at(at,Vector3(0,degrees,0))

func restore() -> void:
	for kit in [m,t,n]:
		kit.pop()

func box(mat: String,x: float,y: float,z: float,sx: float,sy: float,sz: float,edge := 0.0) -> void:
	m.box(mat,Vector3(x,y,z),Vector3(sx,sy,sz),edge)

func label(title: String,x: float,y: float,z: float,size: float,reach := 155.0) -> void:
	k.label_at(title,m.xform*Vector3(x,y,z),m.xform.basis.get_euler().y,size,reach)

func lamp(p: Vector3, reach: float, energy: float, cold := false) -> void:
	var light := OmniLight3D.new()
	light.position = m.xform*p
	light.light_color = (Color(.57,.76,1) if cold else Color(1,.65,.33)) if powered else Color(1,.36,.11)
	light.light_energy = energy if powered else energy*.26
	light.omni_range = reach
	light.distance_fade_enabled = true
	light.distance_fade_begin = 42
	light.distance_fade_length = 14
	k.host.add_child(light)

func bulkhead(at: Vector3,cool := false) -> void:
	t.box(DARK,at,Vector3(.39,.22,.31),.031)
	t.box(ZINC,at+Vector3.UP*.13,Vector3(.47,.063,.42))
	t.box((COLD if cool else WARM) if powered else DARK,at+Vector3.BACK*.173,Vector3(.26,.136,.102))
	if powered:
		k.marker(m.xform*(at+Vector3.BACK*.235),Color(.49,.76,1,.82) if cool else Color(1,.59,.29,.96))

## Seat below the lowest corner of the surveyed apron. Called on both the
## physics and render builds. Terrain stays authoritative for the walking plane.
func footing(mat: String,x: float,z: float,sx: float,sz: float,top: float) -> void:
	var low := -.34
	var terrain = k.host.get_parent().terrain
	for a in [-.5,.5]:
		for b in [-.5,.5]:
			var p: Vector3 = k.host.transform*Vector3(x+a*sx,0,z+b*sz)
			low = minf(low,terrain.height_at(p.x,p.z)-p.y-.38)
	var c := Vector3(x,(top+low)*.5,z)
	var size := Vector3(sx,top-low,sz)
	k.solid(c,size,Vector3.ZERO,"concrete" if mat.begins_with("concrete") else "metal")
	if k.visual:
		m.box(mat,c,size,.042)
		t.box(BASE,Vector3(x,.24,z),Vector3(sx+.05,.78,sz+.05),.026)

func cap(x: float,y: float,z: float,sx: float,sz: float,mat := DARK,thick := .34, clear_gate := false) -> void:
	box(mat,x,y-thick*.5,z,sx,thick,sz,.038)
	box(ICE,x,y+.073,z,sx+.09,.153,sz+.09,.039)
	for j in ceili(sx/4.8):
		var drift := sin(x*.77+j*17.4+y*1.34)
		var root := Vector3(x-sx*.5+sx*(j+.5+drift*.21)/ceili(sx/4.8),y+.035,z+sz*.5+.038)
		m.box(ICE,root,Vector3(minf(sx*.28,1.09+drift*.73),.16+drift*.061,.188),.059)
		for i in 6:
			var at := root+Vector3(.104*(i-2.5),0,.049)
			if clear_gate and absf(at.x)<1.91:
				continue
			var drop := (.36+.24*sin(j*3.24+i*2.2))*(1.+drift*.54)
			t.tube(ICE,at,at+Vector3(.008,-drop,.015),.071,.005,6)

## Insulated curtain wall spandrel with extruded mullions and a warm return
## behind the transom. Used on sealed plant and observation volumes only.
func ribbon(x: float,y: float,z: float,width: float,rise: float,pitch := 2.1,cool := false,vision := false) -> void:
	box("glass_blue" if vision else GLASS,x,y,z,width,rise,.15)
	var bays := ceili(width/pitch)
	var dx := width/bays
	for j in bays+1:
		var u := x-width*.5+j*dx
		box(DARK,u,y,z+.088,.106,rise+.09,.17)
		if powered and j<bays and posmod(hash(Vector2i(roundi(u*7),roundi(y))),7)>1:
			t.box(COLD if cool else WARM,Vector3(u+dx*.5,y+rise*.33,z+.088),Vector3(dx-.15,.067,.041))
	for offset in [-.5,.28,.5]:
		t.box(ZINC if offset<0 else DARK,Vector3(x,y+rise*offset,z+.108),Vector3(width,.081,.093))

func rail(x: float,y: float,z: float,length: float,mat := ZINC) -> void:
	var bays := ceili(length/1.81)
	for j in bays+1:
		var p := Vector3(x+length*(float(j)/bays-.5),y+.52,z)
		t.box(DARK,p,Vector3(.054,1.08,.064))
		n.box(ZINC,p-Vector3.UP*.5,Vector3(.17,.042,.16))
	for level in [.54,1.06]:
		t.box(mat,Vector3(x,y+level,z),Vector3(length+.06,.048,.056))
	t.box(DARK,Vector3(x,y+.09,z),Vector3(length,.16,.046))

# A split windbreak still hooked over the top rail. The cloth bows out
# beyond the flashing. A tear down one fold leaves two unequal tails.
func windbreak(at: Vector3, width: float, drop: float, cloth: String) -> void:
	t.push_at(at)
	var torn_at := .7 if cloth=="pbr_fabric_green" else (.23 if cloth=="pbr_fabric_blue" else .46)
	for s in [-1,1]:
		t.box(DARK,Vector3(s*width*.47,0,.049),Vector3(.091,.09,.214))
		t.cyl(ZINC,Vector3(s*width*.47,-.037,.161),.022,.022,8,Vector3.BACK)
	var prev := []
	for j in 15:
		var row := []
		var v := j/14.0
		for i in 31:
			var u := i/30.0
			var split := maxf(0,1.-absf(u-torn_at)*17)
			var edge := .87-.21*absf(u+torn_at-1.)+.078*sin(9*u+width)+.031*sin(39*u)-split*.53
			var fold := sin(8*width*u+v*1.9)*.071+cos(15*u-v)*.063
			var x := (u-.5)*width+.32*v*v
			var y := -.16*sin(PI*u)-v*drop*edge
			var p := Vector3(x,y,.123+minf(1,v*3)*(.312+fold)+v*v*.21)
			row.append(p)
			if i and j:
				var mat := "pbr_fabric_tan" if i==2 or j==3 else cloth
				t.quad(mat,prev[i-1],prev[i],p,row[i-1],Vector3.BACK)
				t.quad(mat,prev[i-1],prev[i],p,row[i-1],Vector3.FORWARD)
		prev = row
	t.pop()

func grille(x: float,y: float,z: float,width: float,rise: float,count := 9) -> void:
	box(DARK,x,y,z,width,rise,.16,.04)
	for j in count:
		var pos := Vector3(x,y+((j+.5)/count-.5)*rise,z+.13)
		t.box("metal_grey",pos,Vector3(width-.18,.063,.204),0,Vector3(28,0,0))
	for s in [-1,1]:
		t.box(ZINC,Vector3(x+s*(width*.5-.042),y,z+.12),Vector3(.055,rise,.105))

func truss(a: Vector3,b: Vector3,rise: float,bays: int) -> void:
	var span := (b-a).abs()
	for level in [0,rise]:
		m.box(DARK,a.lerp(b,.5)+Vector3.UP*level,span+Vector3(.15,.24,.15))
		t.box(ZINC,a.lerp(b,.5)+Vector3.UP*(level-.114),span+Vector3(.26,.036,.26))
	for j in bays:
		var at := a.lerp(b,float(j)/bays)
		var end := a.lerp(b,float(j+1)/bays)
		m.tube(DARK,at+Vector3.UP*(rise if j%2 else 0.0),end+Vector3.UP*(0.0 if j%2 else rise),.103,-1,6)
		t.tube(ZINC,at,at+Vector3.UP*rise,.055,-1,6)

## A swept quarter bend avoids mitred right angles on large jacketed pipes.
static func line(kit: MeshKit, mat: String, points: PackedVector3Array, radius: float, segments := 14) -> void:
	var last := points[0]
	for j in range(1,points.size()-1):
		var corner := points[j]
		var lead := corner.direction_to(points[j-1])
		var exit_dir := corner.direction_to(points[j+1])
		var bend := minf(radius*1.72,minf(corner.distance_to(points[j-1]),corner.distance_to(points[j+1]))*.46)
		var origin := corner+(lead+exit_dir)*bend
		var start := corner+lead*bend
		kit.tube(mat,last,start,radius,-1,segments,false)
		# Shared rings around the bend give a continuous jacket at each end.
		var normal := lead.cross(exit_dir).normalized()
		for i in 6:
			var a := i*PI/12
			var b := (i+1)*PI/12
			var u := -exit_dir*cos(a)-lead*sin(a)
			var v := -exit_dir*cos(b)-lead*sin(b)
			for l in segments:
				var f := TAU*l/segments
				var g := TAU*(l+1)/segments
				var p := (u*cos(f)+normal*sin(f))*radius
				var q := (u*cos(g)+normal*sin(g))*radius
				var r := (v*cos(g)+normal*sin(g))*radius
				var s := (v*cos(f)+normal*sin(f))*radius
				kit.quad(mat,origin+u*bend+p,origin+u*bend+q,origin+v*bend+r,origin+v*bend+s,p+q+r+s)
		last = corner+exit_dir*bend
	kit.tube(mat,last,points[-1],radius,-1,segments,false)

static func flange(kit: MeshKit,detail: MeshKit,p: Vector3,axis: Vector3,r: float,count := 12) -> void:
	var u := Vector3.RIGHT if absf(axis.x)<.5 else Vector3.UP
	var v := axis.cross(u)
	var facets := 16 if r<.47 else 24
	kit.tube(DARK,p-axis*.086*r,p+axis*.086*r,r*1.17,-1,facets,false)
	for side in [-1,1]:
		kit.cyl("metal_grey",p+axis*r*.088*side,r*1.19,.122*r,facets,axis)
	for j in count:
		var dir := u*cos(TAU*j/count)+v*sin(TAU*j/count)
		detail.cyl(ZINC,p+dir*r*1.09,r*.051,.396*r,6,axis)

func beacon(x: float,y: float,z: float,rise := 3.3) -> void:
	var p := Vector3(x,y,z)
	m.tube(ZINC,p,p+Vector3.UP*rise,.081,.042)
	m.cyl("light_red",p+Vector3.UP*rise,.096,.24,10)
	k.marker(m.xform*(p+Vector3.UP*(rise+.117)),Color(1,.063,.012,1))
	t.cyl(DARK,p+Vector3.UP*.21,.163,.42)

func plant(x: float,y: float,z: float,sx: float,sy: float,sz: float,mat := FLUTE) -> void:
	box(mat,x,y+sy*.5,z,sx,sy,sz,.063)
	cap(x,y+sy,z,sx+.28,sz+.28)
	var bays := maxi(1,floori(sx/3))
	for j in bays:
		grille(x+sx*((j+.5)/bays-.5),y+sy*.48,z+sz*.5,sx/bays-.33,sy*.59)
