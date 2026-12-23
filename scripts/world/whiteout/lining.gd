extends RefCounted
## Finish the surveyed wall runs rather than drawing a box around the room.
## Each break follows the same door, window and transfer slots as collision.
const OAK := "wood_dark"
const RAIL := "metal_galv"
const BONE := "metal_white"
const SLATE := "metal_blue"
const BLACK := "steel_dark"
const AMBER := "paint_orange"
const PROFILES := preload("res://scripts/world/whiteout/winter_finish.gd")
var m: MeshKit
var code: String
var lodge: bool
var sterile: bool
var accent: String
var lower: String

func configure(kit: MeshKit, id: String) -> void:
	m = kit
	code = id
	lodge = id in PROFILES.RESIDENTIAL
	sterile = id in PROFILES.MEDICAL or id.begins_with("B2-")
	accent = OAK if lodge else SLATE if sterile else BLACK
	lower = "wood" if lodge else BONE if sterile else SLATE

func course(deck: Dictionary, line: Array) -> void:
	var axis := int(line[0])
	var v := float(line[1])
	var thickness := float(line[4])
	var external := thickness>.27
	for s: int in [-1,1]:
		if external and s==signf(v):
			continue
		var point := Vector3(0,deck.y,v+s*thickness*.5) if axis==0 else Vector3(v+s*thickness*.5,deck.y,0)
		var turn := float(90*s) if axis else (0. if s==1 else 180.)
		var sign_u := -s if axis else s
		m.push_at(point,Vector3(0,turn,0))
		var edge := float(line[2])
		for hole in line[5]+[[line[3],0,"end"]]:
			if hole[2]=="glass":
				continue
			var a := float(hole[0])-float(hole[1])*.5
			var size := a-edge-.012
			if size>.071:
				var x := sign_u*(edge+a)*.5
				# Water-resistant lower lining with a rail fixed through
				# to the studs. Hospital carts strike a replaceable bumper.
				m.box(lower,Vector3(x,.518,.008),Vector3(size,.814,.022))
				m.box(accent,Vector3(x,.096,.019),Vector3(size,.189,.045))
				m.box(accent,Vector3(x,.927,.017),Vector3(size,.082,.058))
				m.box(RAIL if not lodge else "wood",Vector3(x,.962,.023),Vector3(size,.012,.063))
				if sterile:
					m.box(BONE,Vector3(x,.925,.054),Vector3(size,.04,.025))
				elif not lodge and size>1.2:
					m.box(AMBER if code.left(1) in ["G","H","D"] else RAIL,Vector3(x,.904,.047),Vector3(size,.023,.008))
				if lodge:
					var count := ceili(size/.713)
					for j in count:
						m.box(OAK,Vector3(x+size*((j+.5)/count-.5),.535,.024),Vector3(.034,.766,.016))
			edge = a+float(hole[1])
			if not external and hole[1]>0 and hole[2]=="door":
				_architrave(float(hole[0])*sign_u,hole[1])
		m.pop()

func _architrave(center: float, width: float) -> void:
	for s: int in [-1,1]:
		var x := center+s*(width*.5+.079)
		m.box(accent,Vector3(x,1.184,.029),Vector3(.136,2.378,.059))
		m.box(RAIL,Vector3(x+s*.065,1.196,.063),Vector3(.022,2.374,.017))
		m.box(BLACK,Vector3(x,.163,.058),Vector3(.163,.316,.026))
	m.box(accent,Vector3(center,2.389,.025),Vector3(width+.292,.119,.061))
