extends RefCounted
## Project Eden campus plan, in metres. Building data is local to each building's
## centre; x east, +z south. Placement is traced from
## "Documentation/development/Everglades/Everglades Addition.png".

## World (x, z) of each building's centre.
const HQ_AT := Vector2(-142.75, 111.0)
const VC_AT := Vector2(-79.1, 124.0)
const GH_AT := Vector2(-189.0, 168.0)

const GROUND := 0.06
const UPPER := 4.24
const ROOF := 8.48
const ATRIUM_ROOF := 10.4

# Rooms: id -> [x0, z0, x1, z1, title, extra]. Extra keys: "top" ceiling height,
# "blind" no windows, "void" no floor, "mark" test position.
# Doors: [room, room or compass side, position along the wall 0..1, kind, width].

# ------------------------------------------------------------------ headquarters

const HQ_GROUND := {
	"botany": [-32, -15, -21, -1.5, "Botanical Lab", {}],
	"prep": [-21, -15, -15, -7, "Sample Preparation", {}],
	"cold": [-21, -7, -15, -1.5, "Specimen Cold Store", {"blind": true}],
	"water": [-15, -15, -5, -1.5, "Water Quality Lab", {}],
	"envlab": [-5, -15, 6, -1.5, "Environmental Research Lab", {}],
	"corridor": [-32, -1.5, 6, 1.5, "Laboratory Corridor", {"blind": true}],
	"workshop": [-32, 1.5, -21, 15, "Maintenance Workshop", {}],
	"electrical": [-21, 1.5, -16, 15, "Electrical Room", {"blind": true}],
	"mechanical": [-16, 1.5, -10, 15, "Mechanical Room", {"blind": true}],
	"equipment": [-10, 1.5, -4, 15, "Scientific Equipment Store", {"blind": true}],
	"lockers": [-4, 1.5, 6, 15, "Lockers and Changing", {}],
	"atrium": [6, -5, 22, 15, "Entrance Atrium", {"mark": [13.0, 6.0]}],
	"security": [22, 6, 29, 15, "Reception and Security Office", {}],
	"restrooms": [29, 6, 39, 15, "Restrooms", {}],
	"eastlobby": [22, -3, 33, 6, "East Lobby", {"blind": true}],
	"eaststair": [33, -3, 39, 6, "East Stair", {"mark": [36.0, 5.0]}],
	"observation": [22, -15, 39, -3, "Emergency Observation Ward", {"mark": [30.5, -9.0]}],
}

const HQ_UPPER := {
	"archive": [-32, -15, -21, -1.5, "Records Archive", {}],
	"comms": [-21, -15, -15, -7, "Communications Room", {}],
	"server": [-21, -7, -15, -1.5, "Server and Data Storage", {"blind": true}],
	"ops": [-15, -15, 6, -1.5, "Monitoring and Operations Center", {"mark": [-4.5, -4.0]}],
	"corridor2": [-32, -1.5, 6, 1.5, "Upper Corridor", {"blind": true}],
	"break": [-32, 1.5, -20, 15, "Break Room", {}],
	"openoffice": [-20, 1.5, -2, 15, "Open Workspace", {"mark": [-11.0, 3.0]}],
	"office_a": [-2, 1.5, 6, 8, "Field Coordinator's Office", {}],
	"office_b": [-2, 8, 6, 15, "Grants and Records Office", {}],
	"atrium": [6, -5, 22, 15, "Atrium Balcony", {"void": true, "top": 10.4, "mark": [7.4, 6.0]}],
	"lobby2": [22, -3, 27, 6, "Upper East Lobby", {"blind": true}],
	"restrooms2": [27, -3, 33, 2, "Upper Restrooms", {"blind": true}],
	"anteroom": [27, 2, 33, 6, "Director's Anteroom", {"blind": true}],
	"eaststair2": [33, -3, 39, 6, "East Stair Landing", {"mark": [36.0, 5.0]}],
	"conference": [22, -15, 39, -3, "Conference Room", {"mark": [30.5, -5.0]}],
	"director": [22, 6, 39, 17.75, "Director's Office", {}],
}

