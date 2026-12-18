@tool
extends RefCounted
## Layer order is the shader ABI. A layer has a single weight across mesh and pixel work.
const DATA = preload("res://addons/peds/library/profiles.json")
const CLIMATES := {"woodlands":"temperate","everglades":"subtropical","whiteout":"alpine","western_airbase":"arid"}
# Wear, damage, growth, dirt and debris are independent, in the spec's 0–100 units.
const CONDITIONS := {
	"pristine":[5,0,0,5,0], "maintained":[15,5,5,10,5], "occupied":[30,15,10,25,10],
	"neglected":[45,20,30,45,25], "abandoned":[60,35,50,65,40],
	"derelict":[85,80,80,90,85], "war-damaged":[65,95,25,75,90]}
const CHANNELS := ["wear","damage","growth","dirt","debris"]
const HISTORY := {"pristine":[0,0,0],"maintained":[.27,.42,0],"occupied":[.94,.74,0],
	"neglected":[.48,.28,0],"abandoned":[.32,.17,0],"derelict":[.22,.12,0],"war-damaged":[.48,.26,.91]}
# abrasion, soot, cleaning, maintenance
const USAGE := {
	"residential":[.83,0,1,.86], "commercial":[1.25,0,.83,1.1],
	"industrial":[1.26,0,1.18,.94], "medical":[.82,0,.53,1.28],
	"military":[1.17,0,.89,1.35], "research":[.73,0,.67,1.24],
	"flooded":[.53,0,1.31,.33], "fire-damaged":[.6,1,1.15,.43],
	"helix-contaminated":[.54,0,1.21,.4]}
const LAYERS := ["chips","peel","cracks","spall","mortar","oxidation","runoff","water",
	"mineral","moss","algae","lichen","mildew","rot","dust","sand","soot","contact","repairs",
	"markings","frost","snow","helix","splinter","rubble","plaster","glass","vine","root","icicle","rebar","leaves"]

static func infer(label: String) -> String:
	var terms := {"medical":["hospital","clinic","ward","medic"],"research":["lab","observatory","research"],
			"military":["barrack","base","security"],"industrial":["shelter","warehouse","garage","factory","shed"],
			"commercial":["store","hotel","shop","office"],"fire-damaged":["burnt","burned"]}
	for key in terms:
		for term in terms[key]:
			if term in label.to_lower():
				return key
	return "residential"

static func weights(cfg: Dictionary, usage: String) -> Dictionary:
	var climate: String = cfg.climate
	var e: Array = DATA.data.exposure[climate].duplicate()
	for i in 4:
		e[i] = cfg.get("environment",{}).get(["dust","moisture","iron","frost"][i],e[i])
	var u: Array = USAGE[usage]
	var values: Array = CONDITIONS[cfg.condition].duplicate()
	for i in values.size():
		values[i] = cfg.get("channels",{}).get(CHANNELS[i],values[i])
	var faction: String = cfg.get("faction","neutral")
	var upkeep := float(DATA.data.maintenance[faction])
	var wear := float(values[0])*.01
	var damage := float(values[1])*.01
	var dirt := float(values[3])*.01*upkeep
	var debris := float(values[4])*.01*({"jcc":.16,"redline":.37,"eidolon":.45}.get(faction,1.0) as float)
	var rain := wear*(1.4 if usage=="flooded" else float(e[1])*1.85)
	var history: Array = HISTORY[cfg.condition]
	var repair := maxf(history[1]*u[3],.62*wear if faction in ["jcc","redline"] else 0.0)
	var burn := maxf(history[2],u[1])
	var cold := float(e[3])*2.1
	var arid := climate=="western_airbase"
	var growth := float(values[2])*.01*upkeep*float(u[2])*minf(1.6,rain*2.1)*(1.0-minf(1,cold))
	var cracks := damage*(1.0+cold*.6+(.37 if arid else 0.0))
	var raw := [wear,wear*.56+rain*.57+burn*.28,cracks,damage,damage*.81,wear*e[2]*2.1*upkeep,
		rain*e[2]*2,rain,rain*.8,growth,growth*1.12,growth*.73,growth*.9,rain*wear,
		dirt*e[0]*u[2],dirt*.92 if arid else 0,burn,history[0]*u[0]*upkeep,repair,
		wear*(.08 if faction=="eidolon" else 1.),cold,cold*.78,
		1 if usage=="helix-contaminated" else 0,damage,debris,debris,debris,growth,growth,cold*wear,damage,
		debris*1.65 if climate=="woodlands" else 0.]
	var out := {}
	for i in LAYERS.size():
		var layer: String = LAYERS[i]
		out[layer] = clampf(raw[i]*cfg.get("layers",{}).get(layer,1.0),0,1)
	return out
