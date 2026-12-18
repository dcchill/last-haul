"""Street furniture, access and roadside work sites, in building / stop space.

Candidate solids must fit between the facade and the road shoulder. Export
the same accepted rectangles for Godot physics and the navigation bake.
"""
from functools import lru_cache
import shapely as shp

from layout import design, footprint, rect, offset, STOPS


@lru_cache(None)
def exclusions():
    units, roads, _, _ = design()
    return shp.union_all([footprint(b).buffer(.14) for b in units] +
                         [p.buffer(w/2+.38) for p,w,_ in roads])


def approach(unit, room, index):
    site, role, x, z, w, d, h, angle, _ = unit
    home = role in ('Home','Trailer','Cottage','Duplex')
    flight = role in ('Maintenance','Hangar','Control tower')
    workshop = room['style'] in ('motor','plant','power','depot','work','armory')
    span = min(w*.64,1.55 if home else 29 if flight else 8 if h>=8 else 3.6)
    plots = []
    def add(key, a, b, width, depth):
        p = rect(*offset(x,z,a,b+d/2,angle),width,depth,angle)
        if exclusions().intersects(p):
            return
        if any(abs(xx-a)<(ww+width)/2+.17 and abs(zz-b)<(dd+depth)/2+.17
               for _,xx,zz,ww,dd in plots):
            return
        plots.append([key,round(a,3),round(b,3),round(width,3),depth])

    # Stop the approach at the shoulder. The flush apron has no curb
    # across a loading door, an ambulance exit or the through route.
    length = 2
    for n in range(3, 26 if role in ('Cottage','Home') else 11):
        if exclusions().intersects(rect(*offset(x,z,0,d/2+n,angle),2,.1,angle)):
            break
        length = n
    if not flight:
        if home:
            add('garden',-w*.28,2.99,w*.35,2.26)
            add('garden',w*.29,3.28,w*.33,2.75)
            if w>=15:
                add('fence',-w*.28,6.3,w*.39,.15)
                if index%3:
                    add('fence',w*.28,6.3,w*.37,.15)
                add('bench',3.32,.82,1.84,.68)
                if index%2:
                    add('meter',-w*.43,.61,1.33,.75)
        else:
            if role=='Headquarters':
                for s in (-1,1):
                    add('garden',s*17,4.2,12.7,2.28)
                    add('bench',s*14,1.86,1.84,.67)
            elif role=='Intake':
                for s in (-1,1):
                    add('garden',s*18,5.4,9.0,2.65)
                    add('lamp',s*14,8.5,.39,.39)
            elif not workshop and w>=18:
                add('garden',w*.33,3.37,w*.26,1.56)
                add('bench',w*.31,1,1.84,.68)
                if site in (1,2,7,13,11):
                    add('lamp',-w*.42,3.51,.39,.39)
            if role!='Screening tent' and w>=16:
                add('meter',-w*.42,.64,1.33,.76)
            if workshop and w>=19:
                add('pallet',w*.37,1.48,2.3,2.13)
                add('pallet',w*.37-2.55,1.48,2.3,2.13)
            if w-span>6 and role!='Headquarters':
                for s in (-1,1):
                    add('guard',s*(span/2+1.54),2.38,.29,.29)
    return dict(length=length, plots=plots)


def stop_scene(index):
    name = STOPS[index][0]
    # Keep the south approach and both sides of the case free. The old
    # stopping point and the gear against the bumper are unchanged.
    if name in ('Aid convoy','Medevac halt','Crash cart','Convoy tail'):
        if name=='Convoy tail':
            # The original stranded vehicle is on the shoulder. Put the
            # control station further up the bank, clear of the through lane.
            return ['relief',-3.12,7.04,2.21,1.53]
        trucks = [['ambulance',-1.17,-5.49,5.58,3.56,90]]
        return ['relief',-1.97,-1.76,2.21,1.53,*trucks]
    if name in ('Line crew','Array service','Pump bypass','Flood gauge','Radio van','Signal team'):
        return ['feeder',-1.32,-1.88,1.37,.77]
    if name in ('Forward observer','Dust sampler','Survey cairn','West roadblock'):
        return ['survey',-1.82,-1.85,1.72,.83]
    return ['salvage',-1.93,-1.71,1.88,1.05]