const HQ_DOORS_GROUND := [
	["atrium", "S", 0.5, "entry", 3.6],
	["atrium", "N", 0.5, "door", 1.55],
	["corridor", "atrium", 0.5, "arch", 2.4],
	["corridor", "W", 0.5, "arch", 2.0],
	["botany", "corridor", 0.7, "door", 1.55],
	["prep", "botany", 0.5, "door", 1.55],
	["prep", "water", 0.5, "door", 1.55],
	["prep", "cold", 0.3, "door", 1.55],
	["cold", "corridor", 0.7, "door", 1.55],
	["water", "corridor", 0.3, "door", 1.55],
	["water", "envlab", 0.25, "door", 1.55],
	["envlab", "corridor", 0.65, "door", 1.55],
	["envlab", "E", 0.4, "door", 1.55],
	["workshop", "corridor", 0.65, "arch", 2.0],
	["workshop", "W", 0.92, "dock", 2.8],
	["electrical", "corridor", 0.5, "door", 1.55],
	["electrical", "mechanical", 0.75, "door", 1.55],
	["mechanical", "corridor", 0.5, "door", 1.55],
	["equipment", "corridor", 0.5, "door", 1.55],
	["lockers", "corridor", 0.3, "door", 1.55],
	["lockers", "atrium", 0.75, "door", 1.55],
	["lockers", "S", 0.3, "door", 1.55],
	["security", "atrium", 0.7, "door", 1.55],
	["security", "eastlobby", 0.7, "door", 1.55],
	["restrooms", "eastlobby", 0.35, "door", 1.55],
	["eastlobby", "atrium", 0.5, "arch", 3.0],
	["eastlobby", "eaststair", 0.85, "arch", 1.8],
	["eaststair", "E", 0.85, "door", 1.55],
	["observation", "eastlobby", 0.35, "arch", 2.2],
	["observation", "E", 0.5, "door", 1.55],
	["observation", "W", 0.3, "door", 1.55],
]

const HQ_DOORS_UPPER := [
	["corridor2", "atrium", 0.5, "arch", 2.4],
	["corridor2", "W", 0.5, "door", 1.55],
	["ops", "atrium", 0.5, "door", 1.55],
	["ops", "corridor2", 0.15, "door", 1.55],
	["ops", "corridor2", 0.8, "arch", 2.4],
	["ops", "comms", 0.5, "door", 1.55],
	["comms", "server", 0.5, "door", 1.55],
	["server", "corridor2", 0.5, "door", 1.55],
	["archive", "corridor2", 0.6, "door", 1.55],
	["archive", "comms", 0.5, "door", 1.55],
	["break", "corridor2", 0.5, "arch", 2.0],
	["break", "openoffice", 0.7, "door", 1.55],
	["openoffice", "corridor2", 0.55, "arch", 2.4],
	["openoffice", "office_a", 0.5, "door", 1.55],
	["office_a", "office_b", 0.25, "door", 1.55],
	["office_a", "corridor2", 0.5, "door", 1.55],
	["office_b", "atrium", 0.5, "shut", 1.55],
	["lobby2", "atrium", 0.5, "arch", 3.0],
	["lobby2", "conference", 0.5, "arch", 2.2],
	["lobby2", "restrooms2", 0.4, "door", 1.55],
	["lobby2", "anteroom", 0.5, "arch", 2.2],
	["anteroom", "director", 0.5, "door", 1.55],
	["anteroom", "eaststair2", 0.6, "arch", 1.8],
	["conference", "atrium", 0.5, "door", 1.55],
]

