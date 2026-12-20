extends WaterBody
## Query the same diagonal, surface and bed as the render. The existing
## project water API also takes a 2 m deep-water mask for navigation.
## Only the inner 5.44 km has physics. The outer river is distant scenery.
const RADIUS := 2720
const STEP := 8
const CELLS := 4
const WIDTH := 2*RADIUS/STEP
var stage := PackedFloat32Array()
var column := PackedFloat32Array()
var wet := PackedByteArray()

func _ready() -> void:
	# RiverBend draws a sloping surface. Skip the default flat water mesh.
	add_to_group(GROUP)

func fit(source: Mesh) -> void:
	name = "River"
	var data := source.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var bed: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var faces: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var side := WIDTH+1
	stage.resize(side*side)
	column.resize(side*side)
	wet.resize(WIDTH*WIDTH)
	var highest := -INF
	var bottom := INF
	# The mesh extends one dry vertex past the edge of the visible stream.
	for j in points.size():
		var p := points[j]
		if absf(p.x)>RADIUS or absf(p.z)>RADIUS:
			continue
		var i := roundi((p.z+RADIUS)/STEP)*side+roundi((p.x+RADIUS)/STEP)
		stage[i] = p.y
		column[i] = bed[j].x
		highest = maxf(highest,p.y)
		bottom = minf(bottom,p.y-bed[j].x)
	for j in range(0,faces.size(),3):
		var q := (points[faces[j]]+points[faces[j+1]]+points[faces[j+2]])/(3.*STEP)+Vector3.ONE*(RADIUS/STEP)
		var x := floori(q.x)
		var z := floori(q.z)
		if x<0 or z<0 or x>=WIDTH or z>=WIDTH:
			continue
		wet[z*WIDTH+x] |= 1 if q.x-x+q.z-z<1. else 2
	# The carve projects only the deep cells, below both bridge decks.
	position.y = highest
	depth = highest-bottom+.01
	size = Vector2.ONE*(RADIUS*2)
	grid = Vector2i.ONE*(WIDTH*CELLS)
	cells.resize(grid.x*grid.y)
	for i in wet.size():
		if not wet[i]:
			continue
		var x := i%WIDTH
		@warning_ignore("integer_division")
		var z := i/WIDTH
		for iz in CELLS:
			for ix in CELLS:
				var u := (ix+.5)/CELLS
				var v := (iz+.5)/CELLS
				var a := z*side+x
				var dir := 1
				if u+v>1.:
					if (wet[i] & 2)==0:
						continue
					u = 1.-u
					v = 1.-v
					a += side+1
					dir = -1
				elif (wet[i] & 1)==0:
					continue
				var water := column[a]*(1.-u-v)+column[a+dir]*u+column[a+side*dir]*v
				if water>WADE_LIMIT:
					cells[(z*CELLS+iz)*grid.x+x*CELLS+ix] = 1

func level_at(p: Vector3) -> float:
	# River Bend shares the map's unrotated metre coordinate system.
	var gx := (p.x+RADIUS)/STEP
	var gz := (p.z+RADIUS)/STEP
	var x := floori(gx)
	var z := floori(gz)
	if x<0 or z<0 or x>=WIDTH or z>=WIDTH:
		return NAN
	var mask := wet[z*WIDTH+x]
	if mask==0:
		return NAN
	var u := gx-x
	var v := gz-z
	var a := z*(WIDTH+1)+x
	var dir := 1
	if u+v>1.:
		if (mask & 2)==0:
			return NAN
		u = 1.-u
		v = 1.-v
		a += WIDTH+2
		dir = -1
	elif (mask & 1)==0:
		return NAN
	var b := a+dir
	var c := a+(WIDTH+1)*dir
	var d := column[a]*(1.-u-v)+column[b]*u+column[c]*v
	if d<=0.:
		return NAN
	var surface := stage[a]*(1.-u-v)+stage[b]*u+stage[c]*v
	if p.y<surface-d-BED_SLACK:
		return NAN
	return surface
