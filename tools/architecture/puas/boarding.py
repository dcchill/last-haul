"""The Linden. Closed side-hall boarding house, roof-lit stair and linen court."""
from .city_plan import Storey, surveyed, validate, world
from .plan import require


def level(p, key, height):
    storey = Storey(p,key,height)
    hall = key+"_hall"
    # Make the front and rear room pairs independently lockable from
    # the common stair. Keep the service rooms around the same wet stack.
    ground = key=="street"
    front,core,rear = (("parlor","reception","laundry") if ground else
                       (key+"_front",key+"_linen",key+"_rear"))
    storey.room(hall,"passage",[-3.18,-22.4,-1.37,-.30],False)
    storey.room(front,"parlor" if ground else "bedroom",[-1.21,-6.29,3.18,-.30],False)
    storey.room(core,"desk_and_stair" if ground else "linen_and_stair",[-1.21,-15.28,3.18,-6.45],False)
    storey.room(rear,"laundry" if ground else "bedroom",[-1.21,-22.4,3.18,-15.44],False)
    storey.wall("spine","west",-1.37,-11.35,22.1,.16)
    for name,z in (("front_cross",-6.29),("back_cross",-15.28)):
        storey.wall(name,"front",.985,z,4.39,.16)
    for room,z in ((front,-5.314),(core,-7.453),(rear,-16.546)):
        door = room!=core
        storey.cut(room+"_entry","spine",room,z,0,1.04,2.148,
                   "door" if door else "passage","sealed" if door else "open",hall)
    for face,room in (("front",front),("rear",rear)):
        name = key+"_"+face
        rearward = face=="rear"
        if rearward or ground:
            storey.cut(name+"_lobby",face,hall,-2.274,0,1.19 if rearward else 1.287,
                       2.292 if rearward else 2.711,"door","sealed")
        else:
            storey.cut(name+"_landing",face,hall,-2.274,1.073,.939,1.514)
        if key=="upper" and not rearward:
            storey.cut("balcony",face,room,.028,0,1.189,2.598,"door","sealed")
        else:
            storey.cut(name+"_left",face,room,.028,.737,1.218,2.053 if ground else 1.847)
        storey.cut(name+"_right",face,room,2.108,.737,1.218,2.053 if ground else 1.847)


def program():
    p = surveyed("main_1789","way/207703632",5,6.96,22.70,7.78,.084,.13)
    require(p["survey_sha256"]=="2a401309908b107e3868350927f1b400c95a0be3ce2c4bb15299863f8832905b",
            "The Linden survey changed, recheck the stoop, party walls and linen court")
    p.update(title="The Linden", seed=178931, archetype="boarding_house/1",access="inaccessible",
        history="Railway lodgings with a private parlor. The proprietor surrendered the laundry lease "
                "and locked the entrance before the last evacuation.",
        construction="Lime render over bearing brick, timber floors, cast lintel hoods and side hall",
        roof="Stepped copings, paired flue pots, standing seam dormer light over the guest stair",
        party={"west":"way/207703625","east":"way/207703627"},
        stairs=[dict(id="guest",floors=["street","upper","attic"],state="sealed",
                     rect=[-.25,-13.834,2.921,-8.235])],
        skylight=dict(x=1.264,z=-11.03,width=2.117,depth=3.112),
        aprons=[], loot_table="", yard=dict(rect=[-3.48,-45.5,3.48,-22.70],
                                            grade=-.571, gate_grade=-.927))
    p["yard"]["ring"] = [world(p,x,z) for x,z in [(-3.48,-22.7),(3.48,-22.7),
                                                    (3.48,-45.5),(-3.48,-45.5)]]
    for key,height in (("street",3.857),("upper",3.452),("attic",3.306)):
        level(p,key,height)
    return validate(p)