## Cover and furniture: [level, x, z, size x, size z, height, material or "@kind", yaw].
## A material is a plain block (structure and planters); "@kind" is drawn by dress.gd inside
## that footprint, facing yaw (0 south, 90 east; default along the longer side).
const HQ_FURNITURE := [
	# atrium: reception desk, planter, structural columns, waiting benches
	[0, 11.0, 10.0, 4.0, 1.0, 1.1, "@reception", 0.0], [0, 9.4, 9.0, 0.8, 1.6, 1.1, "@reception", -90.0],
	[0, 14.0, 2.0, 3.4, 3.4, 0.7, "concrete_panel"], [0, 14.0, 2.0, 2.8, 2.8, 0.76, "dirt"],
	[0, 10.2, 0.0, 0.7, 0.7, 4.18, "concrete"], [0, 17.8, 0.0, 0.7, 0.7, 4.18, "concrete"],
	[0, 10.2, 13.0, 0.7, 0.7, 4.18, "concrete"], [0, 17.8, 13.0, 0.7, 0.7, 4.18, "concrete"],
	[0, 17.0, 8.0, 0.7, 2.6, 0.5, "@seat"], [0, 9.0, -3.2, 2.6, 0.7, 0.5, "@seat"],
	# botanical lab: potting benches, herbarium cabinets
	[0, -29.0, -10.0, 1.2, 5.0, 0.95, "@potbench"], [0, -25.0, -10.0, 1.2, 5.0, 0.95, "@potbench"],
	[0, -31.3, -5.0, 0.6, 4.0, 2.1, "@cabinets", 90.0], [0, -26.0, -14.4, 4.0, 0.6, 0.95, "@potbench", 0.0],
	# prep and cold store
	[0, -18.0, -14.4, 4.0, 0.7, 0.95, "@steelbench", 0.0], [0, -17.5, -11.0, 2.4, 1.2, 0.95, "@steelbench"],
	[0, -20.3, -4.2, 0.7, 3.8, 2.2, "@jarshelf", 90.0], [0, -17.4, -3.8, 0.7, 2.6, 2.2, "@fridges", -90.0],
	# water quality: bench islands and a flow tank
	[0, -12.0, -10.0, 1.2, 4.6, 0.95, "@labbench"], [0, -8.4, -10.0, 1.2, 4.6, 0.95, "@labbench"],
	[0, -14.4, -5.4, 0.6, 3.0, 1.9, "@fridges", 90.0], [0, -6.6, -14.0, 2.4, 1.0, 1.3, "@tank", 0.0],
	# environmental research: benches, sample fridges, map table
	[0, -2.0, -10.5, 4.0, 1.2, 0.95, "@labbench"], [0, 2.4, -7.0, 3.6, 1.2, 0.95, "@labbench"],
	[0, -4.3, -5.0, 0.8, 2.4, 1.9, "@fridges", 90.0], [0, 2.0, -14.3, 5.0, 0.7, 0.95, "@labbench", 0.0],
	# corridor: stalled carts
	[0, -28.0, -0.9, 1.4, 0.7, 1.0, "@cart"], [0, -10.0, 0.9, 1.4, 0.7, 1.0, "@cart"],
	# workshop
	[0, -25.0, 14.2, 4.0, 0.9, 0.95, "@workbench", 180.0], [0, -26.0, 8.0, 2.4, 1.6, 1.0, "@workbench"],
	[0, -22.0, 12.0, 0.7, 4.0, 2.2, "@shelves", -90.0], [0, -30.0, 4.0, 2.0, 1.2, 1.2, "@machine"],
	# plant rooms and stores
	[0, -20.3, 8.0, 0.8, 8.0, 2.2, "@switchgear", 90.0], [0, -17.4, 4.4, 1.4, 2.4, 1.6, "@switchgear", -90.0],
	[0, -13.0, 11.0, 3.0, 4.0, 2.2, "@machine"], [0, -14.4, 4.5, 1.6, 2.0, 1.4, "@machine"],
	[0, -9.4, 8.0, 0.7, 8.0, 2.2, "@shelves", 90.0], [0, -6.6, 9.5, 0.7, 6.0, 2.2, "@shelves", -90.0], [0, -6.0, 14.2, 3.0, 0.8, 1.2, "@boxes"],
	# lockers: two banks that break the room into lanes
	[0, -1.0, 6.5, 0.9, 5.0, 2.0, "@lockers", 90.0], [0, 2.5, 9.0, 0.9, 6.0, 2.0, "@lockers", 90.0], [0, 0.8, 5.6, 1.8, 0.5, 0.45, "@seat"],
	# security, restrooms, east lobby
	[0, 24.0, 13.8, 3.0, 1.0, 1.05, "@console", 180.0], [0, 28.4, 8.0, 0.6, 2.6, 1.9, "@cabinets", -90.0],
	[0, 33.0, 12.5, 0.15, 5.0, 2.1, "@stall", 90.0], [0, 35.8, 12.5, 0.15, 5.0, 2.1, "@stall", -90.0], [0, 38.4, 9.0, 0.8, 4.0, 0.9, "@counter_wc", -90.0],
	[0, 27.5, 1.0, 0.7, 0.7, 4.18, "concrete"], [0, 23.8, 4.9, 2.4, 0.7, 0.9, "@cabinets", 180.0],
	# observation ward: cots between curtain screens, a nurse table
	[0, 25.0, -13.2, 0.9, 2.1, 0.6, "@bed", 0.0], [0, 28.0, -13.2, 0.9, 2.1, 0.6, "@bed", 0.0], [0, 31.0, -13.2, 0.9, 2.1, 0.6, "@bed", 0.0], [0, 34.0, -13.2, 0.9, 2.1, 0.6, "@bed", 0.0],
	[0, 26.5, -13.0, 0.1, 2.8, 2.0, "@curtain", 90.0], [0, 29.5, -13.0, 0.1, 2.8, 2.0, "@curtain", 90.0], [0, 32.5, -13.0, 0.1, 2.8, 2.0, "@curtain", 90.0],
	[0, 36.6, -8.0, 2.2, 1.0, 0.9, "@desk", 0.0], [0, 29.0, -7.0, 2.1, 0.9, 0.6, "@bed", 90.0], [0, 33.0, -5.0, 0.8, 0.8, 1.5, "@cabinets", 0.0],
	# archive: stack aisles
	[1, -29.0, -8.5, 0.7, 9.0, 2.3, "@archive", 90.0], [1, -26.4, -8.5, 0.7, 9.0, 2.3, "@archive", 90.0], [1, -23.8, -9.5, 0.7, 7.0, 2.3, "@archive", 90.0],
	# comms and server
	[1, -18.0, -14.3, 4.4, 0.9, 1.1, "@console", 0.0], [1, -20.4, -9.0, 0.7, 2.0, 2.0, "@racks", 90.0],
	[1, -19.4, -4.4, 0.8, 3.2, 2.2, "@racks", 90.0], [1, -17.2, -4.4, 0.8, 3.2, 2.2, "@racks", -90.0],
	# operations: wall of monitors, curved row of consoles, central map table, columns
	[1, -4.5, -14.5, 12.0, 0.4, 3.0, "@videowall", 0.0],
	[1, -10.0, -11.4, 3.0, 1.0, 1.05, "@console", 0.0], [1, -4.5, -10.6, 3.0, 1.0, 1.05, "@console", 0.0], [1, 1.0, -11.4, 3.0, 1.0, 1.05, "@console", 0.0],
	[1, -4.5, -7.2, 4.4, 2.6, 0.95, "@maptable"],
	[1, -11.0, -6.0, 0.6, 0.6, 4.2, "concrete"], [1, 2.0, -6.0, 0.6, 0.6, 4.2, "concrete"], [1, -14.2, -6.0, 0.8, 4.0, 2.0, "@racks", 90.0],
	# upper corridor
	[1, -14.0, 1.0, 1.6, 0.5, 1.2, "@cabinets", 180.0],
	# break room
	[1, -31.2, 9.0, 1.0, 5.0, 0.95, "@kitchenette", 90.0], [1, -26.0, 6.0, 1.6, 1.6, 0.75, "@table"], [1, -25.0, 11.0, 1.6, 1.6, 0.75, "@table"], [1, -21.0, 5.0, 0.9, 2.4, 0.8, "@sofa", -90.0],
	# open workspace: desk clusters and low partitions
	[1, -16.0, 6.0, 3.2, 1.6, 0.76, "@deskcluster"], [1, -16.0, 11.0, 3.2, 1.6, 0.76, "@deskcluster"], [1, -8.0, 6.0, 3.2, 1.6, 0.76, "@deskcluster"], [1, -8.0, 11.0, 3.2, 1.6, 0.76, "@deskcluster"],
	[1, -16.0, 8.5, 3.6, 0.15, 1.4, "@divider"], [1, -8.0, 8.5, 3.6, 0.15, 1.4, "@divider"], [1, -12.0, 11.0, 0.15, 3.6, 1.4, "@divider"], [1, -3.0, 13.8, 1.4, 1.0, 1.3, "@copier", 180.0],
	# offices
	[1, 2.6, 5.0, 1.8, 0.9, 0.76, "@desk", 0.0], [1, -1.5, 6.8, 0.6, 1.6, 1.8, "@cabinets", 90.0], [1, 2.6, 11.6, 1.8, 0.9, 0.76, "@desk", 0.0], [1, 5.4, 13.6, 0.7, 2.0, 1.8, "@bookshelf", -90.0],
	# restrooms and anteroom
	[1, 31.0, -1.6, 0.15, 2.4, 2.1, "@stall", -90.0], [1, 31.0, 2.6, 2.0, 0.9, 0.76, "@desk", 0.0],
	# conference
	[1, 30.5, -9.0, 8.0, 2.2, 0.76, "@table"], [1, 38.4, -9.0, 0.4, 5.0, 2.2, "@screen", -90.0], [1, 23.0, -13.6, 1.2, 1.6, 1.2, "@boxes"],
	# director: desk looking over the entrance, models and shelves
	[1, 31.0, 14.6, 2.8, 1.2, 0.78, "@director_desk", 0.0], [1, 23.0, 12.0, 0.7, 5.0, 2.2, "@bookshelf", 90.0], [1, 35.5, 9.0, 2.4, 1.6, 0.9, "@model"], [1, 37.9, 13.0, 0.9, 2.4, 0.8, "@sofa", -90.0],
]

