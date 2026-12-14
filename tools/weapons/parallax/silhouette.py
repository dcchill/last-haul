"""M-77 exterior art. All contours are relative to the authored game mesh bounds."""
import numpy as np


def ease(x, lo, hi):
    t = np.clip((x-lo)/(hi-lo),0,1)
    return t*t*(3-2*t)


def bell(x, center, spread):
    return np.exp(-((x-center)/spread)**2)


# Each silhouette has a rolled perimeter, a waist, and a stepped edge at
# the adjoining darker material. The continuous skin is closed at both ends.
FRONT = [
    (0,.48),(.004,.57),(.010,.66),(.018,.70),(.024,.71),(.042,.71),
    (.045,.70),(.048,.64),(.053,.64),(.056,.69),(.059,.70),
    (.072,.70),(.079,.69),(.086,.65),(.103,.62),(.15,.61),
    (.25,.607),(.42,.605),(.56,.62),(.635,.64),(.664,.68),
    (.675,.727),(.680,.74),(.694,.74),(.698,.68),(.704,.68),
    (.708,.742),(.715,.75),(.73,.752),(.746,.74),(.76,.72),
    (.798,.7),(.835,.72),(.856,.77),(.89,.89),(.911,.94),
    (.931,.95),(.938,.95),(.941,.91),(.945,.91),(.949,.95),
    (.964,.95),(.980,.92),(1,.78)]
UPPER = [
    (0,.63,.63),(.006,.72,.71),(.017,.87,.82),(.035,.97,.91),
    (.054,1,.96),(.078,1,.98),(.092,.98,.98),(.097,.94,.95),
    (.107,.94,.95),(.111,.99,.98),(.136,1,1),(.17,1,1),
    (.207,.99,.99),(.24,.967,.95),(.265,.955,.906),(.315,.93,.84),
    (.375,.90,.79),(.47,.90,.775),(.53,.907,.78),(.62,.935,.8),
    (.72,.96,.82),(.805,.97,.84),(.855,.942,.822),(.876,.89,.79),
    (.895,.825,.745),(.904,.81,.728),(.913,.785,.711),(.918,.768,.69),
    (.931,.76,.68),(.934,.8,.72),(.946,.823,.734),(.962,.813,.728),
    (.987,.765,.68),(1,.69,.62)]


def shell(points, name):
    upper = name == 'ScopeBody'
    profile = UPPER if upper else FRONT
    count = 48
    low, high = points.min(0), points.max(0)
    center, radius = (high+low)*.5, (high-low)*.5
    theta = np.arange(count)*np.pi*2/count
    c, s = np.cos(theta), np.sin(theta)
    rings = []
    for row in profile:
        t,w = row[:2]
        z = low[2] + (high[2]-low[2])*t
        if upper:
            # An oval forehead blends into the flatter flanks of the printed shell.
            exponent = 1 - .32*ease(t,.09,.35)*(1-ease(t,.81,.94))
            xc = np.sign(c)*abs(c)**exponent
            yc = np.sign(s)*abs(s)**exponent
            x = xc*w*radius[0]
            # Swept lower saddle blends into the existing presentation pedestal.
            skirt = ease(t,.184,.31)*(1-ease(t,.69,.79))
            y = radius[1]*(yc*row[2] + .078*ease(t,.52,.95))
            y -= radius[1]*skirt*ease(-yc,.4,.98)*.29
            # Clip the sides of the leading fairing to expose its teal inlay.
            x = np.minimum(x,radius[0]*(1-.095*bell(t,.15,.15)))
        else:
            # Satin flutes and a shallow, downswept shoulder break up the long highlight.
            rib = (.5+.5*np.cos(12*theta))**2
            fade = ease(t,.086,.15)*(1-ease(t,.56,.67))
            r = w - .048*fade*rib
            x = c*r*radius[0]
            y = s*r*radius[1]*(1+.06*bell(t,.8,.14))
        rings.append(np.column_stack((x+center[0],y+center[1],np.full(count,z))))
    return closed_skin(rings, profile)


def closed_skin(rings, profile):
    verts = np.stack(rings)
    count = verts.shape[1]
    along = np.gradient(verts,axis=0)
    around = np.roll(verts,-1,axis=1)-np.roll(verts,1,axis=1)
    normals = np.cross(around,along)
    normals /= np.linalg.norm(normals,axis=2,keepdims=True)
    faces = []
    for i in range(len(profile)-1):
        for j in range(count):
            a,b = i*count+j,i*count+(j+1)%count
            faces.extend([[a,b,b+count],[a,b+count,a+count]])
    mask = np.zeros((len(profile),count,2))
    # Brushed wear at proud shoulders, cavity shading at the shadow lines.
    widths = np.array([r[1] for r in profile])
    bend = np.gradient(np.gradient(widths))
    mask[:,:,0] = np.clip(-bend[:,None]*6,0,.38)
    mask[:,:,1] = np.clip(bend[:,None]*10,0,.72)
    pos = verts.reshape(-1,3).tolist()
    n = normals.reshape(-1,3).tolist()
    wear = mask.reshape(-1,2).tolist()
    for side, sign in [(0,-1),(-1,1)]:
        offset = len(pos)
        pos.extend(verts[side])
        pos.append(verts[side].mean(axis=0))
        cap = np.cross(verts[side,0]-verts[side].mean(0),verts[side,1]-verts[side].mean(0))
        n.extend([cap/np.linalg.norm(cap)*sign]*(count+1))
        wear.extend([[0,.25]]*(count+1))
        for j in range(count):
            faces.append([offset+count,offset+j,offset+(j+sign)%count])
    return (np.array(pos,'<f4'),np.array(n,'<f4'),np.array(wear,'<f4'),
            np.array(faces,'<u2'))


