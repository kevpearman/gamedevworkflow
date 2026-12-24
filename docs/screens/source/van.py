from where import REPO,WORK
import sys
from hardware import *
import copy
from mathutils import Matrix
import people
R=REPO+'/art/props/'; OUT=WORK+'/b/'
M=2.43  # scene units per metre inside the van
def grab(fn):
    old=set(bpy.data.objects); fn(); return [o for o in bpy.data.objects if o not in old]
def stand(new,x,ybase,z,yaw,k,origin=(0,0,0)):
    """Moves imported things so they stand upright at a pixel position, z towards the viewer."""
    e=bpy.data.objects.new('piv',None); bpy.context.collection.objects.link(e); bpy.context.view_layer.update()
    e.matrix_world=Matrix.Translation(W(x,ybase,z))@Matrix.Rotation(-math.pi/2,4,'X')@Matrix.Rotation(math.radians(yaw),4,'Z')@Matrix.Scale(k,4)@Matrix.Translation(Vector(origin)*-1)
    for o in new:
        if o.parent not in new: w=o.matrix_world.copy(); o.parent=e; o.matrix_parent_inverse=Matrix(); o.matrix_basis=w if o.parent_type=='OBJECT' else o.matrix_basis
    return e
def box(new):
    bpy.context.view_layer.update(); P=np.array([o.matrix_world@Vector(c) for o in new if o.type=='MESH' and not o.hide_render for c in o.bound_box]); return P.min(0),P.max(0)
def prop(path,x,ybase,z,yaw=0,h=None,w=None,k=None,dark=1):
    new=grab(lambda:bpy.ops.import_scene.gltf(filepath=path))
    lo,hi=box(new); s=hi-lo; K=(h/100/s[2]) if h else (w/100/s[0]) if w else k
    return stand(new,x,ybase,z,yaw,K,((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2])),K*s
ph=lambda n:WORK+f'/ph/{n}/{n}.gltf'; gp=lambda n:R+f'{n}/source/{n}.glb'
def crew(name,x,ybase,z,yaw,k,pose=(),expr='neutral',**kw):
    sp=copy.deepcopy(people.PEOPLE[name]); sp['pose']=list(pose); sp['shoes']='shoes01'; sp['extras']=[e for e in sp['extras'] if getattr(e,'__name__','') not in('stubble','sockets')]; sp.update(kw)
    f.EXPR.update(people.EXPR); new=grab(lambda:f.person(sp,expr)); lo,hi=box(new); return stand(new,x,ybase,z,yaw,k,((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]))
def cam(up=4.2,d=30,z0=0):
    c=bpy.context.scene.camera; c.data.type='PERSP'; c.data.sensor_width=36; c.data.lens=36*(d-z0)/19.2; c.location=(0,up,d); c.data.shift_y=-up/19.2
def spot(x,y,z,tx,ty,tz,power,col,ang=70,size=.3):
    l=bpy.data.lights.new('s','SPOT'); l.energy=power; l.color=col; l.spot_size=math.radians(ang); l.spot_blend=.7; l.shadow_soft_size=size; o=bpy.data.objects.new('s',l); o.location=W(x,y,z); bpy.context.collection.objects.link(o); o.rotation_euler=(Vector(W(tx,ty,tz))-o.location).to_track_quat('-Z','Y').to_euler()
def bx(x,y,w,h,z,d,m,bev=.03):
    o=slab(x,y,w,h,m,z,d,.05,bev); return o
def road(y,m=None):
    g=tex('rough_concrete',col=(.22,.22,.27),scale=.10,rough=.16,val=.5,edge=False,grime=.8)
    o=f.prim('cube',(0,W(0,y)[1]-.5,-20),g,size=1,scale=(140,1,120)); 
    nt=g.node_tree; n=nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=.35; n.inputs['Detail'].default_value=4; ge=nt.nodes.new('ShaderNodeNewGeometry'); nt.links.new(ge.outputs['Position'],n.inputs['Vector']); r=nt.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.42; r.color_ramp.elements[1].position=.56; r.color_ramp.elements[0].color=(.03,)*3+(1,); r.color_ramp.elements[1].color=(.55,)*3+(1,); nt.links.new(n.outputs[0],r.inputs[0]); nt.links.new(r.outputs[0],nt.nodes['Principled BSDF'].inputs['Roughness'])
