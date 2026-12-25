"""Pell's own things, matched to Kev's reference picture: cropped hair, grey beard, square glasses, company jacket."""
import numpy as np, math, bpy
import portrait as f, worn as k
from mathutils import Vector
def scalp(A,test,n,seed):
    """Random points on the scalp where test(p) holds: positions and normals."""
    P=A['P']; hd=set(A['head'].tolist()); T=[]
    for q in A['F']:
        if all(int(v) in hd for v in q) and test(P[q.astype(int)].mean(0)): T+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
    T=np.array(T,int); a,b,c=P[T[:,0]],P[T[:,1]],P[T[:,2]]; N=np.cross(b-a,c-a); ar=np.linalg.norm(N,axis=1); ok=ar>1e-12; a,b,c,N,ar=a[ok],b[ok],c[ok],N[ok],ar[ok]; N/=ar[:,None]
    g=np.random.default_rng(seed); i=g.choice(len(ar),n,p=ar/ar.sum()); u,v=g.random((2,n)); s=u+v>1; u[s],v[s]=1-u[s],1-v[s]
    return a[i]+(b-a)[i]*u[:,None]+(c-a)[i]*v[:,None],N[i],g
def strands(paths,r,mat):
    cu=bpy.data.curves.new('h','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=1; cu.materials.append(mat)
    for p in paths:
        s=cu.splines.new('POLY'); s.points.add(len(p)-1)
        for i,q in enumerate(p): s.points[i].co=(*q,1); s.points[i].radius=1-.75*(i/(len(p)-1))**2
    o=bpy.data.objects.new('h',cu); bpy.context.collection.objects.link(o)
def crop(A,length=.034,top=.085,seed=5,dark='hairmix',grey='hairgrey'):
    """Long and untidy on top, clipped short at the sides."""
    ez=A['eL'][2]; fy=A['front']; ear=A['earA']
    line=lambda p: ez+.064-max(0,p[1]-fy-.045)*.10-max(0,abs(p[0])-.035)*.25       # where the forehead stops
    ontop=lambda p: p[2]>max(line(p),ez+top-.022-max(0,p[1]-fy-.10)*.12) and p[1]>fy+.012
    side=lambda p: p[1]>fy+.050 and p[2]>ear[2]-.012-max(0,p[1]-ear[1])*.45 and not ontop(p) and (p[2]>ear[2]+.034 or p[1]>ear[1]+.016 or (p[1]<ear[1]-.018 and p[1]>ear[1]-.034)) and p[2]<line(p)+.05 and (p[1]>fy+.075 or p[2]>ez+.02)
    md=f.mat('hm',col=(.075,.062,.052),rough=.42); mg=f.mat('hg',col=(.36,.34,.32),rough=.42)
    k.shell(A,ontop,.0012,f.mat('root',col=(.03,.026,.022),rough=.9),.001,2,1)
    C,N,g=scalp(A,ontop,330,seed); D=[];G=[]
    for c,n in zip(C,N):
        fr=np.clip((c[1]-fy-.02)/.15,0,1); d=np.array([.10*np.sign(c[0])*abs(c[0])/.06-.20,-.95+.75*fr,.30+.2*fr])+g.normal(0,.33,3); d/=np.linalg.norm(d); L=length*g.uniform(.65,1.35)*(1-.35*fr); w=g.uniform(-.5,.5,3)
        for j in range(30):
            q=c+np.cross(n,g.normal(0,1,3))*.0042; dd=d+g.normal(0,.10,3); l=L*g.uniform(.7,1.1); p=[]
            for t in (0,.25,.5,.75,1): p.append(q+n*l*.50*math.sin(t*2.2)+dd*l*t*.75+w*l*.30*t*t+np.array([0,-.12,-.48])*l*t*t+(c-q)*t*.30)
            (G if g.random()<.22 else D).append(p)
    strands(D,.00020,md); strands(G,.00020,mg)
    Q,N,g=scalp(A,side,15000,seed+1); S=[[q,q+(n*.55+np.array([0,.45,-.5])+g.normal(0,.2,3))*g.uniform(.002,.0042)] for q,n in zip(Q,N)]; h=[g.random()<.55 for _ in S]
    strands([s for s,a in zip(S,h) if a],.00013,mg); strands([s for s,a in zip(S,h) if not a],.00013,md)
def beard(A):
    k.whiskers(k.jaw,15000,.0030,'hairgrey',.00013,.45,3,.30)(A); k.whiskers(lambda A,p:k.jaw(A,p) and (p[2]>A['mouth'][2]+.004 or p[1]>A['mouth'][1]+.03),6000,.0028,'hairdark',.00012,.45,9,.30)(A); k.whiskers(k.tache,1500,.0034,'hairdark',.00012,.6,4,.25)(A); k.whiskers(k.tache,1500,.0034,'hairgrey',.00012,.6,6,.25)(A)
def cloth(name,col,rough,scale,strength,ribs=0):
    """Cloth with creases; ribs>0 makes knitted cuffs and collars."""
    m=f.mat(name,col=col,rough=rough); nt=m.node_tree; L=nt.links.new; tc=nt.nodes.new('ShaderNodeTexCoord'); b=nt.nodes.new('ShaderNodeBump'); b.inputs['Strength'].default_value=strength
    if ribs: w=nt.nodes.new('ShaderNodeTexWave'); w.bands_direction='X'; w.inputs['Scale'].default_value=ribs; L(tc.outputs['UV'],w.inputs['Vector']); L(w.outputs[1],b.inputs['Height']); b.inputs['Distance'].default_value=.002
    else:
        w=nt.nodes.new('ShaderNodeTexNoise'); w.inputs['Scale'].default_value=scale; w.inputs['Detail'].default_value=6; w.inputs['Distortion'].default_value=.25; L(tc.outputs['Object'],w.inputs['Vector']); L(w.outputs[0],b.inputs['Height']); b.inputs['Distance'].default_value=.012
        r=nt.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.35; r.color_ramp.elements[1].position=.75; r.color_ramp.elements[0].color=(*[c*.85 for c in col],1); r.color_ramp.elements[1].color=(*[c*1.35 for c in col],1); L(w.outputs[0],r.inputs[0]); L(r.outputs[0],nt.nodes['Principled BSDF'].inputs['Base Color'])
    L(b.outputs[0],nt.nodes['Principled BSDF'].inputs['Normal']); return m
def jacket(A):
    """A worn company bomber: zip open, ribbed collar, name patch, shoulder seams."""
    mz,my=A['mouth'][2],A['mouth'][1]; P=A['P']; body=P[:13380]; ny=my+.062; zt=mz-.088
    gap=lambda z:.050+max(0,zt-z)*.10
    # the jacket grows out of the shirt underneath, so the two never cross
    sh=bpy.data.objects['male_casualsuit01'].data; SV=np.array([v.co[:] for v in sh.vertices]); SN=np.array([v.normal[:] for v in sh.vertices])
    def ok(p): return p[2]>mz-.55 and math.hypot(p[0]*.92,p[1]-ny-.004)>.094 and (p[1]>ny-.01 or abs(p[0])>gap(p[2]))
    FA=[list(q.vertices) for q in sh.polygons if all(ok(SV[v]) for v in q.vertices)]; ids=sorted({v for q in FA for v in q}); mp={v:i for i,v in enumerate(ids)}
    me=bpy.data.meshes.new('jacket'); me.from_pydata([(SV[v]+SN[v]*.008).tolist() for v in ids],[],[[mp[v] for v in q] for q in FA]); [setattr(p,'use_smooth',True) for p in me.polygons]
    me.materials.append(cloth('nylon',(.012,.014,.021),.55,16,.8)); o=bpy.data.objects.new('jacket',me); bpy.context.collection.objects.link(o)
    x=o.modifiers.new('sm','SMOOTH'); x.factor=.5; x.iterations=6; x=o.modifiers.new('t','SOLIDIFY'); x.thickness=.007; x.offset=1; x=o.modifiers.new('u','SUBSURF'); x.levels=x.render_levels=2
    # collar: a knitted band standing round the neck, open at the front
    rib=cloth('rib',(.010,.011,.015),.85,0,1.0,ribs=34); n=60; V=[];F=[];U=[]
    for i in range(n+1):
        t=math.radians(-146+292*i/n); fr=(1-math.cos(t))/2; R=.108+.004*fr
        for j,(dr,dz) in enumerate(((.012,-.014),(.004,.006),(-.001,.024),(.002,.040),(.008,.050))):
            V.append(((R+dr)*math.sin(t)*1.02,ny+.004+(R+dr)*.93*math.cos(t),zt+.016-.060*fr**1.3+dz*(1-.25*fr)))
    for i in range(n):
        for j in range(4): a=i*5+j; F.append((a,a+5,a+6,a+1)); U+=[(i/n,j/4),((i+1)/n,j/4),((i+1)/n,(j+1)/4),(i/n,(j+1)/4)]
    me=bpy.data.meshes.new('collar'); me.from_pydata(V,[],F); l=me.uv_layers.new(); [setattr(l.data[i],'uv',u) for i,u in enumerate(U)]; me.materials.append(rib); [setattr(p,'use_smooth',True) for p in me.polygons]; c=bpy.data.objects.new('collar',me); bpy.context.collection.objects.link(c); so=c.modifiers.new('t','SOLIDIFY'); so.thickness=.006; so.offset=0; s=c.modifiers.new('u','SUBSURF'); s.levels=s.render_levels=2
    # zip along both open edges, following the chest
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); ev=o.evaluated_get(dg); W=np.array([v.co[:] for v in ev.data.vertices]) if len(ev.data.vertices) else P
    def on(x,z): q=W[(np.abs(W[:,0]-x)<.03)&(W[:,1]<ny-.02)]; return q[np.argmin((q[:,0]-x)**2+(q[:,2]-z)**2)] if len(q) else np.array([x,my,z])
    zp=f.mat('zip',col=(.62,.56,.42),metal=1,rough=.3)
    for sx in(1,-1):
        pts=[on(sx*(gap(z)+.004),z) for z in np.linspace(zt-.03,zt-.26,12)]; pts=[(p[0]-sx*.002,p[1]-.003,p[2]) for p in pts]; f.curve(pts,.0024,zp)
    return on
