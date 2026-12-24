"""Pictures for the lorry's monitors: the tower plan, the trace graph, code, camera feeds."""
from PIL import Image,ImageDraw,ImageFilter,ImageOps
import random
from where import REPO,WORK
O=WORK+'/p/'; R=random.Random(4)
def fin(im,n,line=4):
    g=im.filter(ImageFilter.GaussianBlur(7)); im=Image.blend(im,Image.eval(g,lambda v:min(255,v*2)),.45); d=ImageDraw.Draw(im)
    for y in range(0,im.height,line): d.line((0,y,im.width,y),fill=tuple(0 for _ in 'rgb'))
    im.save(O+n,quality=92)
C=(70,215,255); A=(255,165,60); G=(110,240,130)
im=Image.new('RGB',(720,440),(2,14,22)); d=ImageDraw.Draw(im)
for i in range(15):
    w=300-(i//5)*70; y=410-i*26; x=230; d.rectangle((x-w/2,y-22,x+w/2,y),outline=C,width=3)
    for k in range(int(w//26)): 
        if R.random()<.35: d.rectangle((x-w/2+8+k*26,y-15,x-w/2+20+k*26,y-7),fill=G if R.random()<.25 else (30,100,125))
d.line((230,410,230,300,180,300,180,232),fill=A,width=7); d.ellipse((168,220,192,244),fill=A)
for i in range(9): d.rectangle((440,40+i*40,440+R.randint(60,240),56+i*40),fill=C if i%3 else A)
fin(im,'f_tower.jpg')
im=Image.new('RGB',(480,360),(18,7,1)); d=ImageDraw.Draw(im); p=[(i*16,290-i*5+R.randint(-34,34)) for i in range(31)]
[d.line((0,y,480,y),fill=(80,42,10),width=2) for y in range(40,360,54)]; d.line(p,fill=A,width=7); fin(im,'f_trace.jpg')
im=Image.new('RGB',(480,360),(1,14,8)); d=ImageDraw.Draw(im)
for i in range(17):
    x=20+R.choice((0,0,30,60))
    while x<400*R.uniform(.6,1.1): w=R.randint(14,80); d.rectangle((x,14+i*20,x+w,23+i*20),fill=G); x+=w+12
fin(im,'f_code.jpg')
r=Image.open(REPO+'/docs/screens/source/feed-room.jpg').convert('L')
for n,b in(('f_cam1.jpg',(100,60,1000,735)),('f_cam2.jpg',(900,260,1820,950))): fin(ImageOps.colorize(ImageOps.autocontrast(r.crop(b).resize((480,360)),2),(2,8,14),(190,240,255),(40,130,165)),n)
# the two faces on the video wall, cut to the monitors' shape
for a,b in(('dayshift_neutral.copy','f_day.jpg'),('guard_-60.corp','f_guard.jpg')):
    im=Image.open(O+a+'.jpg').convert('RGB'); w,h=im.size; t=int(h*.10); im.crop((0,t,w,t+int(w*.42/.58))).save(O+b,quality=92)
