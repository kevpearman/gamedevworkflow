from where import REPO,WORK
import sys
from hardware import *
P=WORK+'/p/'; OUT=WORK+'/b/'
AMB=(1,.42,.09); CYA=(.12,.62,.75); GRN=(.2,.8,.32)
def knobs(x,y,n,z=.14,dx=62,r=.2):
    for i in range(n):
        f.prim('cylinder',W(x+i*dx,y,z+.1),flat((.03,.03,.033),.4),radius=r,depth=.2,vertices=36,bevel=.03); f.prim('cube',W(x+i*dx+3,y-r*55,z+.21),flat((.7,.65,.5),.5),rot=(0,0,random.uniform(-1,1)),scale=(.012,.06,.01),size=2)
def vents(x,y,w,n,z=.14):
    for i in range(n): slab(x,y+i*16,w,8,flat((.004,.004,.005),.9),z-.005,.02,.04,.004)
def call(sc,spp):
    s=begin(spp,scale=sc,key=.8); wall('dark',scale=.12)
    plate(40,24,660,800,'grey'); plate(1220,24,660,800,'grey'); plate(716,24,488,800,'olive')
    crt(110,78,520,580,P+'dayshift_talking.copy.jpg',.14,'olive'); crt(1290,78,520,580,P+'pell_concerned.crew.jpg',.14,'olive')
    for x in(94,1274): tape(x,712,552,92,z=.14)
    crt(790,350,340,120,None,.14,'dark',26,glow=(.004,.03,.01)); tape(770,84,380,200,z=.14); vents(790,530,120,4); vents(1010,530,120,4)
    cable([(668,640),(740,724),(860,716),(960,650)],.06,(.05,.22,.09),.4); cable([(1252,640),(1180,724),(1060,716),(960,650)],.06,(.5,.2,.03),.4); f.prim('cylinder',W(960,636,.3),flat((.5,.45,.35),.3,1),radius=.32,depth=.25,vertices=48,bevel=.05); f.prim('cylinder',W(960,636,.45),flat((.02,.02,.02),.6),radius=.17,depth=.12,vertices=32)
    for i in range(5): lamp(840+i*60,770,AMB if i!=3 else GRN,i in(3,),z=.14)
    slab(210,850,1500,220,flat((.012,.012,.016),.5,bump=.1),0,.05,.1,.02); end(s,OUT+'call.png')
def rack(sc,spp):
    s=begin(spp,scale=sc,key=.42); wall('wall',scale=.10); slab(-20,96,1960,26,paint('steel'),.0,.5,.03,.05)
    for i,x in enumerate((60,670,1280)):
        sel=i==1; slab(x,122,580,700,paint('dark',scale=.14,grime=.75),-.1,.2,.08); slab(x+14,140,552,664,flat((.02,.02,.024),.75,bump=.3),-.02,.13,.06,.02)
        for a in(0,556): slab(x+a,122,24,700,paint('steel'),.0,.5,.03,.04)
        cable([(x+116,110),(x+119,150),(x+121,190)],.022,(.10,.10,.11),1.3)
        if sel: slab(x-10,112,600,714,flat((.6,.3,.1),.4,emit=(.95,.42,.085)),-.14,.24,.1,.03)
        shell_model(x+128,806,610,[-40,-52,-66][i],1.6)
        cardboard(x+250,150,306,642,.2,[-.6,.5,-.3][i],col=(.50,.36,.21) if not sel else (.66,.49,.29)); f.curve([W(x+403,112,.5),W(x+400,140,.5),W(x+403,174,.3)],.018,flat((.5,.45,.35),.6))
        point(x+150,140,3.4,250 if sel else 55,(1,.62,.3) if sel else (.5,.7,1),.5); point(x+400,60,5,170 if sel else 95,(1,.75,.5),.6)
        lamp(x+540,110,AMB,sel,12,z=.5)
    slab(40,832,1840,158,paint('grey',scale=.14),.0,.14,.05)
    for x,w,i,c in((230,560,'mags_smirk.crew.jpg',1),(810,380,'quill_neutral.crew.jpg',1),(1210,200,None,0),(1430,200,None,0),(1650,200,None,0)):
        slab(x,842,w,138,paint('dark'),.12,.12,.06); crt(x+22,858,92,106,(P+i) if i else None,.2,'dark',13,r=.14,strength=1.25 if x==230 else .7)
        if x==230: slab(x-7,835,w+14,152,flat((.6,.3,.1),.4,emit=(.9,.4,.08)),.09,.05,.1,.02)
    button(1540,1004,320,58,True,.0); end(s,OUT+'rack.png')
