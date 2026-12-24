"""A stepped apartment frontage leading to a surveyed, enclosed rear court.

The inside walls wrap the exterior extents of the recorded hole. The
perimeter walls fit inside the least projection of each surveyed return.
Recheck rounded world coordinates against the original polygon in GIS.
"""
from copy import deepcopy
from math import atan2,ceil,cos,degrees,sin,dist
import json
from .city_plan import world
from .plan import require, digest, SURVEY


def outline(raw):
    ring=raw["footprint_xz"]
    require(not (raw["exclude"] or raw["conflicts"]) and raw["use"]=="apartments" and
            len(ring)==11 and ring[0]==ring[-1] and len(raw["holes"])==1 and
            len(raw["holes"][0])==5 and raw["holes"][0][0]==raw["holes"][0][-1],
            "requires a stepped court and one quadrilateral opening")
    a,b=ring[:2]
    x,z=(a[0]+b[0])*.5,(a[1]+b[1])*.5
    angle=atan2(b[1]-a[1],b[0]-a[0])
    C,S=cos(angle),sin(angle)
    def coords(pair):
        u,v=pair[0]-x,pair[1]-z
        return round(C*u+S*v,6),round(C*v-S*u,6)
    edges=list(map(coords,ring))
    void=list(map(coords,raw["holes"][0]))
    require(30<dist(a,b)<35 and all(abs(e[i%2]-f[i%2])<.23
           for i,(e,f) in enumerate(zip(edges[1:],edges[2:]))),"unresolved return alignment")
    inset=.623
    l,r=max(edges[0][0],edges[9][0])+inset,min(edges[1][0],edges[2][0])-inset
    w,u=max(edges[5][0],edges[6][0])+inset,min(edges[3][0],edges[4][0])-inset
    v=max(edges[7][0],edges[8][0])+inset
    p,q,t,y=(max(edges[i][1],edges[i+1][1])+inset if i==4 else
             min(edges[i][1],edges[i+1][1])-inset for i in (8,2,6,4))
    m,n=min(k[0] for k in void)-.783,max(k[0] for k in void)+.783
    j,k=min(k[1] for k in void)-.783,max(k[1] for k in void)+.783
    require(w<v<m<l<r<n<u and y<j<k<t<q<p<0 and j-y>10 and q-k>9 and m-v>9 and
            u-n>15 and v-w>9,"invalid court clearances")
    t=k
    shift=(w+u)*.5
    def pos(a,b):return [round(a-shift,5),round(b+inset,5)]
    outer=[pos(l,-inset),pos(r,-inset),pos(r,q),pos(u,q),pos(u,y),
           pos(w,y),pos(w,t),pos(v,t),pos(v,p),pos(l,p)]
    hole=[pos(m,k),pos(m,j),pos(n,j),pos(n,k)]
    def rect(a,b,c,d):return pos(a,b)+pos(c,d)
    plates=[rect(l,p,r,-inset),rect(v,q,r,p),rect(v,k,u,q),rect(w,j,m,k),
            rect(n,j,u,k),rect(w,y,u,j)]
    return dict(outer=outer,void=hole,plates=plates,shift_m=shift,setback_m=inset,
                xz=[round(x+C*shift+S*inset,6),round(z+S*shift-C*inset,6)],
                yaw=round(-degrees(angle),7),width=round(u-w,5),depth=round(-y-inset,5))


def apply_outline(raw):
    c=outline(raw)
    field=dict(origin=[c["xz"][0],0.,c["xz"][1]],yaw=c["yaw"])
    def ring(points):return [world(field,*v) for v in points]
    return dict(**field,width=c["width"],depth=c["depth"],parcel_id=raw["osm_id"],
        survey_sha256=digest(raw),radius=0,review_only=True,fixture=False,
        site=dict(id=raw["osm_id"],fixture=False,frontage=deepcopy(raw["front"]),edge=0,
                  reversed=False,shift_m=c["shift_m"],setback_m=c["setback_m"],
                  footprint=ring(c["outer"]),holes=[ring(c["void"])],outline=c))


