"""Resolve exterior sight lines after several independently authored lots are installed.

All poses use local metres. Preserve unblocked poses and every room pose.
If a new neighbour hides a side, retain the elevation key for comparison
and add a complementary day view. A roof seam never certifies a blind wall.
"""
from copy import deepcopy
from math import cos, dist, hypot, radians, sin, tan

from .city_evidence import ROOM_VIEW, exterior, in_room
from .city_plan import world
from .plan import require

EXTERIORS = ("street","front","corner","east","west","rear","roof","approach","threshold","dock","balconies","delivery")
EYE = 1.63
WALL = ("front","rear","east","west")


def _hit(a, b, bounds):
    """Finite segment vs an oriented storey in its own coordinates."""
    enter, leave = 0.,1.
    for (lo,hi), start, end in zip(bounds,a,b):
        delta = end-start
        if abs(delta)<1e-9:
            if not lo<=start<=hi:
                return False
            continue
        u,v = (lo-start)/delta,(hi-start)/delta
        enter,leave = max(enter,min(u,v)),min(leave,max(u,v))
        if enter>leave:
            return False
    return True


class _Building:
    def __init__(self, hosted, other):
        self.id = other["id"]
        a = radians(other["yaw"])
        s,c = sin(a),cos(a)
        dx,dy,dz = [u-v for u,v in zip(hosted["origin"],other["origin"])]
        self.x, self.z = c*dx-s*dz, s*dx+c*dz
        d = radians(hosted["yaw"]-other["yaw"])
        self.c,self.s = cos(d),sin(d)
        self.solids = []
        self.entrances = []
        for apron in other.get("aprons",[]):
            door=next(o for o in other["openings"] if o["id"]==apron["portal"])
            if door["wall"]=="front":
                self.entrances.append((door["at"][0],apron["span"]*.5,apron["length"]))
        for level,volume in zip(other["floors"],other["volumes"],strict=True):
            x,z,w,l = volume["rect"]
            y = level["y"]-dy
            # Leave extra room for reveals, cornices and the near clip.
            bottom = y-.15 if self.solids else -1e5
            self.solids.append(((x-.10,w+.10),(bottom,y+level["height"]+.32),(z-.10,l+.10)))

    def local(self, point):
        x,y,z = point
        return self.x+self.c*x+self.s*z, y, self.z-self.s*x+self.c*z

    def hits(self, a, b):
        u,v = self.local(a),self.local(b)
        return any(_hit(u,v,bounds) for bounds in self.solids)


class _Frame:
    """A facade in plan. t runs along its length and n points outside."""
    def __init__(self,p,side):
        x,z,w,l = p["volumes"][0]["rect"]
        self.face = side
        self.side = side in ("east","west")
        self.sign = 1 if side in ("east","front") else -1
        self.wall = dict(front=l, rear=z, east=w, west=x)[side]
        self.start,self.end = (z,l) if self.side else (x,w)
        self.length = self.end-self.start

    def point(self,t,n,h):
        a,b = self.start+t*self.length, self.wall+self.sign*n
        return (b,h,a) if self.side else (a,h,b)


def _pose(eye,target,fov):
    return [round(float(x),5) for x in (*eye,*target,fov)]


def orchard_trees(plan, plans):
    """The three maples that crossed the Orchard Court lenses in day review.

    The crown is translucent and has no physics shape. Check the planting
    positions in the installed neighbouring frontage before shifting the
    eye. The original target and field of view remain locked.
    """
    if plan["id"]!="n18_102":
        return {}
    positions={
        "front":("forked_maple",.021,15.833,-1.09,14.19),
        "approach":("pasture_maple",5.291,5.602,1.42,8.516),
        "west":("forked_maple",-14.27,5.601,-18.313,2.411)}
    trees=[(o["kind"],world(host,*o["at"][::2])) for host in plans
           for o in host.get("streetscape",[]) if o["kind"].endswith("_maple")]
    return {key:(u,v) for key,(kind,x,z,u,v) in positions.items()
            if any(name==kind and dist(point,world(plan,x,z))<.08 for name,point in trees)}