def bench(sc,spp):
    s=begin(spp,scale=sc,key=.75); wall('wall',scale=.10); plate(28,110,436,930,'olive'); crt(72,152,348,404,P+'quill_neutral.crew.jpg',.14,'grey',30); tape(66,620,360,58,z=.14); paper(60,700,372,300,.16,-.8,(.58,.52,.40),'tape')
    plate(478,110,976,930,'dark',scale=.13); C=[(494,172,464,0),(974,172,464,0),(494,463,224,1),(734,463,224,1),(974,463,224,1),(1214,463,224,2),(494,754,464,3),(974,754,464,3)]
    for x,y,w,k in C:
        if k==2: slab(x-9,y-9,w+18,240,flat((.6,.3,.1),.4,emit=(.95,.42,.085)),.14,.06,.12,.02)
        o=slab(x,y,w,222,paint(['olive','grey','grey','dark'][k],val=[.55,.72,.85,.4][k]),.14,.20 if k!=3 else .08,.07,.04); [screw(x+a,y+b,.34 if k!=3 else .22,6) for a in(14,w-14) for b in(14,208)]
        lamp(x+w-36,y+36,[(1,.82,.55),AMB,AMB,AMB][k],k<3,9,z=.34,k=.95)
    for y in(130,421,712): tape(494,y+2,600 if y<700 else 760,34,z=.14)
    paper(1486,150,374,640,.1,.7,(.66,.60,.47),'bull'); plate(1476,810,394,130,'grey'); button(1500,836,346,78,True,.14); plate(1476,960,394,80,'dark'); slab(1480,24,390,72,flat((.01,.008,.006),.3,coat=.4),.0,.12,.08,.03)
    for i,x in enumerate((60,186,350,480,640)): tape(x,36,(110,140,112,140,134)[i],56,(.02,.022,.03) if i!=1 else (.55,.22,.045),z=0,rot=random.uniform(-.8,.8))
    end(s,OUT+'bench.png')
def headcount(sc,spp):
    s=begin(spp,scale=sc,key=.8); wall('dark',scale=.12); crt(70,56,1780,900,None,.0,'olive',44,46,r=.5,glow=(.0015,.014,.019)); end(s,OUT+'headcount.png')
def salvage(sc,spp):
    s=begin(spp,True,sc,.8)
    for i,x in enumerate((238,730,1222)):
        z=.0 if i!=1 else .5
        if i==1: slab(x-10,314,480,490,flat((.6,.3,.1),.4,emit=(.95,.42,.085)),z-.1,.1,.14,.03)
        slab(x,324,460,470,paint(['grey','olive','rust'][i],val=.75),z,.34,.12,.06)
        for k in range(9): slab(x+40+k*43,338,24,44,flat((.02,.02,.022),.5),z+.30,.07,.02,.02)
        paper(x+22,400,416,374,z+.33,[-.4,.3,.6][i],(.66,.60,.47)); [screw(x+a,y,z+.34,8) for a in(16,444) for y in(342,)]
    end(s,OUT+'salvage.png')
