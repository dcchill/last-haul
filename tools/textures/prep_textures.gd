extends SceneTree
## Turns downloaded ambientCG colour maps into the game's surface detail textures.
##   godot --headless --script res://tools/textures/prep_textures.gd -- <download_dir>
## <download_dir> holds one folder per ambientCG asset id with its *_Color.jpg
## (from https://ambientcg.com/get?file=<id>_1K-JPG.zip). Output: assets/textures/<name>.png
##
## Each map is downscaled, mostly desaturated and normalised to a mid-grey mean, so
## the material tint in Mats carries the hue and the photo carries pattern, stains
## and wear. Shaders read it as `tint * tex * 2`. DECALS builds the story decals
## (assets/textures/decals) from CC0 masks the same way.

## name -> [ambientCG id, size px, colour kept (0 = grey, 1 = original)]
const SETS := {
	"concrete": ["Concrete034", 512, 0.25],
	"concrete_stained": ["Concrete031", 512, 0.3],
	"plaster": ["Plaster007", 512, 0.3],
	"paint_peel": ["PaintedPlaster016", 512, 0.35],
	"brick": ["Bricks071", 512, 0.3],
	"tile": ["Tiles107", 512, 0.2],
	"asphalt": ["Asphalt025C", 512, 0.2],
	"rust": ["Rust009", 512, 0.45],
	"metal_worn": ["Metal041B", 512, 0.45],
	"wood": ["Planks023A", 512, 0.35],
	"wood_floor": ["WoodFloor041", 512, 0.35],
	"carpet": ["Carpet012", 256, 0.1],
	"fabric": ["Fabric026", 256, 0.1],
	"roof": ["RoofingTiles013A", 512, 0.2],
	"ground": ["Ground037", 512, 0.5],
	"dirt": ["Ground079S", 512, 0.3],
	"gravel": ["Gravel023", 512, 0.2],
	"sand": ["Ground080", 512, 0.3],
	"grime": ["SurfaceImperfections003", 512, 0.0],
}

## Story decals: RGBA PNGs in assets/textures/decals, built from CC0 masks.
##   mask: <asset id>/<file> whose luminance gives the alpha; invert flips it.
##   lo/hi: percentiles of the mask mapped to alpha 0..1 (robust to each map's range).
##   color: flat colour, or colour_src: an image to take (aged) colour from.
##   edge: soft fade at the square's border; radial: fade to a soft disc.
const DECALS := {
	"leak_stain": {"mask": "Leaking006/Leaking006_1K-JPG_Opacity.jpg", "lo": 0.45, "hi": 0.97,
		"colour_src": "Leaking006/Leaking006_1K-JPG_Color.jpg", "tint": Color(0.55, 0.5, 0.42), "edge": 0.05},
	"drips": {"mask": "Leaking017B/Leaking017B_1K-PNG_Displacement.png", "lo": 0.8, "hi": 0.995,
		"color": Color(0.09, 0.08, 0.06), "edge": 0.06},
	"drips_b": {"mask": "Leaking012A/Leaking012A_1K-PNG_Displacement.png", "lo": 0.8, "hi": 0.995,
		"color": Color(0.11, 0.09, 0.06), "edge": 0.06},
	"streaks": {"mask": "Leaking012A/Leaking012A_1K-PNG_Roughness.png", "invert": true, "lo": 0.5, "hi": 0.99,
		"color": Color(0.1, 0.09, 0.07), "edge": 0.1},
	"grime_patch": {"mask": "SurfaceImperfections003/SurfaceImperfections003_1K-JPG_Opacity.jpg", "lo": 0.35, "hi": 0.98,
		"color": Color(0.11, 0.095, 0.075), "radial": true},
	"blood_pool": {"mask": "Leaking006/Leaking006_1K-JPG_Opacity.jpg", "lo": 0.5, "hi": 0.95,
		"color": Color(0.3, 0.04, 0.03), "edge": 0.05},
	"blood_smear": {"mask": "Leaking017B/Leaking017B_1K-PNG_Displacement.png", "lo": 0.75, "hi": 0.99,
		"color": Color(0.34, 0.06, 0.04), "edge": 0.08},
	"scorch": {"mask": "SurfaceImperfections003/SurfaceImperfections003_1K-JPG_Opacity.jpg", "lo": 0.2, "hi": 0.9,
		"color": Color(0.03, 0.028, 0.025), "radial": true},
}

