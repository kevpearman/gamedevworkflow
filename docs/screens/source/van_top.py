"""The van from the game's own camera: 35 degrees down, 128 pixels to the metre. Metres here, z up, y away from the viewer."""
from where import REPO,WORK
import sys
import hardware
from hardware import *
from van import crew,box,ph,gp
from mathutils import Matrix
hardware.BOX_PROJ=True
OUT=WORK+'/b/'; D=WORK+'/p/'; PPM=128; EL=math.radians(35); CY=.10; CX=0
def px(x,y,z=0): return 960+(x-CX)*PPM, 540-PPM*((y-CY)*math.sin(EL)+z*math.cos(EL))   # where a point lands on screen
MT={}
def mt(kind,**k):
    c=dict(shell=dict(name='container_side',col=(.62,.50,.36),val=.62,scale=.45,grime=.6,rough=.45),wall=dict(name='garage_floor',col=(.40,.43,.47),val=.72,scale=.45,grime=.6),floor=dict(name='metal_plate',col=(.40,.36,.33),val=.62,scale=.7,grime=.75,rough=.42,metal=.3),steel=dict(name='garage_floor',col=(.5,.5,.55),val=.65,scale=.5,metal=.5,rough=.42),olive=dict(name='painted_metal_shutter',col=(.45,.47,.38),val=.62,scale=.5),dark=dict(name='metal_plate',col=(.22,.22,.27),val=.6,scale=.8),wood=dict(name='rough_concrete',col=(.34,.20,.11),val=.7,scale=1.2,sat=1,grime=.5),road=dict(name='rough_concrete',col=(.20,.21,.27),val=.55,scale=.22,grime=.75,edge=False,rough=.2))[kind].copy()
    c.setdefault('worn',.012); c.update(k); return tex(**c)
def bx(x0,x1,y0,y1,z0,z1,m,bev=.012,rot=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),rotation=(0,0,math.radians(rot))); o=bpy.context.object; o.scale=(x1-x0,y1-y0,z1-z0); bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(m)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=2
    return o
def cyl(x,y,z,r,d,m,axis='z',v=36,bev=.008): return f.prim('cylinder',(x,y,z),m,rot=dict(z=(0,0,0),y=(math.pi/2,0,0),x=(0,math.pi/2,0))[axis],radius=r,depth=d,vertices=v,bevel=bev)
def onwall(fn,x,y,z,k,tilt=0,yaw=0):
    """Runs a front-view builder (pixels, centred on 960,540) and stands the result upright. k = metres per 100 pixels."""
    old=set(bpy.data.objects); fn(); new=[o for o in bpy.data.objects if o not in old]; e=bpy.data.objects.new('w',None); bpy.context.collection.objects.link(e); bpy.context.view_layer.update()
    for o in new:
        if o.parent is None: o.parent=e
    e.matrix_world=Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(yaw),4,'Z')@Matrix.Rotation(math.pi/2-math.radians(tilt),4,'X')@Matrix.Scale(k,4); return e
def place(new,x,y,z,yaw,k,o0):
    e=bpy.data.objects.new('p',None); bpy.context.collection.objects.link(e)
    for o in new:
        if o.parent is None or o.parent not in new: o.parent=e
    e.matrix_world=Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(yaw),4,'Z')@Matrix.Scale(k,4)@Matrix.Translation(-Vector(o0)); return e
def prop(path,x,y,z=0,yaw=0,h=None,k=1):
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path); new=[o for o in bpy.data.objects if o not in old]; lo,hi=box(new); kk=h/(hi[2]-lo[2]) if h else k
    return place(new,x,y,z,yaw,kk,((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]))