def pause(sc,spp):
    s=begin(spp,scale=sc,key=.7); wall('wall',scale=.10); plate(50,40,350,1000,'olive'); tape(74,66,302,76,z=.14); button(82,176,286,76,True,.14); [button(82,y,286,70,False,.14) for y in(280,378,476)]; paper(80,590,290,210,.16,-1,(.58,.52,.40),'tape'); knobs(120,930,3,dx=100,r=.3)
    plate(420,40,1080,580,'dark'); crt(470,122,980,450,None,.14,'grey',30,glow=(.018,.0075,.0016),r=.3); tape(450,52,460,48,z=.14); plate(1516,40,354,580,'grey'); paper(1540,300,306,290,.16,.8,(.58,.52,.40),'tape')
    slab(1548,66,290,190,flat((.02,.02,.022),.4),.14,.2,.1,.04); slab(1562,80,262,162,flat((.62,.55,.40),.6,emit=(.10,.06,.02)),.3,.05,.08,.01)
    for i in range(21):
        a=math.radians(150-120*i/20); r1,r2=112,126 if i%5 else 136; cx,cy=1693,232; f.curve([W(cx+r1*math.cos(a),cy-r1*math.sin(a),.37),W(cx+r2*math.cos(a),cy-r2*math.sin(a),.37)],.012,flat((.55,.03,.02),.6) if i>=15 else flat((.03,.03,.03),.6))
    a=math.radians(150-120*.31); f.curve([W(1693,232,.42),W(1693+128*math.cos(a),232-128*math.sin(a),.42)],.016,flat((.6,.03,.02),.4)); f.prim('cylinder',W(1693,234,.42),flat((.02,.02,.02),.3),radius=.12,depth=.1,vertices=30)
    paper(424,650,1446,400,.05,-.25,(.62,.56,.43)); [slab(x,636,130,50,flat((.03,.03,.03),.35),.12,.12,.03,.03) for x in(700,1450)]; end(s,OUT+'pause.png')
def runover(sc,spp):
    s=begin(spp,scale=sc,key=.55); wall('dark',scale=.12); plate(40,40,560,1000,'olive'); crt(100,110,440,760,P+'dead.jpg',.14,'grey',34,r=.3); lamp(320,960,(1,.05,.03),True,16,z=.14); knobs(130,960,2); knobs(450,960,2)
    plate(620,40,1260,1000,'dark',scale=.13); paper(650,270,640,268,.18,-1.1,(.70,.65,.54),'tape'); tape(660,570,430,52,z=.14)
    for x in(660,1060,1460): slab(x,650,380,190,paint('grey'),.14,.18,.07,.04); lamp(x+350,680,AMB,True,9,z=.32,k=.95)
    button(660,900,440,80,True,.14); button(1140,900,360,80,False,.14); end(s,OUT+'runover.png')
def hud(sc,spp,name='hud_a',hp=(3,5),bw=(3,4),big=False,riding=False,voice=1,top=True):
    s=begin(spp,True,sc,.75)
    slab(40,906,520,66,paint('dark'),0,.2,.1,.04); [screw(x,939,.2,6) for x in(56,544)]
    for i in range(hp[1]): on=i<hp[0]; slab(76+i*62,920,50,38,flat((.5,.3,.1),.25,coat=.6,emit=(.95,.42,.085) if on else None) if on else flat((.045,.03,.02),.2,coat=.6),.14,.14,.09,.05)
    if not riding:
        slab(40,984,520,62,paint('dark'),0,.2,.1,.04); [screw(x,1015,.2,6) for x in(56,544)]
        for i in range(bw[1]): on=i<bw[0]; slab(80+i*30,1034-(18+i*8),20,16+i*8,flat((.1,.4,.5),.25,coat=.6,emit=(.06,.55,.72) if on else None) if on else flat((.015,.03,.04),.2,coat=.6),.14,.12,.05,.04)
        slab(1480,934,400,112,paint('dark'),0,.2,.1,.04); slab(1704,946,164,88,flat((.02,.012,.006),.12,coat=.6,emit=(.035,.013,.003)),.14,.07,.08,.03)
    if not top: return end(s,OUT+name+'.png')
    crt(1640,52,218,92,None,0,'dark',16,r=.14,glow=(.012,.012,.012)); slab(1624,172,250,40,paint('dark'),0,.2,.1,.04)
    tr=.31 if name!='hud_b' else .12
    for i in range(4):
        x=1640+i*56; fr=max(0,min(1,tr*4-i)); c=[(.75,.7,.6),(.95,.42,.085),(.95,.42,.085),(.8,.04,.07)][i]; slab(x,182,50,20,flat((.03,.03,.034),.2,coat=.5),.14,.05,.03,.01)
        if fr: slab(x+2,184,max(6,46*fr),16,flat((.2,.15,.1),.25,emit=c),.17,.06,.02,.01)
    end(s,OUT+name+'.png')
