"""Batch C cosmetic shapes, with capped dark faces."""
from build import block, glb_objects, loft, panel, tube

FLASH_SOURCE = "assets/weapons/ar15/barrel_145.glb"
M4_MUZZLE = (0, .555, .092)


def flash_hider():
    glb_objects(FLASH_SOURCE, ["FlashHider"])
    return "muzzle", M4_MUZZLE, FLASH_SOURCE + " / FlashHider; editable generator: tools/weapons/ar15/build_ar15.py"


def cap(y, radius, num=10):
    tube("Dark end finish",[(y-.0015,0,radius,radius),(y,0,radius*.88,radius*.88)],num,"Rubber")


def can(name, profile, sides, finish):
    tube(name,[(y,0,radius,radius) for y,radius in profile],sides,finish)


def build(slug):
    if slug == "flash_hider":
        return flash_hider()
    if slug == "standard_compensator":
        can("Tapered dark shell",[(-.005,.009),(.000,.011),(.010,.011),
            (.015,.013),(.037,.013),(.043,.010)],10,"Anodized")
        for y in (.021,.030):
            panel("Crown inset",[(y,.007),(y+.005,.008),(y+.005,.013),(y,.013)],
                  .010,"Rubber")
        cap(.0437,.005,8)
    elif slug == "heavy_muzzle_brake":
        loft("Squared brake shell",[(-.003,0,.010,-.010,.010,.003),
            (.009,0,.015,-.015,.014,.004),(.045,0,.015,-.015,.014,.005),
            (.055,0,.011,-.011,.011,.003)],"Steel")
        for side in (-1,1):
            for y in (.018,.035):
                panel("Dark slotted side face",[(y,-.008),(y+.007,-.007),(y+.009,.008),
                      (y+.003,.008)],.002,"Rubber",side*.0146)
        cap(.0557,.0055,8)
    elif slug == "compact_smg_suppressor":
        can("Compact can",[(-.005,.013),(.001,.017),(.008,.019),
            (.094,.019),(.104,.016)],10,"Anodized")
        can("Rear grip band",[(.003,.019),(.027,.019)],10,"Polymer")
        cap(.1047,.006)
    elif slug == "precision_suppressor":
        can("Tapered precision shell",[(-.004,.012),(.006,.017),(.025,.019),
              (.132,.018),(.189,.016),(.198,.013)],10,"Worn")
        can("Recessed front rim",[(.183,.0157),(.1985,.0145)],10,"Anodized")
        cap(.199,.006)
    elif slug == "improvised_oil_can_suppressor":
        can("Stamped salvaged body",[(-.004,.012),(.013,.013),(.022,.024),(.029,.026),
                (.114,.026),(.122,.023),(.137,.015)],10,"Worn")
        for y in (.037,.101):
            can("Rolled seam band",[(y-.002,.0264),(y+.002,.0264)],10,"Steel")
        block("Remnant coating patch",(.024,.067,.005),(.004,.040,.014),"Olive")
        cap(.1377,.0054,8)
    elif slug == "advanced_military_suppressor":
        loft("Flattened composite shroud",[(-.002,0,.013,-.013,.013,.004),
             (.016,0,.024,-.017,.020,.008),(.122,0,.024,-.017,.020,.008),
             (.145,0,.018,-.014,.016,.006)],"Composite")
        loft("Asymmetric cap",[(.134,.002,.018,-.014,.018,.005),
             (.153,.002,.016,-.012,.016,.005)],"Anodized")
        for side in (-1,1):
            panel("Recessed flank trim",[(.030,.001),(.113,.002),(.121,.008),
                  (.047,.009)],.002,"Polymer",side*.0238)
        cap(.1537,.006,8)
    else:
        raise ValueError(slug)
    return "muzzle", M4_MUZZLE, None
