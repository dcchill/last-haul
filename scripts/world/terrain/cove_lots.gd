extends RefCounted
## Woodlands 2. Compare the authored envelope and access with the fitted
## assemblies before dispatch. Position and rotation remain with the survey.
const FIT := {
	"General Store":[10,10,true,"store"],
	"Chapel":[10,15,false,"chapel"],
	"Farmhouse":[12,11,true,"farmhouse"],
	"Hay Barn":[15,19,true,"barn"],
	"Equipment Shed":[9,8,false,"garage"],
	"Henhouse":[5,4,false,"cottage"],
	"Ridge Cabin":[7,6,true,"cabin"],
	"Hunting Shack":[5,4,false,"cottage"],
	"Forestry Shack":[6,4,false,"cottage"],
	"Creek Cabin":[8,6,false,"cottage"],
	"Meadow Cabin":[8,7,true,"cabin"],
	"Old Homestead":[9,7,false,"ruin"],
	"Orchard House":[10,8,false,"cottage"],
	"Hollow Cabin":[8,6,true,"cabin"],
	"Tenant House":[9,7,false,"cottage"],
	"Burned Homestead":[8,7,false,"ruin"],
	"Roadside Garage":[10,8,false,"garage"],
	"Mill House":[9,8,false,"cottage"],
	"Potter House":[10,8,true,"cabin"],
	"Smokehouse":[5,4,false,"cottage"],
	"Parsonage":[9,8,false,"cottage"],
	"Orchard Cottage":[8,7,true,"cabin"],
	"Joinery":[11,8,false,"cottage"],
	"Boarding House":[11,10,false,"cottage"],
	"Pump House":[6,4,false,"cottage"],
	"Tenant Cottage":[8,8,false,"cottage"],
	"Riverside House":[9,8,false,"cottage"],
	"Hill Cottage":[9,7,false,"cottage"],
}

static func resolve(site: Array) -> String:
	var id: String = site[0]
	var shop := preload("res://scripts/world/terrain/cove_commerce.gd")
	if shop.accepts(id,Vector2(site[4],site[5])*.5,site[6]):
		return "high_street"
	if FIT.has(id) and site.slice(4,7)==FIT[id].slice(0,3):
		return FIT[id][3]
	return ""


# Bring the drive to a known edge, never through an intervening property,
# drainage channel or backcountry clearing. Waypoints are in survey metres.
const DRIVES := {
	"Farmhouse":[1.46,[-337,-250],[-346,-250],[-351,-253],[-359,-253]],
	"Hay Barn":[2.04,[-328,-279],[-341,-279],[-351,-282],[-359,-282]],
	"Henhouse":[.66,[-309,-260],[-315,-263],[-330,-264]],
	"Equipment Shed":[1.45,[-309,-244],[-315,-244],[-321,-253],[-324,-264]],
	"Orchard House":[1.46,[640,-904],[641,-899],[648,-899],[649,-916],[642,-933],[642,-945]],
	"Roadside Garage":[2.47,[-354,738],[-344,738],[-333,733]],
	"Meadow Cabin":[.78,[-2696,635],[-2699,649],[-2698,661],[-2700,674]],
	"Tenant House":[1.61,[4020,-546],[4003,-546],[3985,-542],[3965,-544]],
	"Mill House":[1.46,[-1896,1048],[-1897,1065],[-1884,1083],[-1865,1107]],
	"Potter House":[1.07,[3066,-563],[3066,-555]],
	"Smokehouse":[.81,[3066,-584],[3075,-585],[3075,-574],[3075,-555]],
	"Parsonage":[1.18,[3083,-550],[3083,-555]],
	"Orchard Cottage":[1.12,[3125,-550],[3125,-556]],
	"Joinery":[1.88,[3179,-561],[3179,-557]],
	"Boarding House":[1.41,[3161,-545],[3160,-557]],
	"Pump House":[1.17,[3216,-555],[3215,-550]],
	"Tenant Cottage":[1.07,[2990,-548],[2990,-550]],
	"Riverside House":[1.17,[2943,-539],[2944,-550]],
	"Hill Cottage":[1.37,[3136,-628],[3135,-614],[3135,-607]]}

static func grounds(lot) -> void:
	if lot.title in DRIVES:
		var lane: Array = DRIVES[lot.title]
		for j in range(2,lane.size()):
			var a: Array = lane[j-1]
			var b: Array = lane[j]
			lot.terrain.wear_lane(Vector2(a[0],a[1]),Vector2(b[0],b[1]),lane[0])
	match lot.title:
		"Orchard House","Orchard Cottage":
			_orchard(lot)
		"Pump House","Smokehouse","Forestry Shack","Hunting Shack":
			_service(lot)
		"Riverside House","Hill Cottage","Mill House","Tenant House","Boarding House","Joinery","Parsonage":
			_boundary(lot)
		"Henhouse":
			_run(lot)


