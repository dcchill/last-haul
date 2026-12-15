"""Refit the project-owned static kit. Retain task-specific shapes and damaged
variants. Work in source space before centering, with independent material IDs.
"""
import json
import struct
import numpy as np
from forms import *
from rooms import pull

REWORK = {
    "air_hose_reel":"hose coupling and wall of windings",
    "belt_pulley_assembly":"pulley centre bosses and machine mount",
    "bent_corrugated_offcuts":"fold profile and cut lip",
    "broken_produce_crate":"corner nails, splintered staves",
    "burned_debris_pile":"charred fibres, embers extinguished",
    "cable_spool_unwound":"end plate, tie holes, cable turns",
    "camp_table":"hinge pivots and stiffener",
    "collapsed_plastic_bin":"buckled rim and label",
    "crushed_cans_in_dirt":"dent transitions and folded rims",
    "curled_floor_mat":"creased edge and inset tread",
    "damaged_drain_grate":"corner anchors and edge oxidation",
    "discarded_disposable_glove":"creased palm and turned cuff",
    "engine_hoist":"cylinder couplings and chain",
    "exam_lamp":"head bezel and stand collars",
    "field_wash_station":"spout, trap, drain and return",
    "floor_jack":"saddle and pump pivot",
    "folded_camp_chair":"fold pivots and edging",
    "garden_trellis":"mortises and fasteners",
    "industrial_workbench":"tool rail and hung sockets",
    "jack_stands":"ratchet pivots and safety marking",
    "lockout_station":"hasps and key markings",
    "medical_cart":"handle mounts and emergency stock marking",
    "paper_towel_dispenser":"tear edge and exposed sheet",
    "papers_caught_against_obstacles":"separate creased forms",
    "pipette_stand":"turned plungers and index rings",
    "seed_packet_display":"illustrated stock fronts and header",
    "seedling_tray":"individual seedlings and leaf pairs",
    "sharps_container":"disposal aperture and warning",
    "specimen_bag_tray":"evidence tabs and sealed folds",
    "spill_pallet":"moulded feet and drain",
    "splintered_boards":"split laths and cut seams",
    "stepladder":"rubber tread and pivot bolts",
    "tackle_box":"lid stays and draw catch",
    "torn_shipping_envelope":"packing slip and lifted edge",
    "used_bandage_wrapper":"printing and torn foil",
    "warning_tape_in_debris":"folded ribbon in rubble",
    "wheel_chocks":"raised rubber grip bars",
    "wheelbarrow":"rolled rim, axle and handles",
    "work_light_tripod":"protective wire cages",
    "wristband_tray":"rolled stock and printed tabs"
}
PALETTE = dict(black="rubber",yellow="ochre",galvanised="zinc",dark="iron",green="patina",
               pine="oak",char="ironwood",blue="navy",grey="slate",brown="ironwood",red="oxide",
               chrome="turned",white="enamel",brushed="bolt",olive="mosscloth",smoked="smoke",
               offwhite="linen",frosted="ivory",beige="kraft",kraft="kraft",ink="iron",warm="ivory")


def source(name):
    data = (ROOT/"assets/realism_props"/(name+".glb")).read_bytes()
    length = struct.unpack_from("<I",data,12)[0]
    doc = json.loads(data[20:20+length])
    def array(idx):
        a = doc["accessors"][idx]
        view = doc["bufferViews"][a["bufferView"]]
        offset = 28+length+view.get("byteOffset",0)+a.get("byteOffset",0)
        dt = {5123:"<u2",5125:"<u4",5126:"<f4",5121:"u1"}[a["componentType"]]
        return np.frombuffer(data,dtype=dt,count=a["count"]*(3 if a["type"]=="VEC3" else 1),offset=offset)
    for node in doc["nodes"]:
        if "mesh" not in node or "-col" in node["name"]:
            continue
        assert not any(k in node for k in ("rotation","scale","matrix"))
        for prim in doc["meshes"][node["mesh"]]["primitives"]:
            pts = array(prim["attributes"]["POSITION"]).reshape(-1,3)+node.get("translation",[0,0,0])
            faces = array(prim["indices"]).reshape(-1,3) if "indices" in prim else np.arange(len(pts)).reshape(-1,3)
            key = doc["materials"][prim["material"]]["name"]
            m = PALETTE[key.partition("@")[0].split("_")[-1]]
            if "@rusted" in key: m = "corroded"
            if "@weathered" in key: m = "walnut"
            if "_soil_" in key: m = "ironwood"
            if "_plastic_green" in key: m = "leaf"
            if "_metal_painted_black" in key: m = "iron"
            # Reconnect the original flat-shaded triangle soup before working the edges.
            bm = bmesh.new()
            vs = [bm.verts.new(p) for p in pts]
            for f in faces:
                bm.faces.new([vs[i] for i in f])
            bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00002)
            bm.normal_update()
            bmesh.ops.dissolve_limit(bm,angle_limit=.001,verts=list(bm.verts),edges=list(bm.edges))
            bm.normal_update()
            textile = name in ("discarded_disposable_glove","warning_tape_in_debris","curled_floor_mat",
                               "torn_shipping_envelope","papers_caught_against_obstacles","used_bandage_wrapper")
            if textile or name in ["crushed_cans_in_dirt","bent_corrugated_offcuts","splintered_boards","burned_debris_pile"]:
                bmesh.ops.subdivide_edges(bm,edges=list(bm.edges),cuts=2,use_grid_fill=True)
                for v in bm.verts:
                    x,y,z = v.co
                    if name in ["burned_debris_pile","splintered_boards"]:
                        v.co.z += .004*sin(x*91+z*14)
                    else:
                        v.co.y += (.002 if textile else .004)*sin(x*54+z*23)*cos(z*71)
                bm.normal_update()
            else:
                size = max(np.ptp(pts,axis=0))
                # Roll metal edges without dragging adjacent rails into each other.
                edges = [e for e in bm.edges if e.is_manifold and e.calc_face_angle(0)>.81 and e.calc_length()>.012]
                if edges:
                    bmesh.ops.bevel(bm,geom=edges,offset=min(.0037,size*.0065),segments=1,
                                    affect="EDGES",clamp_overlap=True)
            bm.verts.index_update()
            part(m,[v.co.copy() for v in bm.verts],[[v.index for v in f.verts] for f in bm.faces])
            bm.free()


