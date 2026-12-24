# greyscale SVG busts -> tinted "line video" portraits
import subprocess, os
os.makedirs('p', exist_ok=True)
T=['#0a0a0a','#2a2a2a','#4c4c4c','#7a7a7a','#a8a8a8','#d2d2d2','#f4f4f4']
HEAD="M147 228 C145 140 190 104 240 104 C292 104 334 140 333 228 C332 290 322 332 298 362 C282 382 262 394 240 394 C218 394 198 382 182 362 C158 332 148 290 147 228Z"
def face(skin=4, jaw=HEAD, body='', hair_back='', hair='', extra='', brow=0, mouth='neutral', look=0, age=1, stub=0, lid=0, lips=0, browt=1, w=9, neck=None, glasses=False):
    s=T[skin]; sh=T[skin-2]; mid=T[skin-1]; hi=T[min(6,skin+1)]
    # brow: + = worried (inner up), - = grim (inner down)
    by=228
    brows=f'<path d="M172 {by+4+abs(brow)*0} Q196 {by-10-brow*.3} 222 {by+2-brow}" stroke="{T[browt]}" stroke-width="{w}" fill="none" stroke-linecap="round"/><path d="M260 {by+2-brow} Q284 {by-10-brow*.3} 308 {by+4}" stroke="{T[max(0,browt-1)]}" stroke-width="{w}" fill="none" stroke-linecap="round"/>'
    def eye(cx,dark):
        wh=T[5] if not dark else T[3]
        o=9-lid
        return f'''<ellipse cx="{cx}" cy="254" rx="30" ry="19" fill="{sh if not dark else T[max(0,skin-3)]}" opacity=".75"/>
        <path d="M{cx-21} 257 Q{cx} {257-o*2} {cx+21} 256 Q{cx} {257+o*1.3} {cx-21} 257Z" fill="{wh}"/>
        <circle cx="{cx+look}" cy="254" r="8.5" fill="{T[1]}"/><circle cx="{cx+look}" cy="254" r="4" fill="{T[0]}"/><circle cx="{cx+look-3}" cy="250.5" r="2.4" fill="{T[6]}"/>
        <path d="M{cx-23} 258 Q{cx} {255-o*2} {cx+23} 257" stroke="{T[0]}" stroke-width="5" fill="none" stroke-linecap="round"/>
        <path d="M{cx-17} 271 Q{cx} 279 {cx+18} 270" stroke="{sh}" stroke-width="{2+age*1.6}" fill="none" stroke-linecap="round"/>'''
    M={
     'neutral':f'<path d="M206 341 Q240 337 274 341" stroke="{T[1]}" stroke-width="5" fill="none" stroke-linecap="round"/>',
     'talk':f'<path d="M210 336 Q240 326 270 336 Q264 361 240 362 Q216 361 210 336Z" fill="{T[0]}"/><path d="M216 337 Q240 331 264 337 L262 343 Q240 339 218 343Z" fill="{T[5]}"/>',
     'talk2':f'<path d="M214 338 Q240 331 266 338 Q258 351 240 351 Q222 351 214 338Z" fill="{T[0]}"/>',
     'concerned':f'<path d="M210 346 Q240 334 270 347" stroke="{T[1]}" stroke-width="5" fill="none" stroke-linecap="round"/>',
     'grim':f'<path d="M205 343 L240 340 L275 345" stroke="{T[0]}" stroke-width="7" fill="none" stroke-linecap="round" stroke-linejoin="round"/>',
     'smirk':f'<path d="M208 342 Q246 347 276 329" stroke="{T[1]}" stroke-width="5" fill="none" stroke-linecap="round"/><path d="M279 319 Q287 328 281 339" stroke="{sh}" stroke-width="4" fill="none"/>'}[mouth]
    lip=f'<path d="M216 351 Q240 {362+lips*3} 264 351 Q240 357 216 351Z" fill="{sh}" opacity=".8"/>' if not mouth.startswith('talk') else ''
    wr=''
    if age>=2: wr=f'<g stroke="{mid}" stroke-width="4" fill="none" stroke-linecap="round"><path d="M194 176 Q230 169 262 175"/><path d="M190 195 Q228 189 268 195"/></g><g stroke="{sh}" stroke-width="4" fill="none" stroke-linecap="round"><path d="M206 300 Q190 318 192 344"/><path d="M160 262 l-9 -5 M160 268 l-9 4"/></g><path d="M274 300 Q291 318 289 344" stroke="{T[1]}" stroke-width="4" fill="none" stroke-linecap="round"/>'
    elif age==1: wr=f'<path d="M205 304 Q194 318 194 336" stroke="{mid}" stroke-width="4" fill="none" stroke-linecap="round"/>'
    st=f'<path d="M160 300 Q176 322 206 322 Q240 314 274 322 Q306 322 321 300 Q316 340 298 362 Q270 394 240 394 Q210 394 182 362 Q164 340 160 300Z" fill="{sh}" opacity="{stub}"/>' if stub else ''
    gl=f'''<g fill="none" stroke="{T[6]}" stroke-width="4.5"><rect x="165" y="233" width="62" height="46" rx="17"/><rect x="253" y="233" width="62" height="46" rx="17"/><path d="M227 250 Q240 242 253 250"/><path d="M165 248 L147 243 M315 248 L333 243"/></g><path d="M174 270 L200 238 L212 238 L184 274Z" fill="{T[6]}" opacity=".38"/><path d="M262 270 L286 238 L292 238 L267 273Z" fill="{T[6]}" opacity=".25"/>''' if glasses else ''
    neckp=neck or "M196 340 L194 440 L290 440 L286 340Z"
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="720" height="840" viewBox="0 0 480 560">
    <defs><clipPath id="h"><path d="{jaw}"/></clipPath><radialGradient id="bg" cx=".3" cy=".35" r=".9"><stop offset="0" stop-color="#3a3a3a"/><stop offset="1" stop-color="#080808"/></radialGradient></defs>
    <rect width="480" height="560" fill="url(#bg)"/>{hair_back}
    <path d="{neckp}" fill="{sh}"/><path d="M240 385 L290 350 L292 450 L232 450Z" fill="{T[max(0,skin-3)]}"/><path d="M196 372 Q240 420 288 372 L288 392 Q240 436 196 392Z" fill="{T[1]}" opacity=".7"/>
    {body}
    <path d="M148 235 q-16 -8 -15 16 q3 34 20 34Z" fill="{mid}"/><path d="M332 235 q16 -8 15 16 q-3 34 -20 34Z" fill="{T[max(0,skin-3)]}"/>
    <g clip-path="url(#h)"><rect width="480" height="560" fill="{s}"/>
     <path d="M147 150 L176 150 Q160 230 170 300 Q180 350 214 394 L140 394Z" fill="{mid}"/>
     <path d="M178 160 Q200 128 246 134 Q238 160 238 205 Q206 206 186 214Z" fill="{hi}" opacity=".75"/>
     <path d="M268 96 Q256 160 268 206 Q262 226 256 240 L250 262 L262 300 L254 318 L246 326 L268 334 L262 352 L250 364 L262 400 L350 400 L350 96Z" fill="{sh}"/>
     <path d="M272 286 L304 280 L292 312 Q280 306 272 286Z" fill="{mid}"/>
     <path d="M176 288 Q196 298 212 290 Q204 312 188 316 Q178 304 176 288Z" fill="{hi}" opacity=".8"/>
     {st}{wr}{eye(196,0)}{eye(284,1)}
     <path d="M232 226 L228 288 Q222 304 232 308 L244 308 L240 226Z" fill="{hi}" opacity=".85"/>
     <path d="M222 306 Q230 314 240 312 Q252 314 260 306 L264 298 Q258 290 256 296 L250 262 L244 300Z" fill="{T[max(0,skin-3)]}"/>
     {brows}{M}{lip}
     <path d="M226 374 Q240 380 252 374" stroke="{hi}" stroke-width="5" fill="none" opacity=".6"/></g>
    {hair}{gl}{extra}</svg>'''
def shoulders(col,l=60,r=420,top=440): return f'<path d="M{l-70} 570 Q{l-40} 470 {l+60} 445 L196 415 L240 470 L290 415 L{r-60} 445 Q{r+40} 470 {r+70} 570Z" fill="{T[col]}"/><path d="M290 415 L{r-60} 445 Q{r+40} 470 {r+70} 570 L300 570 L260 470Z" fill="{T[max(0,col-1)]}"/>'
def pell(young=False,**k):
    hair_old=f'<path d="M146 232 Q128 180 150 146 Q160 120 190 108 Q240 86 296 110 Q330 126 334 170 Q344 200 333 232 L324 200 Q322 172 306 154 Q270 132 226 142 Q190 140 172 160 Q158 176 156 204Z" fill="{T[4]}"/><path d="M268 104 Q330 116 334 170 Q344 200 333 232 L324 200 Q322 172 306 154 Q290 142 266 139Z" fill="{T[2]}"/><path d="M160 150 Q180 122 220 116 M176 146 Q200 126 246 122" stroke="{T[6]}" stroke-width="4" fill="none" opacity=".6"/>'
    hair_y=f'<path d="M146 236 Q124 170 152 132 Q176 92 236 90 Q312 86 332 142 Q344 190 333 236 L325 196 Q318 166 296 156 Q250 168 200 142 Q176 150 164 172 Q156 190 156 210Z" fill="{T[2]}"/><path d="M262 92 Q316 94 332 142 Q344 190 333 236 L325 196 Q318 166 296 156 Q280 160 262 158Z" fill="{T[0]}"/><path d="M164 142 Q190 106 240 104 M190 136 Q210 116 262 112" stroke="{T[4]}" stroke-width="4" fill="none" opacity=".7"/>'
    if young:
        body=f'<path d="M-20 570 Q20 470 120 445 L196 412 L240 470 L290 412 L360 445 Q460 470 500 570Z" fill="{T[5]}"/><path d="M290 412 L360 445 Q460 470 500 570 L262 570 L240 470Z" fill="{T[3]}"/><path d="M196 408 L176 432 L222 476 L240 462Z" fill="{T[6]}"/><path d="M290 408 L308 432 L260 476 L240 462Z" fill="{T[4]}"/><path d="M228 462 L252 462 L256 482 L268 570 L212 570 L224 482Z" fill="{T[1]}"/><path d="M224 482 L256 482" stroke="{T[3]}" stroke-width="3"/><g><rect x="318" y="492" width="86" height="52" rx="4" fill="{T[6]}"/><rect x="326" y="500" width="24" height="32" fill="{T[2]}"/><path d="M358 506h38M358 517h28M358 528h34" stroke="{T[1]}" stroke-width="5"/></g>'
        return face(4,body=body,hair=hair_y,age=0,browt=1,glasses=True,extra=f'<path d="M126 262 C112 140 170 78 240 78 C310 78 368 140 354 262" stroke="{T[2]}" stroke-width="12" fill="none"/><rect x="112" y="236" width="30" height="62" rx="11" fill="{T[1]}"/><path d="M126 296 Q132 366 194 360" stroke="{T[2]}" stroke-width="6" fill="none"/><rect x="186" y="353" width="22" height="12" rx="6" fill="{T[1]}"/>',**k)
    knit=''.join(f'<path d="M{x} {462+abs(240-x)*.05} q4 50 {(x-240)*.12} 110" stroke="{T[1] if x>240 else T[2]}" stroke-width="4" fill="none"/>' for x in list(range(30,186,16))+list(range(306,470,16)))
    body=f'<path d="M150 440 L196 408 L240 480 L290 408 L330 440 L300 570 L180 570Z" fill="{T[5]}"/><path d="M196 406 L170 436 L220 486 L240 470Z" fill="{T[6]}"/><path d="M290 406 L314 436 L262 486 L240 470Z" fill="{T[3]}"/><path d="M-20 570 Q10 476 110 448 L168 424 Q170 500 214 570Z" fill="{T[3]}"/><path d="M500 570 Q470 476 372 448 L314 424 Q312 500 268 570Z" fill="{T[2]}"/>{knit}'
    port=f'<g><circle cx="153" cy="206" r="8" fill="{T[6]}"/><circle cx="153" cy="206" r="4" fill="{T[0]}"/><circle cx="151" cy="228" r="8" fill="{T[6]}"/><circle cx="151" cy="228" r="4" fill="{T[0]}"/><path d="M151 228 Q96 236 100 320 Q104 420 66 570" stroke="{T[0]}" stroke-width="9" fill="none"/><path d="M151 228 Q96 236 100 320 Q104 420 66 570" stroke="{T[4]}" stroke-width="2.5" fill="none" stroke-dasharray="12 7"/><rect x="128" y="221" width="24" height="13" rx="3" fill="{T[5]}"/></g>'
    return face(4,body=body,hair=hair_old,age=2,stub=.38,browt=2,glasses=True,extra=port,**k)
def mags(**k):
    hair=f'<path d="M150 244 Q122 214 134 166 Q140 112 196 90 Q250 68 304 94 Q352 120 346 178 Q350 220 330 244 Q330 206 316 180 Q300 164 292 144 Q270 166 226 164 Q190 162 172 184 Q156 206 150 244Z" fill="{T[5]}"/><path d="M270 82 Q352 106 346 178 Q350 220 330 244 Q330 206 316 180 Q300 164 292 144 Q284 152 268 157Z" fill="{T[2]}"/><g stroke="{T[3]}" stroke-width="4" fill="none"><path d="M152 170 Q160 124 210 104"/><path d="M178 160 Q196 126 244 108"/><path d="M214 156 Q236 124 270 112"/></g>'
    gl=f'<g fill="{T[1]}" fill-opacity=".55" stroke="{T[6]}" stroke-width="5"><rect x="172" y="96" width="60" height="38" rx="14" transform="rotate(-7 200 115)"/><rect x="246" y="92" width="60" height="38" rx="14" transform="rotate(4 276 111)"/><path d="M232 110 L246 108"/></g><rect x="318" y="244" width="22" height="34" rx="8" fill="{T[1]}"/><path d="M330 276 Q326 330 286 344" stroke="{T[1]}" stroke-width="5" fill="none"/><circle cx="284" cy="345" r="6" fill="{T[0]}"/>'
    body=shoulders(2)+f'<path d="M196 412 L150 440 L190 520 L240 486 L292 520 L332 440 L290 412 L240 474Z" fill="{T[1]}"/><path d="M196 408 L160 432 L196 496 L236 474Z" fill="{T[3]}"/><path d="M290 408 L322 432 L288 496 L246 474Z" fill="{T[2]}"/><path d="M240 480 L240 570" stroke="{T[5]}" stroke-width="4" stroke-dasharray="7 4"/><path d="M-10 540 Q40 520 176 528 M306 528 Q430 520 490 540" stroke="{T[4]}" stroke-width="12" fill="none"/><circle cx="352" cy="488" r="22" fill="{T[5]}"/><path d="M340 493 h24 M343 484 h18" stroke="{T[1]}" stroke-width="6"/>'
    return face(3,body=body,hair=hair,extra=gl,age=2,lips=2,browt=1,w=7,**k)
def quill(**k):
    jaw="M154 226 C152 140 194 106 240 106 C288 106 328 140 327 226 C326 292 312 330 286 364 C270 386 256 396 240 396 C224 396 210 386 194 364 C168 330 156 292 154 226Z"
    hair=f'<path d="M154 226 C150 136 194 102 240 102 C290 102 330 136 327 226 L318 196 Q316 150 286 134 Q240 116 196 134 Q168 150 163 196Z" fill="{T[2]}" opacity=".75"/>'
    lens=f'<path d="M148 176 Q240 150 334 176 L334 196 Q240 168 148 196Z" fill="{T[1]}"/><path d="M286 168 L330 158 L350 132" stroke="{T[2]}" stroke-width="9" fill="none"/><circle cx="352" cy="122" r="27" fill="{T[3]}" fill-opacity=".6" stroke="{T[6]}" stroke-width="7"/><path d="M338 134 L358 104" stroke="{T[6]}" stroke-width="6" opacity=".7"/>'
    body=shoulders(3)+f'<path d="M196 412 L174 432 L240 520 L308 432 L290 412 L240 480Z" fill="{T[4]}"/><path d="M150 570 L158 462 L176 440 L186 470 Q240 540 296 470 L306 440 L324 462 L334 570Z" fill="{T[1]}"/><path d="M158 462 L172 424 M324 462 L310 424" stroke="{T[1]}" stroke-width="12"/><path d="M190 540 q20 -14 34 6 q-8 20 -30 14Z" fill="{T[0]}"/>'
    return face(5,jaw=jaw,body=body,hair=hair,extra=lens,age=1,lid=3,browt=2,w=6,neck="M204 340 L202 440 L280 440 L276 340Z",**k)
def joan(**k):
    back=f'<path d="M120 330 Q84 250 118 162 Q150 78 240 74 Q332 78 362 162 Q396 250 360 330 Q340 366 300 372 L180 372 Q140 366 120 330Z" fill="{T[2]}"/>'
    hair=f'<path d="M150 262 Q112 214 130 150 Q164 80 246 80 Q330 84 350 156 Q366 216 330 262 Q336 200 306 162 Q260 176 204 148 Q164 180 150 262Z" fill="{T[2]}"/><path d="M272 82 Q334 94 350 156 Q366 216 330 262 Q336 200 306 162 Q290 167 270 165Z" fill="{T[0]}"/><g stroke="{T[4]}" stroke-width="5" fill="none" opacity=".7"><path d="M142 190 Q156 118 220 98"/><path d="M128 230 Q104 280 134 330"/></g>'
    hs=f'<path d="M122 256 C104 130 164 66 240 66 C316 66 376 130 358 256" stroke="{T[1]}" stroke-width="13" fill="none"/><path d="M122 244 C110 132 166 68 232 66" stroke="{T[5]}" stroke-width="3" fill="none"/><rect x="104" y="230" width="38" height="70" rx="15" fill="{T[1]}"/><rect x="340" y="230" width="34" height="70" rx="15" fill="{T[0]}"/><path d="M122 298 Q128 372 200 362" stroke="{T[1]}" stroke-width="7" fill="none"/><rect x="194" y="353" width="28" height="16" rx="8" fill="{T[0]}"/>'
    body=shoulders(4)+f'<path d="M196 410 Q170 426 184 456 Q214 470 240 484 Q268 470 298 456 Q310 426 290 410 L240 462Z" fill="{T[6]}"/><path d="M240 462 L290 410 Q310 426 298 456 Q268 470 240 484Z" fill="{T[4]}"/><circle cx="240" cy="482" r="11" fill="{T[1]}"/>'
    return face(5,body=body,hair_back=back,hair=hair,extra=hs,age=1,lips=5,browt=2,w=6,**k)
def blank(shape='m'):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="720" height="840" viewBox="0 0 480 560"><rect width="480" height="560" fill="#141414"/><path d="{HEAD}" fill="#2c2c2c"/><path d="M-10 570 Q20 470 130 445 L196 410 L290 410 L350 445 Q460 470 490 570Z" fill="#2c2c2c"/></svg>'
S={'pell_neutral':pell(),'pell_talk':pell(mouth='talk'),'pell_concerned':pell(mouth='concerned',brow=13),'pell_grim':pell(mouth='grim',brow=-11,lid=2),'pell_smirk':pell(mouth='smirk',brow=3,lid=1),'day_talk':pell(True,mouth='talk2',brow=7),'day_neutral':pell(True,brow=4),
 'mags_talk':mags(mouth='talk2',look=-3),'mags_smirk':mags(mouth='smirk'),'quill_neutral':quill(),'quill_talk':quill(mouth='talk2'),'joan_smirk':joan(mouth='smirk',look=4),'joan_talk':joan(mouth='talk2',look=3),'blank':blank()}
import os
for n,s in S.items(): open(f'p/{n}.svg','w').write(s)
open('rast.js','w').write('''const {chromium}=require('playwright'),fs=require('fs');(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:720,height:840}});for(const f of fs.readdirSync('p').filter(x=>x.endsWith('.svg'))){await p.setContent('<body style="margin:0">'+fs.readFileSync('p/'+f,'utf8'));await p.screenshot({path:'p/'+f.replace('.svg','.g.png')})}await b.close()})()''')
subprocess.run(['node','rast.js'],check=True)
from PIL import Image, ImageOps, ImageFilter, ImageDraw, ImageChops
RAMP={'crew':['#0B0C14','#3A2A22','#A87A4A','#F2B866','#FFE9C2'],'corp':['#0B0C14','#123A48','#1E7A8C','#3FC6D6','#D8FBFF'],'copy':['#07100B','#14351F','#2F7A47','#7FD48A','#DFFBE0'],'off':['#0B0C14','#23243A','#474A61','#6E7088','#A9A8B8']}
hx=lambda h:tuple(int(h[i:i+2],16) for i in(1,3,5))
def tint(g,kind):
    r=[hx(c) for c in RAMP[kind]]; lut=[]
    for ch in range(3):
        for v in range(256):
            x=v/255*4; i=min(3,int(x)); f=x-i; lut.append(int(r[i][ch]*(1-f)+r[i+1][ch]*f))
    im=Image.merge('RGB',[g]*3).point(lut)
    W,H=im.size
    gl=im.resize((W//4,H//4)).filter(ImageFilter.GaussianBlur(5)).resize((W,H)).point(lambda v:v*.35)
    im=ImageChops.screen(im,gl)
    ln=Image.new('L',(1,H),255); 
    for y in range(H): ln.putpixel((0,y),255 if y%5<3 else 176)
    return ImageChops.multiply(im,Image.merge('RGB',[ln.resize((W,H))]*3))
def bust3d(src,box,bright=1.0):
    a=Image.open(src).convert('RGBA'); bg=Image.new('RGBA',a.size,(26,26,26,255)); bg.alpha_composite(a)
    g=bg.convert('L').crop(box).resize((720,840),Image.LANCZOS); g=ImageOps.autocontrast(g,cutoff=1)
    return g.point(lambda v:min(255,int(v*bright)))
for n in S:
    g=Image.open(f'p/{n}.g.png').convert('L')
    kinds={'pell':['crew'],'day':['copy'],'mags':['crew'],'quill':['crew'],'joan':['copy'],'blank':['off']}[n.split('_')[0]]
    if n=='pell_neutral': kinds=['crew','corp','copy']
    for k in kinds: tint(g,k).save(f'p/{n}.{k}.jpg',quality=88)
import glob
f=sorted(glob.glob('p/*.jpg')); C=Image.new('RGB',(8*240,((len(f)+7)//8)*280))
for i,p in enumerate(f): C.paste(Image.open(p).resize((240,280)),(i%8*240,i//8*280))
C.save('faces.png'); print(f)
