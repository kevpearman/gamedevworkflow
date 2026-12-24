"""Small worn things added to a head: glasses, sockets, headsets, hats, whiskers. Distances in metres."""
import numpy as np, math, bpy
import portrait as f
from mathutils import Vector
M={}
def m(n):
    d=dict(wire=dict(col=(.55,.45,.3),metal=1,rough=.28),chrome=dict(col=(.75,.75,.75),metal=1,rough=.15),dark=dict(col=(.02,.02,.022),rough=.4),plastic=dict(col=(.12,.115,.1),rough=.45),cream=dict(col=(.55,.5,.4),rough=.45),cable=dict(col=(.02,.02,.02),rough=.35),
      led=dict(col=(0,0,0),emit=(6,3,1)),wool=dict(col=(.05,.055,.06),rough=.95),foam=dict(col=(.02,.02,.02),rough=1),pencil=dict(col=(.6,.4,.08),rough=.5),hairgrey=dict(col=(.42,.4,.38),rough=.5),hairdark=dict(col=(.03,.025,.02),rough=.5),orange=dict(col=(.75,.2,.02),rough=.5),card=dict(col=(.8,.78,.7),rough=.6))[n]
    return f.mat(n,**d)
def lensmat():
    x=bpy.data.materials.new('lens'); x.use_nodes=True; nt=x.node_tree; o=nt.nodes['Material Output']; a=nt.nodes.new('ShaderNodeBsdfTransparent'); g=nt.nodes.new('ShaderNodeBsdfGlossy'); g.inputs['Roughness'].default_value=.02; mx=nt.nodes.new('ShaderNodeMixShader'); mx.inputs[0].default_value=.07
    nt.links.new(a.outputs[0],mx.inputs[1]); nt.links.new(g.outputs[0],mx.inputs[2]); nt.links.new(mx.outputs[0],o.inputs[0]); return x
def ring(c,rx,rz,r,mt,n=28,sq=2.0,tilt=0):
    p=[]
    for i in range(n):
        a=2*math.pi*i/n; cx,sz=math.cos(a),math.sin(a); e=2/sq
        p.append((c[0]+rx*math.copysign(abs(cx)**e,cx),c[1]+tilt*rx*cx,c[2]+rz*math.copysign(abs(sz)**e,sz)))
    f.curve(p,r,mt,True); return p
def glasses(rx=.0235,rz=.0215,r=.0009,mat='wire',up=0,sq=2.0,gap=.017,back=0,lens=True):
    def go(A):
        mt=m(mat); y=A['front']-gap+back; z=(A['eL'][2]+A['eR'][2])/2-.003+up
        for s,e,ear in ((1,A['eL'],A['earA']),(-1,A['eR'],A['earB'])):
            c=(e[0]+s*.001,y,z); p=ring(c,rx,rz,r,mt,sq=sq,tilt=s*.10)
            if lens:
                me=bpy.data.meshes.new('lens'); me.from_pydata(p,[],[list(range(len(p)))]); me.materials.append(lensmat()); o=bpy.data.objects.new('lens',me); bpy.context.collection.objects.link(o)
            x0=c[0]+s*rx; ex=ear[0]*.93
            f.curve([(x0,y+.002,z+.006),(x0+s*.006,y+.004,z+.008),(ex+s*.001,y+.03,z+.010+up*.1),(ex,ear[1]-.012,z+.012),(ex-s*.002,ear[1]+.006,z-.002)],r*1.15,mt)
        i=A['eL'][0]-rx; f.curve([(i,y,z+.004),(i*.4,y-.003,z+.010),(-i*.4,y-.003,z+.010),(-i,y,z+.004)],r*1.1,mt)
    return go
def surf(A,y,z,s=1):
    P=A['P'][A['head']]; q=P[P[:,0]*s>.02]; return q[np.argmin((q[:,1]-y)**2+(q[:,2]-z)**2)]