class Survey:
    def __init__(self,p,plans,surface):
        self.p,self.surface = p,surface
        self.foliage = orchard_trees(p,plans)
        self.roof = max(f["height"]+f["y"] for f in p["floors"])
        self.near = []
        for q in sorted(plans,key=lambda item:item["id"]):
            if q["id"]==p["id"]:
                continue
            if dist(p["origin"][::2],q["origin"][::2])<hypot(p["width"],p["depth"])+hypot(q["width"],q["depth"])+100.:
                self.near.append(_Building(p,q))

    def blockers(self,a,b):
        return [q.id for q in self.near if q.hits(a,b)]

    def visible(self,a,b):
        return not any(q.hits(a,b) for q in self.near)

    def standing(self,point):
        x,_,z = point
        try:
            h = self.surface.height(*world(self.p,x,z)) - self.p["origin"][1]
        except ValueError:
            return None
        # Keep a full capsule away from the occupied neighbour's columns.
        eye = (x,h+EYE,z)
        for q in self.near:
            u,y,v = q.local(eye)
            if any(abs(u-x)<radius+.41 and -.41<v<length+.41 for x,radius,length in q.entrances):
                return None
            if any(a-.30<u<b+.30 and c-.30<v<d+.30 and lo<y<hi+1.63
                   for (a,b),(lo,hi),(c,d) in q.solids):
                return None
        return eye

    def seam(self,frame,fov):
        """Show which two roofs meet without looking through the taller one."""
        y = self.roof+.24
        rise = max(6.,frame.length*.38/tan(radians(fov*.5)))
        for inset in (.35,.75,1.35,2.):
            for t in (.5,.55,.45):
                eye = frame.point(t,-inset-2.2,y+rise)
                target = frame.point(.5,-inset,y)
                if self.visible(eye,target):
                    return _pose(eye,target,fov)
        return None

    def wall_shot(self,f,fov,street=False):
        """Sample visible area and incidence on the face, keeping the lens fixed."""
        target_h = self.roof*.43
        samples = [f.point(t,.02,h*self.roof) for h in (.18,.5,.83) for t in (.07,.3,.5,.7,.93)]
        ideal = max(4.,self.roof*.58/tan(radians(fov*.5)),f.length*.33)
        if f.face=="front":
            # Leave room on either side of a long row of bays on a 16:9 screen.
            ideal = max(ideal,f.length*.36/tan(radians(fov*.5)))
        best = None
        for off in (ideal,ideal*1.35,ideal*.72,5.,3.,2.):
            for t in (.5,.28,.72,.04,.96,-.15,1.15):
                eye = self.standing(f.point(t,off,0.))
                if eye is None:
                    continue
                coverage = sum(self.visible(eye,v) for v in samples)/len(samples)
                if coverage<.4:
                    continue
                for aim in (.5,.3,.7,.13,.87):
                    target = f.point(aim,.02,target_h)
                    if not self.visible(eye,target):
                        continue
                    span = dist(eye,target)
                    incidence = off/span
                    if incidence<.37:
                        continue
                    score = 3*coverage + incidence - abs(span/ideal-1.) - abs(aim-.5)*.41
                    if street:
                        # Walk along the pavement. Keep a second, oblique
                        # approach even when the original two seats both fail.
                        score -= 5*abs(incidence-.56) + .85*abs(t-.5+(.51 if t<=.5 else -.51))
                    if best is None or score>best[0]:
                        best = (score,_pose(eye,target,fov))
        return best[1] if best else None

    def return_shot(self,f,fov):
        """A human-scale view of the seam's accessible end at a street or alley."""
        best = None
        for end in (1.,0.):
            direction = end*2-1
            for back in (5.,7.,3.5,9.,12.):
                for lateral in (.95,2.2,4.3,0.,-1.1,-2.):
                    eye = self.standing(f.point(end+direction*back/f.length,lateral,0.))
                    if eye is None:
                        continue
                    # Look into the subject's own return, not the next address.
                    target = f.point(end,-.70,min(self.roof*.39,3.5))
                    joint = f.point(end,-.12,2.1)
                    if not self.visible(eye,target) or not self.visible(eye,joint):
                        continue
                    score = abs(lateral-.95)*.6 + abs(back-6.) - end*.25
                    if best is None or score<best[0]:
                        best = (score,_pose(eye,target,fov))
        return best[1] if best else None

    def solve(self,key,pose):
        a,b = pose[:3],pose[3:6]
        occupied = self.blockers(a,a)
        obscured = self.blockers(a,b)
        if not occupied and not obscured and key not in self.foliage:
            return None
        report = dict(original=list(pose), occupied=occupied, obscured=obscured)
        frame = _Frame(self.p,key if key in WALL else "front")
        fov = pose[6]
        if key in self.foliage:
            x,z = self.foliage[key]
            report["foliage"] = True
            eye = self.standing((x,0.,z))
            if eye and self.visible(eye,b):
                return dict(report,primary=_pose(eye,b,fov),kind="approach")
        if key=="roof":
            for height in (4,8,16,24):
                candidate = (a[0],a[1]+height,a[2])
                if self.visible(candidate,b):
                    return dict(report,primary=_pose(candidate,b,fov),kind="elevated")
        elif key in ("dock","balconies","delivery") and b[2]<-self.p["depth"]+1:
            # A cart gate can face an alley less than four metres wide.
            # Walk along the rear wall, keeping the latch and original lens.
            for off in (3.,2.65,2.35,2.07,1.86,1.54):
                for lateral in (2.,-2.,1.,-1.,.0,3.,-3.):
                    candidate = self.standing((b[0]+lateral,0.,-self.p["depth"]-off))
                    if candidate and self.visible(candidate,b):
                        return dict(report,primary=_pose(candidate,b,fov),kind="approach")
        elif key in ("threshold","approach"):
            # Retain the exact doorway target and lens.
            for dz in (.75,1.5,2.5):
                for dx in (0.,-.65,.65,-1.2,1.2):
                    candidate = self.standing((a[0]+dx,0.,a[2]+dz))
                    if candidate and self.visible(candidate,b):
                        return dict(report,primary=_pose(candidate,b,fov),kind="approach")
        else:
            ground = self.wall_shot(frame,fov,street=key in ("street","corner"))
            roof = self.seam(frame,fov)
            if ground and key in ("street","corner"):
                return dict(report,primary=ground,kind="approach")
            if ground and roof:
                return dict(report,primary=ground,kind="elevation",second=roof,day="joint_"+key+"_seam")
            eye = self.return_shot(frame,fov)
            # On three joined sides even the ends of the rear are enclosed.
            # Require an obstructed strip narrower than a capsule over the
            # entire rear before pairing its roof seam with the public end.
            if (not eye and roof and key=="rear" and set(self.p.get("party",{}))>={"west","east","rear"}
                    and all(self.blockers(point,point) for t in range(17)
                            for point in [frame.point(t/16,.454,1.62)])):
                front=_Frame(self.p,"front")
                eye=self.wall_shot(front,fov,street=True)
                if eye:
                    report["enclosed"]="Rear and both returns fully joined. Show the public end from the footway."
            if eye and roof and key in WALL:
                return dict(report,primary=roof,kind="blind",second=eye,day="joint_"+key+"_walk")
        return dict(report,kind="unresolved")


