"""Mercy Springs bus driver's house. Plan dimensions are in metres, +Z south."""
from html import escape
import json
import numpy as np
import shapely as shp
from scipy import ndimage as ndi

from redrock import REPORT
from rooms import envelope

# Axis along wall, fixed coordinate, low and high limits, thickness.
# Each opening has a centre, rough width, sill height, head and use.
WALLS = [
    ('x',0,0,14.6,.26,[(6.12,1.14,0,2.13,'yard'),(9.55,1.42,1.05,2.18,'slider')]),
    ('x',9.2,0,8.3,.26,[(2.58,3.28,.68,2.26,'picture'),(6.64,1.24,0,2.19,'entry')]),
    ('x',10,8.3,14.6,.26,[(9.64,1.17,1.72,2.25,'frost'),(12.87,1.82,.98,2.21,'slider')]),
    ('z',0,-.13,9.33,.26,[(2.52,1.8,1.09,2.22,'slider'),(5.08,1.28,1.35,2.18,'slider')]),
    ('z',14.6,-.13,10.13,.26,[(2.26,1.52,1.04,2.18,'slider'),(6.73,1.13,1.23,2.18,'slider')]),
    ('z',8.3,9.07,10.13,.26,[]),
    ('z',5.13,.13,3.03,.14,[(1.83,1.12,0,2.13,'laundry')]),
    ('x',3.10,5.06,8.23,.14,[]),
    ('z',8.3,.13,9.07,.14,[(4.80,1.34,0,2.18,'hall')]),
    ('x',4.04,8.37,14.47,.14,[(10.43,1.12,0,2.13,'driver')]),
    ('x',5.56,8.37,14.47,.14,[(9.54,1.04,0,2.13,'bath'),(11.93,1.09,0,2.13,'child')]),
    ('z',11.06,5.63,9.87,.14,[]),
]
# Private bathroom has a deep linen press rather than an exterior closet.
ROOMS = [
    ('Eat-in kitchen',.13,.13,5.06,4.13,'work'),
    ('Wash + repair',5.2,.13,8.23,3.03,'work'),
    ('Living',.13,4.13,5.06,9.07,'public'),
    ('Entry + drop zone',5.06,3.17,8.23,9.07,'public'),
    ('Driver',8.37,.13,14.47,3.97,'private'),
    ('Hall',8.37,4.11,14.47,5.49,'private'),
    ('Bath + linen',8.37,5.63,10.99,9.87,'work'),
    ('Child',11.13,5.63,14.47,9.87,'private'),
]
FURNITURE = [
    ('fridge',.66,.58,0),('kitchen_counter',2.42,.55,0),('stove',4.18,.55,0),
    ('pantry_cabinet',.48,3.76,90),('dining_table',3.98,3.54,90),
    ('washer',7.73,.67,-90),('laundry_basket',7.80,1.40,-90),
    ('workbench',7.01,2.58,180),
    ('tv_stand',.43,6.83,90),('sofa',4.10,6.91,-90),
    ('coffee_table',2.80,6.93,-90),('armchair',1.62,8.36,164),
    ('bookshelf',5.35,8.79,180),('bench',7.81,7.65,-90),
    ('bed_double',12.30,1.32,0),('nightstand',11.12,.48,0),
    ('nightstand',13.50,.48,0),('suitcase',13.63,1.69,-90),
    ('wardrobe',8.79,2.84,90),('dresser',12.63,3.60,180),
    ('bathroom_cabinet',8.75,6.60,90),('toilet',8.83,7.86,90),
    ('bathtub',9.34,9.36,90),('pantry_cabinet',10.63,6.57,-90),
    ('bed_single',13.74,8.51,180),('nightstand',12.82,9.53,180),
    ('desk',11.57,8.51,90),('chair',12.35,8.51,-90),
    ('wardrobe',13.65,6.06,0),('duffel_bag',11.71,7.20,0),
]
PATHS = [
    [(6.64,10.35),(6.64,4.80),(13.95,4.80)],
    [(6.64,4.80),(6.64,3.89),(5.39,3.89)],
    [(6.64,5.12),(3.32,5.12),(1.54,5.22),(1.54,2.12),(3.55,1.83),(6.12,1.83),(6.12,-.56)],
    [(10.43,4.8),(10.43,2.88),(10.05,1.52)],
    [(9.54,4.8),(9.54,7.93)],
    [(11.93,4.8),(11.93,5.98),(12.56,6.37),(12.68,6.77),(12.68,7.39)],
    [(6.64,6.08),(5.42,6.08),(5.42,7.86)],
]
TARGETS=[(2.6,5.38),(4.85,2.10),(7.01,1.52),(10.18,1.8),(13.79,2.87),
         (9.62,7.58),(12.62,7.27),(13.9,4.8),(6.12,-.41),(1.29,6.59)]


def segments():
    for axis,at,a,b,t,openings in WALLS:
        for u,w,low,high,kind in openings:
            assert u-w/2>=a and u+w/2<b
            yield axis,at,a,u-w/2,t,0,2.68,'wall'
            if low:
                yield axis,at,u-w/2,u+w/2,t,0,low,'sill'
            yield axis,at,u-w/2,u+w/2,t,high,2.68,'lintel'
            a=u+w/2
        yield axis,at,a,b,t,0,2.68,'wall'