def sockets(A):
    ch,dk=m('chrome'),m('dark'); e=A['eL']
    for k,(dy,dz) in enumerate(((.043,.030),(.062,.040))):
        c=surf(A,e[1]+dy,e[2]+dz); f.prim('cylinder',(c[0]+.0005,c[1],c[2]),ch,rot=(0,math.pi/2,-.15),radius=.0068,depth=.007,vertices=40,bevel=.0012); f.prim('cylinder',(c[0]+.0035,c[1],c[2]),dk,rot=(0,math.pi/2,-.15),radius=.0042,depth=.0035,vertices=32)
        if k==0: p=c
    f.prim('cylinder',(p[0]+.012,p[1],p[2]),ch,rot=(0,math.pi/2,-.1),radius=.0042,depth=.02,vertices=32,bevel=.001)
    f.curve([(p[0]+.02,p[1],p[2]),(p[0]+.036,p[1]+.004,p[2]-.004),(p[0]+.040,p[1]+.02,p[2]-.06),(p[0]+.022,p[1]+.045,p[2]-.13),(p[0]+.04,p[1]+.05,p[2]-.2),(p[0]+.075,p[1]+.05,p[2]-.26),(p[0]+.09,p[1]+.05,p[2]-.4)],.0028,m('cable'))
def headset(mic=True,mat='plastic',band=True,both=True,r=.027):
    def go(A):
        mt,fo,ch=m(mat),m('foam'),m('chrome')
        for s,e in ((1,A['earA']),(-1,A['earB'])):
            if s<0 and not both: continue
            y,z=e[1]-.004,e[2]-.004; x=e[0]
            f.prim('cylinder',(x+s*.004,y,z),fo,rot=(0,math.pi/2,0),radius=r,depth=.016,vertices=48,bevel=.006); f.prim('cylinder',(x+s*.017,y,z),mt,rot=(0,math.pi/2,0),radius=r*.88,depth=.014,vertices=48,bevel=.004); f.prim('cylinder',(x+s*.0245,y,z),ch,rot=(0,math.pi/2,0),radius=r*.35,depth=.003,vertices=32,bevel=.001)
        x,y,z=A['earA'][0]+.014,A['earA'][1]-.004,A['earA'][2]; t=A['top']+.012
        if band:
            pts=[(x*math.cos(a),y,z+.01+(t-z-.01)*math.sin(a)**.8) for a in np.linspace(0,math.pi,15)]
            f.curve(pts,.0036,mt); f.curve([(p[0]*.985,p[1]+.004,p[2]-.004) for p in pts],.0042,fo)
        if mic:
            q=A['mouth']; f.curve([(x+.006,y,z-.012),(x+.006,y-.03,z-.045),(x-.018,q[1]-.012,q[2]-.018),(q[0]+.034,q[1]-.040,q[2]-.012)],.0018,ch); f.prim('uv_sphere',(q[0]+.031,q[1]-.042,q[2]-.012),fo,radius=.0082,scale=(1,1.25,1))
    return go
def shell(A,test,off,mt,thick=.004,wob=0,sub=1,body=False):
    """A layer lifted off the skin wherever test(point) is true: hats, whisker bases, headbands."""
    P=A['P']; hd=set(range(13380)) if body else set(A['head'].tolist()); F=[q for q in A['F'] if all(int(v) in hd for v in q) and all(test(P[int(v)]) for v in q)]
    ids=sorted({int(v) for q in F for v in q}); mp={v:i for i,v in enumerate(ids)}; me=bpy.data.meshes.new('sh'); me.from_pydata(P[ids].tolist(),[],[[mp[int(v)] for v in q] for q in F]); me.materials.append(mt); me.update()
    n=np.array([v.normal[:] for v in me.vertices]); 
    for i,v in enumerate(me.vertices): v.co=Vector(P[ids[i]])+Vector(n[i])*(off(P[ids[i]]) if callable(off) else off)
    o=bpy.data.objects.new('sh',me); bpy.context.collection.objects.link(o)
    for p in me.polygons: p.use_smooth=True
    sm=o.modifiers.new('sm','SMOOTH'); sm.factor=.5; sm.iterations=wob; so=o.modifiers.new('t','SOLIDIFY'); so.thickness=thick; so.offset=1; b=o.modifiers.new('u','SUBSURF'); b.levels=b.render_levels=sub; return o
