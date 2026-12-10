"""Original attachment designs with presentation anchors in Blender axes."""
from mathutils import Matrix, Vector

from build import block, loft, panel, rail, source_objects, tube

AK_SOURCE = "tools/weapons/ak47/ak47.blend"
AK_SCALE = .88 / 10.045
AK_OFFSET = .534 - 5.025 * AK_SCALE + .064
AK_HEIGHT = .087


def ak_transform():
    return Matrix.Translation(Vector((0, AK_OFFSET, AK_HEIGHT))) @ (
        Matrix.Rotation(1.5707963267948966, 4, 'Z') @ Matrix.Scale(AK_SCALE, 4))


def ak_furniture(names):
    convert = ak_transform()
    import bpy

    for obj in source_objects(AK_SOURCE, list(names)):
        transform = obj.matrix_world.copy()
        bpy.context.collection.objects.link(obj)
        obj.matrix_world = convert @ transform


def stock_frame(length, height, width, style, finish):
    rear = -length
    if style == "folding":
        panel("Tapered upper strut", [(rear,.004),(rear,-.010),(-.012,-.013),(-.007,.010)], width, finish)
        panel("Diagonal return", [(rear,-height+.006),(rear+.003,-height+.026),
                                  (-.038,-.016),(-.019,-.022)], width*.70, "Anodized")
        loft("Offset hinge cap",[(-.024, .003,width*.48,-.031,.014,.005),
                                (.008,.003,width*.48,-.031,.014,.005)],"Steel")
    elif style == "skeleton":
        panel("Upper beam", [(rear,.010),(rear,-.010),(-.01,-.017),(-.01,.009)],width,finish)
        panel("Diagonal beam", [(rear,-height+.012),(rear+.017,-height+.010),
                                (-.045,-.017),(-.069,-.012)],width*.74,finish)
        panel("Rear leg", [(rear,.004),(rear+.021,-.015),(rear+.013,-height+.007),
                           (rear-.004,-height+.006)],width,finish)
    elif style == "tactical":
        loft("Sliding cheek housing", [(rear+.003,0,width*.44,-.030,.014,.006),
             (rear+.028,0,width*.56,-.038,.019,.007),(-.067,0,width*.53,-.031,.015,.006),
             (-.038,0,width*.37,-.022,.010,.004)],finish)
        panel("Heel brace", [(rear+.006,-.017),(rear+.024,-.025),(rear+.065,-.035),
              (rear+.038,-height+.008),(rear+.001,-height+.003)],width*.78,finish)
        block("Inset latch face", (.003,-.080,-.032),(width*.54,.028,.011),"Anodized")
    elif style == "precision":
        loft("Upper spine",[(rear,0,width*.48,-.030,.015,.007),
             (-length*.66,0,width*.48,-.030,.015,.007),(-.028,0,width*.45,-.024,.011,.005)],finish)
        loft("Raised cheek saddle",[(rear+.021,0,width*.45,.012,.031,.005),
             (rear+.045,0,width*.58,.012,.040,.007),(-length*.43,0,width*.42,.009,.034,.005)],"Polymer")
        panel("Sculpted lower link", [(rear,-.026),(rear+.022,-.025),(-.042,-.020),
              (-.057,-.043),(rear+.052,-height+.013),(rear+.005,-height+.012)],width*.68,finish)
        block("Adjustment face", (-width*.40,rear+.042,-.050),(.007,.026,.015),"Steel")
    elif style == "compact":
        loft("Short stock shell", [(rear,0,width*.43,-height,.013,.005),
             (rear+.025,0,width*.55,-height+.012,.018,.007),
             (-.018,0,width*.42,-.025,.009,.005)],finish)
    else:
        loft("Full polymer shell", [(rear,0,width*.42,-height,.011,.005),
              (rear+.022,0,width*.52,-height+.005,.016,.007),
              (-length*.51,0,width*.47,-height*.65,.009,.007),
              (-.012,0,width*.37,-.034,.008,.006)],finish)
        for x in (-width*.44,width*.44):
            panel("Pressed side facet",[(rear+.032,-.020),(-length*.41,-.014),
                (-length*.54,-.029),(rear+.031,-height+.018)],.004,"Polymer",x)
    if style != "folding":
        loft("Receiver end block", [(-.049,0,width*.38,-.022,.007,.004),
                                  (.006,0,width*.38,-.022,.007,.004)],"Anodized")
    loft("Heel pad",[(rear-.011,0,width*.39,-height-.005,.004,.005),
                    (rear-.005,0,width*.51,-height-.008,.009,.006),
                    (rear+.004,0,width*.48,-height-.005,.008,.004)],"Rubber")