SIT=[('upperleg01.L',(1,0,0),-84),('upperleg01.R',(1,0,0),-84),('lowerleg01.L',(1,0,0),82),('lowerleg01.R',(1,0,0),82)]; ARM=lambda a,b:[('upperarm01.L',(1,0,0),-a),('upperarm01.R',(1,0,0),-a),('lowerarm01.L',(1,0,0),-b),('lowerarm01.R',(1,0,0),-b)]
def person(name,x,y,z,yaw,pose=(),**kw):
    import people,copy
    sp=copy.deepcopy(people.PEOPLE[name]); sp['pose']=list(pose); sp['shoes']='shoes01'; sp['extras']=[e for e in sp['extras'] if getattr(e,'__name__','') not in('stubble','sockets','beard')]; sp.update(kw)
    f.EXPR.update(people.EXPR); old=set(bpy.data.objects); f.person(sp,'neutral'); new=[o for o in bpy.data.objects if o not in old]; lo,hi=box(new); return place(new,x,y,z,yaw,1.0,(0,0,lo[2]))
def shell(x,y,z,yaw,h=1.78):
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=REPO+'/art/characters/courier_tripo/source/courier.glb'); new=[o for o in bpy.data.objects if o not in old]; arm=[o for o in new if o.type=='ARMATURE'][0]
    act=[a for a in bpy.data.actions if a.name.startswith('idle')][-1]; [arm.animation_data.nla_tracks.remove(t) for t in list(arm.animation_data.nla_tracks)]; arm.animation_data.action=act; arm.animation_data.action_slot=act.slots[0]; bpy.context.scene.frame_set(20)
    for o in new:
        if o.type=='MESH':
            if 'tripo' not in o.name: o.hide_render=True
            for p in o.data.polygons: p.use_smooth=True
    return place(new,x,y,z,yaw,h/.97,(0,0,0))
def pt(x,y,z,p,col,size=.08):
    l=bpy.data.lights.new('p','POINT'); l.energy=p; l.color=col; l.shadow_soft_size=size; o=bpy.data.objects.new('p',l); o.location=(x,y,z); bpy.context.collection.objects.link(o)
def sp(loc,at,p,col,ang=60,size=.1,blend=.6):
    l=bpy.data.lights.new('s','SPOT'); l.energy=p; l.color=col; l.spot_size=math.radians(ang); l.spot_blend=blend; l.shadow_soft_size=size; o=bpy.data.objects.new('s',l); o.location=loc; o.rotation_euler=(Vector(at)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); bpy.context.collection.objects.link(o)
def wire(pts,r=.014,col=(.015,.015,.017)): return f.curve(pts,r,flat(col,.45))
def rack(x,y,seed,reels=False,w=.64,h=2.0):
    """A server rack: units with rows of lights, or a tape machine in the top half."""
    r=random.Random(seed); body=mt('dark',val=.75); bx(x-w/2,x+w/2,y-.34,y+.34,0,h,body,.02); yf=y-.345; z=h-.1
    if reels:
        bx(x-w/2+.05,x+w/2-.05,yf-.02,yf,h-.86,h-.08,flat((.30,.29,.26),.35,.6,bump=.1),.01)
        for q in(-1,1):
            cyl(x+q*.14,yf-.04,h-.30,.125,.03,flat((.05,.03,.02),.35),'y',40,.004); cyl(x+q*.14,yf-.06,h-.30,.05,.03,flat((.5,.48,.44),.3,1),'y',24,.004)
        bx(x-.2,x+.2,yf-.035,yf-.02,h-.74,h-.56,flat((.01,.02,.02),.2,emit=(.02,.16,.22)),.004); z=h-.92
    while z>.18:
        hh=r.choice((.07,.10,.14)); bx(x-w/2+.05,x+w/2-.05,yf-.018,yf,z-hh+.012,z,flat(r.choice(((.05,.05,.06),(.11,.11,.12),(.16,.15,.13))),.4,.5),.004); c=r.choice(((.15,1.7,2.6),(.15,1.7,2.6),(.3,2.4,.6),(3.2,1.3,.2)))
        for i in range(10):
            if r.random()<.62: bx(x-w/2+.09+i*.046,x-w/2+.112+i*.046,yf-.026,yf-.016,z-hh*.62,z-hh*.62+.018,flat((0,0,0),emit=c if r.random()<.85 else (3,.9,.15)),0)
        z-=hh+.012
