"""Model 700 replacement furniture and Eidolon upgrade shells."""
from build import block, loft, panel, rail, tube
from optics import lens, saddle


def hunting(wood):
    finish = "Weathered hardwood" if wood else "Olive"
    if wood:
        sections = [
            (-.355,0,.017,-.145,-.044,.006),(-.329,0,.020,-.150,-.034,.008),
            (-.238,0,.019,-.112,-.020,.006),(-.141,0,.017,-.083,-.025,.006),
            (-.093,0,.016,-.058,-.010,.005),(-.049,0,.019,-.052,-.007,.005),
            (.093,0,.020,-.046,-.006,.006),(.245,0,.022,-.049,-.008,.006),
            (.331,0,.016,-.039,-.012,.005),(.348,0,.013,-.033,-.016,.004),
        ]
    else:
        sections = [
            (-.355,0,.017,-.145,-.042,.007),(-.326,0,.022,-.146,-.031,.008),
            (-.229,0,.022,-.118,-.029,.008),(-.144,0,.018,-.099,-.033,.006),
            (-.097,0,.019,-.082,-.012,.007),(-.040,0,.020,-.052,-.006,.006),
            (.105,0,.024,-.052,-.006,.007),(.242,0,.024,-.051,-.009,.006),
            (.294,0,.019,-.043,-.011,.006),(.310,0,.016,-.030,-.016,.005),
        ]
    loft("Continuous hunting furniture",sections,finish)
    loft("Recoil heel pad",[(-.366,0,.014,-.148,-.046,.006),
         (-.355,0,.019,-.146,-.041,.006),(-.352,0,.018,-.142,-.041,.006)],"Rubber")
    if wood:
        loft("Raised polished comb",[(-.307,0,.015,-.036,-.030,.003),
             (-.243,0,.016,-.026,-.015,.005),(-.163,0,.014,-.031,-.021,.005)],
             "Weathered hardwood")
    else:
        for x in (-.020,.020):
            panel("Molded fore-end insert",[(.066,-.035),(.251,-.035),(.292,-.027),
                 (.260,-.021),(.080,-.022)],.004,"Rubber",x)


def precision(lightweight):
    finish = "Anodized" if lightweight else "Tan"
    loft("Receiver bedding silhouette",[(-.111,0,.018,-.048,-.008,.004),
         (-.095,0,.024,-.046,0,.006),(.132,0,.023,-.046,-.001,.007),
         (.175,0,.019,-.039,-.008,.005)],finish)
    end = .352 if lightweight else .388
    loft("Faceted forward chassis",[(.121,0,.021,-.042,-.009,.004),
         (.155,0,.023,-.056,-.005,.006),(end-.017,0,.021,-.053,-.006,.006),
         (end,0,.016,-.044,-.013,.005)],finish)
    for x in (-.021,.021):
        for index in range(6):
            y = .169 + .027*index
            panel("Blind scallop", [(y,-.036),(y+.016,-.036),(y+.019,-.020),
                    (y+.004,-.020)],.004,"Rubber",x)
    loft("Upper butt beam",[(-.337,0,.014,-.073,-.047,.005),
         (-.304,0,.018,-.064,-.040,.006),(-.118,0,.016,-.035,-.016,.005),
         (-.087,0,.016,-.036,-.015,.004)],"Composite" if lightweight else finish)
    if lightweight:
        panel("Open frame diagonal", [(-.335,-.140),(-.311,-.133),(-.158,-.034),
              (-.195,-.034),(-.329,-.106)],.024,"Anodized")
        rail(.165,.314,-.055,7,.024,underside=True)
    else:
        panel("Rear angled support", [(-.337,-.064),(-.303,-.075),
              (-.219,-.061),(-.152,-.037),(-.181,-.080),(-.304,-.128),(-.339,-.143)],
              .028,finish)
        loft("Cheek pad",[(-.314,0,.019,-.048,-.022,.005),
             (-.288,0,.022,-.047,-.016,.006),(-.205,0,.019,-.040,-.020,.005)],"Rubber")
    loft("Butt pad",[(-.358,0,.019,-.142,-.044,.006),
         (-.346,0,.023,-.146,-.042,.007),(-.329,0,.018,-.144,-.045,.005)],"Rubber")
    panel("Tapered grip",[(-.117,-.027),(-.078,-.032),(-.095,-.099),(-.111,-.115),
          (-.132,-.111),(-.136,-.090)],.024,"Polymer")


