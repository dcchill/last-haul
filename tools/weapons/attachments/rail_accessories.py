"""Batch D rail accessory exterior artwork."""
from build import block, loft, panel, tube

UNDER = (0, .320, .058)
SIDE = (.037, .335, .091)
TOP = (0, .324, .127)


def foot(length, width):
    loft("Rail foot",[(-length/2,0,width*.41,-.009,-.001,.002),
         (-length*.38,0,width*.50,-.011,0,.003),
         (length*.38,0,width*.50,-.011,0,.003),
         (length/2,0,width*.41,-.009,-.001,.002)],"Anodized")


def grip(style):
    foot(.047,.030)
    if style == "stubby":
        loft("Palm shell",[(-.026,0,.009,-.059,-.012,.005),
                (-.014,0,.014,-.069,-.007,.006),(.012,0,.014,-.065,-.008,.006),
                (.023,0,.010,-.052,-.013,.004)],"Polymer")
        for x in (-.013,.013):
            panel("Rubber face",[(-.016,-.054),(.012,-.056),(.016,-.020),
                (-.018,-.017)],.004,"Rubber",x)
            for z in (-.025,-.035,-.045):
                block("Traction bar",(x,-.002,z),(.006,.025,.0025),"Polymer")
    elif style == "skeleton":
        panel("Leading strut",[(.022,-.006),(.015,-.015),(-.006,-.079),(-.017,-.079),
              (-.008,-.060),(.006,-.010)],.023,"Anodized")
        panel("Return strut",[(-.020,-.010),(-.013,-.007),(-.026,-.065),
              (-.020,-.078),(-.031,-.077),(-.035,-.063)],.018,"Anodized")
        loft("Lower grip bridge",[(-.031,0,.011,-.082,-.065,.003),
             (-.005,0,.011,-.081,-.065,.003)],"Tan")
        for x in (-.011,.011):
            block("Grip insert",(x,-.013,-.068),(.005,.014,.017),"Rubber")
    else:
        loft("Folded-position lever shell",[(-.070,0,.010,-.023,-.012,.004),
             (-.054,0,.012,-.031,-.010,.005),(-.012,0,.012,-.029,-.010,.005),
             (.018,0,.010,-.023,-.009,.003)],"Polymer")
        block("Joint cover",(0,.013,-.017),(.030,.018,.018),"Anodized")
        for index in range(4):
            block("Lower traction bar",(0,-.060+.010*index,-.030),
                  (.019,.004,.004),"Rubber")


def flashlight(improvised):
    x = .013
    z = .003
    block("Offset mount heel",(.004,-.012,0),(.016,.057,.028),"Anodized")
    if improvised:
        profile = [(-.054,.012),(-.048,.013),(.038,.013),(.049,.019),(.065,.019),(.070,.016)]
        finish = "Worn"
    else:
        profile = [(-.056,.014),(-.047,.016),(-.032,.013),(.036,.013),
                   (.044,.018),(.078,.018),(.084,.015)]
        finish = "Anodized"
    tube("Handlamp shell",[(y,z,r,r) for y,r in profile],12,finish,x)
    end = profile[-1][0]
    tube("Reflector cover",[(end-.002,z,.012,.012),(end+.0006,z,.0115,.0115)],
         12,"Optical coating",x)
    if improvised:
        for y in (-.030,.006):
            tube("Wrap band",[(y-.007,z,.014,.014),(y+.005,z,.014,.014)],10,"Rubber",x)
        panel("Tape tail",[(-.026,-.016),(.014,-.016),(.017,-.010),(-.028,-.011)],
              .012,"Olive",x)
    else:
        block("Side control rocker",(.028,-.033,.005),(.006,.022,.012),"Rubber")
        tube("Front trim",[(end-.014,z,.019,.019),(end-.009,z,.019,.019)],12,"Polymer",x)


def module(infrared):
    length = .096 if infrared else .115
    y = length / 2
    loft("Gasketed electronics enclosure",[(-y,.011,.012,-.013,.011,.004),
         (-y+.014,.011,.019,-.016,.017,.006),(y-.013,.011,.019,-.015,.016,.006),
         (y,.011,.015,-.012,.013,.004)],"Composite" if infrared else "Tan")
    block("Receiver rail shoe",(-.006,0,-.002),(.015,.065,.024),"Anodized")
    if infrared:
        block("Twin sensor bezel",(.011,y-.001,0),(.029,.008,.016),"Anodized")
        for x,r in [(.004,.004),(.019,.006)]:
            tube("Dark sensor face",[(y+.001,0,r,r),(y+.004,0,r,r)],10,"Optical coating",x)
        block("Sealed function pad",(.007,-.012,.017),(.021,.031,.005),"Rubber")
        block("Status strip",(.022,-.002,.016),(.009,.002,.004),"Eidolon indicator")
    else:
        tube("Lamp collar",[(y-.003,0,.012,.012),(y+.010,0,.011,.011)],12,"Anodized",.019)
        tube("Lamp glass",[(y+.009,0,.008,.008),(y+.0105,0,.008,.008)],10,"Optical coating",.019)
        tube("Small front window",[(y-.0005,.003,.004,.004),(y+.001,.003,.004,.004)],
             8,"Optical coating",.001)
        block("Inset switch",(.017,-.026,.017),(.013,.022,.004),"Rubber")


def build(slug):
    if slug in {"stubby_vertical_grip","skeleton_foregrip","folding_foregrip"}:
        style = slug.split("_")[0]
        grip(style)
        return "foregrip", UNDER, None
    if slug in {"improvised_flashlight","high_output_flashlight"}:
        flashlight(slug.startswith("improvised"))
        return "electronics", SIDE, None
    if slug in {"combined_laser_and_flashlight","infrared_tactical_module"}:
        module(slug.startswith("infrared"))
        return "electronics", SIDE, None
    if slug == "rubber_rail_covers":
        loft("Rubber rail shoe",[(-.052,0,.013,-.004,.005,.002),
             (-.046,0,.016,-.004,.007,.003),(.046,0,.016,-.004,.007,.003),
             (.052,0,.013,-.004,.005,.002)],"Rubber")
        for index in range(7):
            block("Traction rib",(0,-.040+.013*index,.0075),(.027,.006,.003),"Polymer")
        return "rail_cover", TOP, None
    raise ValueError(slug)
