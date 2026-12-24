"""Atlas des Phalènes : python moth_tex.py DOSSIER_IMAGES SORTIE. Aile avant, aile arrière, chitine, fourrure ; alpha = lumière."""
import sys, numpy as np, pathlib
from PIL import Image, ImageFilter
D=pathlib.Path(sys.argv[1]); N=512
def im(n): return np.asarray(Image.open(D/f"{n}.png").convert("RGB").resize((N,N),Image.LANCZOS)).astype(float)/255
u,v=np.meshgrid((np.arange(N)+.5)/N,(np.arange(N)+.5)/N)      # u : envergure, v : corde (0 bord d'attaque)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def wing(spot,r,bands):
    t=im("aile"); g=t.mean(2,keepdims=True); t=g+(t-g)*.8; t=np.clip((t-.12)*1.55,0,1)
    k=np.ones((N,N))
    k*=1-.45*ss(.80,.97,u); k*=1-.5*ss(.86,1,v)
    for c,w,s in bands:
        q=u+.035*np.sin(v*17)+.05*(v-.5)**2; k*=1-s*np.exp(-((q-c)/w)**2)
    # nervures en éventail depuis l'emplanture
    a=np.arctan2(v-.42,u+.10); vein=np.zeros((N,N))
    for q in np.linspace(-1.15,1.15,11): vein=np.maximum(vein,np.exp(-((a-q)*(u+.10)/.0065)**2))
    t=t*k[...,None]; t=t*(1-.65*vein[...,None])
    d=np.hypot((u-spot[0])*1.25,v-spot[1])
    e=np.zeros((N,N))
    ring=np.exp(-((d-r)/(r*.22))**2); core=1-ss(r*.30,r*.48,d); dark=1-ss(r*1.15,r*1.45,d)
    t=t*(1-dark[...,None]*.88)
    e=ring*.95+core
    edge=np.exp(-((u-.93)/.018)**2)*(np.sin(v*60)>0.1); e=np.clip(e+edge*.6+vein*.10*ss(.2,.7,u),0,1)
    return t,e
A=np.zeros((2*N,2*N,4))
t,e=wing((.60,.50),.15,[(.30,.05,.6),(.82,.035,.7)]); A[:N,:N,:3]=t; A[:N,:N,3]=e
t,e=wing((.52,.46),.20,[(.80,.05,.7)]); A[:N,N:,:3]=t; A[:N,N:,3]=e
A[N:,:N,:3]=np.clip(im("chitine")*1.25,0,1); A[N:,N:,:3]=np.clip(im("poil")*1.35,0,1)
Image.fromarray((A*255).astype("uint8"),"RGBA").save(sys.argv[2])
