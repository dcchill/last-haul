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

## PBR library sets (Documentation/ArtDirection/MATERIAL_STANDARDS.md), built with
##   godot --headless --path . --script res://tools/textures/prep_textures.gd -- <download_dir> --pbr
## from folders made by tools/textures/fetch_ambientcg.py. Output per family:
## assets/materials/<family>/<family>_{albedo,normal,orm}.jpg plus import settings.
## keep: colour kept. contrast: albedo detail around mid-grey. rough/spread: target mean
## roughness and how much of the source variation survives. Tinted families store albedo
## normalised to mid-grey, as the detail maps above do; "raw" keeps the source colour.
const PBR_SETS := {
	"brick": {"id": "Bricks071", "size": 1024, "keep": 0.15, "contrast": 0.85, "rough": 0.86, "spread": 0.65, "metal": 0},
	"metal_painted": {"id": "Metal046B", "size": 1024, "keep": 0.0, "contrast": 0.3, "rough": 0.52, "spread": 0.6, "metal": 0},
	"steel": {"id": "Metal032", "size": 1024, "keep": 0.1, "contrast": 0.8, "rough": 0.44, "spread": 1.0, "metal": 1},
	"stainless": {"id": "Metal009", "size": 1024, "keep": 0.0, "contrast": 0.4, "rough": 0.3, "spread": 0.7, "metal": 1},
	"concrete": {"id": "Concrete034", "size": 1024, "keep": 0.3, "contrast": 1.0, "rough": 0.84, "spread": 0.8, "metal": 0},
	"drywall": {"id": "PaintedPlaster017", "size": 1024, "keep": 0.0, "contrast": 0.8, "rough": 0.8, "spread": 0.6, "metal": 0},
	"tile": {"id": "Tiles107", "size": 1024, "keep": 0.1, "contrast": 0.9, "rough": 0.28, "spread": 1.0, "metal": 0},
	"plastic": {"id": "Plastic010", "size": 512, "keep": 0.0, "contrast": 0.6, "rough": 0.48, "spread": 0.8, "metal": 0},
	"rubber": {"id": "Rubber004", "size": 512, "keep": 0.0, "contrast": 0.6, "rough": 0.86, "spread": 0.6, "metal": 0},
	"fabric": {"id": "Fabric030", "size": 512, "keep": 0.0, "contrast": 1.0, "rough": 0.92, "spread": 0.5, "metal": 0},
	"rust": {"id": "Rust009", "size": 1024, "keep": 1.0, "contrast": 1.0, "rough": 0.86, "spread": 0.5, "metal": 0, "raw": true},
	"wood": {"id": "Planks023A", "size": 1024, "keep": 0.0, "contrast": 0.8, "rough": 0.62, "spread": 0.8, "metal": 0},
	"asphalt": {"id": "Asphalt025C", "size": 1024, "keep": 0.1, "contrast": 0.7, "rough": 0.9, "spread": 0.5, "metal": 0},
	"soil": {"id": "Ground079S", "size": 1024, "keep": 0.15, "contrast": 0.7, "rough": 0.93, "spread": 0.4, "metal": 0},
	"gravel": {"id": "Gravel023", "size": 1024, "keep": 0.2, "contrast": 0.7, "rough": 0.88, "spread": 0.5, "metal": 0},
}
## --only a,b rebuilds just those families and leaves the shared wear mask alone.
## Wear mask: R paint chips and scratches, G rust patches, B grime blotches (low = dirty).
const WEAR_MASK := [["PaintedMetal004", "Metalness"], ["PaintedMetal006", "Roughness"], ["SurfaceImperfections003", "Color"]]

func _init() -> void:
	var src: String = OS.get_cmdline_user_args()[0]
	if "--pbr" in OS.get_cmdline_user_args():
		_pbr(src)
		quit()
		return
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

