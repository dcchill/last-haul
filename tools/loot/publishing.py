"""Bound, folded and stamped paper goods."""
from form import *
import press as art

EDITIONS={
    'firearms':('#575f47',art.GOLD),'close_quarters':('#763931','#eabc70'),
    'fieldcraft':('#345747','#e8c382'),'scavenging':('#74492c','#f5d37b'),
    'survival':('#b55927','#eed38b'),'mobility':('#374b5c','#b7d6cb'),
    'maintenance':('#363e40','#df954a'),'engineering':('#28526e','#efcf82'),
    'medicine':('#90362f','#e8dcc5'),'biology':('#24565c','#9dccb7')
}

def book(key,d):
    skill=d['book']['skill']
    v=d['book']['volume']
    bg,fg=EDITIONS[skill]
    p=art.Plate(key,bg,512,704)
    p.d.rectangle((25,20,490,681),outline=fg,width=4)
    p.text(55,54,403,35,'FIELD LIBRARY',art.CREAM,True)
    name,roman=d['name'].split(', Vol. ')
    words=name.upper().split()
    split=min(range(1,len(words)),key=lambda j:abs(len(' '.join(words[:j]))-len(' '.join(words[j:]))))
    for i,line in enumerate([words[:split],words[split:]]):
        p.text(44,126+71*i,425,64,' '.join(line),art.CREAM)
    for i in range(26):
        p.d.line([(x,392+int(73*sin(x*.008*(1+list(EDITIONS).index(skill)*.22)+.09*i)+2*i)) for x in range(40,475)],fg,3)
    p.d.rectangle((25,528,490,640),fg)
    p.text(61,549,206,51,'VOLUME',bg,True)
    p.text(280,542,180,77,roman,bg)
    for j in range(v):
        p.d.rectangle((45+j*87,648,118+j*87,672),fg)
    p.write()
    cover=stock(skill,bg[1:],.81,0,1)
    cushion('paper',(1,12,0),(126,18,178),2,.8)
    for layer in range(4):
        cushion('paper',(1,5+layer*4,0),(126.6,.7,178.5),1,.15)
    for y in [1.7,22.4]:
        cushion(cover,(0,y,0),(134,3.4,184),2,.65)
        cushion('skin',(-56,y,0),(1.7,3.5,184),.55)
    cushion(cover,(-64,12,0),(9,24,184),4,3)
    for i in range(v):
        cushion('sand',(-64,12,65-i*7),(10,25,3.8),1)
    label((4,24.35,0),124,181,angles=(-90,0,0))
    cushion('rescue',(38,10,89),(7,1,20),1,angles=(0,-7,0))

def documents(key):
    blueprint=key=='bp_radio_set'
    ledger=key=='wo_ledger'
    slip=key=='wo_pass'
    bg=art.BLUE if blueprint else art.CREAM
    ink=art.CREAM if blueprint else art.INK
    w,h=(99,173) if slip else (202,272)
    p=art.Plate(key,bg,512,704)
    p.text(24,22,460,58,'FIELD RADIO SET' if blueprint else 'EIDOLON',ink)
    p.band(102,5,ink)
    p.text(20,132,472,57,{'wo_ledger':'TRANSFER LEDGER','wo_pass':'CONTRACTOR','overseer_orders':'CLASSIFIED','bp_radio_set':'BLUEPRINT'}[key],ink)
    if blueprint:
        for i in range(24,490,18):
            p.d.line((i,223,i,639),'#487897')
        for y in range(223,640,18):
            p.d.line((24,y,489,y),'#487897')
        for x,y in [(65,269),(65,474)]:
            p.d.rectangle((x,y,x+365,y+131),outline=ink,width=4)
            for i in range(9):
                p.d.line((x+233,y+24+i*10,x+334,y+24+i*10),ink,4)
            p.d.rectangle((x+14,y+19,x+200,y+68),outline=ink,width=3)
            for i in range(4):
                p.d.ellipse((x+21+i*46,y+81,x+51+i*46,y+111),outline=ink,width=3)
    else:
        p.text(30,222,446,39,'ONE ENTRY' if slip else ('MOVEMENT ORDERS' if ledger else 'HELIX   /   INTERCEPT'),art.RED,True)
        for y in range(296,587,32):
            p.d.line((43,y,469,y),'#867865',2)
            if not slip:
                for j in range(3):
                    x=55+j*142
                    p.d.rectangle((x,y+7,x+65+(y*j+17)%60,y+23),art.INK)
        p.d.rectangle((175,560,478,658),outline=art.RED,width=5)
        p.text(186,584,279,39,'BOREALIS' if slip else 'CLASSIFIED',art.RED)
    p.write()
    if ledger:
        cushion('skin',(0,5,0),(224,10,293),4)
        cushion('skin',(-108,11,0),(23,20,293),9)
    y=11 if ledger else 1
    for i in range(1 if slip else 4):
        cushion('paper',(0,y+i,0),(w,1,h),2,.15,(0,1.6-i*.65,0))
    label((0,y+(.7 if slip else 3.8),0),w-4,h-4,angles=(-90,0,0))
    if not (slip or blueprint):
        for z in [-95,95]:
            ring('iron',(-96,y+4,z),12,1.8,(90,0,0))
    if blueprint:
        cyl('denim',(-92,12,0),15,h+2,28,(90,0,0))
        for z in [-89,89]:
            ring('paper',(-92,12,z),15,1,(90,0,0))
