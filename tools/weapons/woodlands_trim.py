"""Decorative relief for the Woodlands exterior meshes. All coordinates here
are fractions of the individual art shell. No placement metadata is changed.
"""
import numpy as np

# Sheet-metal stamp, moulded insert, border and diagonal rib profiles.
CAST = [(-1,-.65),(-.86,-1),(.76,-1),(1,-.42),(1,.7),(.88,1),(-.78,1),(-1,.35)]
INLAY = [(-1,-.76),(-.9,-1),(.56,-1),(1,.66),(.91,1),(-.67,1),(-1,.55)]
RIB = [(-1,-.88),(-.66,-1),(.69,-1),(1,-.87),(1,.82),(.61,1),(-.69,1),(-1,.78)]

# Elliptical inset, edge moulding, and the small depressed centre of a stud.
RIM = [(.97,-1.4),(1,.05),(.955,.67),(.91,.8),(.855,.77),(.79,.3),(.73,.22)]
STUD = [(.96,-1.2),(1,.32),(.89,.96),(.65,1),(.48,.81),(.39,.35)]
RIDGE = [(.96,-1.5),(1,.05),(.91,.62),(.68,.94),(.46,1)]


def motifs(family, label, aspect):
    """Art direction by silhouette. Order is centre, half-span, slant, section."""
    if 'grip' in label and aspect < 1.3:
        for y in np.linspace(.23,.67,7):
            yield (.49+(y-.46)*.37,y,.205,.016,-.045,RIB,RIDGE)
    elif family == 'parallax':
        yield (.46,.49,.32,.26,.023,INLAY,RIM)
        for x in np.linspace(.19,.31,5):
            yield (x,.48,.006,.17,.012,RIB,RIDGE)
        yield (.86,.53,.065,.25,0,CAST,RIM)
    elif family in ('pistol','m1911'):
        if 'action' in label:
            for x in np.linspace(.085,.265,9):
                yield (x,.49,.006,.22,.019,RIB,RIDGE)
            yield (.67,.49,.20,.115,.02,INLAY,RIM)
        else:
            yield (.24,.39,.117,.245,.035,CAST,RIM)
            for y in np.linspace(.28,.51,6):
                yield (.24+(y-.39)*.15,y,.073,.009,0,RIB,RIDGE)
    elif family in ('rem700','coachgun','shotgun','rifle','m4'):
        yield (.424,.734,.054,.098,0,CAST,RIM)
    elif family == 'smg':
        yield (.62,.46,.195,.235,.025,CAST,RIM)
        for x in np.linspace(.12,.30,6):
            yield (x,.52,.008,.19,.018,RIB,RIDGE)
    elif family in ('ar15','galil'):
        yield (.49,.48,.295,.204,-.017,CAST,RIM)
        for x in (.115,.87):
            yield (x,.48,.012,.012,0,None,STUD)
    else:
        yield (.49,.49,.24,.15,.024,INLAY,RIM)


def decorate(v, f, family, label, soft, palette, target, rings):
    """Project trim onto broad exterior faces. Reject gaps and steep curvature."""
    size = np.ptp(v,axis=0)
    width = int(np.argmin(size))
    if width == 1 or target < 870 or min(size) <= 0:
        return
    order = [2,1,0] if width == 0 else [0,1,2]
    extent = size[order]
    aspect = extent[0]/extent[1]
    if aspect < 1.12 and 'grip' not in label and not palette:
        return
    if any(k in label for k in ('glass','lens','coating','indicator','wood','tube','sight','rail')):
        return
    local = (v-v.min(0))[:,order]/extent
    a,b,c = local[f].transpose(1,0,2)
    u,w = b-a,c-a
    det = u[:,0]*w[:,1]-u[:,1]*w[:,0]
    valid = abs(det)>1e-10
    a,u,w,det = a[valid],u[valid],w[valid],det[valid]
    if not len(det):
        return

    def depths(x,y):
        s = ((x-a[:,0])*w[:,1]-(y-a[:,1])*w[:,0])/det
        t = ((y-a[:,1])*u[:,0]-(x-a[:,0])*u[:,1])/det
        keep = (s>=-1e-6)&(t>=-1e-6)&(s+t<=1.000001)
        hits = (a[:,2]+s*u[:,2]+t*w[:,2])[keep]
        return (hits.min(),hits.max()) if len(hits) else (np.nan,np.nan)

    for x,y,rx,ry,lean,path,section in motifs(family,label,aspect):
        if path is None:
            theta = np.arange(16)*np.pi/8
            path = np.stack([np.cos(theta),np.sin(theta)],1)
            ry = rx*aspect
        rise = min(.049*extent[2],.41*min(rx*extent[0],ry*extent[1]))
        boundary = np.array(path)*[rx,ry]
        boundary[:,0] += lean*np.array(path)[:,1]
        samples = np.array([depths(x+dx,y+dy) for dx,dy in boundary]+[depths(x,y)])
        for side in (0,1):
            z = samples[:,side]
            if not np.isfinite(z).all() or np.ptp(z)*extent[2] > rise*3.5:
                continue
            centre = z.mean()
            sign = 2*side-1
            if (centre-.5)*sign < .21:
                continue
            loops = [np.column_stack(((boundary*scale+[x,y])*extent[:2],
                                      (z[:-1]*scale+z[-1]*(1-scale))*extent[2]+h*rise*sign))
                     for scale,h in section]
            verts,faces = rings(np.array(loops))
            if (width==0)==(side==1):
                faces = faces[:,::-1]
            yield verts[:,order]+v.min(0),faces

