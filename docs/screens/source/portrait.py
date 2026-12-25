from where import REPO,WORK,HUMAN
import sys,os,math,json
import bpy,addon_utils,numpy as np
from mathutils import Vector
import human_data as mh
TX=mh.A+'textures/'
CAT=json.load(open(mh.A+'catalog.json'))
CAT['tongue']=[CAT['tongue']]
def entry(kind,id): return next(e for e in CAT[kind] if e['id']==id)
B=lambda P: np.stack([P[:,0],-P[:,2],P[:,1]],1)*0.1
def mesh(name,V,faces,uvs,fuv,mat,sub=0):
    ids,inv=np.unique(np.concatenate([np.asarray(q,int) for q in faces]),return_inverse=True); V=np.asarray(V)[ids]; sp=np.cumsum([len(q) for q in faces])[:-1]; faces=np.split(inv.ravel(),sp)
    me=bpy.data.meshes.new(name); me.from_pydata(V.tolist(),[],[list(map(int,f)) for f in faces]); 
    if uvs is not None:
        l=me.uv_layers.new(); idx=np.concatenate([np.asarray(f,int) for f in fuv]); l.data.foreach_set('uv',uvs[idx].astype('f4').ravel())
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.materials.append(mat); me.update()
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
    if sub: m=o.modifiers.new('s','SUBSURF'); m.levels=m.render_levels=sub
    return o
def img(n,data=False):
    f=n if n.startswith('/') else TX+n
    i=bpy.data.images.load(f,check_existing=True)
    if data: i.colorspace_settings.name='Non-Color'
    return i
def mat(name,tex=None,rough=.6,alpha=False,val=1,sat=1,normal=None,sss=0,bump=0,col=None,metal=0,coat=0,mult=None,gamma=1,emit=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; L=nt.links.new
    b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; b.inputs['Coat Weight'].default_value=coat
    if col: b.inputs['Base Color'].default_value=(*col,1)
    if emit: b.inputs['Emission Color'].default_value=(*emit,1); b.inputs['Emission Strength'].default_value=1
    if tex:
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=img(tex)
        h=nt.nodes.new('ShaderNodeHueSaturation'); h.inputs['Saturation'].default_value=sat; h.inputs['Value'].default_value=val; L(t.outputs['Color'],h.inputs['Color'])
        g=nt.nodes.new('ShaderNodeGamma'); g.inputs[1].default_value=gamma; L(h.outputs[0],g.inputs[0]); out=g.outputs[0]
        L(out,b.inputs['Base Color'])
        if alpha: L(t.outputs['Alpha'],b.inputs['Alpha'])
        if bump:
            bw=nt.nodes.new('ShaderNodeRGBToBW'); L(t.outputs['Color'],bw.inputs[0])
            n=nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=900; n.inputs['Detail'].default_value=3
            tc=nt.nodes.new('ShaderNodeTexCoord'); L(tc.outputs['Object'],n.inputs['Vector'])
            b1=nt.nodes.new('ShaderNodeBump'); b1.inputs['Strength'].default_value=bump; b1.inputs['Distance'].default_value=.0007; L(bw.outputs[0],b1.inputs['Height'])
            b2=nt.nodes.new('ShaderNodeBump'); b2.inputs['Strength'].default_value=.18; b2.inputs['Distance'].default_value=.00015; L(n.outputs[0],b2.inputs['Height']); L(b1.outputs[0],b2.inputs['Normal']); L(b2.outputs[0],b.inputs['Normal'])
    if normal:
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=img(normal,True); n=nt.nodes.new('ShaderNodeNormalMap'); n.inputs[0].default_value=1.3; L(t.outputs[0],n.inputs['Color']); L(n.outputs[0],b.inputs['Normal'])
    if sss: b.inputs['Subsurface Weight'].default_value=sss; b.inputs['Subsurface Radius'].default_value=(1,.35,.2); b.inputs['Subsurface Scale'].default_value=.008
    return m
def proxy(kind,id,P,sub=1,**kw):
    e=entry(kind,id); m,a=mh.pack(e['file']); V=mh.fit(e['file'],P); M=e['material']
    sz=a['faceSizes'].astype(int); off=np.concatenate([[0],np.cumsum(sz)]); fs=[a['faceVerts'][off[i]:off[i+1]] for i in range(len(sz))]; fu=[a['faceUVs'][off[i]:off[i+1]] for i in range(len(sz))]
    k=dict(rough=M['roughness'],alpha=M['alpha']!='opaque',normal=M.get('normal')); k.update(kw); sh=k.pop('shift',None); tex=k.pop('tex',None) or M['diffuse']
    if sh is not None: V=sh(V)
    return mesh(id,B(V),fs,a['uvs'].reshape(-1,2),fu,mat(id,tex,**k),sub),a['deleteVerts'],V
def curve(pts,r,m,cyc=False,res=12):
    c=bpy.data.curves.new('c','CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=4; c.resolution_u=res
    s=c.splines.new('NURBS'); s.points.add(len(pts)-1); 
    for p,q in zip(s.points,pts): p.co=(*q,1)
    s.use_cyclic_u=cyc; s.use_endpoint_u=not cyc; s.order_u=4 if len(pts)>3 else len(pts)
    o=bpy.data.objects.new('c',c); c.materials.append(m); bpy.context.collection.objects.link(o); return o
def prim(kind,loc,m,rot=(0,0,0),scale=(1,1,1),bevel=0,**k):
    getattr(bpy.ops.mesh,'primitive_'+kind+'_add')(location=loc,rotation=rot,**k); o=bpy.context.object; o.scale=scale; o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth=True
    if bevel: b=o.modifiers.new('b','BEVEL'); b.width=bevel; b.segments=3
    return o
def setup(w,h,spp):
    bpy.ops.wm.read_factory_settings(use_empty=True); addon_utils.enable('cycles'); s=bpy.context.scene; s.render.engine='CYCLES'
    s.world=bpy.data.worlds.new('w'); s.world.use_nodes=True; s.world.node_tree.nodes['Background'].inputs[0].default_value=(.5,.6,.7,1); s.world.node_tree.nodes['Background'].inputs[1].default_value=.045
    s.cycles.samples=spp; s.cycles.use_denoising=True; s.cycles.max_bounces=6; s.cycles.transparent_max_bounces=24
    s.render.resolution_x=w; s.render.resolution_y=h; s.render.film_transparent=True; s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - Medium High Contrast'
    s.render.threads_mode='AUTO'; return s
def area(loc,at,size,power,col=(1,1,1)):
    l=bpy.data.lights.new('l','AREA'); l.size=size; l.energy=power; l.color=col; o=bpy.data.objects.new('l',l); o.location=loc; bpy.context.collection.objects.link(o)
    o.rotation_euler=(Vector(at)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); return o
def lights(c,yaw,k=1):
    """Same three lights for everyone, placed relative to the camera: hard key upper left, thin fill, bright edge from behind right."""
    def at(az,el,d):
        a=math.radians(yaw+az); e=math.radians(el); return Vector(c)+Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))*d
    area(at(-58,32,1.0),c,.28,13*k); area(at(35,-8,1.2),c,.9,1.1*k); area(at(148,22,.9),c,.25,17*k); area(at(-150,35,.9),c,.25,6*k)
