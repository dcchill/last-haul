extends RefCounted
## Hand-authored single-colour medical glyphs. Rasterized once per family.
const ART := {
	"tendril_lash":"M3 26Q7 7 26 5L29 6Q11 10 9 29M5 29Q12 15 25 14T28 18M3 23Q5 11 14 6",
	"tendril_grapple":"M5 28 19 14Q31 11 27 5L22 3 24 7 20 10 14 9 13 4M9 29 27 13",
	"bone_spikes":"M4 26 6 8 10 19 16 3 17 18 28 8 22 24 10 29Z",
	"bio_spike":"M4 28 14 4 9 23ZM12 25 26 3 18 21ZM19 28 30 16 25 27Z",
	"corrosive_expulsion":"M11 3Q2 19 4 23A7 7 0 0 0 18 21ZM23 6Q15 18 24 18Q30 18 23 6ZM18 28H29",
	"seismic_slam":"M5 24H2L12 20 16 25 21 20 30 24M16 3V18M10 12L16 18 22 12M5 15 2 10M27 15 30 10",
	"predator_form":"M4 6 13 11 16 6 19 11 28 6 25 21 16 29 7 21Z M9 14 14 17 M23 14 18 17 M13 22H19",
	"bulwark":"M3 9Q16-2 29 9L27 23 16 29 5 23ZM16 5V28M4 12 16 18 28 12M5 19 16 24 27 19",
	"anchoring":"M3 27H29M16 3V22M6 12Q7 21 16 22Q25 21 26 12M11 8H21",
	"nocturnal_adaptation":"M22 3A13 13 0 1 0 29 22A12 12 0 0 1 22 3ZM23 11H31M27 7V15",
	"resonance":"M5 7Q-2 16 5 25M27 7Q34 16 27 25M10 10Q5 16 10 22M22 10Q27 16 22 22M16 10V22",
	"neural_acceleration":"M3 16H9L14 4 17 26 22 12 25 16H30M3 9H8M24 23H29",
	"pounce":"M3 24Q12 0 27 12L19 12M27 12 25 4M6 29 13 24M11 29H25",
	"wall_grip":"M25 3V29M20 6 13 8 12 17 8 11 4 13 8 23 18 28 22 19M15 13 21 11M16 18 22 16",
	"last_stand":"M16 28Q-5 14 5 6Q12 2 16 10Q21 2 27 6Q37 14 16 28ZM2 16H11L15 12 18 20 21 16H30",
	"pain_suppression":"M6 4 27 27M3 16H9L13 9M15 20 17 26 22 13 25 16H30",
	"biological_mimicry":"M16 29C-3 18 6 2 16 3C26 2 35 18 16 29ZM16 4V28M8 13 13 15M20 15 25 13M12 21H20",
	"metabolic_override":"M11 8A12 12 0 1 0 21 8M16 2V16",
	"dermal_camouflage":"M3 9 11 4 19 9 19 18 11 23 3 18ZM19 10 26 6 30 10V18L24 22 19 18M11 23 19 29 24 22",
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