def hud_a(sc,spp): hud(sc,spp)
def hud_b(sc,spp): hud(sc,spp,'hud_b',(5,5),(4,4))
def hud_r(sc,spp): hud(sc,spp,'hud_r',(3,5),(0,4),riding=True)
def hud_h(sc,spp): hud(sc,spp,'hud_h',top=False)
def hud_s(sc,spp): hud(sc,spp,'hud_s',(3,5),(4,4))
def drone(sc,spp):
    s=begin(spp,True,sc,.9); old=set(bpy.data.objects); g=paint('steel',val=.8); d=flat((.03,.03,.034),.4)
    slab(1094,320,92,62,g,-.2,.42,.22,.10); slab(1112,332,56,38,d,.1,.2,.12,.05); f.prim('uv_sphere',W(1140,384,.05),flat((.02,.05,.06),.05,emit=(.04,.45,.6),coat=1),radius=.13); slab(1104,322,12,58,flat((.55,.2,.03),.5),.2,.04,.02,.01); lamp(1172,334,(1,.05,.03),True,4,z=.2)
    for sx in(-1,1):
        for sy in(-1,1):
            a,b=1140+sx*92,351+sy*66; f.curve([W(1140+sx*36,351+sy*16,0),W(a,b,.05)],.055,g); f.prim('cylinder',W(a,b,.08),d,radius=.13,depth=.26,vertices=28,bevel=.03); f.prim('torus',W(a,b,.2),d,major_radius=.43,minor_radius=.028,major_segments=48)
            for k in range(2): r=random.random()*3+k*1.57; f.prim('cube',W(a,b,.24),flat((.10,.10,.11),.5),rot=(.12,0,r),scale=(.40,.045,.008),size=2)
    e=bpy.data.objects.new('t',None); bpy.context.collection.objects.link(e); from mathutils import Matrix
    c=Vector(W(1140,351,0)); bpy.context.view_layer.update()
    e.matrix_world=Matrix.Translation(c)@Matrix.Rotation(math.radians(-52),4,'X')@Matrix.Rotation(math.radians(18),4,'Z')@Matrix.Translation(-c)
    for o in bpy.data.objects:
        if o not in old and o is not e and o.type in('MESH','CURVE'): o.parent=e
    end(s,OUT+'drone.png')
def vanbar(sc,spp):
    s=begin(spp,True,sc,.75); crt(64,908,120,136,P+'quill_neutral.crew.jpg',0,'olive',16,r=.18); button(1500,960,364,80,True); end(s,OUT+'vanbar.png')
def portraits(sc,spp):
    s=begin(spp,scale=sc,key=.75); wall('dark',scale=.12)
    a=['pell_neutral.crew','mags_neutral.crew','quill_neutral.crew','teo_neutral.crew','boyle_neutral.crew','moss_neutral.crew','guard_-60.corp','crane_neutral.corp']; b=['pell_'+e+'.crew' for e in('neutral','talking','concerned','grim','smirk')]+['dayshift_neutral.copy','joan_neutral.copy','oona_neutral.copy']
    plate(30,82,1860,330,'olive',screws=False); plate(30,484,1150,330,'grey',screws=False); plate(1190,484,700,330,'grey',screws=False); plate(30,838,820,220,'olive',screws=False)
    for y,l in((104,a),(506,b)):
        for i,n in enumerate(l): crt(70+i*230,y,190,222,P+n+'.jpg',.12,'dark',14,r=.16)
    for i,n in enumerate(('pell_talking.crew','mags_smirk.crew','quill_neutral.crew','guard_10.corp','dayshift_talking.copy')): crt(80+i*155,906,110,126,P+n+'.jpg',.12,'dark',14,r=.14)
    end(s,OUT+'portraits.png')
def voices(sc,spp):
    for n,l in(('voice_mags',['mags_talking.crew']),('voice_over',['guard_-60.corp','guard_10.corp','joan_neutral.copy']),('eye',['EYE'])):
        s=begin(spp,True,sc,.75)
        for i,p in enumerate(l):
            if n=='eye': crt(70,650,384,232,P+'eye.jpg',0,'dark',18,r=.2,strength=1.1)
            else: x,y=[(56,48),(218,48),(56,232)][i]; crt(x,y,124,140,P+p+'.jpg',0,'olive' if n=='voice_mags' else 'dark',16,r=.18,strength=1.25 if i!=1 else .5)
        end(s,OUT+n+'.png')
if __name__=='__main__':
    q=float(sys.argv[2]); 
    for n in sys.argv[1].split(','): globals()[n](q,int(sys.argv[3]))
