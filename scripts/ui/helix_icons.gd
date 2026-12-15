extends RefCounted
## Hand-authored single-colour medical glyphs. Rasterized once per family.
const ART := {
	"overdrive":"M18 2 6 18h9l-2 12 13-17H16z",
	"hyperawareness":"M2 16Q16-3 30 16Q16 35 2 16Z M21 16a5 5 0 1 1-10 0a5 5 0 1 1 10 0 M16 2v4M16 26v4",
	"reinforcement":"M4 5 16 2 28 5v10Q27 23 16 30 5 23 4 15Z M10 10l6-2 6 2v5l-6 7-6-7z",
	"recovery":"M14 5A12 12 0 1 0 27 20M12 1l4 4-4 5 M16 11v12M10 17h12",
	"cold_adaptation":"M16 2v28M4 9l24 14M4 23 28 9M11 4l5 4 5-4M11 28l5-4 5 4M5 15l4-3-1-6M27 17l-4 3 1 6M5 17l4 3-1 6M27 15l-4-3 1-6",
	"thermal_regulation":"M10 19V6a4 4 0 0 1 8 0v13a7 7 0 1 1-8 0 M14 13v11M23 8h5M23 13h3M23 18h5",
	"metabolic_surge":"M1 16h6l4-9 5 19 5-22 4 12h6M5 23l3 4h16l3-4",
	"heat_dissipation":"M3 28h26M6 22Q1 16 7 12T8 3M15 22q-5-6 1-10t1-9M24 22q-5-6 1-10t1-9"
}
static var _cache := {}

static func icon(family:String) -> Texture2D:
	if not ART.has(family):
		return null
	if not _cache.has(family):
		var source := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 32 32"><path d="%s" stroke="#fff" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.3" fill="none"/></svg>' % ART[family]
		var bitmap := Image.new()
		if bitmap.load_svg_from_string(source)!=OK:
			return null
		_cache[family]=ImageTexture.create_from_image(bitmap)
	return _cache[family]
