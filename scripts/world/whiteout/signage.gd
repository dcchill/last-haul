extends RefCounted
## Labels are installed with their furniture group. The reader plate stays
## on the passage side when the door is open.
const HAZARDS := {"D":"HOT RETURN   /   SURFACE CHAUDE","C":"CONTROLLED AREA   /   ACCÈS LIMITÉ",
	"H":"HIGH VOLTAGE   /   HAUTE TENSION","B2":"QUARANTINE   /   QUARANTAINE",
	"B3":"COOLANT   /   LIQUIDE SOUS PRESSION","B1":"LOW CLEARANCE   /   HAUTEUR LIMITÉE",
	"G":"MOVING LOADS   /   CHARGES EN MOUVEMENT"}
var kit := MeshKit.new()
var group: Node3D

func attach(block: Node3D, root: Node3D) -> void:
	group = root
	var counter := 0
	var sector := str(block.level) if block.level!="" else str(block.code).left(1)
	for leaf in block.get_children():
		if not leaf.has_method("credential"):
			continue
		var outside: float = -leaf.inside
		var width := float(leaf.width)
		var yaw := PI if outside<0 else .0
		var at: Transform3D = leaf.transform*Transform3D(Basis(Vector3.UP,yaw),Vector3(width*.5,2.507,.123*outside))
		if leaf.weather_seal:
			at = leaf.transform*Transform3D(Basis(Vector3.UP,PI-yaw),Vector3(width*.5,2.48,-.58*outside))
			kit.push(at)
			kit.box("steel_dark",Vector3.ZERO,Vector3(1.17,.29,.072))
			kit.box("paint_orange",Vector3(-.51,0,.035),Vector3(.061,.22,.029))
			_text(at,"EXIT    /    SORTIE",.101,.0)
			kit.pop()
			continue
		if leaf.label=="":
			continue
		var level := 1
		for deck in block.decks:
			if deck.y<leaf.position.y:
				level = block.decks.find(deck)+1
		counter += 1
		var id := "%s   /   %d%02d" % [block.code,level,counter]
		var rank := str(leaf.required).to_upper()
		if rank!="":
			id += "    ·    "+rank
		kit.push(at)
		kit.box("steel_dark",Vector3.ZERO,Vector3(1.38,.35,.049))
		kit.box("paint_orange" if rank!="" else "metal_galv",Vector3(-.638,0,.03),Vector3(.047,.293,.03))
		var name := str(leaf.label).to_upper()
		_text(at,name,minf(.117,1.75/name.length()),.052)
		_text(at,id,minf(.065,1.91/id.length()),-.079)
		kit.pop()
		if (counter==1 or counter%8==0) and sector in HAZARDS:
			var hazard := str(HAZARDS[sector])
			var tf := at*Transform3D(Basis.IDENTITY,Vector3(0,.32,0))
			kit.push(tf)
			kit.box("paint_orange",Vector3.ZERO,Vector3(1.38,.204,.034))
			_text(tf,hazard,minf(.06,2.03/hazard.length()),0)
			kit.pop()
	if not kit.is_empty():
		var mesh := kit.build_instance(false)
		mesh.visibility_range_end = 38
		mesh.name = "Wayfinding"
		root.add_child(mesh)

func _text(tf: Transform3D, text: String, height: float, offset: float) -> void:
	var glyph := Label3D.new()
	glyph.text = text
	glyph.pixel_size = height/68
	glyph.font_size = 68
	glyph.outline_size = 0
	glyph.shaded = false
	glyph.modulate = Color("e7e5d9")
	glyph.transform = tf*Transform3D(Basis.IDENTITY,Vector3(.022,offset,.041))
	glyph.visibility_range_end = 21
	glyph.visibility_range_end_margin = 2
	glyph.double_sided = false
	group.add_child(glyph)
