extends RefCounted
## Facade stock, in wall-local metres. Plane zero is the outside of the
## structural wall. Positive Y is up and the street side can be either sign.
const Palette := preload("res://scripts/world/badlands/building_palette.gd")
const LAP := Palette.Boards.LAP

static func run(mesh: MeshKit,key: String,kind: int,part: Array,belt: float) -> void:
	var lo: float = part[2]
	var hi: float = part[3]
	var start := maxf(belt+.026,part[5])
	var end: float = part[6]
	if end-start<.001 or hi-lo<.001:
		return
	var half := (hi-lo)*.5
	var side: float = part[7]
	var face: float = side*part[4]*.5
	# Local y starts at the base of the clipping rectangle.
	if kind==Palette.LAP:
		for row in range(floori(start/LAP),ceili(end/LAP)):
			var bottom := maxf(start,row*LAP)
			var top := minf(end,(row+1)*LAP)
			if top-bottom<.001:
				continue
			var thickness := .022-.016*(bottom/LAP-row)
			var thin := .022-.016*(top/LAP-row)
			var bevel := minf(.002,(top-bottom)*.25)
			var y: float = bottom-part[5]
			var a := Vector3(-half,y,face)
			var b := Vector3(-half,y,face+side*(thickness-bevel))
			var c := Vector3(-half,y+bevel,face+side*thickness)
			var d := Vector3(-half,top-part[5],face+side*thin)
			var e := Vector3(-half,d.y,face)
			var span := Vector3.RIGHT*(2.*half)
			mesh.quad(key,a,b,b+span,a+span,Vector3.DOWN)
			mesh.quad(key,b,c,c+span,b+span,Vector3.DOWN)
			mesh.quad(key,c,d,d+span,c+span,Vector3.BACK*side)
			mesh.poly(key,[a,b,c,d,e],Vector3.LEFT)
			mesh.poly(key,[a+span,b+span,c+span,d+span,e+span],Vector3.RIGHT)
			if top==end:
				mesh.quad(key,d,e,e+span,d+span,Vector3.UP)
		return
	# Long battens and pressed trapezoidal ribs share a section. Clip every
	# edge against the actual opening instead of restarting at each panel.
	var wood := kind==Palette.BATTEN
	var pitch := Palette.Boards.BATTEN if wood else .194
	var foot := .029 if wood else .026
	var crest := .026 if wood else .011
	var depth := .021 if wood else .019
	var along := 1. if part[0]=="x" else -1.
	var span := Vector3.UP*(end-start)
	for i in range(ceili((lo-foot)/pitch),floori((hi+foot)/pitch)+1):
		var axis := i*pitch
		var edges := [axis-foot,axis-crest,axis+crest,axis+foot]
		for j in 3:
			var left := maxf(lo,edges[j])
			var right := minf(hi,edges[j+1])
			if right-left<.0001:
				continue
			var dl := depth*clampf((foot-absf(left-axis))/(foot-crest),0.,1.)
			var dr := depth*clampf((foot-absf(right-axis))/(foot-crest),0.,1.)
			var a := Vector3(along*(left-lo-half),start-part[5],face+side*dl)
			var b := Vector3(along*(right-lo-half),start-part[5],face+side*dr)
			mesh.quad(key,a,b,b+span,a+span,Vector3.BACK*side)
			var c := Vector3(a.x,a.y,face)
			var d := Vector3(b.x,b.y,face)
			if dl<.00001:
				mesh.poly(key,[c,d,b],Vector3.DOWN)
				mesh.poly(key,[c+span,d+span,b+span],Vector3.UP)
			elif dr<.00001:
				mesh.poly(key,[c,d,a],Vector3.DOWN)
				mesh.poly(key,[c+span,d+span,a+span],Vector3.UP)
			else:
				mesh.quad(key,c,d,b,a,Vector3.DOWN)
				mesh.quad(key,c+span,d+span,b+span,a+span,Vector3.UP)
			if left==lo and dl>.00001:
				mesh.quad(key,c,a,a+span,c+span,Vector3.LEFT*along)
			if right==hi and dr>.00001:
				mesh.quad(key,b,d,d+span,b+span,Vector3.RIGHT*along)
