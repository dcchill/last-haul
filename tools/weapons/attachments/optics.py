"""Batch B visual designs."""
from build import block, loft, panel, tube


def saddle(length, width, height, offset=0):
    loft("Low clamp silhouette", [(offset-length/2,0,width*.42,0,height,.003),
         (offset-length*.38,0,width*.50,0,height,.004),
         (offset+length*.38,0,width*.50,0,height,.004),
         (offset+length/2,0,width*.42,0,height,.003)],"Anodized")


def lens(name, y, z, radius, segments, rear=False, x=0):
    side = -1 if rear else 1
    tube(name, [(y-side*.002,z,radius,radius), (y,z,radius*.98,radius*.98)],
         segments,"Optical coating",x)


def optic_tube(profile, segments, z, finish):
    tube("Faceted optical housing", [(y,z,radius,radius) for y,radius in profile],
         segments, finish)


def open_reflex():
    saddle(.050,.032,.010)
    loft("Sloped emitter deck",[(-.023,0,.014,.009,.017,.004),
         (.015,0,.015,.009,.022,.004),(.024,0,.014,.009,.019,.003)],"Polymer")
    for x in (-.015,.015):
        panel("Inclined protective ear",[(.010,.017),(.022,.017),(.018,.046),
              (.014,.050),(.006,.048),(.004,.042)],.004,"Anodized",x)
    block("Hood crown",(0,.011,.049),(.030,.012,.004),"Anodized")
    panel("Tinted optic pane",[(.010,.022),(.008,.045),(.011,.047),
          (.014,.047),(.014,.022)],.026,"Optical coating")
    block("Offset control",(-.016,-.004,.016),(.004,.010,.008),"Rubber")


def micro_dot():
    saddle(.048,.026,.012)
    loft("Tube cradle",[(-.020,0,.009,.010,.019,.002),
         (.020,0,.009,.010,.019,.002)],"Anodized")
    z = .029
    optic_tube([(-.031,.013),(-.028,.015),(-.019,.015),(-.016,.013),(.014,.013),
                (.017,.015),(.026,.015),(.030,.012)],12,z,"Anodized")
    lens("Objective",.0305,z,.010,12)
    lens("Rear lens",-.0315,z,.0105,12,True)
    loft("Top control",[(-.009,0,.007,.040,.048,.002),(.005,0,.007,.040,.048,.002)],"Polymer")
    block("Lateral battery cap",(.014,-.010,.025),(.009,.016,.013),"Polymer")


def prism():
    saddle(.060,.035,.012)
    loft("Trapezoid prism housing",[(-.046,0,.014,.016,.048,.006),
         (-.031,0,.019,.009,.052,.006),(.019,0,.019,.009,.050,.007),
         (.039,0,.015,.020,.042,.005)],"Tan")
    z = .031
    for y, reverse, radius in [(-.047,True,.012),(.040,False,.009)]:
        lens("Treated pane",y,z,radius,10,reverse)
    for x in (-.018,.018):
        panel("Recessed side insert",[(-.026,.018),(.012,.018),(.019,.029),
              (.011,.039),(-.025,.037)],.004,"Polymer",x)
    block("Top adjustment pad",(.004,.006,.053),(.015,.019,.007),"Anodized")


def fixed_combat():
    saddle(.071,.032,.014)
    panel("Tapered riser",[(-.030,.012),(.029,.012),(.023,.024),
          (.010,.030),(-.017,.030),(-.027,.023)],.018,"Anodized")
    z = .037
    optic_tube([(-.063,.012),(-.058,.015),(-.038,.015),(-.032,.013),
               (.014,.013),(.026,.018),(.053,.021),(.061,.019)],12,z,"Anodized")
    lens("Front coating",.062,z,.016,12)
    lens("Rear coating",-.064,z,.010,12,True)
    panel("Offset dorsal ridge",[(-.022,.046),(-.012,.056),(.045,.061),
          (.054,.056),(.019,.049)],.013,"Olive",.003)
    block("Side control cover",(.015,-.011,.039),(.014,.016,.014),"Polymer")