def resolve(plan, neighbours, surface, views=None):
    """Return the complete per-property pose schedule and an explicit change report."""
    source = plan["views"] if views is None else views
    output = deepcopy(source)
    rooms = {ROOM_VIEW.get((plan["id"],r["id"]),r["id"]):r for r in plan["rooms"] if r["reachable"]}
    require({"corner" if plan["id"]=="main_1801" else "street","rear","front","east","west","roof",*rooms}<=set(source),
            "missing required views for "+plan["id"])
    for name,room in rooms.items():
        in_room(room,source[name],plan)
    survey = Survey(plan,neighbours,surface)
    report = {}
    for key in EXTERIORS:
        if key not in source or key in rooms:
            continue
        result = survey.solve(key,source[key])
        if not result:
            exterior(plan,source[key],neighbours)
            continue
        report[key] = result
        if result["kind"]=="unresolved":
            continue
        output[key] = result["primary"]
        exterior(plan,output[key],neighbours)
        if "day" in result:
            require(result["day"] not in output,"duplicate day pose at "+plan["id"])
            output[result["day"]] = result["second"]
            exterior(plan,result["second"],neighbours)
    for name,pose in output.items():
        if name not in rooms and name not in EXTERIORS:
            exterior(plan,pose,neighbours)
    return output,report


def qualify(plan, original, draft, checks):
    """Keep good authored returns, and reject unsafe replacements before capture.

    The volume test includes cornice clearance. At a party line the authored
    lens can already see the intended return just before that conservatively
    enlarged volume. Only the actual first hit can keep that original view.
    """
    patches, actions, failures = {},{},{}
    for name,row in draft.items():
        tag = plan["id"]+"/"+name
        require(row["original"]==list(original[name]) and tag in checks,"stale camera test "+tag)
        measured = checks[tag]
        prior = measured["original"]["intercept"]
        # A roof ray can hit the right building but pass through an
        # uncollided parapet on the next lot. Keep the elevated solution.
        if prior==plan["id"] and not row["occupied"] and not row.get("foliage") and name!="roof":
            actions[name] = "retained"
            continue
        if row["kind"]=="unresolved":
            failures[name] = "no sight line"
            continue
        selected = [(name,"primary")]
        if "day" in row:
            selected.append((row["day"],"second"))
        for label,which in selected:
            view = measured[which]
            if view["intercept"] not in ("",plan["id"]):
                failures[name] = "blocked by "+view["intercept"]
            if (which=="primary" and row["kind"] in ("approach","elevation")
                    or which=="second" and row["kind"]=="blind"):
                if not view["support"] or view["contacts"] or not view["nav"] or view["near"]>.46:
                    failures[name] = "insufficient support, capsule clearance or local route"
        if name not in failures:
            actions[name] = row["kind"]
            for label,which in selected:
                patches[label] = row[which]
    return patches,actions,failures
