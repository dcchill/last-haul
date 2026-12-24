"""Bell Bindery. One locked shop and its lower pressroom on East Main."""
from .city_plan import Storey, surveyed, validate, world
from .plan import require


def program():
    # Edge 4 follows the short frontage. The OSM outline serves only as
    # an envelope. The service court is outside the building footprint.
    p = surveyed("main_1799","way/207703626",4,4.78,34.92,8.84,.10,.09)
    require(p["survey_sha256"] == "b742eb41502d4ddc8a43ffc0f056863ae228fd880e5133fc2d4bf7e9be02a59c",
            "Bell Bindery survey changed, recheck front steps, grade and party walls")
    p.update(title="Bell Bindery", seed=179911, archetype="counter_shop/1", access="inaccessible",
        history="Stationer with a private ledger loft and a later pressroom. "
                "The binders left the window dressed and the scissor gate padlocked.",
        construction="Brick party walls, joisted office floor, rolled joists under north lights",
        roof="Pressed tin cornice, low parapet and three glazed monitors on the pressroom roof",
        party={"east":"way/207706411","west":"way/207703629"},
        stairs=[dict(id="back_stair", floors=["street","loft"], state="sealed",
                     rect=[-2.09,-15.13,-.98,-7.21])],
        aprons=[], loot_table="", yard=dict(rect=[-2.39,-45.8,2.39,-34.92], grade=-.025,
            dock_end=-39.32, lower=-.872, gate_grade=-1.091, slope_start=-43.0),
        monitors=[dict(z=z, width=2.78, depth=2.80, rise=1.06) for z in (-19.7,-25.1,-30.5)])
    p["yard"]["ring"] = [world(p,x,z) for x,z in [(-2.39,-34.92),(2.39,-34.92),
                                                  (2.39,-45.8),(-2.39,-45.8)]]
    ground = Storey(p,"street",4.08)
    # Split the frontage into the projecting window and a deep shop vestibule.
    front = next(w for w in p["walls"] if w["id"] == "street_front")
    front.update(x=-.93,span=2.92)
    ground.wall("entry","front",1.46,-.69,1.86)
    ground.room("counter","stationer",[-2.09,-15.13,2.09,-.99],False)
    ground.room("press","printworks",[-2.09,-34.62,2.09,-15.43],False)
    ground.wall("transfer","front",0,-15.13,4.18)
    ground.cut("samples","front","counter",-.93,.65,2.40,2.60,"shopfront")
    ground.cut("grille","entry","counter",1.34,0,1.16,2.43,"door","sealed")
    ground.cut("shop_to_press","transfer","press",.72,0,1.55,2.37,"passage","open","counter")
    ground.cut("goods","rear","press",-.38,0,2.16,2.59,"door","sealed")
    for i,z in enumerate((-18.74,-24.62,-30.99)):
        ground.cut(f"press_light_{i}","east","press",z,2.17,2.38,.98)
    depth = p["depth"]
    p["depth"] = 15.43
    loft = Storey(p,"loft",3.72)
    loft.room("accounts","accounts",[-2.09,-15.13,2.09,-.30],False)
    for face in ("front","rear"):
        for side in (-1,1):
            arch = "arch" if face == "front" else "sash"
            loft.cut(f"loft_{face}_{arch}_{side}",face,"accounts",side*.912,
                     .56,1.15,2.31 if face=="front" else 2.02)
    p["depth"] = depth
    return validate(p)