# ------------------------------------------------------------------ visitor center

const VC_ROOMS := {
	"exhibit": [-13.6, -13, 6, 9, "Exhibition Hall", {"top": 6.2, "mark": [-3.0, 4.0]}],
	"storage": [6, -13, 13.6, -6, "Exhibit Store", {"blind": true}],
	"office": [6, -6, 13.6, 1, "Staff Office", {}],
	"restrooms": [6, 1, 13.6, 9, "Public Restrooms", {}],
	"gift": [-13.6, 9, -5, 18, "Gift Shop", {}],
	"lobby": [-5, 9, 6, 18, "Lobby and Information Desk", {}],
	"kids": [6, 9, 13.6, 18, "Junior Rangers Room", {}],
}

const VC_DOORS := [
	["lobby", "S", 0.5, "entry", 3.4],
	["lobby", "exhibit", 0.5, "arch", 4.0],
	["lobby", "gift", 0.5, "arch", 2.4],
	["lobby", "kids", 0.5, "door", 1.55],
	["gift", "exhibit", 0.5, "door", 1.55],
	["gift", "W", 0.6, "door", 1.55],
	["kids", "restrooms", 0.5, "door", 1.55],
	["restrooms", "exhibit", 0.5, "door", 1.55],
	["office", "exhibit", 0.5, "door", 1.55],
	["office", "storage", 0.3, "door", 1.55],
	["office", "E", 0.5, "door", 1.55],
	["storage", "N", 0.5, "door", 1.55],
	["exhibit", "N", 0.25, "arch", 2.4],
	["exhibit", "N", 0.72, "arch", 2.4],
	["exhibit", "W", 0.62, "arch", 2.4],
]