def handguard(length, width, style, finish):
    top = .019 if style == "polymer" else .023
    loft("Faceted handguard shell", [(0,0,width*.39,-.021,top-.004,.005),
         (.015,0,width*.48,-.027,top,.008), (length-.014,0,width*.48,-.026,top,.008),
         (length,0,width*.37,-.021,top-.004,.004)],finish)
    if style == "polymer":
        loft("Raised upper shroud", [(length*.25,0,width*.30,.014,.035,.004),
              (length*.35,0,width*.35,.018,.041,.005),
              (length-.012,0,width*.34,.018,.040,.005)],finish)
        for x in (-width*.46,width*.46):
            for index in range(4):
                y = length*(.20+.15*index)
                panel("Cast traction rib", [(y,-.018),(y+.008,-.016),(y+.015,.010),
                      (y+.008,.011)],.006,"Polymer",x)
    else:
        rail(.012,length-.008,.026,8 if style=="short" else 13,width*.72)
        for x in (-width*.47,width*.47):
            for index in range(4 if style == "short" else 7):
                y = .019 + (length-.035)*index/(4 if style == "short" else 7)
                panel("Dark recessed side facet", [(y,.005),(y+.011,.011),(y+.027,.011),
                      (y+.025,.005)],.002,"Rubber",x)
        if style == "short":
            rail(.040,length-.017,-.030,5,width*.74,underside=True)
        else:
            for x in (-width*.29, width*.29):
                loft("Lower shell edge",[(.03,x,.004,-.034,-.023,.001),
                     (length-.02,x,.004,-.036,-.023,.001)],"Anodized")


def pistol_grip(style, finish):
    outline = [(-.024,.007),(.022,.007),(.027,-.010),(.010,-.021),(.003,-.044),
               (-.008,-.089),(-.018,-.095),(-.042,-.090),(-.049,-.075),
               (-.039,-.022),(-.038,-.005)]
    panel("Sculpted grip body",outline,.026,finish)
    panel("Rounded backstrap",[(-.038,-.007),(-.044,-.011),(-.052,-.072),
          (-.047,-.091),(-.037,-.094),(-.037,-.075),(-.031,-.016)],.020,"Rubber")
    for x in (-.013,.013):
        panel("Inset palm panel",[(-.031,-.026),(.008,-.028),(.000,-.061),
              (-.011,-.081),(-.037,-.077)],.003,"Rubber" if style=="rubber" else "Polymer",x)
        for index in range(3):
            z = -.038-index*.012
            block("Molded grip rib",(x,-.019-index*.004,z),(.005,.022,.0025),
                  "Polymer" if style=="rubber" else "Anodized")