def beanie(A):
    z0=A['eL'][2]+.040; c=A['earA'][1]
    t=lambda p: p[2]>z0-max(0,(p[1]-A['front'])*.28)
    mt=m('wool'); nt=mt.node_tree; w=nt.nodes.new('ShaderNodeTexWave'); w.inputs['Scale'].default_value=60; w.bands_direction='X'; w.inputs['Distortion'].default_value=1.5; tc=nt.nodes.new('ShaderNodeTexCoord'); b=nt.nodes.new('ShaderNodeBump'); b.inputs['Strength'].default_value=.9; b.inputs['Distance'].default_value=.0025
    nt.links.new(tc.outputs['Object'],w.inputs['Vector']); nt.links.new(w.outputs[1],b.inputs['Height']); nt.links.new(b.outputs[0],nt.nodes['Principled BSDF'].inputs['Normal'])
    shell(A,t,lambda p:.009+max(0,p[2]-A['top']+.05)*.35,mt,.006,14,2)
    shell(A,lambda p: t(p) and p[2]<z0+.036-max(0,(p[1]-A['front'])*.28),.014,mt,.007,6,2)
def band(z,h,mat='dark',off=.003): 
    return lambda A: shell(A,lambda p: abs(p[2]-(A['eL'][2]+z)+(p[1]-A['front'])*.10)<h,off,m(mat),.003,8,2)
def loupe(A):
    band(.052,.013,'dark',.004)(A); e=A['eL']; ch,dk=m('chrome'),m('dark'); y=A['front']-.020
    f.curve([(e[0]*.7,y+.018,e[2]+.055),(e[0]*.9,y-.012,e[2]+.05),(e[0],y-.006,e[2]+.022)],.0022,ch)
    f.prim('cylinder',(e[0],y-.004,e[2]),dk,rot=(math.pi/2,0,0),radius=.0175,depth=.020,vertices=48,bevel=.002); f.prim('torus',(e[0],y-.015,e[2]),ch,rot=(math.pi/2,0,0),major_radius=.0165,minor_radius=.0018,major_segments=48)
    g=f.mat('glass',col=(.02,.03,.03),rough=.03,coat=1); f.prim('uv_sphere',(e[0],y-.0115,e[2]),g,radius=.0152,scale=(1,.25,1))