def rear(points, pad=False):
    """Sweep continuous nested shells instead of bending the old broad triangles."""
    low, high = points.min(0), points.max(0)
    theta = np.arange(32)*np.pi/16
    def rounded(x, power):
        return np.sign(x)*abs(x)**power
    rings = []
    if pad:
        profile = [(0,.61),(.012,.78),(.04,.91),(.067,.95)]
        profile.extend((t,.97-.09*bell(t,.55,.31)) for t in np.linspace(.1,.9,39))
        profile.extend([(.937,.91),(.97,.81),(.99,.65),(1,.38)])
        for t,w in profile:
            y = low[1]+(high[1]-low[1])*t
            x = rounded(np.cos(theta),.58)*w*high[0]
            z = .315-rounded(np.sin(theta),.53)*(.021*w)
            z += .0015*ease(z,.321,.332)*np.cos(15*np.pi*t)*bell(t,.5,.4)
            rings.append(np.column_stack((x,np.full(len(theta),y),z)))
    else:
        profile = [(0,.72),(.009,.86),(.028,.94),(.06,.98),(.14,1),(.24,1),
                   (.32,1),(.39,.99),(.44,.985),(.48,.98),(.52,.97),(.56,.96),
                   (.6,.95),(.64,.94),(.68,.94),(.72,.95),(.76,.96),(.79,.965),
                   (.8,.938),(.81,.938),(.82,.976),(.84,.99),(.88,1),(.93,.995),(.97,.96),(1,.88)]
        for t,w in profile:
            z = low[2]+t*(high[2]-low[2])
            bottom = low[1]+.008*(1-ease(t,0,.045))+.007*ease(t,.39,.62)
            top = .086
            x = rounded(np.cos(theta),.38)*w*high[0]
            y = bottom+(1+rounded(np.sin(theta),.38))*.5*(top-bottom)
            sweep = .019*bell(t,.8,.105)*np.sin(theta)
            rings.append(np.column_stack((x,y,z-sweep)))
    pos,normals,wear,faces = closed_skin(rings,profile)
    return pos,normals,wear,faces


def sculpt(pos, normals, name):
    # Transform both the shell and the applied graphics in one continuous field.
    # This preserves the original artwork coordinates on the shaped surfaces.
    def deform(p):
        x,y,z = p.T
        if name in ('StockLower','Receiver','ButtPad','CheekPad','BoltSlot'):
            tail = ease(z,.185,.315)
            arc = bell(y,.063,.057)
            z = z+tail*(.017-.020*arc-.105*(y-.06))
            y = y + .025*bell(z,.219,.052)*(1-ease(y,-.018,.068))
            top = ease(y,.103,.145)
            y = y-top*(.019*ease(z,.239,.33)+.012*ease(-z,.163,.248))
            y += .005*top*bell(z,.192,.052)
            x = x*(1-.115*tail-.085*bell(z,.183,.058)*ease(y,.08,.143))
            x *= 1-.15*ease(y,.117,.14)-.19*(1-ease(y,-.017,.013))
        elif name == 'PistolGrip':
            z = z + .013*bell(y,-.06,.029) - .004*bell(y,-.005,.026)
            x *= .94+.11*bell(y,-.036,.031)
        elif name == 'Handguard':
            y -= .002*(1-ease(y,.034,.071))
            x *= 1-.06*ease(-z,.19,.23)
        elif name == 'SuppressorCollar':
            # Round the old square trim to match the shoulder.
            cy = y-.092
            f = (np.maximum(abs(cy),abs(x))+.0001)/(np.hypot(x,cy)+.0001)
            x *= f
            y = .092+cy*f
        return np.column_stack((x,y,z))

    p = pos.astype(float)
    # Push two perpendicular surface tangents through the deformation to
    # recover the normal without smoothing hard splits in the source art.
    n = normals.astype(float)
    axis = np.eye(3)[np.argmin(abs(n),axis=1)]
    t = np.cross(axis,n)
    b = np.cross(n,t)
    def diff(direction):
        return deform(p+direction*1e-6)-deform(p-direction*1e-6)
    out = np.cross(diff(t),diff(b))
    out /= np.maximum(np.linalg.norm(out,axis=1,keepdims=True),1e-30)
    return deform(p.copy()).astype('<f4'),out.astype('<f4')