def camera(c,yaw,dist,lens,pitch=0):
    a=math.radians(yaw); cam=bpy.data.cameras.new('c'); cam.lens=lens; cam.sensor_width=36; o=bpy.data.objects.new('c',cam); bpy.context.collection.objects.link(o)
    o.location=Vector(c)+Vector((math.sin(a),-math.cos(a),math.tan(math.radians(pitch))))*dist; o.rotation_euler=(Vector(c)-o.location).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=o
def eB(V): q=B(V); return (q.max(0)+q.min(0))/2
def person(spec,expr='neutral'):
    W={}
    g,age,race=spec['sex'],spec['age'],spec.get('race','caucasian')
    for a,w in age.items():
        for ra,rw in (race.items() if isinstance(race,dict) else [(race,1)]): W[f'macrodetails/{ra}-{g}-{a}']=w*rw
        W[f"macrodetails/universal-{g}-{a}-{spec.get('muscle','average')}muscle-{spec.get('weight','average')}weight"]=w
    for k,v in spec.get('face',{}).items():
        if k.startswith('*/'):      # both sides
            pass
        d,n=k.split('/')
        for s in (('l-','r-') if n.startswith('@') else ('',)): W[f"{d}/{s}{n.lstrip('@')}"]=v
    base=mh.morph(W)
    X=dict(W)
    for k,v in {**EXPR[expr]}.items():
        for n in ([k.replace('@','left'),k.replace('@','right')] if '@' in k else [k]): X['expression/units/caucasian/'+n]=X.get('expression/units/caucasian/'+n,0)+v
    P=mh.morph(X)
    for s,n in ((1,'L'),(-1,'R')): P=mh.bend(P,f'clavicle.{n}',(0,0,1),-s*spec.get('slump',4)); P=mh.bend(P,f'upperarm01.{n}',(0,0,1),-s*spec.get('arms',34))
    for bn,ax,dg in spec.get('pose',[]): P=mh.bend(P,bn,ax,dg)
    if spec.get('nod'): P=mh.bend(P,'neck01',(1,0,0),spec['nod'])
    m,a=mh.pack('base.pack'); dele=set()
    if spec.get('outfit'):
        o=dict(spec['outfit']); id=o.pop('id'); _,dv,_=proxy('outfits',id,P,**o); dele|=set(dv.tolist())
    if spec.get('shoes'): _,dv,_=proxy('shoes',spec['shoes'],P,sub=1,sat=0,val=.5); dele|=set(dv.tolist())
    for h in spec.get('hair',[]):
        h=dict(h); id=h.pop('id'); proxy('hats' if 'fedora' in id else 'hair',id,P,sub=0,**h)
    if spec.get('brows'): b=dict(spec['brows']); proxy('eyebrows',b.pop('id'),P,sub=1,**b)
    proxy('eyelashes',spec.get('lashes','eyelashes01'),P,sub=1,val=.3)
    F=a['faceVerts'].reshape(-1,4); U=a['faceUVs'].reshape(-1,4); BPz=B(P); zc=spec.get('trim'); jz=BPz[F].mean(1); keep=[i for i in range(len(F)) if not all(int(v) in dele for v in F[i]) and not (zc and abs(jz[i,0])>zc[0] and jz[i,2]<jz[a['regions'][F[:,0]]==0][:,2].min()-zc[1])]
    mesh('body',B(P),F[keep],a['uvs'].reshape(-1,2),U[keep],mat('skin',spec['skin'],rough=spec.get('rough',.45),sss=.12,bump=spec.get('bump',.5),val=spec.get('sval',1),gamma=spec.get('sgam',1.0),coat=.0),2)
    E=CAT['eyeMesh']; e=dict(file='proxies/eyes_high-poly.pack')
    gz=spec.get('gaze',(0,0)); gx=EXPR.get('_gaze',{}).get(expr,(0,0)); yaw,pit=math.radians(gz[0]+gx[0]),math.radians(gz[1]+gx[1])
    def look(V):
        V=V.copy()
        for s in (V[:,0]>0,V[:,0]<=0):
            c=(V[s].max(0)+V[s].min(0))/2; q=V[s]-c; cy,sy=math.cos(yaw),math.sin(yaw); q=np.stack([q[:,0]*cy+q[:,2]*sy,q[:,1],-q[:,0]*sy+q[:,2]*cy],1); cp,sp=math.cos(pit),math.sin(pit)
            V[s]=np.stack([q[:,0],q[:,1]*cp+q[:,2]*sp,-q[:,1]*sp+q[:,2]*cp],1)+c
        return V
    m2,a2=mh.pack(e['file']); V=look(mh.fit(e['file'],P)); sz=a2['faceSizes'].astype(int); off=np.concatenate([[0],np.cumsum(sz)])
    mesh('eyes',B(V),[a2['faceVerts'][off[i]:off[i+1]] for i in range(len(sz))],a2['uvs'].reshape(-1,2),[a2['faceUVs'][off[i]:off[i+1]] for i in range(len(sz))],mat('eye',spec.get('eyes','eyes_brown.png'),rough=.08,alpha=True,coat=1,val=1.1),1)
    for k in('teeth','tongue'):
        t=CAT[k][0]; proxy(k,t['id'],P,sub=1)
    ey=B(V); eL=ey[V[:,0]>0]; eR=ey[V[:,0]<=0]
    BP=B(P); hd=np.where((a['regions']==0))[0]; er=hd[np.argmax(BP[hd,0])]; el=hd[np.argmin(BP[hd,0])]; fr=hd[np.argsort(np.abs(BP[hd,0]))[:400]]; fr=fr[BP[fr,2]<eB(V)[2]-.012]; tip=BP[fr[np.argmin(BP[fr,1])]]
    tm=B(mh.fit(CAT['teeth'][0]['file'],base)); bpy.context.view_layer.update()
    A=dict(P=BP,F=F,head=hd,earA=BP[er],earB=BP[el],top=BP[hd,2].max(),nose=tip,mouth=(tm.max(0)+tm.min(0))/2,eL=(eL.max(0)+eL.min(0))/2,eR=(eR.max(0)+eR.min(0))/2,front=eL[:,1].min())
    for f in spec.get('extras',[]): f(A)
    return A
def glb(path,yaw=0,smooth=True):
    bpy.ops.import_scene.gltf(filepath=path); ob=[o for o in bpy.context.scene.objects if o.type=='MESH']
    return ob
def shoot(spec,expr,out,w=720,h=840,spp=64):
    s=setup(w,h,spp); A=person(spec,expr); mid=(A['eL']+A['eR'])/2; c=(mid[0],mid[1]+.06,mid[2]-spec.get('drop',.055))
    yaw=spec.get('yaw',26); lights(c,yaw,spec.get('light',1)); camera(c,yaw,1.5,spec.get('lens',136),spec.get('pitch',-3)); s.render.filepath=out; bpy.ops.render.render(write_still=True)
EXPR={}
if __name__=='__main__':
    sys.modules['portrait']=sys.modules['__main__']; from people import PEOPLE,EXPR
    names=sys.argv[1].split(','); ex=sys.argv[2].split(','); q=float(sys.argv[3]) if len(sys.argv)>3 else .5; spp=int(sys.argv[4]) if len(sys.argv)>4 else 32
    for n in names:
        for e in ex: shoot(PEOPLE[n],e,WORK+f'/r/{n}_{e}.png',int(720*q),int(840*q),spp)
