"""JCC issue. One shared print sheet, narrow woven goods and bar-tacked PALS."""
from PIL import Image, ImageDraw
import numpy as np

import press
import form
from form import at, cap, label, stock, surface, unit, uv_grid

CLOTH = dict(j_canvas='756950', j_tan='928260', j_web='514c3b', j_trim='39372d',
             j_edge='a5916d', j_pad='2c2d2b')
for name, color in CLOTH.items():
    stock(name, color, .84, 0, 1)
stock('j_shell', '514f43', .58)
stock('j_poly', '313234', .49)
stock('j_metal', '444648', .36, .72)
stock('j_lens', '263340', .115, .27)

# Texture windows include a bleed margin on the outside, for the lower mips.
WINDOWS = dict(shield=(8, 8, 320, 320), wings=(344, 8, 496, 310),
               flag=(8, 344, 352, 198), serial=(376, 344, 352, 154),
               cross=(744, 344, 256, 256), tablet=(8, 696, 640, 320),
               radio=(664, 806, 352, 210))
for i, key in enumerate("123456789*0#"):
    WINDOWS["key"+key] = (856+i%3*56, 8+i//3*78, 48, 70)
for i, name in enumerate(CLOTH):
    WINDOWS[name] = (8+i%4*167, 559+i//4*66, 151, 54)


def rect(name):
    x, y, w, h = WINDOWS[name]
    return tuple(v/1024 for v in (x+.5, y+.5, x+w-.5, y+h-.5))


def mark(name, pos, w, h, angles=(0, 0, 0), mat='patch'):
    if name in ('wings', 'shield', 'tablet'):
        # Letterbox the print instead of stretching the star to the panel.
        _, _, tw, th = WINDOWS[name]
        fit = min(w/tw, h/th)
        w, h = tw*fit, th*fit
    label(pos, w, h, rect(name), angles, mat)


def strap(mat, path, width, thickness=3, axis=(1, 0, 0)):
    """Sweep a flat tape with a small rolled selvedge. The frame follows the tape."""
    p = np.asarray(path, dtype=float)
    t = unit(np.gradient(p, axis=0))
    normal = unit(np.cross(t, axis))
    side = unit(np.cross(normal, t))
    w, d = width*.5, thickness*.5
    b = min(d*.54, w*.16)
    section = [(w-b,d), (-w+b,d), (-w,d-b), (-w,b-d), (b-w,-d),
               (w-b,-d), (w,b-d), (w,d-b), (w-b,d)]
    q = np.stack([p+s*side+n*normal for s, n in section], 1)
    surface(mat, q, wrap=True)
    cap(mat, q[0], False)
    cap(mat, q[-1], True)


def pals(pos, width, mat='j_web', height=24):
    """One row of 38 mm loops, pulled into the panel at each bar tack."""
    count = max(1, round(width/38))
    with at(pos):
        for i in range(count):
            x = width*((i+np.array([0,.1,.49,.9,1]))/count-.5)
            z = np.array([1.6,3.7,5.3+.65*np.sin(i*1.72),3.55,1.6])
            # The back is buried in the gusset. Return the top and bottom edges into it.
            rows = [(-.5,-5),(-.5,-1),(-.46,0),(.46,0),(.5,-1),(.5,-5)]
            points = np.array([np.column_stack((x, np.full(5,y*height), z+off))
                               for y, off in rows])
            uv = uv_grid(5, 6, rect(mat)) if mat in CLOTH else None
            if uv is not None:
                a,b,c,d = rect(mat)
                uv[:,:,0] = a+(c-a)*np.array([0,.1,.49,.9,1])
                uv[:,:,1] = (d+(b-d)*np.array([0,.04,.1,.9,.96,1]))[:,None]
            surface(mat, points, uv)


def check_insignia(key, vertices, triangles):
    """Compare the longest and shortest stretch of each print, including on curved pads."""
    uv = vertices[:,10:12]
    for name in ('shield','wings','tablet'):
        u0,v0,u1,v1 = rect(name)
        inside = ((uv >= (u0,v0)) & (uv <= (u1,v1))).all(axis=1)
        if not inside.any():
            continue
        faces = triangles[inside[triangles].all(axis=1)]
        texels, xyz = uv[faces], vertices[faces,:3]
        axes = np.linalg.solve(texels[:,1:]-texels[:,:1], xyz[:,1:]-xyz[:,:1])
        scale = np.linalg.svd(axes, compute_uv=False)
        assert np.all(scale[:,0] < 1.01*scale[:,1]), (key, name, 'distorted insignia')


def finish(key, *, dyed_tape=False):
    """Bake short-range contact at webbing, gasket and shell joins, in model space."""
    vertices = np.concatenate([v for v,_ in form.surfaces])
    for v,t in form.surfaces:
        if v[0,9] >= .5 and key!='helmet_haha':
            check_insignia(key,v,t)
    p,n = vertices[:,:3],vertices[:,3:6]
    tris = np.concatenate([v[t,:3] for v,t in form.surfaces])
    a,b,c = tris.transpose(1,0,2)
    area = np.linalg.norm(np.cross(b-a,c-a),axis=1)*.5
    assert area.min()>1e-7, (key, 'degenerate triangles')
    # Sample surface area, not vertex count. This keeps fine bevels from turning black.
    pitch = np.clip(np.ptp(p,axis=0).max()/205, .7, 2.8)
    base = p.min(axis=0)-pitch*13
    grid = np.zeros(np.ceil((p.max(axis=0)-base)/pitch+13).astype(int),bool)
    rng = np.random.default_rng(2479)
    for i in range(0,len(area),2048):
        idx = np.repeat(np.arange(i,min(i+2048,len(area))),np.ceil(area[i:i+2048]*3/pitch**2).astype(int))
        u,v = rng.random((2,len(idx),1))
        t = np.sqrt(u)
        q = (1-t)*a[idx]+t*((1-v)*b[idx]+v*c[idx])
        grid[tuple(((q-base)/pitch).astype(int).T)] = True
    access = np.zeros(len(p))
    origin = (p-base)/pitch + n*1.04
    for i in range(32):
        z = (i+.5)/16-1
        r = np.sqrt(1-z*z)
        ray = np.array([r*np.cos(i*2.4),r*np.sin(i*2.4),z])
        dot = np.sum(n*ray,axis=1)
        facing = dot>.04
        xy = origin[facing]
        visible = np.ones(len(xy))
        for dist in (1.15,2.2,3.5,5,7,10):
            hit = grid[tuple((xy+ray*dist).astype(int).T)]
            visible[hit] = np.minimum(visible[hit],dist/12)
        access[facing] += (1-visible)*dot[facing]/8
    start = 0
    for v,_ in form.surfaces:
        # Printed faces carry the same occlusion, with the atlas supplying their dye.
        if not dyed_tape:
            v[v[:,9]>=.5,6:9] = 1
        v[:,6:9] *= 1-.48*np.clip(access[start:start+len(v),None],0,1)
        start += len(v)
    return form.finish(key)


def artwork():
    out = Image.new("RGB", (1024, 1024), "#2c2d29")
    rng = np.random.default_rng(2479)
    insignia = Image.open("Documentation/Lore/JCC_Federal_Shield_Flat.png").convert("RGBA")
    # Separate the three thread colours from the navy ground for the field stencil.
    r,g,b,a = np.array(insignia, dtype=int).transpose(2,0,1)
    mask = Image.fromarray(np.minimum(a, np.clip((r-74)*3,0,255)).astype("uint8"))
    # Ignore almost transparent fringe pixels when measuring the actual embroidery.
    motif = mask.crop(mask.point(lambda v: 255 if v>128 else 0).getbbox())
    faded = "#bcb297"
    for key,(x,y,w,h) in WINDOWS.items():
        tile = Image.new('RGB',(w,h),'#292e31')
        d = ImageDraw.Draw(tile)

        def text(xy, size, s, color=faded, mono=True):
            d.text(xy, s, font=press.face(size,mono), anchor="mm", fill=color)

        if key == "shield":
            logo = insignia.crop(insignia.getchannel("A").point(lambda v: 255 if v>128 else 0).getbbox())
            logo.thumbnail((w-40,h-19), Image.Resampling.LANCZOS)
            tile.paste(logo,((w-logo.width)//2,(h-logo.height)//2),logo)
            tile = Image.blend(tile,Image.new("RGB",tile.size,"#473f34"),.31)
        elif key == "wings":
            stamp = motif.copy()
            stamp.thumbnail((w-48,h-42),Image.Resampling.LANCZOS)
            tile.paste(faded,((w-stamp.width)//2,(h-stamp.height)//2,
                              (w-stamp.width)//2+stamp.width,(h-stamp.height)//2+stamp.height),stamp)
        elif key == "flag":
            for j in range(7):
                d.rectangle((6,5+29*j,w-6,18+29*j),fill=faded)
            d.rectangle((6,5,148,106),fill="#232631")
            for j in range(9):
                for k in range(6-j%2):
                    xx,yy = 18+k*23+(j%2)*11,12+j*11
                    d.regular_polygon((xx,yy,4),5,fill=faded)
        elif key == "serial":
            text((176,48),54,"JCC-2479")
            for j in range(3):
                u = 110+j*47
                d.polygon([(u,85),(u+27,85),(u+6,132),(u-21,132)],fill="#928974")
        elif key == "cross":
            d.rectangle((0,0,255,255),fill="#8b3928")
            for xx,yy in [(36,89),(89,36)]:
                d.rectangle((xx,yy,255-xx,255-yy),fill="#d8ccb0")
        elif key == 'tablet':
            d.rectangle((0,0,w,h),fill="#17242e")
            for j in range(15,h,28):
                d.line((0,j,w,j),fill="#23303b")
            for j in range(12,w,28):
                d.line((j,0,j,h),fill="#23303b")
            text((320,40),26,"FIELD OS","#adc8cd")
            stamp = motif.copy()
            stamp.thumbnail((w-48,208),Image.Resampling.LANCZOS)
            left = (w-stamp.width)//2
            tile.paste("#c4d0d3",(left,73,left+stamp.width,73+stamp.height),stamp)
            for xx in [18,w-18]:
                for yy in [19,h-19]:
                    d.line((xx,yy,xx+np.sign(320-xx)*27,yy),fill="#859b98",width=3)
                    d.line((xx,yy,xx,yy+np.sign(160-yy)*13),fill="#859b98",width=3)
        elif key == 'radio':
            d.rectangle((0,0,w,h),fill="#859d98")
            text((166,47),35,"JCC    SEC",press.INK)
            text((174,108),54,"CH  07",press.INK)
            for j in range(13):
                d.rectangle((26+j*23,182-j*2,40+j*23,189),fill=press.INK)
        elif key.startswith('key'):
            text((24,34),44,key[3:])
        else:
            # Twill tape with a narrow lock stitch along both edges and rubbed loop centres.
            base = np.array(list(bytes.fromhex(CLOTH[key])),float)
            v,u = np.indices((h,w))
            e = np.minimum(u,w-1-u)
            f = np.minimum(v,h-1-v)
            tone = 1+.074*np.sin(u*2.4)+.05*np.cos(v*3.5)+.1*np.sin(u*np.pi/w)
            tone -= .31*(e<7)+.13*(f<5)
            tone += .27*((f==7)&(u%12<7))+.44*((e<4)&(v%4<2))
            tile = Image.fromarray((tone[...,None]*base).astype("uint8"))
        if key in ('shield','flag','wings','serial','cross'):
            d = ImageDraw.Draw(tile)
            d.rectangle((3,3,w-4,h-4),outline="#161916",width=5)
            for j in range(10,w-12,12):
                for k in (8,h-9):
                    d.line((j,k,j+7,k),fill="#887e68",width=2)
            for j in range(11,h-12,12):
                for k in (8,w-9):
                    d.line((k,j,k,j+7),fill="#887e68",width=2)
        # Fine fibre breakup in the print itself helps the stitching survive inspection.
        pixels = np.asarray(tile)*rng.normal(1,.085 if key!='tablet' else .02,(h,w,1))
        pad = np.pad(pixels.clip(0,255).astype("uint8"),((4,4),(4,4),(0,0)),mode='edge')
        out.paste(Image.fromarray(pad),(x-4,y-4))
    press.save("jcc_issue", out)
