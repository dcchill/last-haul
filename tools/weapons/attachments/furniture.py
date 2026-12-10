"""Platform furniture designs for batches E–H."""
import bpy

from build import block, glb_objects, loft, material, panel, rail, source_objects
from designs import handguard, pistol_grip, stock_frame


def ar(slug):
    if slug == "short_lightweight_handguard":
        length = .174
        loft("Octagonal fore-end",[(0,0,.021,-.018,.018,.006),
             (.015,0,.024,-.023,.023,.008),(.156,0,.024,-.023,.024,.008),
             (length,0,.020,-.018,.020,.006)],"Anodized")
        rail(.014,.159,.025,9,.025)
        for x in (-.023,.023):
            for y in (.041,.072,.103,.134):
                panel("Slim recessed oval facet",[(y-.010,-.004),(y-.006,-.008),
                      (y+.006,-.008),(y+.011,-.004),(y+.007,.001),(y-.006,.001)],
                      .003,"Rubber",x)
        return "guard", (0,.217,.092), None
    if slug in {"ergonomic_pistol_grip","rubberized_pistol_grip"}:
        if slug.startswith("rubber"):
            panel("More vertical overmold shell",[(-.022,.008),(.025,.008),(.027,-.012),
                  (.014,-.027),(.017,-.037),(.010,-.050),(.012,-.059),(.001,-.091),
                  (-.013,-.100),(-.037,-.098),(-.045,-.083),(-.034,-.015)],
                  .028,"Rubber")
            for x in (-.015,.015):
                panel("Contoured side patch",[(-.026,-.018),(.013,-.020),(.004,-.058),
                      (-.003,-.083),(-.027,-.083),(-.033,-.066)],.003,"Worn",x)
            block("Overmold heel lip",(0,-.021,-.095),(.026,.034,.006),"Polymer")
        else:
            pistol_grip("ergo", "Polymer")
        return "grip", (0,-.006,.054), None
    specs = {
        "skeleton_stock": (.209,.112,.039,"skeleton","Anodized"),
        "padded_tactical_stock": (.219,.112,.046,"tactical","Polymer"),
        "adjustable_precision_stock": (.230,.124,.043,"precision","Tan"),
    }
    stock_frame(*specs[slug])
    if slug == "padded_tactical_stock":
        loft("Raised rubber cheek pad",[(-.214,0,.019,.014,.024,.003),
             (-.191,0,.023,.015,.026,.005),(-.098,0,.020,.014,.023,.004)],"Rubber")
    return "stock", (0,-.022,.092), None


def vektor(slug):
    if slug == "skeleton_stock":
        from hosts import VEKTOR_SOURCE, vektor_transform

        names = ["Stock hinge", "One-piece skeletal stock", "Rubber shoulder pad"]
        for obj, finish in zip(source_objects(VEKTOR_SOURCE, names),
                               ("Anodized", "Composite", "Rubber"), strict=True):
            bpy.context.collection.objects.link(obj)
            bpy.context.view_layer.update()
            obj.matrix_world = vektor_transform() @ obj.matrix_world
            obj.data.materials.clear()
            obj.data.materials.append(material(finish))
            for polygon in obj.data.polygons:
                polygon.material_index = 0
        return "stock", (0,-.067,.116), VEKTOR_SOURCE + " / " + ", ".join(names)
    if "handguard" in slug:
        extended = slug.startswith("extended")
        end = .134 if extended else .091
        # Open-sided furniture frames the original molded receiver silhouette.
        for x in (-.030,.030):
            outline = [(0,-.017),(.016,-.023),(end-.014,-.023),(end,-.013),
                       (end,.021),(end-.012,.028),(.019,.027),(0,.018)]
            panel("Molded side shoe",outline,.010,"Composite" if extended else "Olive",x)
            for y in (.023,.045,.067) + ((.089,.111) if extended else ()):
                panel("Stamped side insert",[(y-.007,-.004),(y+.008,-.006),
                     (y+.011,.006),(y-.006,.011)],.003,"Polymer",x*1.17)
        loft("Open exterior lower bridge",[(.011,0,.030,-.036,-.017,.005),
             (.029,0,.033,-.041,-.016,.006),(end-.016,0,.030,-.032,-.016,.006)],
             "Polymer")
        return "guard", (0,.255,.119), None
    specs = {
        "compact_stock": (.137,.093,.045,"compact","Polymer"),
        "reinforced_tactical_stock": (.213,.119,.050,"tactical","Olive"),
    }
    stock_frame(*specs[slug])
    if slug == "reinforced_tactical_stock":
        for x in (-.026,.026):
            panel("Reinforced flank cheek", [(-.196,-.015),(-.126,-.022),
                  (-.072,-.014),(-.082,.003),(-.182,.012)],.007,"Composite",x)
    return "stock", (0,-.067,.116), None


def smg(slug):
    if slug == "skeleton_folding_stock":
        path = "assets/weapons/smg/smg.glb"
        glb_objects(path, ["Stock","SlingLoopRear"])
        return ("stock", (0,-.044,.109),
                path + " / Stock, SlingLoopRear; editable generator: tools/weapons/ump45/build_ump45.py")
    if "handguard" in slug:
        extended = slug.startswith("extended")
        length = .170 if extended else .142
        loft("Squarish replacement shroud",[(0,0,.020,-.031,.031,.004),
             (.015,0,.024,-.040,.032,.006),(length-.014,0,.023,-.037,.032,.006),
             (length,0,.018,-.027,.026,.005)],"Anodized" if extended else "Polymer")
        rail(.025,length-.014,-.040,8 if extended else 6,.026,underside=True)
        for x in (-.024,.024):
            for y in (.033,.057,.081,.105) + ((.130,) if extended else ()):
                panel("Blind side groove",[(y-.006,-.008),(y+.007,-.008),
                    (y+.008,.010),(y-.005,.012)],.003,"Rubber",x)
        return "guard", (0,.257,.087), None
    if slug != "adjustable_tactical_stock":
        raise ValueError(slug)
    stock_frame(.190,.109,.040,"tactical","Polymer")
    return "stock", (0,-.044,.109), None


def galil(slug):
    if "handguard" in slug:
        extended = slug.startswith("extended")
        handguard(.237 if extended else .196,.061 if extended else .056,
                  "extended" if extended else "polymer","Anodized" if extended else "Polymer")
        if extended:
            block("Side rail heel",(.025,.026,-.007),(.011,.035,.020),"Anodized")
        else:
            loft("Stamped Galil front band",[(.179,0,.026,-.024,.036,.006),
                (.187,0,.027,-.024,.037,.005),(.198,0,.022,-.021,.029,.004)],"Anodized")
        return "guard", (0,.245,.092), None
    if slug == "precision_stock":
        stock_frame(.218,.121,.046,"precision","Composite")
        return "stock", (.003,-.035,.097), None
    if slug == "ergonomic_pistol_grip":
        pistol_grip("rubber","Olive")
        return "grip", (0,-.006,.054), None
    raise ValueError(slug)


def build(folder, slug):
    return {
        "ar_platform": ar, "vektor_m45": vektor, "smg": smg, "galil": galil
    }[folder](slug)
