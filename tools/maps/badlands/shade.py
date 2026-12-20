"""West. Open, ribbed track shelter beside an unsheltered parking spot."""
from measured import Drawing


def shade():
    d=Drawing("Ellis    /    Dispatch shade","A024",0,(-1116,531),8.65-.00081*531,-90,7.5)
    d.room("Stand 24","Parked freighter and ground equipment",(-11.62,-9.57,11.62,9.57),"staff")
    d.room("Tow apron","Clear for tug and aircraft",(-11.62,9.57,11.62,18.611),"controlled")
    for s in [-1,1]:
        d.wall("z",11.7*s,-9.57,9.57,s,[],.16)
    for x in [-11.7,11.7]:
        d.wall("x",18.611,x-.08,x+.08)
    p=d.place
    p("freighter",0,-.85,size=(2.44,14.3))
    for s in [-1,1]:
        p("nacelle",3.42*s,-.85,size=(1.76,4.1))
    p("stairs",2.16,3.02,size=(1.48,3.15))
    p("power",4.82,4.47,size=(1.57,2.67))
    p("tool_trolley",-9.762,2.529)
    p("wheel_chocks",-9.973,-3.837)
    p("portable_generator",-9.44,-6.727)
    P=d.path
    P((0,18.621),(0,7.075),(-7.474,7.075),(-7.474,-8.923),(7.716,-8.923),(7.716,7.075),(0,7.075))
    P((-7.474,4.281),(-2.387,4.281))
    P((7.716,3.38),(6.095,3.38))
    P((-7.474,-4.761),(-1.975,-4.761))
    P((7.716,-4.761),(1.975,-4.761))
    d.points=dict(route_name="Dispatch shade",clearance=23.24,wingspan=16.84)
    d.save("shade")


if __name__=="__main__":
    shade()
