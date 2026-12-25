from where import REPO,WORK,HUMAN
import sys
import bpy,portrait as f,math
from mathutils import Vector
def go(path,out,w,h,spp,yaw,up,dist=1.5,lens=175,k=1):
    s=f.setup(w,h,spp); bpy.ops.import_scene.gltf(filepath=path); 
    for o in s.objects:
        if o.type=='MESH':
            for p in o.data.polygons: p.use_smooth=True
    arm=[o for o in s.objects if o.type=='ARMATURE'][0]; act=bpy.data.actions[ACT]; arm.animation_data_create(); [arm.animation_data.nla_tracks.remove(t) for t in list(arm.animation_data.nla_tracks)]; arm.animation_data.action=act; arm.animation_data.action_slot=act.slots[0]; s.frame_set(FR); bpy.context.view_layer.update(); hb=[b for b in arm.pose.bones if b.name.lower().endswith('head')][0]; H=arm.matrix_world@hb.head; T=arm.matrix_world@hb.tail; print('HEAD',H,T,[o.dimensions[:] for o in s.objects if o.type=='MESH'][:3])
    c=(H.x,H.y,H.z+up); f.lights(c,yaw,k); f.camera(c,yaw,dist,lens,-3); s.render.filepath=out; bpy.ops.render.render(write_still=True)
ACT=sys.argv[5] if len(sys.argv)>5 else 'idle'; FR=int(sys.argv[6]) if len(sys.argv)>6 else 20
R=REPO+'/art/characters/'
w,h,sp=int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4])
for a in sys.argv[1].split(','):
    n,y=a.split(':'); go(R+{'guard':'guard/source/guard.glb','shell':'courier_tripo/source/courier.glb'}[n],WORK+f'/r/{n}_{y}.png',w,h,sp,float(y),.03)