def bolt(slug):
    position = (0,.040,.073)
    if slug in {"wooden_hunting_stock","polymer_hunting_stock"}:
        hunting(slug.startswith("wooden"))
        return "stock", position, None
    if slug in {"tactical_precision_chassis","lightweight_skeleton_chassis"}:
        precision(slug.startswith("lightweight"))
        return "chassis", position, None
    if slug == "adjustable_cheek_rest":
        loft("Saddle cap",[(-.083,0,.016,-.001,.011,.003),
             (-.054,0,.022,.008,.023,.006),(.042,0,.020,.013,.028,.006),
             (.065,0,.016,.013,.024,.004)],"Polymer")
        for x in (-.018,.018):
            panel("Side adjustment cheek",[(-.068,-.023),(.040,-.016),(.053,.020),
                  (.033,.020),(-.057,.006)],.005,"Anodized",x)
        block("Adjustment inset",(.021,-.012,-.008),(.006,.022,.011),"Rubber")
        return "stock", (0,-.212,.046), None
    raise ValueError(slug)


def parallax(slug):
    if slug == "enhanced_thermal_module":
        saddle(.142,.040,.014,.012)
        loft("Recessed thermal shoe",[(-.042,0,.015,.011,.019,.003),
             (.077,0,.015,.011,.019,.003)],"Anodized")
        loft("Eidolon thermal enclosure",[(-.133,0,.016,.030,.056,.006),
             (-.111,0,.021,.023,.062,.006),(-.055,0,.024,.012,.064,.006),
             (.084,0,.024,.013,.059,.006),(.126,.002,.019,.018,.057,.005)],
             "Composite")
        loft("Twin-sensor visor",[(.091,.001,.023,.023,.061,.004),
             (.136,.002,.022,.024,.059,.004)],"Anodized")
        lens("Primary dark front window",.137,.043,.012,12,x=-.004)
        lens("Auxiliary sensor face",.138,.044,.0065,10,x=.013)
        lens("Eyepiece window",-.134,.043,.011,12,True)
        panel("Dorsal heat shield",[(-.078,.061),(-.063,.071),(.075,.070),(.103,.058)],
               .028,"Polymer")
        block("Scattered static status marks",(-.024,.021,.044),(.002,.024,.004),"Eidolon indicator")
        return "experimental_optic", (0,.09179,.14528), None
    if slug == "electronic_stabilization_module":
        loft("Recessed electronics skin",[(0,-.005,.031,-.012,.015,.005),
             (.019,-.005,.037,-.019,.017,.008),(.118,0,.035,-.021,.013,.007),
             (.145,0,.029,-.018,.010,.005)],"Composite")
        panel("Inset serial plate",[(.026,-.012),(.082,-.012),(.094,-.007),
             (.083,.004),(.041,.003)],.002,"Anodized",-.039)
        for y in (.041,.050,.059):
            block("Recessed status face",(-.041,y,-.001),(.003,.004,.003),"Eidolon indicator")
        loft("Front service cover",[(.096,.004,.028,-.024,-.014,.003),
             (.130,.004,.026,-.023,-.015,.004)],"Anodized")
        return "electronics", (0,.095,.086), None
    if slug == "composite_stock_assembly":
        loft("Integrated composite lower stock",[(-.266,0,.028,-.104,.042,.008),
             (-.239,0,.031,-.093,.045,.008),(-.127,0,.029,-.053,.037,.008),
             (-.065,0,.027,-.047,.034,.006),(.002,0,.026,-.034,.035,.006)],
             "Composite")
        loft("Long cheek shroud",[(-.240,0,.018,.033,.057,.006),
             (-.217,0,.023,.043,.070,.005),(-.103,0,.021,.046,.068,.006),
             (-.078,0,.018,.043,.061,.005)],"Polymer")
        for y in (-.195,-.105):
            block("Recessed cheek seat",(0,y,.043),(.025,.027,.016),"Anodized")
        loft("Wide recoil pad",[(-.293,0,.024,-.111,.041,.006),
             (-.280,0,.030,-.114,.052,.007),(-.264,0,.026,-.109,.050,.006)],"Rubber")
        for x in (-.029,.029):
            panel("Lower dark insert",[(-.240,-.060),(-.188,-.040),(-.141,-.013),
                  (-.157,-.002),(-.233,-.022)],.003,"Anodized",x)
        return "stock", (0,-.055,.093), None
    raise ValueError(slug)
