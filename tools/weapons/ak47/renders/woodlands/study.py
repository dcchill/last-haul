"""Static exterior illustration. Coordinates follow a 960-pixel artboard."""
import bpy as b,bmesh,os,math
from math import sin,cos,pi
from pathlib import Path
from mathutils import Vector
os.chdir(Path(__file__).parent)
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
def finish(label,image='',metal=.8,rough=.42,value=.04):
    m=b.data.materials.new(label);m.use_nodes=True
    tree=m.node_tree
    p=tree.nodes.get('Principled BSDF')
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    p.inputs['Base Color'].default_value=(value*.92,value,value*1.04,1)
    if image:
        for k,(suffix,key) in enumerate([('','Base Color'),('_rough','Roughness'),('_n','Normal')]):
            n=tree.nodes.new('ShaderNodeTexImage');n.location=(-890,420-k*340)
            n.image=b.data.images.load(os.path.abspath(image+suffix+'.png'))
            if k:n.image.colorspace_settings.name='Non-Color'
            o=n.outputs[0]
            if k==2:
                a=tree.nodes.new('ShaderNodeNormalMap');a.location=(-490,-300)
                tree.links.new(o,a.inputs[1]);o=a.outputs[0]
            tree.links.new(o,p.inputs[key])
    return m
steel=finish('Parker grey','Oxide')
wood=finish('Amber varnish','Chestnut',0)
red=finish('Oxblood','Resin',0)
black=finish('Satin',metal=.55,value=.015)
edge=finish('Burnish',rough=.32,value=.145)
dark=finish('Shadow',metal=.1,value=.005)
def point(a,y,c):return ((480-a)*.001,y*.001,(329-c)*.001)
def mesh(v,f,m,r=0,shine=False):
    data=b.data.meshes.new('Study')
    data.from_pydata([point(*i) for i in v],[],f)
    bm=bmesh.new();bm.from_mesh(data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(data);bm.free()
    obj=b.data.objects.new(m.name,data);s.collection.objects.link(obj)
    data.materials.append(m)
    if r:
        a=obj.modifiers.new('Catchlight','BEVEL');a.width=r*.001;a.segments=2 if r>=.8 else 1;a.harden_normals=True
        if shine:data.materials.append(edge);a.material=1
    obj.modifiers.new('Shading','WEIGHTED_NORMAL').keep_sharp=True
def loft(rows,m,r=0,shine=False):
    n=len(rows[0]);k=(len(rows)-1)*n
    f=[list(range(n)),list(range(k,k+n))]
    for j in range(0,k,n):
        for a in range(n):
            i=j+a;l=j+(a+1)%n
            f.append((i,l,l+n,i+n))
    mesh(sum(rows,[]),f,m,r,shine)
def paint(path,depth,m=steel,r=1,y=0,shine=False):
    loft([[(x,h,z) for x,z in path] for h in (y-depth/2,y+depth/2)],m,r,shine)
def tile(a,c,e,g,d,m=steel,r=1,y=0,shine=False):paint([(a,c),(e,c),(e,g),(a,g)],d,m,r,y,shine)
def sweep(rows,m=steel,p=1,r=.45,n=32,y=0):
    def curve(x):return math.copysign(abs(x)**p,x)
    loft([[(x,y+w*curve(cos(i*2*pi/n)),(u+v+(v-u)*curve(sin(i*2*pi/n)))/2) for i in range(n)] for x,u,v,w in rows],m,r)
def line(a,e,z,w,m=steel,y=0):sweep([(a,z-w,z+w,w),(e,z-w,z+w,w)],m,y=y)
def dab(x,z,w,y,m=steel,d=1.7):
    paint([(x+cos(i*pi/8)*w,z+sin(i*pi/8)*w) for i in range(16)],d,m,min(.55,d*.33),y)
# Broad, rounded fields of varnish
sweep([(661,304,345,14),(676,305,349,15),(711,309,361,15),(729,308,367,16),(744,304,372,17),(758,299,377,18),(772,298,382,19),(830,302,401,21),(885,306,415,21),(896,307,415,20),(902,308,409,19)],wood,.64,1)
paint([(899,307),(909,308),(914,312),(902,413),(897,417),(886,415)],39,black,3)
sweep([(249,298,328,15),(260,297,333,19),(302,300,336,21),(350,298,339,22),(399,295,340,21),(414,296,338,18)],wood,.61,2)
sweep([(248,282,296,13),(257,273,297,16),(306,270,298,18),(371,268,296,18),(382,270,295,16)],wood,.6,1.5)
for a in [268,313,358]:
    paint([(a,294),(a+24,294),(a+20,300),(a+6,301)],39,dark,1.2)
for a,u,v,w in [(244,279,331,37),(378,269,298,38),(407,293,341,43),(663,304,346,34)]:
    tile(a,u,a+6,v,w,steel,2,shine=True)
paint([(591,339),(646,339),(647,368),(663,395),(676,423),(673,429),(636,445),(630,440),(618,403),(599,370)],31,red,4)
for side in (-1,1):
    for i in range(19):
        t=i*2.8
        paint([(614+t*.43,377+t),(642+t*.43,370+t),(642+t*.43,371+t),(614+t*.43,378+t)],.65,black,.16,side*15.55)
# Central dark planes and arched highlights
paint([(411,292),(650,291),(668,305),(666,345),(414,338)],34,steel,1.45,shine=True)
sweep([(428,282,307,16),(452,274,307,18),(633,274,307,18),(640,275,307,18),(655,290,307,17),(660,299,307,16)],steel,.76,1)
tile(415,302,663,306,37,black,.9)
tile(420,305,658,308,36,steel,.65,shine=True)
paint([(383,298),(386,273),(393,266),(454,269),(458,294),(442,299)],33,steel,1.6)
tile(399,263,453,269,19,black,.8)
tile(439,261,457,266,30,steel,.7)
for side in (-1,1):
    y=side*17.4
    for x,z,w in [(427,325,2.4),(472,330,2.5),(533,325,2.6),(535,335,3.3),(548,331,3.4),(586,337,3.8),(653,317,2.5),(652,331,2.4),(393,273,4),(446,268,4)]:
        dab(x,z,w+1,y,black)
        dab(x,z,w,y+side*.85,steel)
    tile(484,321,508,334,2,black,1,y)
    tile(488,324,504,331,1.6,steel,.73,y+side)
    dab(735,325,3,side*16,black)
    dab(735,325,2.1,side*17,edge)
tile(413,309,488,318,6,steel,1.2,-19,True)
tile(420,310,478,314,4,black,.7,-22)
paint([(537,316),(625,311),(642,317),(640,326),(628,322),(537,321)],4,steel,1,19,True)
dab(638,319,6,21,black,3)
for x,z in [(639,319),(639,337)]:dab(x,z,5,-19,black,3)
tile(633,315,645,343,4,steel,1.8,-21)
tile(636,318,642,338,2,black,.65,-23)
# Curved fluting
def arc(t,u):return (301+(162+u)*cos(t),320+(162+u)*sin(t))
def stripe(a,e,u,w,d,m,y=0,r=.65):
    ts=[a+(e-a)*i/16 for i in range(17)]
    paint([arc(t,u) for t in ts]+[arc(t,u+w) for t in ts[::-1]],d,m,r,y)
stripe(.09,1.025,0,65,27,steel,r=1.45)
stripe(.946,1.031,-2,69,30,black,r=1)
stripe(1.015,1.04,-3,71,31,steel,r=.7)
for side in (-1,1):
    for u in [4,14,24,34,44,54]:
        stripe(.15,.952,u,5,3,steel,side*13.5,1.25)
    for t in [.18,.916]:
        for u in [8,52]:dab(*arc(t,u),1.65,side*15,black)
paint([(527,339),(548,340),(547,368),(541,370),(536,362),(529,362)],23,black,1)
paint([(544,341),(549,341),(549,369),(554,372),(583,372),(591,367),(594,360),(594,342),(598,342),(598,362),(594,370),(585,376),(551,376),(544,371)],14,steel,.75,shine=True)
paint([(575,341),(584,341),(587,350),(585,358),(578,365),(570,367),(577,362),(581,354)],8,steel,.85)

line(37,258,317,8)
line(68,104,317,11)
line(35,67,317,6,black)
line(81,253,327,2.1,black)
line(177,251,287,9)
for a,e in [(179,191),(207,211),(239,246)]:line(a,e,287,10,black)
paint([(66,310),(69,267),(82,267),(84,282),(102,301),(103,315),(94,315),(88,295),(79,287),(74,310)],16,steel,1)
for side in (-1,1):
    tile(67,262,82,281,5,steel,1,side*8)
    dab(74,290,2,side*8,dark)
    dab(178,295,5,side*12,edge)
    dab(178,295,3,side*13,black)
paint([(155,315),(159,284),(171,279),(184,281),(194,306),(194,325),(165,325)],23,steel,1.7)
paint([(158,287),(155,270),(160,264),(165,265),(169,271),(184,281),(172,295)],12,steel,1.5)
for j in [-1,1]:
    tile(155,265,165,283,4,black,1,j*7)
    for i in range(8):tile(399+i*4,262,400+i*4,264,2,edge,.22,j*8)
for a in [67,96,159,185,192]:line(a,a+4,317,12,steel)
# Continuous planar projection on broad faces, local unwrap on returns.
b.ops.object.select_all(action='SELECT')
b.context.view_layer.objects.active=list(s.objects)[0]
b.ops.object.convert(target='MESH')
b.ops.object.join()
o=b.context.object;o.name='Woodlands art study'
data=o.data
uv=data.uv_layers.new()
for f in data.polygons:
    n=f.normal
    a=max(range(3),key=lambda i:abs(n[i]))
    for i in f.loop_indices:
        x,y,z=data.vertices[data.loops[i].vertex_index].co
        uv.data[i].uv=((y if a==0 else x)*3.1+.5,(y if a==2 else z)*3.1+.5)
b.ops.object.shade_smooth_by_angle(angle=.65)
tr=o.modifiers.new("Export faces","TRIANGULATE")
b.ops.object.modifier_apply(modifier=tr.name)
print('TRIS',len(data.polygons))
b.ops.file.pack_all()
b.ops.export_scene.gltf(filepath=os.path.abspath('study.glb'),export_tangents=True,export_yup=True)
s.world=b.data.worlds.new('Overcast');s.world.use_nodes=True
s.world.node_tree.nodes.get('Background').inputs[0].default_value=(.14,.155,.176,1)
def aim(o,target):o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
def light(pos,col,power,width,height):
    b.ops.object.light_add(type='AREA',location=pos);a=b.context.object;aim(a,(0,0,0))
    a.data.shape='RECTANGLE';a.data.size=width;a.data.size_y=height;a.data.color=col;a.data.energy=power
light((.1,-.4,.66),(1,.86,.7),10,1.2,.24)
light((-.4,.24,.4),(.7,.85,1),12,.8,.15)
light((.25,-.56,-.22),(.72,.85,1),4,.76,.4)
light((.32,.5,.11),(1,.86,.64),5,.7,.28)
b.ops.mesh.primitive_plane_add(size=10,location=(0,0,-.187))
b.context.object.data.materials.append(finish('Slate',metal=0,rough=.86,value=.023))
b.ops.object.camera_add();cam=b.context.object;s.camera=cam
s.render.engine='CYCLES';s.cycles.samples=16;s.cycles.use_denoising=True
prefs=b.context.preferences.addons['cycles'].preferences
prefs.compute_device_type='OPTIX';prefs.get_devices()
for dev in prefs.devices:dev.use=dev.type=='OPTIX'
if any(dev.use for dev in prefs.devices):s.cycles.device='GPU'
s.view_settings.look='AgX - Medium High Contrast'
for name,pos,target,width,h in [('portrait',(.66,-1.18,.53),(0,0,-.03),.9,1000),('left',(0,-1,0),(0,0,-.02),.99,810),('right',(0,1,0),(0,0,-.02),.99,810),('detail',(-.54,-1,.45),(-.005,0,.01),.38,1050)]:
    s.objects.get("Plane").hide_render=name in ("left","right")
    cam.location=pos;aim(cam,target);cam.data.type='ORTHO';cam.data.ortho_scale=width
    s.render.resolution_x=2048;s.render.resolution_y=h
    s.render.filepath=os.path.abspath(name+'.png')
    if name=='portrait':b.context.preferences.filepaths.save_version=0;b.ops.wm.save_as_mainfile(filepath=os.path.abspath('Woodlands.blend'))
    b.ops.render.render(write_still=True)