def tube(a,b,col,r=.014): return f.curve([a,b],r,flat((0,0,0),emit=col))
X0,X1,Y0,Y1,ZT=-6.0,6.35,-2.9,2.9,2.25
AMB=(1,.50,.17); CYA=(.22,.75,1); GRN=(.28,1,.42)
def van(sc,spp,pell=True):
    s=begin(spp,scale=sc,key=0); 
    for o in [o for o in bpy.data.objects if o.type=='LIGHT']: bpy.data.objects.remove(o)
    w=s.world.node_tree.nodes['Background']; w.inputs[0].default_value=(.16,.20,.42,1); w.inputs[1].default_value=.17
    c=s.camera; c.data.ortho_scale=1920/PPM; c.rotation_euler=(math.pi/2-EL,0,0); c.location=Vector((CX,CY,0))+Vector((0,-math.cos(EL),math.sin(EL)))*30; c.data.clip_end=100
    # ---- the street
    road=mt('road'); nt=road.node_tree; ge=nt.nodes.new('ShaderNodeNewGeometry'); n=nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=.55; n.inputs['Detail'].default_value=5; r=nt.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.43; r.color_ramp.elements[1].position=.55; r.color_ramp.elements[0].color=(.03,)*3+(1,); r.color_ramp.elements[1].color=(.6,)*3+(1,); nt.links.new(ge.outputs['Position'],n.inputs['Vector']); nt.links.new(n.outputs[0],r.inputs[0]); nt.links.new(r.outputs[0],nt.nodes['Principled BSDF'].inputs['Roughness'])
    G=-1.0; bx(-14,14,-9,14,G-.3,G,road,0); bx(-14,14,6.6,14,G,G+.16,mt('steel',metal=0,rough=.5,val=.45,col=(.4,.4,.46)),.03)
    for i in range(5): bx(-12+i*5.2,-9.6+i*5.2,-5.35,-5.2,G,G+.006,flat((.42,.36,.2),.6),0)
    # ---- the vehicle
    shl,wal,ste,oli,drk=mt('shell'),mt('wall'),mt('steel'),mt('olive'),mt('dark')
    bx(X0-.1,X1+.1,Y0-.1,Y1+.1,-.12,0,mt('floor'),.02); bx(X0-.12,X1+.12,Y0-.14,Y0,-.72,.22,shl,.03); bx(X0-.05,X1+.05,Y0-.155,Y0-.13,-.30,-.22,flat((.55,.17,.03),.45),.004)
    bx(X0,X1+.12,Y1,Y1+.14,0,ZT,wal,.02); bx(X0-.1,X1+.14,Y1-.02,Y1+.2,ZT,ZT+.07,shl,.02); bx(X1,X1+.14,Y0,Y1,0,.95,shl,.02); bx(X1-.02,X1+.16,Y0,Y1,.95,1.0,ste,.01)
    for i in range(13): bx(X0+.3+i*.98,X0+.36+i*.98,Y1-.05,Y1,0,ZT,ste,.006)
    bx(X0,X1,Y1-.03,Y1,0,.14,drk,.006)
    # nose and cab
    nose=[(X0-.05,Y0-.12),(X0-1.05,Y0+.35),(X0-1.25,Y0+1.2),(X0-1.25,Y1-1.2),(X0-1.05,Y1-.35),(X0-.05,Y1+.14)]
    def prism(pts,z0,z1,m,bev=.03):
        me=bpy.data.meshes.new('n'); k=len(pts); V=[(a,b,z0) for a,b in pts]+[(a,b,z1) for a,b in pts]; me.from_pydata(V,[],[list(range(k))[::-1],[k+i for i in range(k)]]+[[i,(i+1)%k,k+(i+1)%k,k+i] for i in range(k)]); me.materials.append(m); o=bpy.data.objects.new('n',me); bpy.context.collection.objects.link(o); b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=3; bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT'); return o
    prism(nose,-.72,.42,shl,.06); bx(X0-1.18,X0-.02,Y0+.5,Y1-.4,.42,.46,drk,.01)
    glas=flat((.02,.04,.05),.06,coat=1)
    for a,b in((Y0+.55,-.06),(.06,Y1-.45)): bx(X0-.74,X0-.70,a,b,.46,.98,glas,.01)
    bx(X0-.76,X0-.68,Y0+.45,Y1-.36,.98,1.04,shl,.012); bx(X0-.76,X0-.68,-.05,.05,.42,1.0,shl,.01)
    for y in(Y0+.75,Y1-.75): cyl(X0-1.24,y,-.22,.15,.10,flat((.7,.6,.42),.1,emit=(1.3,.95,.5)),'x')
    for x in(-4.4,3.4,4.75):
        cyl(x,Y0-.10,-.62,.44,.30,flat((.018,.018,.02),.8,bump=.3),'y',56,.05); cyl(x,Y0-.27,-.62,.22,.06,flat((.3,.28,.25),.4,1),'y',36,.02); [cyl(x+.14*math.cos(a),Y0-.31,-.62+.14*math.sin(a),.02,.04,ste,'y',10,0) for a in np.linspace(0,2*math.pi,7)[:-1]]
        bx(x-.58,x+.58,Y0-.20,Y0-.12,-.18,-.13,drk,.02)
    # cab inside
    bx(X0-.02,X0+.42,Y0+.3,Y1-.25,.0,.78,drk,.06); [cyl(X0+.36,Y1-1.35+i*.16,.80,.05,.02,flat((.05,.03,.01),.2,emit=(.5,.24,.06)),'z',20,.004) for i in range(4)]
    seat=flat((.10,.055,.04),.6,bump=.3)
    for y in(1.45,-1.55): bx(-4.95,-4.40,y-.32,y+.32,.0,.46,seat,.07); bx(-4.48,-4.28,y-.32,y+.32,.4,1.10,seat,.07)
    f.prim('torus',(-5.42,1.45,.88),flat((.02,.02,.02),.4),rot=(0,.9,0),major_radius=.21,minor_radius=.02,major_segments=40); person('mags',-4.72,1.45,.02,-90,SIT+ARM(26,40))
    bx(-4.05,-3.95,Y1-1.0,Y1,0,ZT,wal,.02); bx(-4.05,-3.95,Y0,Y0+1.3,0,.95,wal,.02); bx(-4.07,-3.93,Y0,Y0+1.3,.95,1.0,ste,.01)
    # ---- back wall, left to right: board, rig, list, bench, rail
    def board():
        slab(850,475,220,130,flat((.30,.19,.10),.95,bump=.6),0,.05,.02,.01)
        for x,y,ww,hh,r in((862,486,50,42,-4),(925,484,44,52,3),(990,492,56,40,2),(872,545,60,46,2),(950,548,48,44,-3),(1012,550,44,46,4)): slab(x,y,ww,hh,flat((.55,.50,.40),.8),.05,.01,.005,.002,rot=r)
        f.curve([W(887,507,.09),W(947,510,.09)],.008,flat((.6,.05,.04),.6)); f.curve([W(947,510,.09),W(974,570,.09)],.008,flat((.6,.05,.04),.6))
    rack(-3.55,Y1-.40,1); rack(-2.88,Y1-.40,2,True); rack(.86,Y1-.40,3); [wire([(x+q*.1,Y1-.4,2.0),(x+q*.12,Y1-.2,2.12),(x+q*.12+.1,Y1-.08,2.1)],.016,c) for x in(-3.55,-2.88,.86) for q,c in((-1,(.02,.02,.02)),(1,(.35,.07,.02)))]
    # the rig: a wall of screens over a long console
    bx(-2.45,.45,Y1-.12,Y1-.04,.86,2.14,mt('dark'),.02)
    def scrn(im,x,z,w,h,y=Y1-.13,tilt=0,yaw=0,c='olive',st=1.15): onwall(lambda:crt(960-w*50,540-h*50,w*100,h*100,D+im,0,c,5,r=.05,strength=st),x,y,z,1,tilt,yaw)
    scrn('f_tower.jpg',-1.0,1.52,1.24,.90); 
    for im,x,z in(('f_cam1.jpg',-2.03,1.77),('f_day.jpg',-2.03,1.24),('f_trace.jpg',.03,1.77),('f_guard.jpg',.03,1.24)): scrn(im,x,z,.58,.42)
    bx(-2.4,.4,Y1-.78,Y1-.16,.0,.70,mt('olive',val=.8),.03); o=bx(-2.42,.42,Y1-.86,Y1-.16,.70,.76,ste,.012)
    for x,im in((-1.95,'f_code.jpg'),(-.05,'f_cam2.jpg')): scrn(im,x,.93,.34,.27,Y1-.46,16,8 if x<-1 else -8,'grey')
    rr=random.Random(8)
    for i in range(34):
        x=-1.62+(i%17)*.075; e=rr.random(); bx(x,x+.045,Y1-.80+(i//17)*.09,Y1-.745+(i//17)*.09,.76,.782,flat((.3,.28,.24),.5) if e<.6 else flat((.1,.05,.01),.4,emit=(.12,.8,1.2) if e<.8 else (1.5,.6,.08)),.004)
    bx(-1.42,-.62,Y1-.58,Y1-.40,.76,.80,flat((.42,.39,.32),.5),.008)
    # the jack-in rig: reclined couch inside a ring, wired straight into the racks
    ch=flat((.17,.075,.045),.5,bump=.25); cx,cy=-1.0,.75; cyl(cx,cy,.03,.62,.06,ste,'z',48); cyl(cx,cy,.075,.50,.03,drk,'z',48); f.prim('torus',(cx,cy,.095),flat((0,0,0),emit=(.12,1.1,1.6)),major_radius=.56,minor_radius=.012,major_segments=64); cyl(cx,cy,.24,.11,.36,ste)
    def pad(x0,x1,y,z,l,ang,t=.13):
        o=bx(x0,x1,-l/2,l/2,-t/2,t/2,ch,.05); o.rotation_euler=(math.radians(ang),0,0); o.location=(o.location[0],y,z); return o
    pad(cx-.27,cx+.27,cy-.02,.50,.56,0); pad(cx-.27,cx+.27,cy+.46,.72,.66,38); pad(cx-.24,cx+.24,cy-.46,.42,.48,24); pad(cx-.15,cx+.15,cy+.80,.99,.20,38,.11)
    for q in(-1,1): bx(cx+q*.38-.055,cx+q*.38+.055,cy-.28,cy+.26,.62,.69,ch,.025); bx(cx+q*.38-.03,cx+q*.38+.03,cy-.03,cy+.03,.3,.62,ste,.008)
    f.prim('torus',(cx,cy+.80,1.02),ste,rot=(math.radians(62),0,0),major_radius=.44,minor_radius=.045,major_segments=56); f.prim('torus',(cx,cy+.77,1.02),flat((0,0,0),emit=(.15,1.3,1.9)),rot=(math.radians(62),0,0),major_radius=.40,minor_radius=.013,major_segments=56)
    for q,c in((-1,(.45,.13,.02)),(0,(.02,.02,.02)),(1,(.03,.16,.2))): wire([(cx+.40,cy+.85+q*.04,.92),(cx+.75,cy+.72+q*.06,.25),(cx+1.05,cy+.95+q*.07,.03),(cx+1.5,Y1-1.1+q*.07,.03),(.86+q*.09,Y1-.74,.2)],.02,c)
    # the plan table: the tower in light
    tx,ty=.12,-1.40; bx(tx-.72,tx+.72,ty-.42,ty+.42,.10,.66,mt('olive',val=.8),.04); bx(tx-.80,tx+.80,ty-.50,ty+.50,.66,.76,ste,.02); bx(tx-.70,tx+.70,ty-.40,ty+.40,.76,.768,flat((.005,.02,.03),.12,emit=(.01,.07,.10)),0)
    lc=(.12,1.0,1.5)
    for i in range(8): tube((tx-.66+i*.1886,ty-.38,.772),(tx-.66+i*.1886,ty+.38,.772),(.02,.22,.32),.004)
    for i in range(5): tube((tx-.68,ty-.36+i*.18,.772),(tx+.68,ty-.36+i*.18,.772),(.02,.22,.32),.004)
    z=.79
    for k,(w,n) in enumerate(((.25,4),(.19,4),(.125,4))):
        for i in range(n+1):
            col=(2.4,.9,.12) if (k==0 and i<2) else lc; q=[(tx-w,ty-w*.8,z),(tx+w,ty-w*.8,z),(tx+w,ty+w*.8,z),(tx-w,ty+w*.8,z)]; [tube(q[j],q[(j+1)%4],col,.0055) for j in range(4)]; z+=.072 if i<n else 0
        for a,b in((-1,-1),(1,-1),(1,1),(-1,1)): tube((tx+a*w,ty+b*w*.8,z-.072*n),(tx+a*w,ty+b*w*.8,z),lc,.0055)
    tube((tx,ty,z),(tx,ty,z+.2),(2.2,.3,.08),.006); prop(ph('cassette_player'),tx+.52,ty-.2,.77,25,.05)
    def lst():
        slab(870,425,180,230,flat((.46,.41,.30),.9,bump=.1),0,.01,.01,.002)
        for i in range(60): slab(882+(i%3)*54,439+(i//3)*10.4,44,4.2,flat((.10,.08,.06) if i not in(0,7,22) else (.05,.42,.12),.8),.012,.004,.004,.001)
        for a in(-1,1): slab(960+a*70-14,418,28,16,flat((.5,.43,.27),.45),.012,.01,.004,.002,rot=a*8)
    onwall(lst,1.72,Y1-.055,1.40,.52); prop(ph('drawer_cabinet'),1.72,Y1-.34,0,0,.72); prop(ph('vintage_electric_kettle'),1.58,Y1-.36,.72,30,.22); prop(ph('potted_plant_04'),1.88,Y1-.36,.72,0,.26)
    # bench
    bx(2.45,4.15,Y1-.92,Y1-.08,.84,.90,ste,.012); [bx(a,a+.07,b,b+.07,0,.84,drk,.008) for a in(2.48,4.05) for b in(Y1-.90,Y1-.18)]; prop(ph('metal_tool_chest'),2.86,Y1-.48,0,0,.78); prop(ph('desk_lamp_arm_01'),2.62,Y1-.40,.90,35,.62); prop(ph('retro_multimeter'),2.90,Y1-.62,.90,10,.16); prop(ph('circuit_board'),3.1,Y1-.62,.90,25,k=1.3)
    arm=flat((.30,.19,.12),.5,.3); f.curve([(3.2,Y1-.52,.98),(3.45,Y1-.46,1.0),(3.72,Y1-.56,.98)],.05,arm); f.prim('uv_sphere',(3.45,Y1-.46,1.0),ste,radius=.07); f.prim('uv_sphere',(3.18,Y1-.52,.98),ste,radius=.075)
    onwall(lambda:[slab(880+i*38,480,12,70+(i%3)*22,flat((.4,.38,.34),.35,1),0,.04,.03,.008) for i in range(6)],2.95,Y1-.06,1.62,.6); person('quill',3.15,Y1-1.32,0,172,ARM(8,50),nod=16)
    arm2=flat((.55,.50,.40),.35,.2,bump=.1); jt=[(3.95,Y1-.25,.92),(3.98,Y1-.28,1.45),(3.62,Y1-.45,1.72),(3.48,Y1-.52,1.28)]; [f.curve([jt[i],jt[i+1]],.045-.008*i,arm2) for i in range(3)]; [f.prim('uv_sphere',p,ste,radius=.065-.008*i) for i,p in enumerate(jt)]; f.prim('uv_sphere',(3.48,Y1-.52,1.24),flat((0,0,0),emit=(.3,2.0,3.0)),radius=.022)
    scrn('f_code.jpg',3.62,1.72,.34,.27,Y1-.13)
    # body bay
    for i,x in enumerate((4.72,5.37,6.02)):
        bx(x-.31,x+.31,Y1-.12,Y1-.04,.05,2.14,drk,.015); bx(x-.31,x+.31,Y1-.80,Y1-.04,0,.10,ste,.015); bx(x-.31,x+.31,Y1-.55,Y1-.04,2.06,2.16,ste,.015)
        for q in(-1,1): bx(x+q*.31-.025,x+q*.31+.025,Y1-.55,Y1-.04,.1,2.1,ste,.01); tube((x+q*.255,Y1-.16,.2),(x+q*.255,Y1-.16,2.0),(.14,1.1,1.6),.012)
        shell(x,Y1-.42,.10,[20,0,-20][i],1.72); wire([(x,Y1-.3,2.06),(x+.05,Y1-.2,1.8),(x,Y1-.34,1.62)],.016)
        bx(x-.16,x+.16,Y1-.83,Y1-.80,.02,.085,flat((.02,.02,.02),.3,emit=(.05,.35,.5) if i else (.8,.32,.05)),.004)
    bx(4.4,6.33,Y1-1.0,Y1-.93,0,.012,flat((.6,.42,.05),.6),0)
    # ---- near side: a place to live
    rug=tex('container_side',col=(.42,.13,.08),val=.6,scale=1.4,rough=.95,grime=.45,edge=False,sat=.3); bx(1.15,3.75,-2.1,-.45,.0,.018,rug,.004); [bx(1.23,3.67,a,a+.06,.018,.022,flat((.40,.27,.11),.95),0) for a in(-2.02,-.59)]
    le=flat((.20,.085,.05),.5,bump=.3); bx(1.45,3.35,-2.72,-2.50,0,.78,le,.08); bx(1.45,3.35,-2.55,-1.90,.05,.34,le,.06); [bx(1.68+i*.73,2.38+i*.73,-2.5,-1.86,.32,.46,le,.06) for i in range(2)]; [bx(a,a+.24,-2.72,-1.88,0,.58,le,.08) for a in(1.40,3.16)]
    prop(ph('wooden_crate_01'),2.4,-1.18,0,4,.32); prop(ph('boombox'),2.4,-1.16,.32,-12,.24); prop(ph('Television_01'),4.2,-1.0,.42,62,.42); bx(3.9,4.5,-1.3,-.7,0,.42,mt('wood'),.02)
    bx(4.95,6.25,-2.75,-1.95,0,1.78,oli,.02)
    for i in range(3): bx(4.99+i*.425,5.37+i*.425,-2.775,-2.74,.08,1.70,mt('olive',val=.72),.01)
    prop(ph('korean_fire_extinguisher_01'),6.1,.2,0,0,.55); 
    # copies' shelf: small green screens
    bx(-3.75,-2.05,-2.75,-2.25,0,.60,mt('wood'),.02)
    for i,n in enumerate(('oona_neutral','joan_neutral','dayshift_talking')): scrn(n+'.copy.jpg',-3.42+i*.52,.85,.34,.36,-2.50,20); bx(-3.62+i*.52,-3.22+i*.52,-2.42,-2.16,.60,1.02,oli,.03)
    prop(ph('steel_frame_shelves_01') if False else ph('plastic_crate_01'),-4.6,-2.45,0,10,.32); prop(ph('metal_stool_01'),-1.15,-1.6,0,0,.58)
    
    for a,cc in enumerate(((.02,.02,.02),(.35,.06,.03),(.3,.2,.05))): wire([(X0+.1,Y1-.07,2.05-a*.05),(-3,Y1-.07,2.0-a*.04),(0,Y1-.07,2.08-a*.05),(3,Y1-.07,2.02-a*.04),(X1,Y1-.07,2.07-a*.05)],.014,cc)
    if pell: person('pell',2.15,.62,0,30,ARM(2,14))
    # ---- outside: mast on the roof edge, clutter, steps, street
    g=flat((.22,.22,.24),.4,1,bump=.1); mx=-2.05; f.curve([(mx,Y1+.35,-1),(mx,Y1+.35,4.0)],.04,g); f.curve([(mx-.55,Y1+.35,3.45),(mx+.75,Y1+.35,3.75)],.022,g); [f.curve([(mx-.4+i*.24,Y1+.1,3.49+i*.055),(mx-.4+i*.24,Y1+.6,3.49+i*.055)],.012,g) for i in range(5)]; [bx(-6+i*2.1,-5.2+i*2.1,Y1+.22,Y1+.75,ZT-.1,ZT+.12,mt('steel'),.03) for i in (0,3,4)]; f.prim('uv_sphere',(2.6,Y1+.55,ZT+.12),flat((.50,.48,.43),.45,.2,bump=.1),radius=.52,scale=(1,1,.25),rot=(.95,.25,0)); f.prim('uv_sphere',(2.66,Y1+.02,ZT+.42),drk,radius=.05)
    bx(X1+.14,X1+.55,-.75,.35,-.62,-.55,ste,.01); bx(X1+.5,X1+.95,-.75,.35,-.86,-.80,ste,.01)
    prop(gp('drums'),-6.0,5.0,G,15,1.0); prop(ph('concrete_road_barrier'),4.8,5.4,G,3,k=1.0); prop(ph('concrete_road_barrier'),2.4,5.55,G,-4,k=1.0); prop(ph('trashbag'),-4.6,5.5,G,40,.5); prop(ph('old_tyre'),-3.6,5.1,G,0,k=1.0); prop(ph('water_manhole_cover'),-1.8,-4.35,G,0,k=1.0); prop(gp('junk_pile'),6.6,-4.4,G,0,.45)
    # ---- light
    for x,p in((-4.6,20),(1.72,34),(3.1,60),(-3.2,24)):
        cyl(x,Y1-.16,2.12,.09,.10,drk); f.prim('uv_sphere',(x,Y1-.18,2.04),flat((0,0,0),emit=(2.6,1.5,.6)),radius=.05); pt(x,Y1-.55,1.98,p,AMB,.06)
    for a,b in((-3.9,.5),(4.4,6.3)): tube((a,Y1-.10,2.20),(b,Y1-.10,2.20),(.25,1.5,2.1),.014)
    for x in(-3.0,-1.0,.6): pt(x,Y1-1.0,1.7,26,CYA,.25)
    for x in(4.72,5.37,6.02): pt(x,Y1-1.15,1.5,26,(.6,.9,1),.12)
    pt(-1.0,.75,.35,10,CYA,.3); pt(.12,-1.40,1.3,26,CYA,.2); pt(-2.9,-2.0,1.3,14,GRN,.15); pt(3.9,-1.3,.75,8,CYA,.1); pt(-5.3,1.2,1.6,16,(.45,.65,1),.2); pt(-5.4,-1.0,1.4,8,AMB,.2)
    sp((2.4,-.8,4.4),(2.4,-1.0,0),900,(1,.66,.36),78,.15,.8); sp((-2.6,.2,4.4),(-2.6,0,0),760,(1,.72,.48),80,.15,.8); sp((5.2,-.2,4.4),(5.2,0,0),600,(1,.70,.42),75,.15,.8); sp((0,-9,11),(0,-2,0),5200,(.5,.64,1),50,1)
    for y in(Y0+.75,Y1-.75): sp((X0-1.35,y,-.2),(X0-4,y-.2,-1),160,(1,.8,.5),70,.05)
    sp((X1+.2,-.2,1.0),(X1+1.6,-.4,-1),60,AMB,80,.1)
    # the Spire's lit windows, falling across the wet road
    for i in range(6):
        for j in range(3):
            if (i,j) in((4,2),(1,1)): continue
            l=bpy.data.lights.new('w','AREA'); l.shape='RECTANGLE'; l.size=.62; l.size_y=.5; l.energy=9; l.color=GRN; l.spread=math.radians(12); o=bpy.data.objects.new('w',l); o.location=(-7+i*1.05+j*.3,6.0+j*1.0,2.2); o.rotation_euler=(0,0,0); bpy.context.collection.objects.link(o)
    sp((8,9,7),(4.5,5.5,-1),700,AMB,55,.3); end(s,OUT+'van.png')
if __name__=='__main__':
    if sys.argv[1]=='px': [print(n,[round(v) for v in px(*p)]) for n,p in dict(mast=(-4.7,1.45,1.5),board=(-3.05,Y1,1.95),rig=(-1,Y1,1.95),list=(1,Y1,1.95),bench=(2.95,Y1,2.0),rail=(5.36,Y1,2.2),locker=(5.6,-2.4,1.78),copies=(-2.9,-2.4,1.1),pell=(1.85,.52,1.75),pellf=(1.85,.52,0),top=(0,Y1,ZT),bot=(0,Y0-.14,-.72)).items()]
    else: van(float(sys.argv[1]),int(sys.argv[2]))