def towerblock(x,ytop,cols,rows,cw,ch,z,out=(44,51,58),bottom=1000,seed=2):
    w=cols*cw; conc=tex('concrete_wall_003',col=(.30,.30,.38),scale=.12,val=.7,edge=False,grime=.6); bx(x-40,ytop,w+80,bottom-ytop,z-4,4,conc,.05); bx(x-10,ytop-60,w+20,70,z-3.7,3.2,conc,.05); bx(x+w*.3,ytop-120,w*.4,70,z-3.2,2.4,conc,.05)
    for i in range(cols+1): bx(x-14+i*cw,ytop,20,bottom-ytop,z,.35,conc,.04)
    for j in range(rows+1): bx(x-40,ytop+24+j*ch,w+80,18,z,.2,conc,.03)
    for i in range(cols*rows):
        a,b=i%cols,i//cols; lit=i not in out; v=random.Random(seed+i).uniform(.55,1.1); bx(x+a*cw+cw*.18,ytop+56+b*ch,cw*.66,ch*.52,z+.02,.06,flat((.02,.03,.02),.2,emit=(.17*v,.62*v,.22*v) if lit else None),.01)
    f.curve([W(x+w*.5,ytop-120,z-2),W(x+w*.5,ytop-300,z-2)],.05,flat((.1,.1,.1),.5)); f.prim('uv_sphere',W(x+w*.5,ytop-304,z-2),flat((0,0,0),emit=(2.5,.05,.05)),radius=.12)
def wheel(x,y,r,z):
    f.prim('cylinder',W(x,y,z),flat((.018,.018,.02),.8,bump=.3),radius=r/100,depth=.6,vertices=64,bevel=.12); f.prim('cylinder',W(x,y,z+.26),flat((.28,.26,.23),.4,1,bump=.2),radius=r/178,depth=.14,vertices=40,bevel=.05); f.prim('cylinder',W(x,y,z+.33),flat((.05,.05,.05),.5,1),radius=r/420,depth=.12,vertices=24,bevel=.03)
    for i in range(6): a=i*math.pi/3; f.prim('cylinder',W(x+math.cos(a)*r*.36,y+math.sin(a)*r*.36,z+.34),flat((.4,.38,.33),.3,1),radius=.035,depth=.05,vertices=12)
def bodyshape(hole,z,t,m,x0=0,y0=0,k=1):
    """Side of the van; hole cuts the wall away."""
    pts=[(112,850),(112,590),(124,540),(170,486),(252,306),(278,274),(330,262),(1750,262),(1784,272),(1800,306),(1800,850),(1650,850),(1640,800),(1600,766),(1520,766),(1480,800),(1470,850),(420,850),(410,800),(370,766),(290,766),(250,800),(240,850)]
    T=lambda p:(x0+p[0]*k,y0+p[1]*k); c=bpy.data.curves.new('b','CURVE'); c.dimensions='2D'; c.fill_mode='BOTH'; c.extrude=t/2; c.bevel_depth=.05*k; c.bevel_resolution=3
    for ps in [pts]+hole:
        s=c.splines.new('POLY'); s.points.add(len(ps)-1)
        for q,p in zip(s.points,ps): a=W(*T(p)); q.co=(a[0],a[1],0,1)
        s.use_cyclic_u=True
    o=bpy.data.objects.new('b',c); o.location=(0,0,z); c.materials.append(m); bpy.context.collection.objects.link(o); return o
def mast(x,y,z,k=1):
    g=flat((.22,.22,.24),.4,1,bump=.1); f.curve([W(x,y,z),W(x,y-142*k,z)],.055*k,g); f.curve([W(x,y-142*k,z),W(x+110*k,y-186*k,z)],.03*k,g); f.curve([W(x,y-100*k,z),W(x-90*k,y-140*k,z)],.03*k,g)
    for i in range(5): f.curve([W(x+20*k+i*20*k,y-150*k-i*8*k,z-.4*k),W(x+20*k+i*20*k,y-150*k-i*8*k,z+.4*k)],.015*k,g)
    d=f.prim('uv_sphere',W(x-70*k,y-66*k,z),flat((.4,.38,.34),.5,.3,bump=.15),radius=.42*k,scale=(1,1,.3),rot=(.2,.9,0))