const VC_FURNITURE := [
	# central wetland model, the room's landmark and main cover
	[0, -4.0, -2.0, 5.0, 3.4, 0.9, "@diorama"], 
	# exhibit screens: the visitor's S-shaped route through the history
	[0, -9.5, 4.0, 6.0, 0.25, 2.4, "@exhibit"], [0, 1.0, 3.0, 0.25, 5.0, 2.4, "@exhibit"], [0, -9.0, -7.0, 0.25, 5.0, 2.4, "@exhibit"], [0, 1.5, -8.0, 5.0, 0.25, 2.4, "@exhibit"],
	# kiosks and wildlife cases
	[0, -12.6, -3.0, 0.8, 4.0, 2.0, "@case", 90.0], [0, -3.0, -11.8, 4.0, 0.8, 1.4, "@case", 0.0], [0, -6.5, 6.6, 0.8, 0.8, 1.1, "@kiosk", 0.0], [0, -1.5, 6.6, 0.8, 0.8, 1.1, "@kiosk", 0.0],
	[0, -9.0, 0.5, 2.2, 0.6, 0.45, "@seat"], [0, -4.0, -7.5, 2.2, 0.6, 0.45, "@seat"],
	# columns carrying the high roof
	[0, -9.8, -9.0, 0.6, 0.6, 6.1, "concrete"], [0, 2.2, -2.0, 0.6, 0.6, 6.1, "concrete"], [0, -9.8, 6.6, 0.6, 0.6, 6.1, "concrete"],
	# lobby desk and notice stand
	[0, 2.6, 13.0, 1.0, 3.6, 1.1, "@reception", -90.0], [0, 4.0, 11.2, 1.8, 0.8, 1.1, "@reception", 180.0], [0, -3.8, 16.6, 1.4, 0.4, 1.6, "@notice", 180.0],
	# gift shop racks
	[0, -11.0, 12.0, 3.0, 0.7, 1.5, "@giftrack"], [0, -9.5, 15.0, 3.0, 0.7, 1.5, "@giftrack"], [0, -6.0, 16.8, 1.6, 0.9, 1.05, "@reception", 180.0],
	# children's room
	[0, 9.5, 13.0, 2.4, 1.4, 0.55, "@kidstable"], [0, 13.0, 15.0, 0.6, 3.0, 1.4, "@bookshelf", -90.0], [0, 8.0, 17.4, 2.6, 0.5, 0.45, "@seat"],
	# restrooms, office, store
	[0, 11.0, 7.0, 0.15, 3.6, 2.1, "@stall", 90.0], [0, 13.0, 3.0, 0.8, 2.6, 0.9, "@counter_wc", -90.0],
	[0, 11.8, -4.6, 1.8, 0.9, 0.76, "@desk", 0.0], [0, 7.0, -0.2, 0.7, 1.4, 1.8, "@cabinets", 90.0],
	[0, 12.9, -9.5, 0.8, 5.0, 2.2, "@shelves", -90.0], [0, 7.6, -11.6, 2.4, 1.2, 1.2, "@boxes"],
	# viewing deck benches and scope posts
	[0, -8.0, -17.6, 2.4, 0.6, 0.5, "@seat"], [0, 2.0, -17.6, 2.4, 0.6, 0.5, "@seat"], [0, -3.0, -20.4, 0.35, 0.35, 1.25, "@scope", 0.0], [0, 7.0, -20.4, 0.35, 0.35, 1.25, "@scope", 0.0],
]

