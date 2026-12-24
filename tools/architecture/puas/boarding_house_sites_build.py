"""Ground the cellar louvers at each corner of a closed guest house."""
from math import pi
from city_build import SIDES, Y, Z, local, group, box, rod, bend, ring, lathe, rx, ry, rz
from lodgings_build import build as shell


def cellar(p):
    w=p["width"]/2
    with local((0,0,-p["depth"]),ry(pi)):
        group("Cellar")
        # The outer air grates follow the brick bays. Where the yard rises
        # to the window stool, keep the cellar blank.
        for s,drop in zip(SIDES,reversed(p["lodging"]["lower"])):
            # A bell-mouth hopper picks up the roof spout. Straps run
            # to the brickwork and a cast boot returns to grade.
            if drop>.841:
                x=s*(w-(.336 if s<0 else .346))
                with local((x,0,.418)):
                    lathe("cast",(0,-.739,0),Y,[(0,.064),(.151,.095),(.261,.169),
                          (.353,.181),(.374,.16),(.25,.136),(.137,.059)],18,False)
                    bend("cast",[(0,-.706,0),(0,.309-drop,0),(0,.132-drop,.218)],.062,.073,12)
                    for j in range(int((drop-.421)/1.13)+1):
                        y=-.749-j*1.13
                        if y<.308-drop:
                            break
                        ring("steel",(0,y,0),Y,.068,.014,16)
                        box("cast",(0,y,-.231),(.099,.052,.441),.005)
            if drop<1.29:
                continue
            for j in range(int((w-.884)/2.61)):
                with local((s*(1.883+j*2.61),-.653,.04)):
                    box("soot",(0,0,0),(1.393,.698,.098),.004)
                    for t in SIDES:
                        box("granite",(0,.389*t,.068),(1.779,.126,.243),.007)
                        box("umber_stone",(.748*t,0,.021),(.147,.661,.216),.006)
                        box("cast",(0,.257*t,.119),(1.52,.056,.044),.004)
                    for k in range(8):
                        box("terra",(0,.286-k*.084,.076),(1.364,.057,.059),.002,rx(.637))
                    for k in range(11):
                        rod("cast",((k-5)*.124,-.337,.153),((k-5)*.124,.331,.153),.013,9)
        drop=sum(p["lodging"]["lower"])*.5
        with local((-.367,1.236-drop,.103)):
            box("cast",(0,0,0),(.327,.492,.231),.016)
            lathe("steel",(0,.06,.109),Z,[(0,.114),(.072,.133),(.143,.141)],20)
            rod("cream",(0,.06,.249),(0,.06,.256),.121,24)
            box("cast",(0,.06,.263),(.016,.163,.011),.002,rz(-.471))
            for i in range(3):
                ring("cast",(0,.06,.244+i*.012),Z,.128,.008,20)
            bend("steel",[(0,-1.665,.021),(0,.828,.021),(0,.914,-.106)],.052,.063,12)
            for y in (-.811,-.394,.747):
                box("cast",(0,y,-.041),(.199,.048,.141),.003)


def build(p):
    if p['access']=='partial':
        import lodging_office_build
        return lodging_office_build.build(p)
    shell(p)
    cellar(p)