func _pbr(src: String) -> void:
	var args := OS.get_cmdline_user_args()
	var only := PackedStringArray()
	if "--only" in args:
		only = args[args.find("--only") + 1].split(",")
	for family in PBR_SETS:
		if not only.is_empty() and not family in only:
			continue
		var d: Dictionary = PBR_SETS[family]
		var dir := "res://assets/materials/%s" % family
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		var size: int = d.size
		var albedo := _source(src, d.id, "Color", size)
		var normal := _source(src, d.id, "NormalGL", size)
		var rough := _source(src, d.id, "Roughness", size)
		if albedo == null or normal == null or rough == null:
			continue
		var ao := _source(src, d.id, "AmbientOcclusion", size, true)
		if not d.get("raw", false):
			_normalise(albedo, d.keep, false)
			_contrast(albedo, d.contrast)
		_save(albedo, "%s/%s_albedo.jpg" % [dir, family], false)
		_save(normal, "%s/%s_normal.jpg" % [dir, family], true)
		_save(_orm(ao, rough, d.rough, d.spread, d.metal), "%s/%s_orm.jpg" % [dir, family], false)
		print(family, " <- ", d.id, " ", size, "px")
	if not only.is_empty():
		return
	var channels: Array = []
	for c in WEAR_MASK:
		var img := _source(src, c[0], c[1], 1024)
		if img == null:
			return
		channels.append(img.get_data())
	var out := PackedByteArray()
	out.resize(1024 * 1024 * 3)
	for ch in 3:
		var data: PackedByteArray = channels[ch]
		var lo := 255
		var hi := 0
		for i in range(0, data.size(), 3):
			lo = mini(lo, data[i])
			hi = maxi(hi, data[i])
		if ch < 2:
			for i in range(0, data.size(), 3):
				out[i + ch] = (data[i] - lo) * 255 / maxi(hi - lo, 1)
			continue
		# The grime blotch is mostly near black as downloaded. Equalise it, so a
		# threshold in the shader covers about that share of a surface.
		var count := PackedInt32Array()
		count.resize(256)
		for i in range(0, data.size(), 3):
			count[data[i]] += 1
		var rank := PackedByteArray()
		rank.resize(256)
		var below := 0
		for v in 256:
			rank[v] = int(255.0 * (below + count[v] * 0.5) / (data.size() / 3))
			below += count[v]
		for i in range(0, data.size(), 3):
			out[i + ch] = rank[data[i]]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/materials/shared"))
	_save(Image.create_from_data(1024, 1024, false, Image.FORMAT_RGB8, out), "res://assets/materials/shared/wear_mask.jpg", false)
	print("wear mask")

func _source(src: String, id: String, map: String, size: int, optional := false) -> Image:
	var path := "%s/%s/%s_1K-JPG_%s.jpg" % [src, id, id, map]
	if not FileAccess.file_exists(path):
		if not optional:
			push_error("missing " + path)
		return null
	var img := Image.load_from_file(path)
	img.convert(Image.FORMAT_RGB8)
	img.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return img

func _contrast(img: Image, amount: float) -> void:
	var data := img.get_data()
	for i in data.size():
		data[i] = clampi(int(127.5 + (data[i] - 127.5) * amount), 0, 255)
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGB8, data)

## R ambient occlusion, G roughness moved to the family's mean, B metallic.
func _orm(ao: Image, rough: Image, target: float, spread: float, metal: int) -> Image:
	var r := rough.get_data()
	var a := ao.get_data() if ao != null else PackedByteArray()
	var sum := 0.0
	for i in range(0, r.size(), 3):
		sum += r[i]
	var mean := sum / float(r.size() / 3)
	var out := PackedByteArray()
	out.resize(r.size())
	for i in range(0, r.size(), 3):
		out[i] = 255 if a.is_empty() else a[i]
		out[i + 1] = clampi(int(target * 255.0 + (r[i] - mean) * spread), 5, 255)
		out[i + 2] = 255 * metal
	return Image.create_from_data(rough.get_width(), rough.get_height(), false, Image.FORMAT_RGB8, out)

## Writes the map and, the first time, its import preset: VRAM compressed with mipmaps,
## normal maps in two-channel form. Godot fills in the rest of the file on import.
func _save(img: Image, path: String, is_normal: bool) -> void:
	img.save_jpg(path, 0.93)
	if FileAccess.file_exists(path + ".import"):
		return
	var f := FileAccess.open(path + ".import", FileAccess.WRITE)
	f.store_string("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=%s\ncompress/normal_map=%d\nmipmaps/generate=true\ndetect_3d/compress_to=0\n" % ["true" if path.ends_with("_albedo.jpg") else "false", 1 if is_normal else 2])