def ak(slug):
    if slug == "wooden_handguard":
        names = ("LowerHandguard","UpperHandguard","Upper handguard rear trim","Front furniture band")
        ak_furniture(names)
        return "guard", (0,AK_OFFSET+.82*AK_SCALE,AK_HEIGHT), AK_SOURCE + " / " + ", ".join(names)
    if slug == "wooden_stock":
        names = ("Stock","Buttplate")
        ak_furniture(names)
        return "stock", (0,AK_OFFSET-2.21*AK_SCALE,AK_HEIGHT), AK_SOURCE + " / " + ", ".join(names)

    if slug == "side_scope_mount":
        panel("Left receiver plate",[(-.081,-.014),(-.092,.001),(-.082,.018),
              (.007,.018),(.028,.007),(.021,-.008)],.009,"Anodized",-.020)
        panel("Offset riser",[(-.079,.004),(-.066,.050),(-.044,.062),(-.018,.061),
              (-.026,.050),(-.044,.039),(-.050,.006)],.010,"Anodized",-.027)
        loft("Bridge cap",[(-.073,-.013,.028,.051,.063,.003),
                           (-.016,-.008,.022,.052,.063,.003)],"Anodized")
        rail(-.083,.033,.066,6,.029)
        block("Latch tab",(-.026,-.061,-.010),(.012,.025,.010),"Steel")
        pivot, category = (0,AK_OFFSET-.7*AK_SCALE,AK_HEIGHT), "mount"
    elif slug == "railed_dust_cover":
        loft("Stamped cover",[(-.244,0,.013,-.004,.023,.005),(-.224,0,.016,-.006,.033,.007),
                             (-.068,0,.015,-.006,.031,.006),(.009,0,.013,-.005,.021,.005)],"Anodized")
        block("Raised cover rib",(0,-.125,.031),(.017,.191,.011),"Anodized")
        rail(-.222,-.028,.036,11,.024)
        block("Rear catch face",(0,-.245,.011),(.015,.004,.010),"Steel")
        pivot, category = (0,AK_OFFSET+.59*AK_SCALE,AK_HEIGHT+.16*AK_SCALE), "mount"
    elif "handguard" in slug:
        lengths = {"polymer_handguard": (.156,"polymer","Olive"),
                   "short_tactical_handguard": (.157,"short","Anodized"),
                   "extended_tactical_handguard": (.201,"extended","Anodized")}
        length, style, finish = lengths[slug]
        handguard(length,.042 if style=="polymer" else .045,style,finish)
        pivot, category = (0,AK_OFFSET+.82*AK_SCALE,AK_HEIGHT), "guard"
    elif "stock" in slug:
        styles = {"polymer_stock": (.233,.104,.037,"full","Polymer"),
                  "skeleton_folding_stock": (.210,.079,.026,"folding","Anodized"),
                  "adjustable_tactical_stock": (.213,.090,.041,"tactical","Tan"),
                  "precision_stock": (.238,.107,.041,"precision","Olive")}
        stock_frame(*styles[slug])
        pivot, category = (0,AK_OFFSET-2.21*AK_SCALE,AK_HEIGHT), "stock"
    elif slug == "ergonomic_pistol_grip":
        pistol_grip("ergo","Tan")
        pivot, category = (0,AK_OFFSET-1.72*AK_SCALE,AK_HEIGHT-.37*AK_SCALE), "grip"
    else:
        raise ValueError(slug)

    # New designs use their local art pivot. A shared host offset places them
    # beside the exact same wooden source geometry during static inspection.
    return category, pivot, None


def build(asset_id):
    import bpy

    folder, slug = asset_id.split("/")
    if folder == "optics":
        import optics
        builder = optics.build
    elif folder == "muzzle":
        import muzzle
        builder = muzzle.build
    elif folder == "rail":
        import rail_accessories
        builder = rail_accessories.build
    elif folder in {"ar_platform", "vektor_m45", "smg", "galil"}:
        import furniture
        builder = lambda entry: furniture.build(folder, entry)
    elif folder in {"bolt_action", "parallax"}:
        import specialty
        builder = specialty.bolt if folder == "bolt_action" else specialty.parallax
    elif folder == "ak47":
        builder = ak
    else:
        raise ValueError(asset_id)
    before = set(bpy.context.scene.objects)
    category, pivot, reuse = builder(slug)
    if not reuse:
        for obj in set(bpy.context.scene.objects)-before:
            obj.location += Vector(pivot)
    return category, pivot, reuse
