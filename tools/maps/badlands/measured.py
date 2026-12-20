"""Measured ground floor drawings for River Bend. Only authored walls and
furniture are compiled here. The room list describes occupation and access.
"""
from dataclasses import dataclass
import json

import numpy as np
from PIL import Image, ImageDraw, ImageFont
import shapely as shp

from redrock import REPORT
from rooms import envelope


@dataclass
class Drawing:
    name: str
    key: str
    district: int
    anchor: tuple
    floor: float
    yaw: float
    ceiling: float

    def __post_init__(self):
        self.rooms=[]
        self.walls=[]
        self.furniture=[]
        self.paths=[]
        self.bounds=[]
        self.points={}

    def wall(self,axis,pos,start,end,side=0,gaps=(),t=None):
        # The sign is the exterior facing direction. Internal walls use 0.
        assert axis in ["x","z"] and start<end and side in (-1,0,1)
        thickness=t or (.32 if side else .16)
        openings=sorted(gaps)
        self.walls.append((axis,pos,start,end,thickness,side,openings))

    def room(self,name,function,limits,access):
        self.rooms.append((name,function,*limits,access))

    def place(self,key,x,z,yaw=0,*,size=None):
        self.furniture.append((key,x,z,yaw))
        (w,d,_),(dx,dz)=([*size,0],(0,0)) if size else envelope(key)
        angle=np.radians(yaw)
        c,s=np.cos(angle),np.sin(angle)
        local=np.array([[-w,-d],[-w,d],[w,d],[w,-d]])*.5+[dx,dz]
        self.bounds.append(shp.Polygon(np.round(local@[[c,-s],[s,c]]+[x,z],4)))

    def path(self,*points):
        self.paths.append(points)

    def parts(self):
        for axis,at,a,b,t,side,openings in self.walls:
            for u,w,low,high,kind in openings:
                assert a<u-w/2<u+w/2<b and 0<=low<high<self.ceiling,(kind,u,at,a,b)
                yield axis,at,a,u-w/2,t,0,self.ceiling,side
                if low:
                    yield axis,at,u-w/2,u+w/2,t,0,low,side
                yield axis,at,u-w/2,u+w/2,t,high,self.ceiling,side
                a=u+w/2
            yield axis,at,a,b,t,0,self.ceiling,side

    def save(self,filename):
        fixed=[]
        for axis,p,a,b,t,lo,hi,side in self.parts():
            if lo<1.93:
                fixed.append(shp.box(a,p-t/2,b,p+t/2) if axis=="x" else shp.box(p-t/2,a,p+t/2,b))
        obstacles=fixed.copy()
        errors=[]
        for i,b in enumerate(self.bounds):
            for j,c in enumerate(obstacles):
                if not b.disjoint(c):
                    errors.append((self.furniture[i],self.furniture[j-len(fixed)] if j>=len(fixed) else c.bounds))
            obstacles.append(b)
        lines=[shp.LineString(a) for a in self.paths]
        connected=shp.union_all([l.buffer(.025) for l in lines])
        if connected.geom_type!="Polygon":
            errors.append(("disconnected",len(shp.get_parts(connected))))
        margin=10.
        for i,l in enumerate(lines):
            for j,c in enumerate(obstacles):
                d=l.distance(c)
                margin=min(margin,d)
                if d<.355:
                    errors.append(("route",i,self.furniture[j-len(fixed)] if j>=len(fixed) else c.bounds,round(d,2)))
        for name,_,x,z,u,v,access in self.rooms:
            assert any(line.intersects(shp.box(x+.35,z+.35,u-.35,v-.35)) for line in lines),name
        if errors:
            for e in errors[:25]:
                print("Conflict",e)
            raise ValueError(len(errors))
        print(self.name,"rooms",len(self.rooms),"objects",len(self.furniture),"margin",round(margin,3))
        result=dict(name=self.name,id=self.key,site=self.district,anchor=self.anchor,floor_y=self.floor,
                    yaw=self.yaw,ceiling=self.ceiling,rooms=self.rooms,walls=self.walls,parts=list(self.parts()),
                    furniture=self.furniture,paths=self.paths,points=self.points,
                    footprints=[list(p.exterior.coords)[:4] for p in self.bounds])
        (REPORT/(filename+".json")).write_text(json.dumps(result,indent=1)+"\n",encoding="utf8",newline="\n")
        self.draw(filename,fixed)

    def draw(self,key,fixed):
        sheet=Image.new("RGB",(2260,1390),"#f3eddb")
        d=ImageDraw.Draw(sheet,"RGBA")
        ink="#132932"
        (x0,z0,x1,z1)=shp.total_bounds(fixed)
        scale=min(1500/(x1-x0+2),1000/(z1-z0+2))
        def label(x,y,title,pt=22,color=ink,anchor="mm"):
            try:
                font=ImageFont.truetype("segoeui.ttf",pt)
            except OSError:
                font=ImageFont.load_default(pt)
            d.text((x,y),title,fill=color,font=font,anchor=anchor)
        def xy(x,z):
            return round(820+scale*(x-.5*(x1+x0))),round(704+scale*(z-.5*(z1+z0)))
        def poly(p,color,line=None):
            d.polygon([xy(x,z) for x,z in p.exterior.coords],color,line,width=2)
        label(55,44,self.name.upper(),39,ink,"la")
        label(55,111,"%g x %g m envelope     /     ceiling %.2f m     /     floor %+.2f m     /     +Z down     /     yaw %g degrees"%(x1-x0,z1-z0,self.ceiling,self.floor,self.yaw),23,ink,"la")
        palette={"public":"#dfd5ab","staff":"#d5dfd2","controlled":"#e7cab4","utility":"#c9d3d9","private":"#e2c1aa"}
        for name,why,x,z,u,v,access in self.rooms:
            poly(shp.box(x,z,u,v),palette[access])
        for p in fixed:
            poly(p,ink)
        for axis,p,a,b,t,side,gaps in self.walls:
            for q,w,sill,head,kind in gaps:
                if sill:
                    def pos(g):
                        return xy(g,p) if axis=="x" else xy(p,g)
                    d.line([pos(q-w/2),pos(q+w/2)],"#54949e",7)
        index={}
        for i,(row,p) in enumerate(zip(self.furniture,self.bounds)):
            name=row[0]
            index.setdefault(name,[]).append(i+1)
            poly(p,"#b5502b" if name in ["crate","crate_mil","suitcase"] else "#796451",ink)
            label(*xy(p.centroid.x,p.centroid.y),str(i+1),14,"white")
        for path in self.paths:
            d.line([xy(*p) for p in path],"#157c76",5)
        for i,(name,why,x,z,u,v,access) in enumerate(self.rooms):
            cx,cz=xy((x+u)/2,(z+v)/2)
            d.ellipse((cx-16,cz-16,cx+16,cz+16),fill="#174451")
            label(cx,cz,chr(65+i),20,"white")
            label(1630,81+35*i,chr(65+i)+"    "+name,22,ink,"la")
            label(2192,81+35*i,"%.2f x %.2f"%(u-x,v-z),20,ink,"ra")
        y=139+35*len(self.rooms)
        label(1630,y-9,"EQUIPMENT   /   KEY",22,"#89482a","la")
        for j,(name,ids) in enumerate(index.items()):
            label(1630,y+32+28*j,name.replace("_"," ").title(),18,ink,"la")
            label(2192,y+32+28*j," ".join(map(str,ids)),18,ink,"ra")
        for i,(word,color) in enumerate(palette.items()):
            u=52+222*i
            d.rectangle((u,1292,u+36,1320),color)
            label(u+52,1290,word.title(),21,ink,"la")
        label(1182,1290,"Teal     /     walk route",21,"#157c76","la")
        sheet.save(REPORT/(key+".png"))


def door(x,name,w=1.19,h=2.22):
    return (x,w,0,h,name)


def window(x,w=1.74,sill=.98,head=2.76,kind="light"):
    return (x,w,sill,head,kind)