# ------------------------------------------------------------------ conservatory

const GH_FURNITURE := [
	# fern house staging, propagation benches and the gardener's store
	[0, 14.3, -6.0, 0.8, 3.2, 0.9, "@potbench", -90.0], [0, 14.3, -1.0, 0.8, 3.2, 0.9, "@potbench", -90.0], [0, 14.3, 4.0, 0.8, 3.2, 0.9, "@potbench", -90.0],
	[0, -3.2, 12.0, 1.0, 3.6, 0.85, "@potbench"], [0, 0.0, 12.0, 1.0, 3.6, 0.85, "@potbench"],
	[0, 10.0, 14.4, 6.0, 0.7, 2.1, "@potshelf", 180.0], [0, 8.6, 13.0, 0.8, 2.0, 1.8, "@potshelf", 90.0], [0, 13.6, 9.0, 2.0, 1.0, 0.9, "@workbench", 0.0],
	# entry display and plaques
	[0, -2.4, -11.5, 0.5, 2.6, 2.0, "@notice", 90.0],
	[0, 2.2, -4.4, 0.7, 0.12, 0.95, "@plaque", 0.0], [0, -2.4, 4.2, 0.7, 0.12, 0.95, "@plaque", 180.0],
	[0, 8.8, -6.4, 0.7, 0.12, 0.95, "@plaque", 0.0], [0, -10.8, 3.2, 0.7, 0.12, 0.95, "@plaque", 0.0],
]

# ------------------------------------------------------------------ keep-outs

## Ground the campus occupies, in world space. Existing planting is cleared from it.
const CLEAR_RECTS := [
	Rect2(-183, 93, 81, 37),      # headquarters, court and service yard
	Rect2(-93, 101.5, 28, 47),    # visitor center
	Rect2(-101.5, 78, 7, 54),     # campus walk
	Rect2(-110, 64, 12, 16),      # river boardwalk
	Rect2(-173, 128, 80, 38),     # parking and access road
	Rect2(-205.5, 151.5, 33, 33), # conservatory
	Rect2(-192, 139, 22, 15),     # conservatory forecourt
	Rect2(-33, 130, 8, 7),        # entrance monument
]
const ROAD_FROM := Vector2(-45.0, 157.5)
const ROAD_TO := Vector2(-10.2, 123.7)
const ROAD_WIDTH := 9.0

## Whether planting of `kind` at world (x, z) is cleared for the campus.
static func keeps_clear(p: Vector2, kind: String) -> bool:
	var margin := 2.6 if kind == "tree_palm" else 0.4
	for r: Rect2 in CLEAR_RECTS:
		if r.grow(margin).has_point(p):
			return true
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, ROAD_FROM, ROAD_TO)) < ROAD_WIDTH * 0.5 + margin + 0.6
