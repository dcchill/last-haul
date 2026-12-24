"""Two-storey timber hall with an elevated porch, public assembly and committee archive."""
from .city_plan import Storey, surveyed, validate
from .plan import require

ORGANIZATIONS = {
    "ward": ("Ward Four Hall", "WARD FOUR", "FLOOD RELIEF", "office_desk"),
    "mutual": ("Porters' Hall", "PORTERS", "MUTUAL AID", "filing_drawer"),
}


def program(organization="ward", bench_rows=3, rise=4.21, roof_rise=2.352):
    """Vary occupation, seating and section. Keep the tested wall grid and stair limits."""
    require(organization in ORGANIZATIONS and type(bench_rows) is int and bench_rows in (2,3,4)
            and 4.06 <= rise <= 4.29 and 1.96 <= roof_rise <= 2.48, "unqualified hall section")
    title, fascia, service, loot = ORGANIZATIONS[organization]
    p = surveyed("main_1783", "way/207703642", 0, 13.08, 11.7, 7.365, -3.62, .115)
    p.update(title=title, seed=178391, archetype="neighborhood_hall/1", access="partial", usage="civic",
             hall=dict(organization=organization, fascia=fascia, duty=service, rows=bench_rows, pitch=roof_rise),
             construction="Raised brick plinth with lap siding, steel ties, timber bents and shutter dogs",
             roof="Gable ends, standing-seam zinc, vented octagon and pediments at entry and eaves",
             history="An association hall taking names after flooding. The service hatch was chained from the store.",
             party={"east":"way/207703630", "rear":"way/207703652"}, loot_table=loot,
             spawn=[0,-.914,4.457], aprons=[dict(portal="porch", span=2.256, landing=1.542,
                length=3.55, drop=1.043, steps=6)],
             stairs=[dict(id="stair", floors=["street","upper"], state="open", a="hall", b="gallery",
                          rect=[-6.24,-8.901,-4.59,-2.273], steps=23, travel="-z")],
             lamps=[[0,2.713,.846],[-5.284,2.31,-2.95],[-5.28,rise+2.11,-9.52]])
    s = Storey(p, "street", rise)
    s.room("foyer","reception",[-4.43,-3.66,3.06,-.30])
    s.room("hall","stair_hall",[-6.24,-11.40,-4.59,-.30])
    s.room("cloak","coat_room",[3.22,-3.66,6.24,-.30])
    s.room("assembly","meeting_room",[-4.43,-11.40,3.06,-3.82])
    s.room("pantry","service_pantry",[3.22,-11.40,6.24,-3.82],False)
    s.wall("string","east",-4.43,-5.85,11.1,.16)
    s.wall("hatch","west",3.06,-5.85,11.1,.16)
    s.wall("screen","front",.905,-3.66,10.67,.16)
    s.cut("porch","front","foyer",0,0,1.734,2.496,"passage","open")
    s.cut("to_hall","string","hall",-1.293,0,1.53,2.541,"passage","open","foyer")
    s.cut("cloaks","hatch","cloak",-1.88,0,1.437,2.434,"passage","open","foyer")
    s.cut("assembly_entry","screen","assembly",-.439,0,1.997,2.765,"passage","open","foyer")
    s.cut("pantry_door","screen","pantry",4.736,0,1.119,2.296,"door","sealed","cloak")
    s.cut("pass","hatch","pantry",-7.014,1.013,1.687,1.137,"window","glazed","assembly")
    for i,(x,room) in enumerate(((-3.56,"foyer"),(4.51,"cloak"))):
        s.cut(f"sash_{i}", "front", room, x, .913, 1.206, 2.208)
    s.cut("stair_daylight","west","hall",-1.691,1.31,1.25,1.989)
    s.cut("high_daylight","west","hall",-7.144,2.713,1.212,.939)
    u = Storey(p,"upper",3.587)
    u.room("gallery","landing",[-6.24,-11.40,-4.59,-8.901])
    u.room("committee","committee_room",[-4.43,-11.40,2.50,-.30])
    u.room("reading","reading_room",[2.66,-5.24,6.24,-.30])
    u.room("archive","records_office",[2.66,-11.40,6.24,-5.4])
    u.wall("string","east",-4.43,-5.85,11.1,.16)
    u.wall("records","west",2.50,-5.85,11.1,.16)
    u.wall("index","front",4.45,-5.24,3.58,.16)
    u.cut("landing","string","gallery",-10.134,0,1.543,2.411,"passage","open","committee")
    u.cut("accounts","records","archive",-9.524,0,1.397,2.326,"passage","open","committee")
    u.cut("library","records","reading",-2.946,0,1.506,2.371,"passage","open","committee")
    u.cut("catalog","index","archive",4.288,0,1.046,2.239,"door","operable","reading")
    for i,(x,w) in enumerate(((-3.56,1.206),(-1.446,.922),(0,1.413),(1.446,.922),(4.51,1.206))):
        u.cut(f"upper_{i}","front","reading" if x>2.6 else "committee",x,.846,w,1.993)
    u.cut("top_light","west","gallery",-10.17,.989,1.174,1.983)
    return validate(p)


def compiled(**settings):
    from .neighborhood_hall_furnish import fit
    p = program(**settings)
    fit(p)
    return validate(p)
