"""Builds a screen's hardware as real objects: 100 px = 1 unit, seen straight on, lit from the upper left."""
from where import REPO,WORK,HUMAN
import sys,math,random
import bpy,numpy as np,portrait as f
from mathutils import Vector
PH=REPO+'/art/textures/polyhaven/'; W=lambda x,y,z=0:((x-960)/100,(540-y)/100,z)
_c={}
BOX_PROJ=False   # True when textures must wrap round upright things as well
def tex(name,col=(1,1,1),scale=.25,rough=.5,metal=0,val=1,sat=.4,grime=.6,edge=True,key=None,worn=.05):
    k=(name,col,scale,rough,metal,val,sat,grime,edge,worn)
    if k in _c: return _c[k]
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; N=nt.nodes.new; L=nt.links.new; b=nt.nodes['Principled BSDF']
    g=N('ShaderNodeNewGeometry'); mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(scale,)*3; mp.inputs['Location'].default_value=(random.random()*5,random.random()*5,0); L(g.outputs['Position'],mp.inputs[0])
    t=N('ShaderNodeTexImage'); t.image=f.img(PH+f'{name}/{name}_diff_1k.jpg'); L(mp.outputs[0],t.inputs[0]); t.projection='BOX' if BOX_PROJ else 'FLAT'; t.projection_blend=.2; h=N('ShaderNodeHueSaturation'); h.inputs['Saturation'].default_value=sat; h.inputs['Value'].default_value=val; L(t.outputs[0],h.inputs['Color'])
    mu=N('ShaderNodeMix'); mu.data_type='RGBA'; mu.blend_type='MULTIPLY'; mu.inputs[0].default_value=1; L(h.outputs[0],mu.inputs[6]); mu.inputs[7].default_value=(*col,1)
    n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=.55; n.inputs['Detail'].default_value=8; n.inputs['Roughness'].default_value=.68; L(g.outputs['Position'],n.inputs['Vector']); r=N('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.36; r.color_ramp.elements[1].position=.62; r.color_ramp.elements[0].color=(1-grime,)*3+(1,); L(n.outputs[0],r.inputs[0])
    m2=N('ShaderNodeMix'); m2.data_type='RGBA'; m2.blend_type='MULTIPLY'; m2.inputs[0].default_value=1; L(mu.outputs[2],m2.inputs[6]); L(r.outputs[0],m2.inputs[7]); out=m2.outputs[2]
    if edge:   # paint worn to bare metal on the corners
        bv=N('ShaderNodeBevel'); bv.samples=4; bv.inputs[0].default_value=worn; d=N('ShaderNodeVectorMath'); d.operation='DOT_PRODUCT'; L(bv.outputs[0],d.inputs[0]); L(g.outputs['Normal'],d.inputs[1])
        n2=N('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=3.2; n2.inputs['Detail'].default_value=6; L(g.outputs['Position'],n2.inputs['Vector']); a=N('ShaderNodeMath'); a.operation='SUBTRACT'; a.inputs[0].default_value=1; L(d.outputs['Value'],a.inputs[1]); q=N('ShaderNodeMath'); q.operation='MULTIPLY'; L(a.outputs[0],q.inputs[0]); L(n2.outputs[0],q.inputs[1]); rr=N('ShaderNodeValToRGB'); rr.color_ramp.elements[0].position=.015; rr.color_ramp.elements[1].position=.06; L(q.outputs[0],rr.inputs[0])
        m3=N('ShaderNodeMix'); m3.data_type='RGBA'; L(rr.outputs[0],m3.inputs[0]); L(out,m3.inputs[6]); m3.inputs[7].default_value=(.42,.37,.31,1); out=m3.outputs[2]
    L(out,b.inputs['Base Color']); b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rough
    ni=N('ShaderNodeTexImage'); ni.image=f.img(PH+f'{name}/{name}_nor_gl_1k.jpg',True); L(mp.outputs[0],ni.inputs[0]); nm=N('ShaderNodeNormalMap'); nm.inputs[0].default_value=.8; nm.space='OBJECT'; 
    bw=N('ShaderNodeRGBToBW'); L(t.outputs[0],bw.inputs[0]); bp=N('ShaderNodeBump'); bp.inputs['Strength'].default_value=.5; bp.inputs['Distance'].default_value=.03; L(bw.outputs[0],bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal'])
    _c[k]=m; return m
def flat(col=(.02,.02,.022),rough=.4,metal=0,emit=None,coat=0,bump=0):
    k=('f',col,rough,metal,emit,coat,bump)
    if k in _c: return _c[k]
    m=f.mat('flat',col=col,rough=rough,metal=metal,emit=emit,coat=coat)
    if bump:
        nt=m.node_tree; g=nt.nodes.new('ShaderNodeNewGeometry'); n=nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=30; n.inputs['Detail'].default_value=6; b=nt.nodes.new('ShaderNodeBump'); b.inputs['Strength'].default_value=bump; b.inputs['Distance'].default_value=.02; nt.links.new(g.outputs['Position'],n.inputs['Vector']); nt.links.new(n.outputs[0],b.inputs['Height']); nt.links.new(b.outputs[0],nt.nodes['Principled BSDF'].inputs['Normal'])
    _c[k]=m; return m
def rr(w,h,r,n=8):
    r=min(r,w/2,h/2); p=[]
    for cx,cy,a0 in((w/2-r,h/2-r,0),(-w/2+r,h/2-r,90),(-w/2+r,-h/2+r,180),(w/2-r,-h/2+r,270)):
        for i in range(n+1): a=math.radians(a0+90*i/n); p.append((cx+r*math.cos(a),cy+r*math.sin(a)))
    return p
def slab(x,y,w,h,m,z=0,t=.15,r=.08,bevel=.03,rot=0,hole=None,wob=0):
    """Rounded plate; x,y,w,h in pixels. hole=(dx,dy,w,h,r) cuts an opening."""
    c=bpy.data.curves.new('s','CURVE'); c.dimensions='2D'; c.fill_mode='BOTH'; c.extrude=max(.001,t/2-bevel); c.bevel_depth=bevel; c.bevel_resolution=3; c.offset=-bevel
    def add(pts,rev=False):
        s=c.splines.new('POLY'); pts=pts[::-1] if rev else pts; s.points.add(len(pts)-1)
        for q,p in zip(s.points,pts): q.co=(p[0]+(random.uniform(-wob,wob)),p[1]+(random.uniform(-wob,wob)),0,1)
        s.use_cyclic_u=True
    add(rr(w/100,h/100,r))
    if hole: add([(p[0]+hole[0]/100,p[1]-hole[1]/100) for p in rr(hole[2]/100,hole[3]/100,hole[4])],True)
    o=bpy.data.objects.new('s',c); X=W(x+w/2,y+h/2,z+t/2); o.location=X; o.rotation_euler[2]=math.radians(rot); c.materials.append(m); bpy.context.collection.objects.link(o); return o
def screw(x,y,z,r=7):
    m=flat((.35,.32,.28),.35,1); o=f.prim('cylinder',W(x,y,z+.02),m,radius=r/100,depth=.05,vertices=24,bevel=.012); a=random.uniform(0,3)
    f.prim('cube',W(x,y,z+.043),flat((.01,.01,.01),.8),rot=(0,0,a),scale=(r/110,.012,.008),size=2)
def paint(kind='grey',**k):
    c=dict(grey=dict(name='metal_plate',col=(.55,.55,.62),val=.75),dark=dict(name='metal_plate',col=(.30,.30,.37),val=.6),olive=dict(name='painted_metal_shutter',col=(.5,.5,.42),val=.6),rust=dict(name='container_side',col=(.6,.42,.32),val=.6),wall=dict(name='factory_wall',col=(.32,.31,.36),val=.6),bench=dict(name='rough_concrete',col=(.3,.27,.25),val=.5),steel=dict(name='garage_floor',col=(.5,.5,.56),val=.7,metal=.5,rough=.42))[kind].copy()
    c.update(k); return tex(**c)
def plate(x,y,w,h,kind='grey',z=0,t=.14,r=.07,screws=True,sc=7,inset=18,**k):
    o=slab(x,y,w,h,paint(kind,**k),z,t,r)
    if screws: [screw(x+a,y+b,z+t,sc) for a in(inset,w-inset) for b in(inset,h-inset)]
    return o
def emitimg(path,strength=1.0,curve=None):
    m=bpy.data.materials.new('scr'); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=f.img(path); t.extension='CLIP'; nt.links.new(t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=strength; b.inputs['Base Color'].default_value=(.004,.005,.006,1); b.inputs['Roughness'].default_value=.12; b.inputs['Coat Weight'].default_value=.4; b.inputs['Coat Roughness'].default_value=.05; return m
def glass(x,y,w,h,m,z=0,bulge=.12,r=.25,n=36):
    """A curved tube face, optionally carrying a lit picture."""
    V=[];UV=[];F=[]; ww,hh=w/100,h/100
    for j in range(n+1):
        for i in range(n+1):
            u,v=i/n,j/n; X,Y=(u-.5)*2,(v-.5)*2; V.append((X*ww/2,Y*hh/2,bulge*(1-X*X)*(1-Y*Y)**1+0)); UV.append((u,v))
    for j in range(n):
        for i in range(n): a=j*(n+1)+i; F.append((a,a+1,a+n+2,a+n+1))
    o=f.mesh('g',np.array(V),F,np.array(UV,'f4'),F,m); o.location=W(x+w/2,y+h/2,z); return o
def crt(x,y,w,h,img=None,z=0,case='grey',bez=34,foot=0,strength=1.2,glow=None,r=.28,tint=(.01,.012,.014)):
    """Monitor whose glass covers exactly x,y,w,h."""
    slab(x-bez,y-bez,w+2*bez,h+2*bez+foot,paint(case),z,.42,.16,.06,hole=(0,-foot/2,w+22,h+22,r+.06))
    slab(x-15,y-15,w+30,h+30,flat((.012,.012,.014),.35),z+.02,.30,r+.1,.05,hole=(0,0,w-4,h-4,r))
    glass(x-6,y-6,w+12,h+12,emitimg(img,strength) if img else flat(tint,.1,coat=.5,emit=glow),z+.03,.12)
    if foot:
        led=flat((0,0,0),emit=(5,2.2,.5)); f.prim('cylinder',W(x+w-10,y+h+bez/2+foot/2+6,z+.43),led,radius=.06,depth=.06,vertices=20)
        for i in range(3): f.prim('cylinder',W(x+26+i*44,y+h+bez/2+foot/2+6,z+.46),flat((.03,.03,.03),.4),radius=.13,depth=.12,vertices=28,bevel=.02)
def paper(x,y,w,h,z=0,rot=0,col=(.62,.55,.42),clip=None):
    n=30; V=[];F=[]; rng=random.Random(int(x+y)); a,b=rng.random()*6,rng.random()*6
    for j in range(n+1):
        for i in range(n+1):
            u,v=i/n-.5,j/n-.5; V.append((u*w/100,v*h/100,.03+.05*(abs(u*2)**4*(.5+.5*math.sin(a+v*4))+abs(v*2)**5*.6)+.012*math.sin(u*7+b)*math.sin(v*5+a)))
    for j in range(n):
        for i in range(n): k=j*(n+1)+i; F.append((k,k+1,k+n+2,k+n+1))
    m=f.mat('paper',col=col,rough=.85); nt=m.node_tree; N=nt.nodes.new; L=nt.links.new; g=N('ShaderNodeNewGeometry'); n1=N('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value=.8; n1.inputs['Detail'].default_value=9; n1.inputs['Roughness'].default_value=.7; L(g.outputs['Position'],n1.inputs['Vector']); q=N('ShaderNodeValToRGB'); q.color_ramp.elements[0].position=.33; q.color_ramp.elements[1].position=.60
    col=tuple(c*.62 for c in col); q.color_ramp.elements[0].color=(col[0]*.62,col[1]*.55,col[2]*.45,1); q.color_ramp.elements[1].color=(*col,1); L(n1.outputs[0],q.inputs[0]); L(q.outputs[0],nt.nodes['Principled BSDF'].inputs['Base Color']); n2=N('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=2.2; n2.inputs['Detail'].default_value=10; L(g.outputs['Position'],n2.inputs['Vector']); bb=N('ShaderNodeBump'); bb.inputs['Strength'].default_value=.35; bb.inputs['Distance'].default_value=.05; L(n2.outputs[0],bb.inputs['Height']); L(bb.outputs[0],nt.nodes['Principled BSDF'].inputs['Normal'])
    o=f.mesh('p',np.array(V),F,None,None,m); o.location=W(x+w/2,y+h/2,z); o.rotation_euler[2]=math.radians(rot)
    if clip=='tape':
        for s in(-1,1): t=slab(x+w/2+s*w*.36-45,y-14,90,32,flat((.5,.43,.27),.45),z+.07,.012,.01,.003,rot=s*7+3)
    if clip=='bull':
        slab(x+w/2-70,y-34,140,52,flat((.03,.03,.03),.35),z+.06,.12,.03,.03); f.curve([W(x+w/2-34,y-24,z+.2),W(x+w/2-20,y+2,z+.22),W(x+w/2+20,y+2,z+.22),W(x+w/2+34,y-24,z+.2)],.025,flat((.6,.6,.6),.2,1))
    return o
def button(x,y,w,h,lit=False,z=0,col=None):
    slab(x-9,y-9,w+18,h+18,flat((.015,.015,.018),.45),z,.12,.10,.03)
    c=col or ((.72,.31,.06) if lit else None); slab(x,y,w,h,flat((.25,.12,.03),.35,coat=.3,emit=tuple(v*1.15 for v in c)) if lit or col else flat((.085,.085,.10),.42,bump=.1),z+.08,.2,.09,.05)
def lamp(x,y,col=(1,.45,.12),on=True,r=9,z=0,k=1.6):
    f.prim('cylinder',W(x,y,z+.03),flat((.25,.23,.2),.35,1),radius=r/100*1.4,depth=.08,vertices=32,bevel=.02); f.prim('uv_sphere',W(x,y,z+.07),flat(tuple(.4*c for c in col) if on else (.05,.03,.02),.15,emit=tuple(k*c for c in col) if on else None,coat=1),radius=r/100,scale=(1,1,.6))
def tape(x,y,w,h=40,col=(.02,.022,.03),z=0,rot=0): return slab(x,y,w,h,flat(col,.35,coat=.2,bump=.06),z,.025,.02,.006,rot=rot)
def cable(pts,r=.05,col=(.015,.015,.017),z=.1): return f.curve([W(a,b,z+random.uniform(0,.12)) for a,b in pts],r,flat(col,.45))
def cardboard(x,y,w,h,z=0,rot=0,hole=True,col=(.40,.27,.15)):
    slab(x,y,w,h,flat(col,.9,bump=.25),z,.03,.10,.008,rot=rot)
    if hole: f.prim('cylinder',W(x+w/2,y+26,z+.035),flat((.5,.42,.3),.4,1),radius=.13,depth=.02,vertices=32); f.prim('cylinder',W(x+w/2,y+26,z+.048),flat((.005,.005,.005),1),radius=.07,depth=.01,vertices=32)
def point(x,y,z,power,col=(1,1,1),size=.3):
    l=bpy.data.lights.new('p','POINT'); l.energy=power; l.color=col; l.shadow_soft_size=size; o=bpy.data.objects.new('p',l); o.location=W(x,y,z); bpy.context.collection.objects.link(o)
def begin(spp=24,transparent=False,scale=1.0,key=1.0,warm=(1,.78,.55),cool=(.45,.75,1)):
    _c.clear(); random.seed(4); s=f.setup(int(1920*scale),int(1080*scale),spp); s.render.film_transparent=transparent; s.view_settings.view_transform='Standard'; s.view_settings.look='None'
    c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=19.2; o=bpy.data.objects.new('c',c); o.location=(0,0,20); bpy.context.collection.objects.link(o); s.camera=o
    s.world.node_tree.nodes['Background'].inputs[1].default_value=.10
    f.area((-9,9,7),(-1,0,0),2.2,5200*key,warm); f.area((11,-4,6),(3,0,0),2,900*key,cool); return s
def wall(kind='wall',**k): slab(-60,-60,2040,1200,paint(kind,edge=False,**k),-.2,.2,0,.001)
def end(s,out): s.render.filepath=out; s.render.image_settings.file_format='PNG'; bpy.ops.render.render(write_still=True)

def shell_model(x,ybase,hpx,yaw,z=0,path=REPO+'/art/characters/courier_tripo/source/courier.glb'):
    """Stands the real game model in front of the camera, feet at ybase, hpx tall."""
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path); new=[o for o in bpy.data.objects if o not in old]; arm=[o for o in new if o.type=='ARMATURE'][0]
    act=[a for a in bpy.data.actions if a.name.startswith('idle')][-1]; [arm.animation_data.nla_tracks.remove(t) for t in list(arm.animation_data.nla_tracks)]; arm.animation_data.action=act; arm.animation_data.action_slot=act.slots[0]; bpy.context.scene.frame_set(20)
    e=bpy.data.objects.new('piv',None); bpy.context.collection.objects.link(e); e.rotation_mode='XYZ'
    from mathutils import Matrix
    k=hpx/100/.97; e.matrix_world=Matrix.Translation(W(x,ybase,z))@Matrix.Rotation(-math.pi/2,4,'X')@Matrix.Rotation(math.radians(yaw),4,'Z')@Matrix.Scale(k,4)
    r=arm
    while r.parent: r=r.parent
    r.parent=e
    for o in new:
        if o.type=='MESH':
            if o.name.startswith('Icosphere') or o.dimensions[0]>1.5*1.0 and 'tripo' not in o.name: o.hide_render=True
            for p in o.data.polygons: p.use_smooth=True
