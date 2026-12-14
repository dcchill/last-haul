"""Original nonfunctional game exterior, drawn in a local illustration frame.
Run from the repository root with a staging directory outside the project.
"""
from pathlib import Path
import sys
import numpy as np

from exterior import Artwork, scene_nodes, write_glb

ROOT=Path(__file__).resolve().parents[3]
BASE=ROOT/'assets/weapons'
MATERIALS={
    'ink':('Recessed charcoal steel','metal',(.31,.33,.35),1.),
    'blue':('Blued steel','metal',(.79,.83,.89),.92),
    'edge':('Rubbed blued steel','metal',(1.,.99,.95),.73),
    'red':('Reddish lacquered hardwood','wood',(1.,.95,.89),.92),
    'brown':('Mottled brown Bakelite','resin',(.9,.81,.78),1.),
}
B='blue'
E='edge'
D='ink'
W='red'
R='brown'


def draw():
    a=Artwork()
    p=a.panel
    s=a.stroke

    # Broad, tapered strokes. A higher shoulder blends into the dark trim.
    s('ochre',W,[(6,-60,0,55,15),(9,-60,0,56,16.5),(18,-59,0,56,16.9),
        (51,-54,0,53,16.6),(125,-41,0,45,15.5),(152,-36,0,41,15.4),
        (169,-33,0,37,15.1),(184,-32,0,30.5,14),(200,-27,0,24,13),
        (217,-19,0,23,13.7),(235,-13.5,0,25,15.6),(248,-11,0,23,16.1)],
        curve=.59,steps=32,bevel=2.2,warp=lambda v:v.__setitem__((slice(0,6),slice(None),0),
        v[:6,:,0]+(v[:6,:,1]+60)*.083))
    s('hem',D,[(0,-60,0,55,15.5),(2,-60,0,55.9,16.1),(8,-60,0,56.4,16.9)],
      curve=.55,steps=32,bevel=.9,warp=lambda v:v.__setitem__((slice(None),slice(None),0),v[:,:,0]+(v[:,:,1]+60)*.083+4.63))
    s('hem',B,[(236,-12.6,0,25.4,15.95),(245,-11.4,0,24,16.55),(250,-10,0,23,16.1)],curve=.42,bevel=.85)
    for sign in (-1,1):
        p('hem',E,(240,-12,sign*16),(6,6,1.7),.5,1,16,2)
    # Long folded band and rolled upper contour.
    s('core',B,[(245,-8,0,24,16.3),(251,-5,0,26,16.25),(285,-3.5,0,25.8,16.2),
        (403,-3.5,0,25.8,16.2),(484,-4,0,26,16.2),(510,-4,0,26,16.55),(514,-3,0,22,16)],
        curve=.136,steps=28,bevel=1.45)
    p('core',D,(378,-27.9,0),(253,4,31.7),.85,.18,20)
    p('core',B,(376,17.8,0),(246,6.3,33.8),.85,.2,20)
    def crown(v):
        v[:,:,1]=np.where(v[:,:,1]<23,23+(v[:,:,1]-23)*.48,v[:,:,1])
    s('crest',B,[(248,22,0,10,14),(253,22,0,13,16.1),(263,22,0,18,16.45),
       (272,22,0,19.6,16.75),(287,22,0,19.6,16.7),(428,22,0,19.6,16.7),
       (448,22,0,18.6,16.45),(455,22,0,15.3,15.8)],
       curve=.79,steps=40,bevel=1.7,warp=crown)
    for x,r in [(265,18.9),(274,19.8),(444,19.35)]:
        s('crest',B,[(x,22,0,r,16.72),(x+2,22,0,r+.47,17.05),(x+3.4,22,0,r,16.75)],
            curve=.79,steps=24,bevel=.43,warp=crown)
    p('crest',D,(253,29,0),(12,12,15.4),1,.52,24)
    p('crest',E,(247.5,29,0),(4,8,11.5),1,.54,20)
    p('crest',B,(349,16.3,0),(198,3,34.2),.8,.25,16)
    # Inset graphic fields, broken highlights and small asymmetric relief.
    for sign in (-1,1):
        for length,height,depth,mat in [(76,21,16.36,E),(73,18,16.67,D),(68,14,16.92,B)]:
            p('core',mat,(449,-12,depth*sign),(length,height,.64),.23,.28,20,2,shade=.87)
        for x,y,r in [(260,6,4),(270,-17,3.8),(331,-13,3.2),(363,-12,3.6),
                      (384,-12,3.2),(493,-18,3.4),(496,7,3.2),(425,8,2.7)]:
            p('core',D,(x,y,sign*16.3),(r*2.54,r*2.54,1.2),.45,1.,16,2)
            p('core',B,(x,y,sign*17.03),(r*2,r*2,1.75),.73,1.,20,2)
        p('core',E,(310,10,sign*16.35),(2.7,2.7,.9),.29,1,12,2)
    s('core',B,[(292,1,17.3,9,.9),(309,2,17.6,8,1.2),(342,7,17.6,6.7,1.25),
                 (390,11,17.65,4.8,1.1),(403,11.3,17.7,4,1.3)],curve=.35,bevel=.72)
    p('core',B,(297,1,18.65),(17,17,3.8),1.25,1,24,2)
    p('core',D,(297,1,20.4),(9,9,.9),.34,1,16,2)
    p('core',E,(401,12,19.7),(10,5,4.7),1.,.33,16)
    p('core',D,(410,23,15),(83,13,3.1),1.,.28,20)
    p('glint',E,(455,25,18.8),(26,6.3,6.5),1.2,.45,20)
    p('glint',B,(465,25,19.1),(9,9,5.9),1.,.73,16,1)
    # Deep russet lower accent and dark return curve.
    s('resin',R,[(-29,302,0,13.6,22),(-34,301,0,14.7,21),(-47,296,0,13.5,17.8),
        (-67,287,0,13.4,17),(-99,275,0,13.6,17.7),(-121,269,0,14.2,18.3),
        (-125,267,0,14.4,19.2),(-132,265,0,14.8,19.6)],1,.53,28,1.65)
    p('resin',D,(302,-31,0),(47,7,30),1.1,.35,20)
    p('resin',D,(265,-132,0),(39,4.2,29),1.1,.56,24)
    s('core',B,[(307,-32,0,4.5,8),(314,-46,0,5,7),(321,-57,0,3.7,7),
       (328,-60,0,2.2,7),(363,-60,0,2.1,7),(370,-57,0,3.4,7),(377,-48,0,5,7),(382,-32,0,6,7)],
       curve=.36,steps=16,bevel=1.2)
    p('core',D,(345,-29.7,0),(87,6,20),1.2,.23,16)
    s('fleck',B,[(-30,339,0,5,6),(-35,338,0,4.3,4.3),(-43,338,0,3.4,3),
                  (-49,342,0,2.6,2.8),(-54,350,0,1.9,1.6)],1,.54,16,.6)
    p('core',B,(384,-38,0),(13,22,14),1.4,.31,16,1)
    # Swept graphite motif. Rotate the cross sections along the stroke.
    def sweep(key,mat,left,right,half,side,lo,hi,steps,divs,base=.35,shade=1):
        u=np.linspace(lo,hi,divs)
        rows=[(t,side,(left+right)/2,half,(right-left)/2) for t in u]
        def bend(v):
            t=v[:,:,1].copy()*.562
            dx=v[:,:,0]-431
            angle=.0035*t
            v[:,:,0]=431+dx*np.cos(angle)+285*(1-np.cos(angle))
            v[:,:,1]=-23+(dx-285)*np.sin(angle)
        s(key,mat,rows,1,base,steps,warp=bend,shade=shade)
    sweep('arc',B,390,469,13.55,0,0,287.5,24,19,.22)
    for z in [-13.45,13.45]:
        for x in [397,407,419,431,443,455,464]:
            sweep('arc',B,x-2.35,x+2.35,1.52,z,36,277,8,8,.64,.91)
    for lo,hi,mat in [(1,24,D),(27,31,B),(278,284,B),(284,289,D)]:
        sweep('arc',mat,388,471,15.65,0,lo,hi,24,3,.22)
    # Upper and lower warm surfaces, with a shallow valley between them.
    s('low',W,[(511,-10,0,16,16),(518,-10,0,17.3,17.9),(529,-11,0,18.3,19.25),
        (551,-10.5,0,18.6,19.48),(595,-10,0,17.7,19.3),(632,-8.6,0,15.6,18.45),
        (650,-6.8,0,13.8,16.9),(662,-6,0,13.3,16.2),(670,-5,0,12.7,15.6)],curve=.59,steps=32,bevel=1.3)
    s('high',W,[(523,25,0,14,14),(532,25,0,15.3,15.5),(558,25,0,15.6,15.8),
        (619,25,0,15.4,15.2),(631,25,0,15,14.9),(638,25,0,14.4,14.5)],
        curve=.68,steps=32,bevel=2.3)
    p('core',D,(582,13,0),(144,16,21),1.3,.46,16)
    for x,h,d in [(522,33,32.3),(639,33,31.5)]:
        p('uppertrim',B,(x,25,0),(10,h,d),1.3,.69,28)
    p('band',D,(668,-5.7,0),(10,28,34),1.25,.48,28)
    for sign in (-1,1):
        p('band',B,(666,-6,sign*16.7),(7.6,7.6,2),.7,1,16,2)
        p('uppertrim',B,(523,22,sign*16),(5.6,5.6,1.3),.52,1,16,2)
    # Long dark negative spaces with narrow reflected rims.
    s('core',B,[(653,0,0,10.7,10.7),(700,0,0,10.1,10.1),(733,0,0,9.4,9.4),(852,0,0,8.8,8.8)],steps=32,bevel=.7)
    p('core',D,(750,-14,0),(164,5.1,5.1),.75,1.,20)
    p('core',B,(673,25,0),(67,22.5,22.5),1.,1.,28)
    s('core',B,[(682,25,0,12,12),(696,25,0,12.2,12.2),(705,24,0,11.7,11.8),
        (716,14,0,13,11.4),(728,3,0,11.4,10.8)],curve=.68,steps=28,bevel=1.1)
    for x,y,l,r in [(655,25,9,13.25),(685,25,5,12.9),(704,0,7,12.2),(728,0,17,12.8),
                    (824,0,10,13.5),(846,0,10,13.2)]:
        p('core',B,(x,y,0),(l,r*2,r*2),.9,1.,24)
    p('core',D,(720,-11,0),(29,14,13),1.2,.28,16)
    p('core',B,(833,-13,0),(31,11,13),1.3,.24,16)
    s('tip',B,[(851,0,0,11.2,11.2),(856,0,0,11.6,11.6),(859,0,0,11,11),
        (878,0,0,11,11),(879.8,0,0,10.4,10.4)],steps=32,bevel=.62)
    p('tip',D,(879.77,0,0),(.46,14,14),.16,1.,32,shade=.22)
    for x in [854,857]:
        p('tip',E,(x,0,0),(1.3,23.4,23.4),.4,1.,28)
    # Raised contour accents. The solid ends are decorative.
    s('core',B,[(3,838,0,11,16),(13,838,0,9.3,13),(27,850,0,6.7,8.1),
        (36,854,0,6.5,7),(41,854,0,9.6,7.8)],1,.28,20,1.)
    for sign in [-1,1]:
        s('core',B,[(37,854,sign*7.2,2.6,7.3),(43,854,sign*9.4,2.4,7.25),
           (50,854,sign*9.8,1.7,7),(55,854,sign*8.8,1.5,6.7),(57,854,sign*7.6,1.45,6.2)],1,.42,16,.6)
        p('core',B,(833,9,sign*10.3),(7,7,3),.85,1.,16,2)
    s('core',D,[(37,854,0,2.8,3.4),(43,854,0,2.7,3.2),(46,854,0,1.35,1.7),(53.25,854,0,1.1,1.4)],1,.65,16,.36)
    s('core',B,[(448,23,0,12,13),(457,23,0,17,15),(489,23,0,17.4,15.2),
        (505,24,0,15.2,15.6),(521,24,0,13,14.4)],curve=.25,steps=24,bevel=1.)
    p('core',D,(474,41,0),(64,6,22),.9,.25,20)
    p('core',B,(474,45,0),(60,5.2,18),.9,.24,20)
    for sign in (-1,1):
        p('core',B,(482,50.3,sign*6.75),(6.8,10.8,9.6),.75,.31,16)
        p('core',B,(496,36,sign*14),(14,14,5),1.,1.,24,2)
        p('core',D,(496,36,sign*16.7),(7,7,1.5),.5,1.,16,2)
        for x in [451,455,459,463,467,471]:
            p('core',E,(x,47.64,sign*6),(1,.45,3.7),.18,.28,8)
    return a


