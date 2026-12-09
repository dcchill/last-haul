class_name BuildIcons
extends RefCounted
## Small pixel icons for the build catalog's categories, drawn from rows of text so they need no
## art files. Each is a silhouette in one colour, upscaled with nearest filtering.

const SCALE := 2
const ROWS := {
	"all": ["###..###..", "###..###..", "###..###..", "..........", "###..###..", "###..###..", "###..###.."],
	"owned": ["##########", "#........#", "##########", "#........#", "#...##...#", "#........#", "##########"],
	"living": ["##........", "##........", "##........", "##########", "##########", "#........#"],
	"storage": ["##########", "#........#", "#.#....#.#", "#..#..#..#", "#...##...#", "#..#..#..#", "#.#....#.#", "#........#", "##########"],
	"workshop": ["..######..", "..######..", "..######..", "....##....", "....##....", "....##....", "....##...."],
	"medical": ["...####...", "...####...", "...####...", "##########", "##########", "...####...", "...####...", "...####..."],
	"electronics": ["##########", "#........#", "#........#", "#........#", "#........#", "##########", "....##....", "..######.."],
	"lighting": ["...####...", "..######..", ".########.", ".########.", "..######..", "...####...", "...####...", "....##...."],
	"decor": ["##########", "#........#", "#....#...#", "#...###..#", "#.######.#", "##########"],
	"utility": ["....##....", ".#.####.#.", "..######..", "###....###", "###....###", "..######..", ".#.####.#.", "....##...."],
	"finishes": ["##########", "##########", "##########", ".......##.", "....#####.", "....##....", "....##....", "....##...."],
	"storage_browser": ["##########", "#..#..#..#", "##########", "#..#..#..#", "##########"],
}
static var _cache: Dictionary = {}

static func tex(kind: String, col := Color(0.89, 0.875, 0.84)) -> Texture2D:
	var key := kind + col.to_html()
	if _cache.has(key):
		return _cache[key]
	var rows: Array = ROWS.get(kind, ROWS["all"])
	var w := 10
	var h := rows.size()
	var img := Image.create(w * SCALE, 10 * SCALE, false, Image.FORMAT_RGBA8)
	var y0 := (10 - h) / 2
	for y in h:
		var row: String = rows[y]
		for x in mini(w, row.length()):
			if row[x] == "#":
				for dy in SCALE:
					for dx in SCALE:
						img.set_pixel(x * SCALE + dx, (y + y0) * SCALE + dy, col)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t