static func _orchard(lot) -> void:
	var cottage: bool = lot.title=="Orchard Cottage"
	# Old pruning rows on the west of the driveway. Two tree vacancies.
	for i in (2 if cottage else 3):
		for j in (3 if cottage else 5):
			if (i==1 and j==1) or (i==2 and j==3):
				continue
			var p: Vector3 = lot.transform * Vector3(-8.63-i*5.43,0,-6.21+j*5.64+.33*sin(4*i+j))
			var at := Vector2(p.x,p.z)
			lot.terrain.reserve_plot(Rect2(at,Vector2.ZERO).grow(4.2),true)
			lot.terrain.plant_tree(at,4,.81+.12*sin(i*1.3-j),i*.73+j*2.21)
	lot.prop("+broken_produce_crate",-5.64,lot.land(-5.64,3.71),3.71,-.23)
	lot.prop("+garden_trellis",-5.67,lot.land(-5.67,1.27),1.27,PI/2)


static func _service(lot) -> void:
	var p: float = lot.d+.72
	if lot.title=="Pump House":
		for i in 2:
			var x := -1.62+i*.53
			lot.conduit("zinc",[Vector3(x,lot.land(x,p)-.13,p),Vector3(x,.99,p),Vector3(x,.99,p-.8)],.072)
			lot.tube("oxide",Vector3(x,.57,p),Vector3(x,.729,p),.116)
			lot.tube("iron",Vector3(x,.651,p),Vector3(x,.651,p+.18),.026)
	else:
		var frame = preload("res://scripts/world/terrain/cove_frontage.gd").new(lot)
		frame._face(0,lot.d,0)
		frame._shed(0,3.17,1.29,2.829,.17)
		for x in [-1.379,1.379]:
			lot.beam("aged",Vector3(x,1.765,lot.d),Vector3(x,2.517,lot.d+1.19),.089,.098)
		if lot.title=="Smokehouse":
			lot.tube("iron",Vector3(-.238,3.26,-.8),Vector3(-.238,5.232,-.8),.126)
			lot.tube("rust",Vector3(-.238,5.228,-.8),Vector3(-.238,5.394,-.8),.227,.04)
		else:
			lot.prop("+folded_camp_chair",1.672,lot.land(1.672,p),p,-.353,false)
			lot.prop("+mooring_rope_coil",-1.421,lot.land(-1.421,p),p,.256,false)


static func _boundary(lot) -> void:
	var z: float = lot.d+5.62
	var left: bool = lot.title in ["Boarding House","Joinery","Mill House"]
	var s := -1. if left else 1.
	for j in 4:
		var x := s*(2.62+2.266*j)
		var at := Vector3(x,lot.land(x,z),z)
		lot.tube("aged",at-Vector3.UP*.17,at+Vector3.UP*1.14,.076,.065,9)
		lot.solid("wood",at+Vector3.UP*.563,Vector3(.147,1.13,.147))
		if j==3:
			continue
		var end := Vector3(x+s*2.266,lot.land(x+s*2.266,z),z)
		for h in [.494,.978]:
			lot.beam("aged" if j%2 else "oak",at+Vector3(0,h,-.084),end+Vector3(0,h,-.084),.099,.049)
			for point in [at,end]:
				lot.tube("iron",point+Vector3(0,h,-.069),point+Vector3(0,h,-.121),.016,-1,7)
		lot.solid("wood",at.lerp(end,.5)+Vector3.UP*.736,Vector3(2.266,.583,.099))


static func _run(lot) -> void:
	# Nesting boxes and the low welded-wire run face the coop's service side.
	for i in 3:
		var z := (i-1)*.686
		lot.box("aged",2.728,.658,z,.537,.421,.662,true)
		lot.box("tin",2.733,.921,z,.644,.03,.674,false,Basis(Vector3.BACK,-.161))
		lot.box("iron",3.004,.771,z,.031,.097,.072)
	for j in 2:
		var s := j*2.-1.
		var start := Vector3(2.57,0,s*1.46)
		for n in 3:
			var p := start+Vector3.RIGHT*(n*1.74)
			lot.tube("aged",p-Vector3.UP*.418,p+Vector3.UP*.996,.055,-1,10)
		for k in 10:
			lot.beam("zinc",start+Vector3.UP*k*.1,start+Vector3(3.48,k*.1,0),.007,.007)
		for k in 29:
			var q := start+Vector3.RIGHT*k*.12
			lot.beam("zinc",q-Vector3.UP*.19,q+Vector3.UP*.97,.007,.007)
		lot.solid("metal",start+Vector3(1.74,.431,0),Vector3(3.48,1.093,.054))
