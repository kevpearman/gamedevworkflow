"""Reads the CC0 MakeHuman data and builds a posed set of numpy meshes. Data only, no third-party code."""
from where import REPO,WORK,HUMAN
import os,gzip,json,struct,functools,sys
import numpy as np
A=os.path.join(HUMAN,'assets','')
@functools.lru_cache(None)
def pack(f):
    d=gzip.open(A+f).read(); n=struct.unpack('<I',d[4:8])[0]; h=json.loads(d[8:8+n])
    base=8+n; base+=(-base)%4
    out={}
    for a in h['arrays']:
        t={'Uint32Array':'<u4','Uint8Array':'u1','Float32Array':'<f4','Uint16Array':'<u2'}[a['type']]
        out[a['name']]=np.frombuffer(d,t,a['length'],base+a['offset'])
    return h['meta'],out
def target(name):
    m,a=pack('targets.pack'); s,n,sc=m['targets'][name]
    sl=slice(s,s+n); f=lambda c:np.cumsum(a[c+'lo'][sl].astype(np.uint16)|(a[c+'hi'][sl].astype(np.uint16)<<8),dtype=np.uint16).astype(np.int16)*sc
    return np.cumsum(a['idx'][sl].astype(int)),np.stack([f('x'),f('y'),f('z')],1)
def morph(weights):
    P=pack('base.pack')[1]['positions'].reshape(-1,3).astype(float).copy()
    for k,w in weights.items():
        i,d=target(k); P[i]+=d*w
    return P
@functools.lru_cache(None)
def under(root):
    B=pack('base.pack')[0]['bones']; par={b['name']:b['parent'] for b in B}
    def f(n):
        while n:
            if n==root: return True
            n=par.get(n)
        return False
    return np.array([f(b['name']) for b in B])
def bend(P,root,axis,deg):
    """Turns one bone and everything below it, blended by the skin weights."""
    m,a=pack('base.pack'); b=next(b for b in m['bones'] if b['name']==root); c=P[m['joints'][b['head']]].mean(0); u=under(root)
    w=np.add.reduceat(np.append(a['wVal']*u[a['wBone']],0),a['wOff'][:-1].astype(int)); w[a['wOff'][:-1]==a['wOff'][1:]]=0
    t=np.radians(deg); x=np.array(axis,float); q=P-c; R=q*np.cos(t)+np.cross(x,q)*np.sin(t)+x*(q@x)[:,None]*(1-np.cos(t))
    return P+(R-q)*w[:,None]
def fit(proxy,P):
    m,a=pack(proxy); r=a['refs'].reshape(-1,3).astype(int); w=a['weights'].reshape(-1,3,1); o=a['offsets'].reshape(-1,3)
    s=np.array([abs(P[i][k]-P[j][k])/dn for k,(i,j,dn) in enumerate(m['scale'])])
    return (P[r]*w).sum(1)+o*s
if __name__=='__main__':
    m,a=pack('base.pack'); P=a['positions'].reshape(-1,3); print(P.min(0),P.max(0)); print(np.unique(a['regions'],return_counts=True)); print({k:str(v)[:400] for k,v in m.items() if k not in('joints','bones')})
    i,d=target('macrodetails/caucasian-male-old'); print(i[:8],np.abs(d).max(0),len(i))
    print([k for k in pack('targets.pack')[0]['targets'] if k.startswith('macrodetails/univ')][:40])
    for r in np.unique(a['regions']): q=P[a['regions']==r]; print(r,q.min(0),q.max(0))
    print([k for k in pack('targets.pack')[0]['targets'] if k.startswith('expression') and 'caucasian' in k])
