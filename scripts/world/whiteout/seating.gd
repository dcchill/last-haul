extends RefCounted
## Borealis purchases task chairs and tables in lots. Residents and directors
## have their own older pieces. Keep the deck plan as the sole collision source.
const Parlor := preload("res://scripts/world/regional/parlor.gd")
const Furniture := preload("res://scripts/world/whiteout/furniture.gd")
const KINDS := ["armchair","sofa","sofa_red","coffee_table"]
var stock := Parlor.new()
var rooms := {}
var _books: Parlor.Library
var _forms := {}

static func _chair(title: String, role: String, index: int, seed: int) -> String:
	if role=="executive":
		# One guest chair by the desk, the other for the director.
		if index:
			return Parlor.SWIVEL
		return Parlor.OVAL if title in ["Legal director","HR director","Executive suite"] else Parlor.CLUB
	if title in ["Reading room","Quiet"]:
		return Parlor.CLUB if index else Parlor.SWIVEL
	if title.begins_with("Reading") or title.begins_with("Quiet"):
		return Parlor.OVAL if index else Parlor.ROCKER
	if title in ["Family suite","Family 4","Living 3"]:
		return Parlor.ROCKER
	if title in ["Private lounge","Director residence"]:
		return Parlor.OVAL
	return Parlor.SWIVEL if seed%3==0 or title in ["Television","Games","Living 1"] else Parlor.CLUB

static func _sofa(title: String, role: String, index: int, seed: int) -> String:
	if title in ["Family suite","Living 3","Television"]:
		return Parlor.QUILT
	if title in ["Reading room","Quiet"]:
		return Parlor.TUFTED
	if role=="executive":
		return Parlor.SETTEE if title in ["Legal director","Finance director","Executive suite"] else Parlor.TUFTED
	if title=="Private lounge":
		return Parlor.SETTEE if index else Parlor.TUFTED
	if title=="Director residence" or title=="Reading":
		return Parlor.SETTEE
	return Parlor.ROLL_ARM if seed%2 or title=="Living 4" else Parlor.TUFTED

func reserve(code: String, title: String, role: String, seed: int, kind: String, index: int, xf: Transform3D, floor_y: float) -> void:
	var id := ""
	var dye := ""
	var papers := ""
	match kind:
		"armchair":
			id = _chair(title,role,index,seed)
			if id in [Parlor.OVAL,Parlor.CLUB]:
				dye = "b4c8d0" if role=="executive" else "d4c8a5" if seed%2 else "a3b7a2"
		"sofa":
			id = _sofa(title,role,index,seed)
			if id in [Parlor.SETTEE,Parlor.ROLL_ARM]:
				dye = "b0becb" if seed%2 else "ddcaab"
		"sofa_red":
			id = Parlor.SETTEE if title in ["Living 1","Living","Family 4","Quiet room"] else Parlor.ROLL_ARM
			dye = "bf6658" if id==Parlor.SETTEE else "ed997c"
		"coffee_table":
			if role=="executive":
				id = Parlor.WALNUT if seed%3 else Parlor.INLAY
				papers = "docket" if seed%2 else "brief"
			elif code=="F02" and title in ["Living","Living 1"]:
				id = Parlor.PAINTED
				dye = "ced1d6"
				papers = "book"
			elif title.begins_with("Reading") or title=="Quiet room":
				id = Parlor.WALNUT
				papers = "book"
			else:
				id = Parlor.INLAY
				if title in ["Staff break","Break room"]:
					papers = "brief"
	var by_slot: Dictionary = rooms.get_or_add(code,{})
	var base := xf
	base.origin.y = floor_y
	by_slot[xf] = {"model":id,"dye":dye,"papers":papers,"base":base}

func _paper(id: String) -> Array:
	if id=="book":
		if not _books:
			_books = Parlor.Library.acquire("homestead")
		return [_books.meshes.loose_pages,Transform3D(Basis(Vector3.UP,-.19),Vector3(-.113,.426,.072))]
	if not _forms.has(id):
		var file := Furniture.new()
		file._form(.156 if id=="brief" else -.152,.016,0,-8 if id=="brief" else 12,7 if id=="brief" else 11)
		var mesh := file.m.build()
		Mats.make_still(mesh)
		file.paper.apply(mesh)
		_forms[id] = mesh
	return [_forms[id],Transform3D(Basis.IDENTITY,Vector3.UP*.426)]

func batches(code: String) -> Dictionary:
	var groups := {}
	for xf: Transform3D in rooms[code]:
		var spec: Dictionary = rooms[code][xf]
		for part: Array in stock.parts(spec.model,spec.dye):
			groups.get_or_add(part[0],[]).append(spec.base*part[1])
		if spec.papers!="":
			var detail := _paper(spec.papers)
			groups.get_or_add(detail[0],[]).append(spec.base*detail[1])
	return groups
