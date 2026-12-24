from where import WORK
import sys,glob,os
from PIL import Image,ImageFilter,ImageChops,ImageOps
RAMP={'crew':['#0B0C14','#3A2A22','#A87A4A','#F2B866','#FFE9C2'],'corp':['#0B0C14','#123A48','#1E7A8C','#3FC6D6','#D8FBFF'],'copy':['#07100B','#14351F','#2F7A47','#7FD48A','#DFFBE0']}
hx=lambda h:tuple(int(h[i:i+2],16) for i in(1,3,5))
def grey(src,k=1.0):
    a=Image.open(src).convert('RGBA'); W,H=a.size; b=Image.new('RGBA',a.size,(9,9,9,255)); v=Image.radial_gradient('L').resize((W,H)); b.paste((38,38,38,255),(0,0),ImageOps.invert(v)); b.alpha_composite(a)
    r,g,bl=b.convert('RGB').split(); G=ImageChops.add(ImageChops.add(r.point(lambda x:x*.45),g.point(lambda x:x*.45)),bl.point(lambda x:x*.10))
    lo,hi=0,sorted(G.resize((90,105)).get_flattened_data())[int(9450*.985)]; G=ImageChops.add(G,Image.effect_noise(G.size,7),1,-128); return G.point([min(255,int((min(1,max(0,i/max(hi,1)))**(.82/k))*238)) for i in range(256)])
def tint(g,kind,lines=True):
    r=[hx(c) for c in RAMP[kind]]; lut=[]
    for ch in range(3):
        for v in range(256): x=v/255*4; i=min(3,int(x)); f=x-i; lut.append(int(r[i][ch]*(1-f)+r[i+1][ch]*f))
    im=Image.merge('RGB',[g]*3).point(lut); W,H=im.size; gl=im.resize((W//4,H//4)).filter(ImageFilter.GaussianBlur(6)).resize((W,H)).point(lambda v:v*.30); im=ImageChops.screen(im,gl)
    if lines:
        ln=Image.new('L',(1,H)); ln.putdata([255 if y%4<2 else 196 for y in range(H)]); im=ImageChops.multiply(im,Image.merge('RGB',[ln.resize((W,H))]*3))
    return im
if __name__=='__main__':
    os.chdir(WORK)
    os.makedirs('p',exist_ok=True); COPY=('dayshift','joan','oona')
    for s in sys.argv[1:] or glob.glob('r/*.png'):
        n=os.path.basename(s)[:-4]; g=grey(s,{'mags':1.12,'oona':1.4,'guard':1.5,'shell':1.4}.get(n.split('_')[0],1)); g.save(f'p/{n}.g.png')
        k=['corp'] if n.startswith('guard') or n.startswith('crane') else ['copy'] if n.split('_')[0] in COPY else ['crew']
        if n in('pell_neutral','dayshift_neutral'): k=['crew','corp','copy']
        for c in k: tint(g,c).save(f'p/{n}.{c}.jpg',quality=92)