def variable(precision):
    z = .040 if precision else .034
    length = .156 if precision else .117
    saddle(.080 if precision else .069,.031,.012,.008)
    for y in (-.038,.038):
        tube("Mount ring shoulder",[(y-.006,z,.016,.017),(y+.006,z,.016,.017)],10,"Anodized")
        block("Ring foot",(0,y,.017),(.025,.013,.017),"Anodized")
    front = .030 if precision else .022
    optic_tube([(-length,.018),(-length+.004,.020),(-length+.023,.020),
               (-length+.042,.015),(-.070,.015),(.051,.015),(.079,front*.90),
               (length-.006,front),(length,front*.90)],14,z,"Anodized")
    lens("Objective coating",length+.001,z,front*.79,14)
    lens("Eyepiece coating",-length-.001,z,.015,12,True)
    eyepiece = -length + .035
    tube("Zoom control ring",[(eyepiece-.007,z,.020,.020),
                              (eyepiece+.006,z,.020,.020)],12,"Rubber")
    loft("Top turret case",[(-.012,0,.009,z+.012,z+.033,.004),
                            (.011,0,.009,z+.012,z+.033,.004)],"Steel" if precision else "Polymer")
    block("Right turret cap",(.019,0,z),(.014,.019,.016),"Polymer")
    if precision:
        block("Parallax cap",(-.021,0,z),(.019,.023,.020),"Polymer")
    else:
        block("Thumb throw tab",(.011,eyepiece,z+.017),(.008,.010,.009),"Polymer")


def digital(thermal):
    saddle(.094 if thermal else .108,.044,.014)
    finish = "Composite" if thermal else "Olive"
    y0, y1 = (-.103,.093) if thermal else (-.119,.110)
    loft("Sealed digital receiver",[(y0,0,.019,.023,.064,.007),
         (y0+.028,0,.025,.014,.071,.009),(.029,0,.025,.015,.071,.009),
         (y1-.025,0,.020,.022,.062,.008),(y1,0,.018,.029,.060,.006)],finish)
    loft("Integrated base shoe",[(-.043,0,.015,.011,.019,.003),
         (.039,0,.016,.011,.019,.003)],"Anodized")
    tube("Eyecup",[(y0-.026,.045,.017,.017),(y0-.017,.045,.019,.019),
         (y0-.004,.045,.016,.016),(y0+.006,.045,.016,.016)],12,"Rubber")
    lens("Dark viewer cover",y0-.025,.045,.012,12,True)
    if thermal:
        loft("Wide sensor hood",[(y1-.033,.003,.023,.027,.065,.005),
             (y1+.007,.003,.025,.025,.065,.006)],"Anodized")
        lens("Main sensor pane",y1+.008,.044,.013,12,x=.006)
        lens("Secondary sensor pane",y1+.009,.035,.006,8,x=-.014)
        block("Eidolon status strip",(-.025,.008,.048),(.002,.021,.003),"Eidolon indicator")
    else:
        optic_tube([(y1-.010,.018),(y1+.014,.020),(y1+.026,.018)],12,.045,"Anodized")
        lens("Large front window",y1+.027,.045,.015,12)
        block("Battery door",(.024,-.022,.040),(.014,.056,.030),"Polymer")
        for y in (-.054,-.039,-.024):
            block("Weatherproof button",(-.009,y,.072),(.011,.010,.007),"Rubber")


def build(slug):
    if slug == "open_reflex_sight":
        open_reflex()
    elif slug == "micro_red_dot":
        micro_dot()
    elif slug == "3x_prism_optic":
        prism()
    elif slug == "4x_fixed_combat_optic":
        fixed_combat()
    elif slug == "1_8x_variable_scope":
        variable(False)
    elif slug == "8_16x_precision_scope":
        variable(True)
    elif slug == "digital_night_vision_scope":
        digital(False)
    elif slug == "experimental_thermal_scope":
        digital(True)
    else:
        raise ValueError(slug)
    category = {
        "open_reflex_sight": "compact_optic", "micro_red_dot": "compact_optic",
        "digital_night_vision_scope": "experimental_optic",
        "experimental_thermal_scope": "experimental_optic",
    }.get(slug,"scope")
    return category, (0,.114,.132), None
