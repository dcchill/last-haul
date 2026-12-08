extends RefCounted
const Model := preload("editor_model.gd")
var model := Model.new()
var cells: Array = []
var anchors: Array = []
var errors: Array = []

func build(document: Dictionary) -> Dictionary:
	model.reset(document)
	cells=[]
	anchors=[]
	errors=[]
	for element: Dictionary in document.foundations: _foundation(element)
	return {"ok":errors.is_empty(),"errors":errors,"cells":cells,"anchors":anchors}

func fail(e: Dictionary, text: String) -> void:
	errors.append({"path":e.id,"code":"foundation","message":text})

func _cell(e: Dictionary, p: PackedVector2Array, bottom: float, top: float) -> void:
	if Geometry2D.is_polygon_clockwise(p): p.reverse()
	cells.append({"element":e,"p":p,"y0":bottom,"y1":top,"role":"structure"})

func _anchor(e: Dictionary, p: Vector2, y: float) -> void:
	anchors.append({"element_id":e.id,"position":Vector3(p.x,y,p.y),"excavation_required":e.kind=="basement"})

func _foundation(e: Dictionary) -> void:
	if not e.get("overrides",{}).is_empty(): fail(e,"Manual foundation overrides are not implemented."); return
	var params: Dictionary = e.parameters
	for key in ["depth","support_height","spacing","support_width"]:
		var value: Variant = params.get(key,{"depth":0.3,"support_height":2.0,"spacing":2.5,"support_width":0.3}[key])
		if not (value is int or value is float) or not is_finite(float(value)) or value<=0 or value>1000:
			fail(e,key+" must be a finite positive number <= 1000 m."); return
	var p := PackedVector2Array()
	for q: Array in e.polygon: p.append(Vector2(q[0],q[1]))
	var triangles := Geometry2D.triangulate_polygon(p)
	if triangles.is_empty(): fail(e,"Foundation polygon cannot be triangulated."); return
	for i in p.size():
		if p[i].distance_to(p[(i+1)%p.size()])<0.00001:
			fail(e,"Foundation has a repeated or zero-length edge."); return
	var level := model.item(e.level_id)
	var top: float = level.elevation-0.15
	var depth: float = params.get("depth",0.3)
	var bottom := top-depth
	for i in range(0,triangles.size(),3): _cell(e,PackedVector2Array([p[triangles[i]],p[triangles[i+1]],p[triangles[i+2]]]),bottom,top)
	if e.kind in ["slab","basement"]:
		for q in p: _anchor(e,q,bottom)
		return
	var support: float = params.get("support_height",2.0)
	var width: float = params.get("support_width",0.3)
	if e.kind=="raised_slab":
		for i in p.size():
			var a := p[i]
			var b := p[(i+1)%p.size()]
			var n := (b-a).normalized().orthogonal()*width/2
			_cell(e,PackedVector2Array([a-n,b-n,b+n,a+n]),bottom-support,bottom)
			_anchor(e,a,bottom-support)
		return
	if e.kind not in ["pier","stilt"]: fail(e,"Unknown foundation kind: "+e.kind); return
	var spacing: float = params.get("spacing",2.5)
	var bounds := Rect2(p[0],Vector2.ZERO)
	for q in p: bounds=bounds.expand(q)
	if bounds.size.x>10000 or bounds.size.y>10000: fail(e,"Foundation support grid must span at most 10 km per section."); return
	var nx := maxi(1,ceili(bounds.size.x/spacing))
	var nz := maxi(1,ceili(bounds.size.y/spacing))
	if (nx+1)*(nz+1)>4096: fail(e,"Support grid exceeds 4096 points; increase spacing or split the foundation."); return
	var points: Array[Vector2] = []
	for ix in nx+1:
		for iz in nz+1:
			var q := bounds.position+Vector2(bounds.size.x*ix/nx,bounds.size.y*iz/nz)
			if Geometry2D.is_point_in_polygon(q,p): points.append(q)
	for q in p:
		if q not in points: points.append(q)
	for q in points:
		var half := Vector2.ONE*width/2
		_cell(e,PackedVector2Array([q-half,q+Vector2(half.x,-half.y),q+half,q+Vector2(-half.x,half.y)]),bottom-support,bottom)
		_anchor(e,q,bottom-support)
