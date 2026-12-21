extends RefCounted
## Ceiling services suspended from the surveyed slab. All equipment remains
## above the occupied floor, with access to the same cabinet and cross aisle.
const STEEL := "metal_galv"
const DARK := "steel_dark"
const BLUE := "metal_blue"
const WHITE := "metal_white"
const FIRE := "paint_orange"
const Fabrication := preload("res://scripts/world/whiteout/fabrication.gd")
var m: MeshKit
var height: float
var half: float
var z: float

func fit(kit: MeshKit,role: String,width: float,depth: float,h: float,room: String) -> void:
	m = kit
	height = h
	half = width*.5
	z = depth*.5
	match role:
		"clinic","triage","theatre","ward","isolation","lab","cold","decon":
			_rooms(role)
		"thermal","water","cooling","power","truck","compute":
			_distribution(role)
		"control","watch","records":
			_cable_tray(room)
		"twin","refuge":
			_screens(2.63,"pbr_fabric_tan")

func _support(p: Vector3,spacing: float) -> void:
	m.box(DARK,p,Vector3(spacing+.11,.079,.078),.007)
	for s: int in [-1,1]:
		var low := p+Vector3(spacing*s*.5,0,0)
		var high := Vector3(low.x,height-.15,low.z)
		m.tube(STEEL,low,high,.026,-1,8)
		m.cyl(STEEL,high,.086,.093,10)

func _screens(y: float,cloth: String) -> void:
	# Gathered header and runners. Leave the middle of the track open
	# so the bunks or bedside work light remain visible from the entry.
	for s: int in [-1,1]:
		var x: float = s*(half-1.86)
		var p := Vector3(x,y,-z+2.31)
		m.box(WHITE,p,Vector3(3.21,.072,.077),.011)
		for shift: float in [-1.45,1.45]:
			var a := p+Vector3.RIGHT*shift
			m.tube(STEEL,a,Vector3(a.x,height-.16,a.z),.021,-1,8)
		for i in 10:
			var a := p+Vector3((1.43-i*.123)*s,-.085,0)
			var b := a-Vector3.UP*(.278+.034*sin(i*.53))
			m.cyl(STEEL,a+Vector3.UP*.047,.019,.087,8)
			m.tube(cloth,a,b,.069,.084,12)
			m.cyl("pbr_fabric_blue",b+Vector3.UP*.038,.087,.024,12)

func _rooms(role: String) -> void:
	var sterile := role in ["clinic","triage","ward","theatre","isolation","decon"]
	var cold := role=="cold"
	var x := minf(half-1.55,3.68)
	var y := minf(height-.92,3.24)
	if sterile and half>=4.03:
		_screens(2.73,"pbr_fabric_white")
	for s: int in [-1,1]:
		# Twin service rails above the workstations. A pendant can be
		# rotated clear of carts without repositioning the work surface.
		var p := Vector3(s*x,y,0)
		m.box(WHITE,p,Vector3(.421,.281,2*z-.29),.026)
		m.box(BLUE,p-Vector3.UP*.145,Vector3(.321,.032,2*z-.34))
		for i in 3:
			var a := p+Vector3.BACK*((i-1)*z*.73)
			_support(a-Vector3.UP*.189,.53)
			if i==1 or (i==2 and z>5.8):
				var arm := a+Vector3(0,-.272,.37)
				var end := arm+Vector3((-.82 if sterile else -.434)*s,0,.409)
				m.cyl(STEEL,arm,.107,.318,16)
				m.tube(WHITE,arm,end,.088,-1,10)
				m.cyl(BLUE,end,.112,.192,16)
				m.cyl(STEEL,end-Vector3.UP*.205,.058,.411,12)
				m.box(WHITE,end-Vector3.UP*.488,Vector3(.372,.396,.282),.024)
				m.box(DARK,end+Vector3(0,-.484,.14),Vector3(.318,.308,.027),.009)
				for j in 3:
					m.cyl(STEEL if j!=1 else FIRE,end+Vector3((j-1)*.086,-.548,.17),.031,.048,12,Vector3.BACK)
			if cold:
				var grille := a+Vector3(0,-.345,0)
				m.box(DARK,grille,Vector3(.77,.301,1.17))
				for j in 10:
					m.box(STEEL,grille+Vector3(0,-.156,(j-4.5)*.107),Vector3(.742,.034,.056))

func _distribution(role: String) -> void:
	var y := minf(height-.92,3.64)
	var dry := role in ["power","compute"]
	var radius := .148 if dry else (.314 if role=="cooling" else .228)
	var offset := radius+.099
	var x := minf(half-1.69,3.25)
	for s: int in [-1,1]:
		var start := Vector3(x*s,y,0)
		for i: int in [-1,1]:
			var p := start+Vector3(i*offset,0,0)
			var skin := STEEL if i<0 else BLUE
			if dry:
				m.box(DARK,p,Vector3(.421,.209,2*z-.282))
				for j in 4:
					m.cyl(BLUE if j else FIRE,p+Vector3((j-1.5)*.093,-.121,0),.041,2*z-.285,8,Vector3.BACK)
			else:
				m.cyl(skin,p,radius,2*z-.211,18,Vector3.BACK)
			for j in 4:
				var at := p+Vector3.BACK*(j-1.5)*z*.53
				if not dry:
					m.cyl(DARK,at,radius*1.17,.132,16,Vector3.BACK)
					m.cyl(FIRE if i>0 else WHITE,at+Vector3.BACK*.156,radius+.005,.107,16,Vector3.BACK)
				if i>0:
					_support(at-Vector3(offset,radius+.052,0),4*offset+.097)
		if not dry:
			var elbow := start+Vector3(offset,0,-z+.913)
			var base := Vector3(elbow.x,2.558,elbow.z)
			Fabrication.line(m,BLUE,[elbow,base,Vector3(base.x,base.y,-z+.098)],radius*.71,14)
			m.cyl(STEEL,base+Vector3.UP*.32,radius,.134,16)
			m.cyl(STEEL,base+Vector3(0,.32,.248),.106,.316,18,Vector3.BACK)
			m.cyl(WHITE,base+Vector3(0,.32,.412),.082,.012,18,Vector3.BACK)
			m.box(DARK,base+Vector3(-.012,.347,.421),Vector3(.012,.073,.006),0,Vector3(0,0,27))

func _cable_tray(room: String) -> void:
	var x := minf(3.38,half-1.09)
	var y := minf(3.38,height-.78)
	var stripe := FIRE if room.contains("dispatch") else BLUE
	for s: int in [-1,1]:
		var p := Vector3(s*x,y,0)
		for i: int in [-1,1]:
			m.box(DARK,p+Vector3.RIGHT*i*.258,Vector3(.065,.18,2*z-.263))
		for i in 5:
			m.cyl(stripe if i==1 else DARK,p+Vector3.RIGHT*(i-2)*.084,.041,2*z-.269,8,Vector3.BACK)
		for j in 4:
			_support(p+Vector3(0,-.115,(j-1.5)*z*.531),.649)
		var end := p+Vector3.FORWARD*(z-.365)
		m.box("metal_grey",end-Vector3.UP*.465,Vector3(.472,1.04,.302),.017)
		m.box(BLUE,end+Vector3(0,-.713,.134),Vector3(.691,.617,.167),.024)
		for j in 6:
			m.box(DARK,end+Vector3(0,-.84+.048*j,.222),Vector3(.508,.024,.039))