def resolve(survey,key):
    """The selected rectangle solver intentionally rejects interior rings."""
    import shapely as sh
    from . import fit_site as fit, site_frame as sf
    require(key.startswith("relation/") and key in survey._briefs,"unknown relation")
    raw=survey._sites[key]
    q=sf._proposal(survey._briefs[key])
    require(q["family"]=="court_flats" and q["proposed_access"]=="inaccessible" and
            q["proposed_storeys"]==5,"unregistered occupancy")
    roads=survey.roads
    base,_=fit.study(roads,raw,survey._briefs[key])
    require(base==survey._rows[key] and base["issues"]==["courtyard requires inner returns"]
            and fit.outward(raw).edge==0,"stale court survey")
    f=apply_outline(raw)
    loc=f["site"]
    c=loc["outline"]
    loc.update(boundary_id=survey.boundary,front_segments=[0],raw_edge_xz=deepcopy(raw["footprint_xz"][:2]))
    area=sh.Polygon(loc["footprint"],loc["holes"])
    require(area.is_valid and roads.originals[key].covers(area)
            and area.area/roads.originals[key].area>.89 and not roads.obstacles(key,area)
            and roads.g.aoi.covers(area) and not roads.g.paved.intersects(area)
            and not any(s.strip.intersects(area) and s.elevated for s in roads.g.streets),
            "invalid or obstructed apartment footprint")
    def plate(a,b,c,d):
        return sh.Polygon([world(f,x,z) for x,z in ((a,b),(a,d),(c,d),(c,b))])
    rects=[plate(*r) for r in c["plates"]]
    require(area.symmetric_difference(sh.union_all(rects)).area<.0005 and
            abs(sum(t.area for t in rects)-area.area)<.0005,"discontinuous plate layout")
    _,elev,pieces=roads.surface.clip(area)
    require(area.difference(sh.union_all(pieces)).area<.0001,"incomplete terrain")
    y=ceil(float(elev.max())*1000+80)/1000
    f["origin"][1]=y
    corners=[roads.surface.height(*v) for v in loc["footprint"]]
    grade=dict(terrain_m=fit.vector((elev.min(),elev.max())),corners_y_m=fit.vector(corners),
               floor_clearance_m=fit.vector((y-elev.max(),y-elev.min())))
    # The raised private door has a return flight along the wall.
    u=sum(row[0] for row in c["outer"][:2])*.5
    reach=sh.Polygon([world(f,x,z) for x,z in ((u-9,.01),(u+1,.01),(u+1,2.3),(u-9,2.3))])
    require(not reach.intersects(roads.g.paved) and not roads.obstacles(key,reach)
            and roads.g.aoi.covers(reach),"blocked private stair")
    f.update(depth=c["depth"],total_depth_m=c["depth"],level_depth_m=c["depth"],entry=None,
             private_drop=round(y-roads.surface.height(*world(f,u-7.004,.94)),5),grade=grade,
             proposal=q,party_walls=[],issues=["undercroft review","inner returns"],
             upper_extension=dict(required=False,bridge_review=[]))
    return f


def base(frame,brief):
    p={k:deepcopy(frame[k]) for k in ("parcel_id","origin","yaw","survey_sha256","site","review_only",
                                     "width","depth","radius","fixture")}
    p.update(id=brief["id"],schema="puas/2",condition="",overrides={},rooms=[],volumes=[],
             floors=[],openings=[],walls=[],fixtures=[],searches=[],objectives=[])
    return p


def validate_ring(p):
    packet=json.loads((SURVEY/"sites.json").read_text())
    source=next(s for s in packet["sites"] if s["osm_id"]==p["parcel_id"])
    expected=apply_outline(source)
    c=expected["site"]["outline"]
    require(p["archetype"]=="court_flats/1" and p["access"]=="inaccessible"
            and p["origin"][::2]==expected["origin"][::2]
            and all(expected[k]==p[k] for k in ("width","depth","radius","yaw","survey_sha256"))
            and all(expected["site"][k]==p["site"].get(k) for k in expected["site"])
            and all(v.get("plates")==c["plates"] for v in p["volumes"]),"altered surveyed court")