def whiskers(test,n,length,mat,r=.00022,down=.8,seed=1,spread=.35):
    def go(A):
        P=A['P']; rng=np.random.default_rng(seed); hd=set(A['head'].tolist()); T=[]
        for q in A['F']:
            if all(int(v) in hd for v in q) and test(A,P[q.astype(int)].mean(0)): T+= [(q[0],q[1],q[2]),(q[0],q[2],q[3])]
        T=np.array(T,int); a,b,c=P[T[:,0]],P[T[:,1]],P[T[:,2]]; N=np.cross(b-a,c-a); ar=np.linalg.norm(N,axis=1); ok=ar>1e-12; a,b,c,N,ar=a[ok],b[ok],c[ok],N[ok],ar[ok]; N/=ar[:,None]
        i=rng.choice(len(ar),n,p=ar/ar.sum()); u,v=rng.random((2,n)); k=u+v>1; u[k],v[k]=1-u[k],1-v[k]; p=a[i]+(b-a)[i]*u[:,None]+(c-a)[i]*v[:,None]; d=N[i]*(1-down)+np.array([0,-.15,-1])*down+rng.normal(0,spread,(n,3)); d[:,0]+=np.sign(p[:,0])*.35*down; d/=np.linalg.norm(d,axis=1)[:,None]
        cu=bpy.data.curves.new('w','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=0; cu.materials.append(m(mat)); L=length*rng.uniform(.6,1.15,n)
        for j in range(n):
            s=cu.splines.new('POLY'); s.points.add(2); q=p[j]-N[i[j]]*.0003
            for t,pt in enumerate(s.points): x=q+N[i[j]]*(.35*L[j]*min(t,1)*down)+d[j]*L[j]*t/2; pt.co=(*x,1); pt.radius=(1,.9,.25)[t]
        o=bpy.data.objects.new('w',cu); bpy.context.collection.objects.link(o)
    return go
tache=lambda A,p: abs(p[0])<.031 and A['mouth'][2]+.0065-abs(p[0])*.35<p[2]<A['nose'][2]-.0095-abs(p[0])*.30 and p[1]<A['mouth'][1]+.015
def jaw(A,p):
    mz=A['mouth'][2]; e=A['front']
    if p[1]>A['earA'][1]-.012 or p[2]<mz-.055: return False
    top=A['nose'][2]-.010 if abs(p[0])<.03 else A['nose'][2]-.012+max(0,p[1]-e-.03)*.8
    return p[2]<top and not (abs(p[0])<.026 and abs(p[2]-mz)<.009)
stubble=whiskers(jaw,5200,.0019,'hairgrey',.00013,.35,3,.3)
stubble_dark=whiskers(jaw,6000,.0017,'hairdark',.00013,.35,3,.3)
moustache=whiskers(tache,2600,.015,'hairgrey',.00042,.75,2,.16)
def lens_up(A): glasses(up=.072,back=.018,gap=.017,rx=.024,rz=.018,sq=2.6,mat='dark',r=.0013)(A)
def earpiece(A):
    e=A['earA']; f.prim('cylinder',(e[0]-.006,e[1]-.010,e[2]-.008),m('cream'),rot=(0,math.pi/2,0),radius=.010,depth=.016,vertices=32,bevel=.003); f.curve([(e[0],e[1]-.01,e[2]-.012),(e[0]+.004,e[1]-.004,e[2]-.05),(e[0]-.012,e[1]+.02,e[2]-.10),(e[0]+.0,e[1]+.03,e[2]-.17)],.0014,m('cream'))
def defenders(A):
    """Ear defenders pushed down round the neck."""
    z=A['mouth'][2]-.088; y=A['mouth'][1]+.05; R=.098
    f.curve([(R*math.sin(t),y+.05+R*.95*math.cos(t),z+.022*math.cos(t)) for t in np.linspace(-2.1,2.1,15)],.0055,m('dark'))
    for s in(1,-1):
        x,yy=s*R*math.sin(2.1),y+.05+R*.95*math.cos(2.1); f.prim('cylinder',(x,yy-.012,z-.024),m('orange'),rot=(.25,math.pi/2,s*-.75),radius=.031,depth=.026,vertices=48,bevel=.009); f.prim('cylinder',(x-s*.011,yy-.001,z-.024),m('foam'),rot=(.25,math.pi/2,s*-.75),radius=.030,depth=.018,vertices=48,bevel=.006)
def vest(A):
    zt=A['mouth'][2]-.10; hv=f.mat('hv',col=(.85,.33,.03),rough=.7); rf=f.mat('rf',col=(.9,.9,.85),rough=.25,metal=.3)
    ok=lambda p:.052<abs(p[0])+max(0,zt-.03-p[2])*-.12<.165 and zt-.40<p[2]<zt+.005
    shell(A,ok,.017,hv,.003,26,2,True); shell(A,lambda p: ok(p) and .094<abs(p[0])<.132,.0205,rf,.002,26,2,True)
def lanyard(A):
    zt=A['mouth'][2]; y=A['mouth'][1]; c=m('dark')
    f.curve([(.06,y+.06,zt-.10),(.055,y+.02,zt-.14),(.03,y-.022,zt-.20),(.004,y-.05,zt-.28)],.0022,c); f.curve([(-.06,y+.06,zt-.10),(-.055,y+.02,zt-.14),(-.03,y-.022,zt-.20),(-.004,y-.05,zt-.28)],.0022,c)
def pencil(A):
    e=A['earA']; f.curve([(e[0]*.97,e[1]-.075,e[2]+.030),(e[0]*.985,e[1]-.03,e[2]+.034),(e[0]*.97,e[1]+.05,e[2]+.04)],.0034,m('pencil'))
def pearls(A):
    for e,s in((A['earA'],1),(A['earB'],-1)): f.prim('uv_sphere',(e[0]-s*.008,e[1]-.014,e[2]-.034),f.mat('pearl',col=(.8,.78,.74),rough=.15,coat=1),radius=.0055)