def build(folder):
    art=draw()
    common={'Magazine_Geometry':['arc'],'Trigger_Geometry':['fleck'],'ChargingHandle_Geometry':['glint']}
    split={'F_stock':['ochre','hem'],'F_handguard':['high','low','uppertrim','band'],
           'F_grip':['resin'],'F_dustcover':['crest'],'F_muzzle':['tip']}
    whole=['core']+sum(split.values(),[])
    for filename,groups,offset in [
        ('ak47/ak47',dict(common,Body_Geometry=whole),[0,87,282]),
        ('ak47/ak47_split',dict(common,**split,Body_Geometry=['core']),[0,87,282]),
        ('attachments/ak47/wooden_stock',{'Buttplate':['hem'],'Stock':['ochre']},[0,0,246.2]),
        ('attachments/ak47/wooden_handguard',{'LowerHandguard':['low'],'UpperHandguard':['high'],
            'Upper handguard rear trim':['uppertrim'],'Front furniture band':['band']},[0,0,511.6])]:
        path=Path(filename+'.glb')
        target=folder/path
        target.parent.mkdir(parents=True,exist_ok=True)
        prefix='../../ak47/ak47' if filename.startswith('attachments') else 'ak47'
        write_glb(target,scene_nodes(BASE/path),art,groups,offset,MATERIALS,prefix)


if __name__=='__main__':
    destination=Path(sys.argv[1]).resolve()
    if destination.is_relative_to(ROOT):
        raise SystemExit('Stage the exports outside the project')
    build(destination)