func _init() -> void:
	var src: String = OS.get_cmdline_user_args()[0]
	_decals(src)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/textures"))
	for name in SETS:
		var def: Array = SETS[name]
		var path := "%s/%s/%s_1K-JPG_Color.jpg" % [src, def[0], def[0]]
		var img := Image.load_from_file(path)
		if img == null:
			push_error("missing " + path)
			continue
		img.convert(Image.FORMAT_RGB8)
		img.resize(def[1], def[1], Image.INTERPOLATE_LANCZOS)
		_normalise(img, def[2], name == "grime")
		var out := "res://assets/textures/%s.png" % name
		img.save_png(out)
		print(name, " <- ", def[0], " ", def[1], "px")
	quit()

func _decals(src: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/textures/decals"))
	for name in DECALS:
		var d: Dictionary = DECALS[name]
		var mask := Image.load_from_file(src + "/" + String(d.mask))
		if mask == null:
			push_error("missing " + String(d.mask))
			continue
		var size := 512
		mask.convert(Image.FORMAT_RGB8)
		mask.resize(size, size, Image.INTERPOLATE_LANCZOS)
		var col_img: Image = null
		if d.has("colour_src"):
			col_img = Image.load_from_file(src + "/" + String(d.colour_src))
			col_img.convert(Image.FORMAT_RGB8)
			col_img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		var inv: bool = d.get("invert", false)
		var vals := PackedFloat32Array()
		vals.resize(size * size)
		for y in size:
			for x in size:
				var v := mask.get_pixel(x, y).get_luminance()
				vals[y * size + x] = 1.0 - v if inv else v
		var sorted := vals.duplicate()
		sorted.sort()
		var lo := sorted[int(float(d.lo) * (sorted.size() - 1))]
		var hi := maxf(sorted[int(float(d.hi) * (sorted.size() - 1))], lo + 0.01)
		var out := Image.create(size, size, false, Image.FORMAT_RGBA8)
		var edge := float(d.get("edge", 0.0))
		for y in size:
			for x in size:
				var u := (x + 0.5) / size
				var w := (y + 0.5) / size
				var a := smoothstep(lo, hi, vals[y * size + x])
				if edge > 0.0:
					a *= smoothstep(0.0, edge, minf(u, 1.0 - u)) * smoothstep(0.0, edge, minf(w, 1.0 - w))
				if d.get("radial", false):
					a *= 1.0 - smoothstep(0.28, 0.5, Vector2(u - 0.5, w - 0.5).length())
				var c: Color = d.get("color", Color(0.1, 0.1, 0.1))
				if col_img != null:
					var s := col_img.get_pixel(x, y)
					var l := s.get_luminance()
					c = Color(l, l, l).lerp(s, 0.3) * (d.tint as Color)
				out.set_pixel(x, y, Color(c.r, c.g, c.b, a))
		out.save_png("res://assets/textures/decals/%s.png" % name)
		print("decal ", name, " <- ", d.mask, " alpha range ", lo, "..", hi)

## Desaturates toward luminance and rescales so the mean sits at 0.5. The grime
## mask is stretched to the full 0..1 range instead (white = clean, black = grime).
func _normalise(img: Image, keep: float, mask: bool) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var sum := 0.0
	var lo := 1.0
	var hi := 0.0
	for y in h:
		for x in w:
			var l := img.get_pixel(x, y).get_luminance()
			sum += l
			lo = minf(lo, l)
			hi = maxf(hi, l)
	var mean := sum / float(w * h)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var l := c.get_luminance()
			if mask:
				var v := clampf((l - lo) / maxf(hi - lo, 0.001), 0.0, 1.0)
				img.set_pixel(x, y, Color(v, v, v))
				continue
			var g := Color(l, l, l).lerp(c, keep) * (0.5 / maxf(mean, 0.01))
			img.set_pixel(x, y, Color(clampf(g.r, 0, 1), clampf(g.g, 0, 1), clampf(g.b, 0, 1)))
