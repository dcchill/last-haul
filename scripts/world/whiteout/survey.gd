extends RefCounted
## Permanent exploration is stored as small floor references and visited
## room ids. Current security and extraction information stays in the raid.
var zone: Zone
var chart: Dictionary
var below := false
var catalogue := {}
var floor_id := ""
var room_block: Node3D
var deck_base := 0.0

func setup(owner: Zone) -> void:
	zone = owner
	chart = Profile.tablet.maps.get_or_add("whiteout",{"pois":{},"notes":[],"plans":{},"detail":false})
	for b in zone.get_children():
		if b is MapBuilding:
			catalogue[b.code] = b

func descriptor(b: Node3D, i: int) -> Dictionary:
	var rect: Rect2 = Zone.flat_rect(b.transform,b.footprint)
	var name := str(b.code)
	var common: bool = name.contains("-")
	var title := str(b.level) if common else "%s  L%d" % [name,i+1]
	if common:
		rect = Rect2(-97.5,23,117,184)
	return {"title":title,"sector":name,"zone":"whiteout","type":"floorplan","mb":2.0,"seconds":2.0,
		"bounds":[rect.position.x,rect.position.y,rect.size.x,rect.size.y],
		"floor_index":i,"building":name,"surveyed":{}}

func id_for(b: Node3D, i: int) -> String:
	return "wo/"+(str(b.level) if str(b.code).contains("-") else "%s/%d" % [b.code,i+1])

func record(pos: Vector3) -> void:
	floor_id = ""
	room_block = null
	below = pos.y+1.5<zone.terrain.height_at(pos.x,pos.z)
	for b in catalogue.values():
		var local: Vector3 = b.to_local(pos)
		if local.y<-.28 or not b.footprint.has_point(Vector2(local.x,local.z)):
			continue
		for i in b.decks.size():
			var d: Dictionary = b.decks[i]
			if local.y<d.y-.28 or local.y>=d.y+d.h-.28:
				continue
			below = b.level!=""
			room_block = b
			deck_base = d.y
			floor_id = id_for(b,i)
			if not chart.plans.has(floor_id):
				chart.plans[floor_id] = descriptor(b,i)
			var plan: Dictionary = chart.plans[floor_id]
			var part: Dictionary = plan.surveyed.get_or_add(str(b.code),{"rooms":[],"links":[]})
			for j in d.rooms.size():
				var r: Array = d.rooms[j]
				if local.x>r[1] and local.x<r[3] and local.z>r[2] and local.z<r[4]:
					if j not in part.rooms:
						part.rooms.append(j)
						Profile.tablet.guide["Borealis / "+b.code+" / "+str(i+1)+" / "+r[0]] = "Visited on "+plan.title
					break
			for j in d.walls.size():
				var w: Array = d.walls[j]
				if w[4]<.27:
					continue
				for gap in w[5]:
					if gap[2]=="glass":
						continue
					var xy := Vector2(gap[0],w[1]) if w[0]==0 else Vector2(w[1],gap[0])
					if xy.distance_squared_to(Vector2(local.x,local.z))<12 and j not in part.links:
						part.links.append(j)
			if below:
				zone.current_building = -1
			return

func draw_floor(canvas: CanvasItem, plan: Dictionary, scale_m: float) -> void:
	for code in plan.get("surveyed",{}):
		if not catalogue.has(code):
			continue
		var b: Node3D = catalogue[code]
		var part: Dictionary = plan.surveyed[code]
		var deck: Dictionary = b.decks[plan.floor_index]
		var frame := Zone.flat_rect(b.transform,b.footprint)
		canvas.draw_rect(frame,Color("70847e"),false,1.5/scale_m)
		for i in part.rooms:
			if int(i)>=deck.rooms.size():
				continue
			var r: Array = deck.rooms[i]
			var rect := Zone.flat_rect(b.transform,Rect2(r[1],r[2],r[3]-r[1],r[4]-r[2]))
			canvas.draw_rect(rect,Color("a1b7aa"))
			canvas.draw_rect(rect,Color("23343b"),false,1.3/scale_m)
		for i in part.links:
			if int(i)>=deck.walls.size():
				continue
			var w: Array = deck.walls[i]
			for gap in w[5]:
				if gap[2]=="glass":
					continue
				var p: Vector3 = b.to_global(Vector3(gap[0],0,w[1]) if w[0]==0 else Vector3(w[1],0,gap[0]))
				canvas.draw_circle(Vector2(p.x,p.z),3.8/scale_m,Color("ffc47d"))

func draw_names(canvas: CanvasItem, plan: Dictionary, xf: Transform2D) -> void:
	for code in plan.get("surveyed",{}):
		if not catalogue.has(code):
			continue
		var b: Node3D = catalogue[code]
		var d: Dictionary = b.decks[plan.floor_index]
		var center := xf*Vector2(b.position.x,b.position.z)
		canvas._text(center,code)
		for j in plan.surveyed[code].rooms:
			if int(j)>=d.rooms.size():
				continue
			var r: Array = d.rooms[j]
			var p: Vector3 = b.to_global(Vector3((r[1]+r[3])*.5,0,(r[2]+r[4])*.5))
			var point := xf*Vector2(p.x,p.z)
			var size_m: Vector2 = Zone.flat_rect(b.transform,Rect2(r[1],r[2],r[3]-r[1],r[4]-r[2])).size
			var width: float = ThemeDB.fallback_font.get_string_size(r[0],HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
			if width+7 < size_m.x*xf.x.length() and size_m.y*xf.y.length()>32:
				canvas._text(point+Vector2(-width*.5,5),r[0])
			if point.distance_to(canvas.get_local_mouse_position())<35:
				canvas.hover = r[0]
