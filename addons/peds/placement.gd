@tool
extends RefCounted
## Footprint radius and projection depth in metres. Negative face Z is the seat.
const SIZES := {"spall":[.11,.019],"plaster":[.055,.009],"rubble":[.065,.032],"glass":[.045,.005],
	"splinter":[.10,.009],"icicle":[.033,.24],"vine":[.27,.027],"root":[.25,.03],"rebar":[.115,.018],
	"water":[.23,.012],"soot":[.28,.012],"runoff":[.2,.012],"repairs":[.15,.012],"leaves":[.11,.014]}

static func sites(geo) -> Array:
	var out := []
	var used := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 773
	for t in geo.triangles:
		var n: Vector3 = t.n
		if t.mat<0 or t.mat==5 or t.creases.is_empty() or (t.p[1]-t.p[0]).cross(t.p[2]-t.p[0]).length()<.018:
			continue
		var choices := []
		if n.y>.99:
			choices = ["plaster","rubble","glass","leaves"]
		elif n.y<-.985 and not t.inside:
			choices = ["icicle"]
		elif absf(n.y)<.035:
			choices = ["water","repairs","soot"]
			if t.mat==0:
				choices.append_array(["spall","rebar"])
			elif t.mat==2:
				choices.append("runoff")
			elif t.mat==3:
				choices.append("splinter")
			if not t.inside:
				choices.append_array(["vine","root"])
		for kind in choices:
			var radius: float = SIZES[kind][0]
			var depth: float = SIZES[kind][1]
			var edge: Array = t.creases[rng.randi()%t.creases.size()]
			var a: Vector3 = edge[0]
			var b: Vector3 = a
			for point: Vector3 in t.p:
				if absf((point-a).dot(edge[1]))<.001 and point.distance_to(a)>b.distance_to(a):
					b = point
			var p: Vector3 = a.lerp(b,rng.randf_range(.19,.81)) + edge[1]*(radius+.008)
			if n.y>.99:
				if p.y>t.floor+.15 or p.y<t.floor-.08 or t.mat==2:
					continue
				if kind=="glass" and not geo.windows.any(func(b): return p.y<b.position.y and b.grow(1.55).has_point(p)):
					continue
				if kind=="leaves" and (t.inside or geo.vegetation.is_empty()):
					continue
				# Keep fragments within the perimeter strip along a wall.
				var wall := false
				for j in geo.grid.get(geo.cell_at(p),[]):
					var other: Dictionary = geo.triangles[j]
					if kind=="rubble" and other.mat not in [0,1]:
						continue
					if kind=="plaster" and other.mat!=4:
						continue
					if absf(other.n.y)<.1 and other.box.grow(.4).has_point(p) and other.box.end.y>p.y+.25:
						wall = true
						break
				if not wall:
					continue
			if kind=="icicle" and (p.y-t.floor<2.75 or t.exposure<.2):
				continue
			if kind=="root" and (absf(p.y-t.floor-.24)>.14 or not geo.vegetation.any(func(v): return v.distance_to(p)<2.5)):
				continue
			if kind=="vine" and (p.y-t.floor>1.7 or t.mat==2 or t.exposure<.15):
				continue
			if kind in ["runoff","water"] and (p.y-t.floor<1.4 or t.inside):
				continue
			if kind=="water" and geo.runoff(p)<.08 and p.y-t.floor<2.25:
				continue
			if p.y<geo.ground_at(p)-.05 and not t.inside:
				continue
			var cell := [Vector3i((p*2).floor()),kind]
			if used.has(cell):
				continue
			if not geo.clear(p,n,radius,depth):
				geo.stats.rejected += 1
				continue
			used[cell] = true
			var intensity: float = geo.weight(p)
			if kind in ["water","runoff"]:
				intensity *= minf(1.,t.exposure+.5*geo.runoff(p))
			out.append([kind,p,n,intensity])
	return out

static func select_sites(candidates: Array, weights: Dictionary, salt: int, opt: Dictionary) -> Array:
	var out := []
	var counts := {}
	var occupied := []
	var chunks := {}
	var max_detail := clampi(opt.get("budget",32),0,128)
	for site in candidates:
		var kind: String = site[0]
		var p: Vector3 = site[1]
		var cell := Vector3i((p/12.).floor())
		if chunks.get(cell,0)>=clampi(ceili(7.*opt.get("importance",1)),3,14):
			continue
		var code := hash([salt,kind,p,opt.get("layer_seeds",{}).get(kind,0)])
		var chance: float = weights[kind]*site[3]
		if kind in ["vine","root"] and opt.get("climate")=="western_airbase" and weights.water<.25:
			continue
		if kind in ["rebar","spall"] and weights.spall<(.77 if kind=="rebar" else .5):
			continue
		match kind:
			"runoff": chance *= weights.oxidation
			"glass": chance *= weights.cracks
			"root": chance *= weights.cracks
			"rubble": chance *= maxf(weights.spall,weights.mortar)
			"plaster": chance *= weights.peel
		if chance<=0 or (code%1000)*.001>chance or counts.get(kind,0)>=6:
			continue
		if occupied.any(func(q): return p.distance_to(q)<.5):
			continue
		if out.size()>=max_detail:
			break
		occupied.append(p)
		chunks[cell] = chunks.get(cell,0)+1
		counts[kind] = counts.get(kind,0)+1
		out.append({"kind":kind,"point":p,"normal":site[2],"variant":(code/1000)%3})
	return out