def patch(A,on,x=.112,dz=-.205):
    """A small stitched name patch on the chest."""
    p=on(x,A['mouth'][2]+dz); m=f.mat('patch',col=(.62,.55,.40),rough=.8); d=f.mat('stitch',col=(.05,.04,.035),rough=.8); q=dict(rot=(math.radians(68),0,math.radians(28)))
    f.prim('cube',(p[0],p[1]-.004,p[2]),m,scale=(.058,.026,.003),size=1,bevel=.0008,**q)
def necklace(A):
    """Telephone headset pushed down round the neck, sitting on the collar."""
    mz=A['mouth'][2]; ny=A['mouth'][1]+.062; R=.122; dk,fo,cr=k.m('plastic'),k.m('foam'),k.m('cream')
    f.curve([(R*math.sin(t),ny+R*.95*math.cos(t),mz-.062-.085*((1-math.cos(t))/2)) for t in np.linspace(-2.15,2.15,17)],.0042,dk)
    for s in(1,-1):
        x,y,z=s*R*math.sin(2.15),ny+R*.95*math.cos(2.15)-.006,mz-.146
        f.prim('cylinder',(x,y,z),cr,rot=(.35,math.pi/2,s*-.75),radius=.025,depth=.018,vertices=48,bevel=.006); f.prim('cylinder',(x-s*.010,y+.009,z),fo,rot=(.35,math.pi/2,s*-.75),radius=.026,depth=.014,vertices=48,bevel=.005); f.prim('cylinder',(x+s*.009,y-.009,z),k.m('chrome'),rot=(.35,math.pi/2,s*-.75),radius=.009,depth=.004,vertices=32,bevel=.001)
    f.curve([(.100,ny-.085,mz-.150),(.080,ny-.130,mz-.158),(.058,ny-.142,mz-.150)],.0018,k.m('chrome')); f.prim('uv_sphere',(.056,ny-.143,mz-.149),fo,radius=.0075)
def outfit(A): on=jacket(A); patch(A,on); necklace(A)
square=k.glasses(rx=.0262,rz=.0172,sq=3.6,r=.0011,mat='chrome',up=-.001)