def van(sc,spp):
    s=begin(spp,scale=sc,key=.0); s.cycles.max_bounces=5; s.world.node_tree.nodes['Background'].inputs[0].default_value=(.10,.13,.30,1); s.world.node_tree.nodes['Background'].inputs[1].default_value=.16; cam()
    for o in [o for o in bpy.data.objects if o.type=='LIGHT']: bpy.data.objects.remove(o)
    random.seed(3); towerblock(60,40,6,10,34,50,-9); 
    for x,y,w in((420,150,190),(700,90,260),(1040,170,200),(1330,110,240),(1650,190,260)): bx(x,y,w,900,-14,2,tex('concrete_wall_003',col=(.12,.12,.18),scale=.1,val=.5,edge=False))
    bx(-1600,330,5200,700,-19,2,flat((.012,.013,.03),1)); road(902)
    out=paint('rust',col=(.62,.52,.38),val=.62,scale=.12,grime=.7); inn=paint('wall',col=(.42,.36,.30),val=.75,scale=.16,edge=False); steel=paint('steel')
    # shell: back wall, floor, roof and the cut-away near edge
    slab(150,270,1640,570,inn,-.25,.2,.1,.02); [bx(330+i*158,296,16,500,-.05,.10,steel) for i in range(10)]
    bx(140,770,1660,60,-.2,3.6,paint('steel',scale=.2)); bx(300,262,1490,26,-.2,3.4,out); bx(1770,280,28,520,-.2,3.4,out); bx(112,640,60,190,-.2,3.4,out)
    bodyshape([[(196,496),(264,340),(310,316),(1700,316),(1746,330),(1754,370),(1754,720),(1740,756),(1690,766),(190,766),(176,740),(176,540)]],3.3,.22,out)
    wheel(330,846,64,3.2); wheel(1560,846,64,3.2); bx(108,800,70,40,3.0,.6,steel); f.prim('uv_sphere',W(134,640,3.45),flat((.6,.5,.35),.1,emit=(1.2,.8,.4)),radius=.17,scale=(1,1,.5)); mast(1000,262,1.4)
    slab(176,520,1578,12,flat((.5,.18,.04),.5),3.44,.02,.01,.003).hide_render=True
    # cab
    bx(300,520,34,250,.4,1.9,flat((.05,.045,.05),.8,bump=.3)); bx(214,690,110,40,.4,1.9,flat((.05,.045,.05),.8,bump=.3)); f.prim('torus',W(214,604,1.3),flat((.02,.02,.02),.4),rot=(0,1.25,0),major_radius=.40,minor_radius=.045,major_segments=48); bx(172,640,40,120,.2,2.2,flat((.03,.03,.035),.5))
    sit=[('upperleg01.L',(1,0,0),-84),('upperleg01.R',(1,0,0),-84),('lowerleg01.L',(1,0,0),82),('lowerleg01.R',(1,0,0),82)]; arms=[('upperarm01.L',(1,0,0),-24),('upperarm01.R',(1,0,0),-24),('lowerarm01.L',(1,0,0),-48),('lowerarm01.R',(1,0,0),-48)]
    crew('mags',256,706,1.5,-78,M*1.03,sit+arms)
    # board
    bx(420,350,230,170,-.02,.12,flat((.30,.19,.10),.95,bump=.6)); 
    for x,y,w,h,r in((436,366,60,50,-4),(514,362,52,64,3),(584,378,50,42,0),(450,438,72,58,2),(554,444,68,52,-3)): slab(x,y,w,h,flat((.55,.50,.40),.8),.11,.02,.01,.003,rot=r)
    f.curve([W(467,392,.2),W(541,395,.2)],.012,flat((.6,.05,.04),.6)); f.curve([W(541,395,.2),W(589,471,.2)],.012,flat((.6,.05,.04),.6))
    # rig
    prop(ph('metal_office_desk'),800,772,1.05,0,w=290); 
    D=WORK+'/p/'; crt(690,500,92,88,D+'dayshift_neutral.copy.jpg',.5,'olive',13,r=.12); crt(812,512,92,76,D+'guard_-60.corp.jpg',.6,'grey',13,r=.12); crt(704,392,76,70,None,.4,'dark',12,r=.12,glow=(.5,.22,.04)); prop(ph('vintage_radio_transceiver'),846,494,.5,-8,h=60)
    crew('pell',880,775,2.0,158,M*1.0,sit+arms); prop(ph('metal_stool_01'),876,772,2.0,0,h=108)
    # the list
    paper(916,328,206,250,.02,0,(.8,.72,.55),'tape')
    for i in range(60): slab(930+(i%3)*62,344+(i//3)*11,46,4,flat((.12,.10,.08) if i not in(0,7,22) else (.7,.28,.03),.8),.17,.008,.005,.001)
    # bench and rail
    prop(ph('metal_tool_chest'),1200,772,.8,0,h=130); bx(1140,638,220,14,.0,1.7,steel); prop(ph('desk_lamp_arm_01'),1160,640,.6,30,h=120); prop(ph('retro_multimeter'),1330,638,1.0,0,h=34); prop(ph('circuit_board'),1290,638,1.3,20,w=54)
    crew('quill',1236,775,2.05,-150,M*.99,[('upperarm01.L',(1,0,0),-10),('upperarm01.R',(1,0,0),-10),('lowerarm01.L',(1,0,0),-52),('lowerarm01.R',(1,0,0),-52)],nod=14)
    bx(1160,304,300,12,.8,.12,steel); cable([(1408,310),(1410,330),(1412,350)],.03,(.5,.5,.5),.9); shell_model(1418,772,430,-28,1.0)
    # locker, shelves, clutter
    bx(1520,350,190,418,-.02,1.5,paint('olive',scale=.25)); [bx(1534+i*86,366,78,386,1.48,.05,paint('olive',scale=.25,val=.7)) for i in(0,1)]; [bx(1596+i*30,540,6,40,1.53,.08,flat((.4,.38,.34),.3,1)) for i in(0,1)]; vents3=[bx(1550+j*86,390+i*14,46,5,1.53,.01,flat((.004,.004,.004),.9),.002) for i in range(5) for j in(0,1)]
    prop(gp('crate'),560,772,1.0,12,h=92); prop(ph('boombox'),556,680,1.0,-8,w=110); prop(ph('cassette_player'),640,772,2.6,30,w=40); prop(gp('junction_box'),690,430,.1,0,h=60)
    prop(ph('caged_hanging_light'),700,372,1.2,0,h=70); prop(ph('caged_hanging_light'),1270,372,1.4,0,h=70)
    for a in range(4): cable([(330,306+a*7),(700,300+a*9),(1000,318+a*5),(1500,302+a*7),(1740,310+a*8)],.028,[(.02,.02,.02),(.35,.06,.03),(.02,.02,.02),(.3,.2,.05)][a],.2)
    cable([(760,500),(700,540),(690,480),(690,420)],.03,z=.4); cable([(900,600),(960,650),(980,740),(1100,768)],.035,z=.5)
    # light
    A=(1,.52,.18); C=(.25,.75,1); G=(.3,1,.45)
    point(700,372,1.4,420,A,.2); point(1270,372,1.8,460,A,.2); point(800,560,1.7,120,C,.25); point(770,440,1.6,45,G,.2); point(1190,590,1.4,60,(1,.7,.4),.12); point(250,470,2.4,35,(.4,.6,1),.3); point(210,640,2.2,18,A,.2)
    spot(500,-500,12,900,800,2,5200,(.35,.5,1),70,1.5); spot(1900,-300,14,1300,700,3,1800,(1,.55,.25),60,1); point(1750,960,8,160,A,.6); point(700,120,9,420,(.45,.6,1),1.5); point(1500,900,9,260,(1,.65,.35),1); spot(180,640,4.2,-300,960,8,900,(1,.75,.45),60,.1)
    end(s,OUT+'van.png')
def main(sc,spp):
    s=begin(spp,scale=sc,key=.0); w=s.world.node_tree.nodes['Background']; w.inputs[0].default_value=(.09,.10,.24,1); w.inputs[1].default_value=.20; cam(2.2,34)
    for o in [o for o in bpy.data.objects if o.type=='LIGHT']: bpy.data.objects.remove(o)
    random.seed(8); towerblock(1390,240,6,10,62,72,-3); bx(-400,600,2800,500,-17,2,flat((.012,.013,.03),1)); road(1000)
    for i,(x,y,wd,z) in enumerate(((-80,640,260,-6),(190,540,220,-9),(420,660,200,-7),(640,470,240,-11),(880,600,200,-8),(1060,520,200,-12),(1200,430,150,-14),(1840,520,300,-6))):
        bx(x,y,wd,700,z-3,3,tex('concrete_wall_003',col=(.16,.16,.24),scale=.1,val=.5,edge=False)); rn=random.Random(i)
        for a in range(int(wd/34)):
            for b in range(9):
                if rn.random()<.13: bx(x+14+a*34,y+24+b*42,16,20,z,.03,flat((0,0,0),emit=rn.choice([(.8,.36,.09),(.8,.36,.09),(.1,.4,.5)])),.005)
    k=.32; X,Y=952,712; out=paint('rust',col=(.62,.52,.38),val=.62,scale=.3,grime=.7)
    T=lambda x,y:(X+x*k,Y+y*k)
    bodyshape([[(196,496),(264,340),(330,330),(330,496)],[(640,350),(960,350),(960,520),(640,520)]],2.6,.12,out,X,Y,k); bodyshape([],1.2,.12,out,X,Y,k); a,b=T(300,262); bx(a,b,1490*k,10,1.2,1.4,out); a,b=T(140,700); bx(a,b,1650*k,60*k,1.2,1.4,flat((.02,.02,.02),.8))
    a,b=T(645,355); bx(a,b,310*k,160*k,2.2,.05,flat((.1,.05,.02),.4,emit=(.95,.42,.10)),.01); [bx(a,b+i*9,310*k,2,2.3,.03,flat((.02,.01,.01),.6),.004) for i in range(6)]; a,b=T(190,335); bx(a,b,140*k,165*k,2.0,.05,flat((.01,.02,.03),.08,coat=.6),.01)
    a,b=T(112,640); slab(a+6,b,1660*k,7,flat((.45,.16,.04),.5),2.73,.02,.01,.004); [wheel(*T(q,846),70*k,2.6) for q in(330,1560)]; mast(*T(1000,262),1.9,.5); a,b=T(118,650); f.prim('uv_sphere',W(a+4,b,2.7),flat((.6,.5,.35),.1,emit=(2,1.3,.6)),radius=.08)
    f.curve([W(820,1006,1.0),W(820,560,1.0),W(824,540,1.05),W(880,530,1.3)],.05,flat((.1,.1,.11),.5,.8)); bx(868,524,56,12,1.2,.4,flat((.1,.1,.11),.5)); bx(872,535,48,4,1.25,.3,flat((0,0,0),emit=(2.2,1.1,.35)),.01)
    prop(gp('drums'),1560,1006,.8,20,h=78); prop(gp('crate_stack'),1690,1008,.5,-20,h=110); prop(gp('junk_pile'),740,1010,1.4,0,w=120)
    A=(1,.52,.18); spot(896,540,1.5,960,1010,2.2,520,A,95,.15); point(1130,870,3.4,60,A,.3); point(1580,900,1.5,220,(.3,1,.45),2); spot(1200,-600,12,1150,900,2,1500,(.35,.5,1),70,2); spot(1000,960,3.2,700,1010,5,160,(1,.75,.45),60,.1); spot(500,-300,20,1550,600,-3,5200,(.35,.42,1),50,2); point(760,1000,6,60,(.3,.5,1),1)
    # haze
    v=bpy.data.materials.new('haze'); v.use_nodes=True; nt=v.node_tree; nt.nodes.remove(nt.nodes['Principled BSDF']); q=nt.nodes.new('ShaderNodeVolumePrincipled'); q.inputs['Density'].default_value=.012; q.inputs['Color'].default_value=(.6,.65,.8,1); nt.links.new(q.outputs[0],nt.nodes['Material Output'].inputs['Volume']); f.prim('cube',(0,0,-6),v,size=1,scale=(70,24,30)); s.cycles.volume_bounces=0
    end(s,OUT+'main.png')
if __name__=='__main__':
    for n in sys.argv[1].split(','): globals()[n](float(sys.argv[2]),int(sys.argv[3]))