def refit(name):
    group(name)
    if name=="discarded_disposable_glove":
        # Slack examination glove lying on a deck. Thumb folds across the
        # palm, fingers curl to different lengths. The cuff stays hollow.
        palm = []
        for j,(x,h,w) in enumerate([(-.101,.008,.037),(-.071,.006,.033),(-.036,.003,.042),
                                    (.007,.007,.046),(.044,.004,.039)]):
            row = []
            for k in range(24):
                a = k*tau/24
                row.append(V((x+.003*sin(3*a+j),.011+h*cos(a)+.002*sin(4*a+j),w*sin(a))))
            palm.append(row)
        bridge("navy",palm,False)
        sweep("navy",palm[0],.0021,7,True)
        part("navy",palm[-1],[list(range(24))])
        for j,(length,shift) in enumerate([(.061,-.015),(.079,-.005),(.071,.007),(.052,.023)]):
            z = -.031+j*.021
            p = V((.032,.011,z))
            path = [p,p+V((length*.43,-.002,shift*.15)),p+V((length*.8,.002,shift*.6)),p+V((length,0,shift))]
            sweep("navy",path,.0096-j*.0004,10)
            box("navy",path[-1],(.014,.015,.016),.007,ry(-shift*4))
        sweep("navy",[(-.021,.009,.027),(-.008,.012,.054),(.014,.012,.069),(.039,.01,.066)],.011)
        return
    if name=="sharps_container":
        box("ochre",(0,.106,0),(.182,.202,.132),.017)
        box("signal",(0,.206,0),(.191,.032,.142),.008)
        box("redpaint",(0,.19,0),(.19,.012,.141),.004)
        for s in SIDES:
            box("signal",(s*.074,.228,0),(.025,.027,.106),.007)
            box("signal",(0,.228,s*.043),(.149,.026,.018),.004)
        box("rubber",(0,.223,0),(.125,.005,.069),.002)
        box("signal",(0,.245,-.025),(.149,.012,.048),.004,rx(.16))
        box("signal",(0,.251,-.011),(.083,.019,.009),.002)
        badge(27,(0,.122,.067),.136,.077)
        return
    if name=="wheel_chocks":
        for s in SIDES:
            section("ochre",[(-.123,0),(.123,0),(.094,.161),(.044,.161),(-.123,.018)],(s*.216,0,0),.183,ry(pi/2))
            for i in range(4):
                box("iron",(s*.216,.147-.031*i,-.028+.036*i),(.154,.015,.018),.002,rx(.709))
        bend("rubber",[(-.214,.062,.041),(-.083,.033,.193),(.109,.031,.179),(.213,.061,.043)],.011)
        return
    source(name)
    if name=="air_hose_reel":
        for i in range(6):
            ring("ochre",(-.094+i*.035,.275,0),X,.146,.015)
        rod("brass",(.149,.277,0),(.204,.277,0),.037,8)
    elif name=="belt_pulley_assembly":
        for x in [-.169,.19]:
            rod("bolt",(x,.257,.076),(x,.257,.145),.052)
            rod("iron",(x,.257,.141),(x,.257,.157),.029,6)
    elif name=="broken_produce_crate":
        for s in SIDES:
            for y in [.071,.151,.228]:
                rod("iron",(s*.244,y,.188),(s*.244,y,.204),.005)
    elif name=="cable_spool_unwound":
        for i in range(8):
            a = ry(i*pi/4)@Z*.185
            rod("iron",a+Y*.396,a+Y*.425,.018)
        for i in range(6):
            ring("rubber",Y*(.202+.027*i),Y,.153,.014)
    elif name=="camp_table":
        box("iron",(0,.652,0),(1.142,.044,.083))
        for s in SIDES:
            rod("bolt",(.438*s,.344,0),(.504*s,.344,0),.029)
    elif name=="collapsed_plastic_bin":
        badge(26,(-.126,.108,.201),.102,.047)
    elif name=="damaged_drain_grate":
        for s in SIDES:
            for t in SIDES:
                a = V((s*.278,.025,t*.192))
                rod("bolt",a,a+Y*.04,.016,6)
    elif name=="engine_hoist":
        for j in range(11):
            ring("bolt",(0,1.93-.032*j,.868),X if j%2 else Z,.02,.005,12)
        lathe("iron",(0,.97,-.239),(0,.94,.34),[(0,.058),(.21,.058),(.223,.039)])
    elif name=="exam_lamp":
        for y in [.131,.964]:
            rod("iron",(0,y,0),(0,y+.04,0),.033)
        rod("bolt",(0,1.577,.424),(0,1.613,.424),.042)
    elif name=="field_wash_station":
        bend("turned",[(.114,.856,-.122),(.114,1.061,-.122),(.044,1.06,.073),(.044,1.026,.073)],.012)
        bend("rubber",[(0,.83,.014),(0,.56,.014),(.128,.527,.014),(.113,.319,-.078)],.024,.097)
        rod("iron",(0,.793,.018),(0,.821,.018),.039)
    elif name=="floor_jack":
        rod("rubber",(0,.188,-.243),(0,.24,-.243),.062)
        rod("bolt",(-.164,.109,.183),(.164,.109,.183),.031)
    elif name=="folded_camp_chair":
        for s in SIDES:
            rod("bolt",(s*.216,.427,-.042),(s*.216,.427,.066),.023)
    elif name=="garden_trellis":
        for s in SIDES:
            for y in [.268,.637,1.057,1.478,1.686]:
                rod("iron",(s*.598,y,.02),(s*.598,y,.046),.011)
    elif name=="industrial_workbench":
        box("iron",(-.226,1.336,-.251),(.773,.048,.053))
        for i in range(8):
            p = V((-.549+.078*i,1.34,-.234))
            rod("bolt",p,p-Y*(.089+i*.012),.016+.001*i)
        badge(30,(.47,1.696,-.26),.352,.139)
    elif name=="jack_stands":
        for x in [-.192,.192]:
            rod("bolt",(x,.221,-.052),(x,.221,.056),.023)
    elif name=="lockout_station":
        for i in range(5):
            ring("bolt",(-.21+.105*i,.272,.053),Z,.018,.003,16)
    elif name=="medical_cart":
        badge(13,(.199,.794,.267),.21,.078)
        for h in [.296,.477,.656]:
            pull(0,h,.242,.32)
    elif name=="paper_towel_dispenser":
        box("linen",(0,.004,.077),(.201,.144,.006),0,rx(.124))
    elif name=="pipette_stand":
        ring("bolt",Y*.054,Y,.071,.005)
    elif name=="seed_packet_display":
        badge(20,(0,1.547,.197),.327,.113)
        for i in range(4):
            for j in range(3):
                badge(21+(i+j)%3,((j-1)*.109,.641+i*.223,.201),.079,.104)
    elif name=="seedling_tray":
        for i in range(6):
            for j in range(3):
                p = V((-.211+i*.084,.037,-.093+j*.094))
                rod("leaf",p,p+Y*.061,.002,6)
                for s in SIDES:
                    box("leaf",p+Y*.067+s*X*.012,(.032,.004,.014),.001,rz(.55*s))
    elif name in ["specimen_bag_tray","wristband_tray"]:
        for j in range(3):
            p = V((-.109+.096*j,.041 if name=="wristband_tray" else .071,0))
            box("linen",p,(.056,.012,.151))
            badge(14,p+.007*Y,.049,.069,rx(-pi/2))
    elif name=="spill_pallet":
        rod("iron",(0,.124,.621),(0,.124,.685),.054,8)
    elif name=="stepladder":
        for s in SIDES:
            rod("iron",(s*.185,1.394,0),(s*.263,1.394,0),.029)
    elif name=="tackle_box":
        box("bolt",(0,.159,.161),(.074,.069,.018))
        box("iron",(0,.159,.175),(.048,.049,.016))
    elif name=="wheelbarrow":
        rod("bolt",(-.129,.14,.564),(.129,.14,.564),.026)
        for s in SIDES:
            rod("rubber",(s*.277,.528,-.596),(s*.306,.573,-.769),.032)
    elif name=="work_light_tripod":
        for s in SIDES:
            for j in range(6):
                box("iron",(s*.261-.111+.044*j,1.682,.087),(.006,.143,.007),0)
    elif name in ["torn_shipping_envelope","used_bandage_wrapper","papers_caught_against_obstacles"]:
        y = .021 if name=="used_bandage_wrapper" else .036
        w = {"torn_shipping_envelope":.135,"used_bandage_wrapper":.076,"papers_caught_against_obstacles":.236}[name]
        box("linen",(0,y,0),(w,.003,w*.62),0,ry(.181))
        badge(14 if name=="used_bandage_wrapper" else 25,(0,y+.002,0),w,w*.62,ry(.181)@rx(-pi/2))


def build():
    for name in REWORK:
        refit(name)