def validate():
    fixed=[]
    for axis,at,a,b,t,low,high,kind in segments():
        if low>1.9:
            continue
        fixed.append(shp.box(a,at-t/2,b,at+t/2) if axis=='x' else shp.box(at-t/2,a,at+t/2,b))
    furniture=[]
    for key,x,z,yaw in FURNITURE:
        (width,depth,_),(dx,dz)=envelope(key)
        a=np.radians(yaw)
        corners=[]
        for u,v in [(-1,-1),(1,-1),(1,1),(-1,1)]:
            u,v=u*width/2+dx,v*depth/2+dz
            corners.append([round(x+u*np.cos(a)+v*np.sin(a),4),round(z+v*np.cos(a)-u*np.sin(a),4)])
        block=shp.Polygon(corners)
        for i,obstacle in enumerate(fixed+furniture):
            assert block.disjoint(obstacle),(key,i,obstacle)
        furniture.append(block)
    shelf=shp.box(6.1,3.182,7.94,3.452)
    fixed.append(shelf)
    obstacles=shp.union_all(fixed+furniture)
    paths=[shp.LineString(p) for p in PATHS]
    for i,p in enumerate(paths):
        assert p.distance(obstacles)>.34,(i,p.distance(obstacles))
    z,x=np.mgrid[-1:11:.04,-1:16:.04]
    clear=~shp.contains_xy(obstacles.buffer(.34),x,z)
    labels,_=ndi.label(clear)
    def cell(x,z):
        return labels[round((z+1)/.04),round((x+1)/.04)]
    assert cell(6.64,9.1)
    for p in TARGETS:
        assert cell(*p)==cell(6.64,9.1),p
    print('Walkable stations',len(TARGETS),'minimum centreline margin',min(p.distance(obstacles) for p in paths))
    data=dict(name="Driver cottage",site=1,anchor=[741,1395],floor_y=21.21,walls=WALLS,parts=list(segments()),
              rooms=ROOMS,shelf_bounds=shelf.bounds,furniture=FURNITURE,paths=PATHS,targets=TARGETS,
              footprints=[list(b.exterior.coords)[:4] for b in furniture])
    return data,fixed,furniture


def draw(fixed,items):
    from PIL import Image, ImageDraw, ImageFont
    sheet = Image.new("RGB",(2030,1360),"#efebdc")
    d=ImageDraw.Draw(sheet,"RGBA")
    dark="#1b3135"
    def xy(x,z):
        return round(100+96*x),round(221+96*z)
    def text(p,words,pt=19,color=dark,anchor="la"):
        try:
            font=ImageFont.truetype("segoeui.ttf",pt)
        except OSError:
            font=ImageFont.load_default(pt)
        d.text(p,words,fill=color,font=font,anchor=anchor)
    def draw_poly(p,fill,line=None):
        d.polygon([xy(x,z) for x,z in p.exterior.coords],fill,line,width=2)
    text((56,30),"MERCY SPRINGS    /    DRIVER'S COTTAGE",39)
    text((57,93),"North up     +     finished floor 0.00 m     +     ceiling 2.68 m     +     site 02     +     single level",22)
    text((1574,52),"FITTINGS    /    KEY",26)
    for title,x,z,x1,z1,zone in ROOMS:
        draw_poly(shp.box(x,z,x1,z1),{"work":"#d6dfd6","public":"#e7d8bc","private":"#eed1bc"}[zone])
    for p in fixed:
        draw_poly(p,dark)
    for axis,at,a,b,t,openings in WALLS:
        for q,w,sill,top,kind in openings:
            if sill:
                def opening(u,v):
                    return xy(u,v) if axis=="x" else xy(v,u)
                d.line([opening(q-w/2,at),opening(q+w/2,at)],"#4fbad0",9)
    for i,(row,p) in enumerate(zip(FURNITURE,items)):
        color="#bd582c" if row[0]=="suitcase" else "#9c8167"
        draw_poly(p,color,dark)
        text(xy(p.centroid.x,p.centroid.y),str(i+1),16,"white","mm")
        text((1574,179+36*i),f"{i+1:02d}   "+row[0].replace("_"," "),20,color if row[0]=="suitcase" else dark)
    for a in PATHS:
        d.line([xy(*p) for p in a],(14,123,117,110),width=18,joint="curve")
    for room,p in zip(ROOMS,[(2.45,2.58),(6.8,1.18),(2.55,5.68),(6.75,5.64),
                               (10.6,3.38),(12.52,4.8),(9.67,7.27),(13.37,7.03)]):
        name,x,z,x1,z1,zone=room
        i,j=xy(*p)
        text((i,j-13),name,17,dark,"mm")
        text((i,j+10),f"{x1-x:.2f} x {z1-z:.2f} m",15,dark,"mm")
    text(xy(6.64,10.69),"COVERED ENTRY",20,dark,"mm")
    text(xy(6.12,-.76),"YARD",18,dark,"mm")
    text((57,1290),"Brown = furniture     /     teal = circulation     /     blue = glazing     /     rust = driver's case",22)
    for i in range(3):
        d.line([(1580+96*i,1266),(1676+96*i,1266)],dark if i%2==0 else "#9c8167",13)
    text((1580,1290),"0               1               2               3 m",19)
    sheet.save(REPORT/"cottage.png")


if __name__=="__main__":
    plan,fixed,items=validate()
    draw(fixed,items)
    (REPORT/'cottage.json').write_text(json.dumps(plan,indent=2)+'\n')
