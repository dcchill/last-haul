"""Reproduce the River Bend property, highway and terrain review cameras."""
import csv
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'tools/architecture'))
from cameras import frames, LAND

SITES = """150_front 150_entry 150_rear 150_lounge 150_pass 150_stock 150_service 151_oblique 151_lounge 151_floor 155_front 162_oblique 162_lounge 162_kitchen 163_oblique 163_kitchen 163_lounge 163_bed 164_front 164_lounge 164_bed 164_kitchen 103_front 108_oblique 110_front 134_oblique 134_lounge 139_front 139_floor 161_front 214_lot 180_lot""".split()
CARS = {'car_green','car_red','car_white','car_rust','pickup_truck','delivery_van'}


def bearing(x, z, yaw, dx, dz):
    r = math.radians(yaw)
    return x+dx*math.cos(r)+dz*math.sin(r), z-dx*math.sin(r)+dz*math.cos(r)


def inside(x, z, polygon):
    crossings = 0
    for (a,b),(c,d) in zip(polygon,polygon[1:]+polygon[:1]):
        if (b>z)!=(d>z) and x<a+(c-a)*(z-b)/(d-b):
            crossings += 1
    return crossings%2


def sectors(polygon):
    # Select the closest eight-metre grid position inside the cordon in
    # every historical 256 m tile. Even narrow boundary strips stay in.
    with (ROOT/'Documentation/Environment/Badlands/coverage.csv').open() as file:
        for i,row in enumerate(csv.DictReader(file)):
            x,z = int(row['west_m']),int(row['north_m'])
            options = sorted(((dx,dz) for dx in range(0,256,8) for dz in range(0,256,8)),
                             key=lambda v:(v[0]-128)**2+(v[1]-128)**2)
            dx,dz = next(v for v in options if inside(x+v[0],z+v[1],polygon))
            x,z = x+dx,z+dz
            yield f'sector_{i:03}', [x,z,1.65,0,-500,-.105]


def routes(plan):
    for i,road in enumerate(plan['roads'].values()):
        pts = road['centreline_xyz']
        mid = len(pts)//2
        x,y,z = pts[mid]
        a,b,c = pts[min(len(pts)-1,mid+11)]
        yield f'road_{i:02}', [x,y+1.69,z,a,b+.95,c]
    for i,yard in enumerate(plan['yards']):
        x,y,z = yard['anchor']
        a,c = bearing(x,z,yard['yaw'],7.43,16.38)
        yield f'yard_{i:02}', [a,y+1.66,c,x,y+1.04,z]
    for i,(_,x,y,z) in enumerate(plan['stops']):
        yield f'stop_{i:02}', [x-4.24,y+1.66,z+5.48,x,y+.92,z]
    for i,(kind,x,y,z,yaw) in enumerate(plan['frontages']['props']):
        if kind in CARS:
            a,c = bearing(x,z,yaw,2.36,4.45)
            yield f'park_{i:03}',[a,y+1.56,c,x,y+.74,z]
    yield from sectors(plan['edge'])


def write(folder, stations):
    folder.mkdir(parents=True, exist_ok=True)
    (folder/'cameras.json').write_text(json.dumps(stations,indent=1)+'\n')
    print(folder,len(stations))


if __name__ == '__main__':
    dest = Path(sys.argv[1])
    plan = json.loads(LAND.read_text())
    blocks = frames(True)
    write(dest/'sites_after',{key:blocks[key] for key in SITES})
    write(dest/'properties',blocks)
    write(dest/'district',dict(routes(plan)))
