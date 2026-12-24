"""Thèmes supplémentaires : boss, récit, nuit blanche, aube. Reprend la boîte à outils de gen_audio.py sans régénérer le reste."""
import pathlib
src=(pathlib.Path(__file__).parent/"gen_audio.py").read_text(encoding="utf8")
g={"__file__":__file__}
exec("\n".join(l for l in src.split("\n") if not l.startswith(("save(","t=T(","for k in(\"calm\"","n=int(SR*12)","ogg(\"rain\"","print("))),g)
np,T,E,lp,hp,nz,sweep,fade,mid,SR=[g[k] for k in("np","T","E","lp","hp","nz","sweep","fade","mid","SR")]
from concurrent.futures import ProcessPoolExecutor
def build(kind):
    bpm,bars={"boss":(140,32),"night":(126,32),"story":(60,16),"dawn":(72,16)}[kind]
    B=60/bpm;BAR=4*B;N=int(SR*BAR*bars);g["N"]=N
    add,pad,pluck,verb=g["add"],g["pad"],g["pluck"],g["verb"]
    b=np.zeros((N,2));r=np.random.default_rng(11)
    kick=fade(np.tanh(2.6*sweep(190,42,.38)*E(.38,8)));sn=fade(lp(nz(.3),4500)*E(.3,14)+sweep(280,170,.3)*E(.3,17));hat=fade(hp(nz(.05),7000)*E(.05,80));ohat=fade(hp(nz(.25),6500)*E(.25,14))
    def bass(m,d,fc,dr=2):
        t=T(d);f=mid(m);x=np.tanh(dr*(((f*t)%1)*2-1+.7*np.sign(np.sin(2*np.pi*f*.5*t))));return fade(lp(x,fc)*np.exp(-5*t/d*.6))
    def lead(m,d):
        t=T(d);f=mid(m)*(1+.004*np.sin(2*np.pi*5.2*t)*np.clip(t*2,0,1));ph=2*np.pi*np.cumsum(f)/SR
        return lp(sum(np.sin(k*ph)/k for k in(1,2,3,4)),2600)*np.minimum(1,np.minimum(t/.04,(d-t)/.12))
    def bell(m,d=3):
        t=T(d);f=mid(m);return fade(sum(a*np.sin(2*np.pi*f*k*t)*np.exp(-q*t) for k,a,q in((1,1,1.6),(2.76,.45,3),(5.4,.2,6))))
    if kind=="boss":
        CH=[[50,57,62,65],[46,53,58,62],[43,50,58,62],[45,52,57,61]]
        mel=[74,None,77,76,74,None,69,None,70,None,74,72,70,None,69,None]
        for bar in range(bars):
            c=CH[(bar//2)%4];t0=bar*BAR;big=bar>=16
            for s in range(16):
                add(b,bass(c[0]-12+(12 if s%4==3 else 0),B/4,700+900*(bar%8)/8),t0+s*B/4,.34)
                add(b,hat,t0+s*B/4,.1 if s%2 else .05,.35)
            for s in(0,4,8,12): add(b,kick,t0+s*B/4,.62)
            for s in(4,12): add(b,sn,t0+s*B/4,.36)
            if bar%4==3:
                for s in(13,14,15): add(b,sn,t0+s*B/4,.24)
            if bar%2==0:
                for j,m in enumerate(c): add(b,pad(m+12,2*BAR+1,1500),t0,.055,(-.7,.4,-.3,.7)[j])
            if big:
                for s in(0,3,6,10): add(b,sum(lead(m+12,B*.6) for m in c[1:]),t0+s*B/4,.05)
                m=mel[bar%16]
                if m: add(b,lead(m,BAR*.95),t0,.13,-.15)
    if kind=="night":
        CH=[[50,57,60,65],[53,60,65,69],[48,55,60,64],[46,53,58,65]]
        for bar in range(bars):
            c=CH[(bar//2)%4];t0=bar*BAR;lvl=bar//8
            for s in(0,4,8,12): add(b,kick,t0+s*B/4,.58)
            for s in(2,6,10,14): add(b,ohat,t0+s*B/4,.11,.3);add(b,bass(c[0]-12,B*.45,900),t0+s*B/4,.36)
            for s in range(16):
                if s%4: add(b,hat,t0+s*B/4,.06,-.3)
            if lvl: 
                for s in(4,12): add(b,sn,t0+s*B/4,.3)
            arp=[0,1,2,3,2,1,3,2,0,2,1,3,2,3,1,2]
            for s in range(16):
                if lvl>1 or s%2==0: add(b,pluck(c[arp[s]]+(24 if s%8==7 else 12),.5),t0+s*B/4,.13,(-1)**s*.5)
            if bar%2==0:
                for j,m in enumerate(c): add(b,pad(m,2*BAR+1,1000),t0,.07,(-.7,.4,-.3,.7)[j])
            if lvl in(1,3) and bar%2==0: add(b,lead(c[3]+12-(0 if bar%4 else 5),BAR*1.6),t0+B,.10,.2)
    if kind=="story":
        CH=[[50,57,62,65],[46,53,62,65],[43,58,62,67],[45,55,61,64]]
        mel=[(0,77),(2,76),(3,74),(4,69),(6,70),(8,74),(10,72),(11,70),(12,69),(14,73)]
        for bar in range(bars):
            c=CH[(bar//2)%4];t0=bar*BAR
            if bar%2==0:
                for j,m in enumerate(c): add(b,pad(m,2*BAR+1.4,650),t0,.12,(-.6,.3,-.2,.6)[j])
                add(b,fade(np.sin(2*np.pi*mid(c[0]-12)*T(2*BAR))*np.minimum(T(2*BAR)/2,1)*E(2*BAR,.35)),t0,.16)
            for s in(0,2,4,6): add(b,bell(c[(s//2+bar)%4]+12,2.6),t0+s*B/2,.05,(-1)**s*.4)
        for p in range(2):
            for q,m in mel: add(b,bell(m,4.5),(q+p*16)*B*2,.16,-.1)
    if kind=="dawn":
        CH=[[53,60,65,69],[48,55,64,67],[50,57,65,69],[46,58,62,65]]
        mel=[(0,72),(1.5,74),(2,77),(4,76),(5.5,74),(6,72),(8,69),(9.5,70),(10,74),(12,72),(14,77)]
        for bar in range(bars):
            c=CH[(bar//2)%4];t0=bar*BAR
            if bar%2==0:
                for j,m in enumerate(c): add(b,pad(m,2*BAR+1.4,1100),t0,.11,(-.6,.3,-.2,.6)[j])
            for s in range(8): add(b,pluck(c[(0,2,1,3,2,1,3,2)[s]]+12,2),t0+s*B/2,.10,(-1)**s*.45)
            if bar>=8:
                add(b,fade(sweep(80,45,.5)*E(.5,7)),t0,.3)
                for s in(2,6): add(b,ohat,t0+s*B/2,.03,.4)
        for p in range(2):
            for q,m in mel:
                add(b,bell(m,4),(q+p*16)*B*2,.15,-.1)
                if p: add(b,lead(m-12,B*2.4),(q+p*16)*B*2,.06,.25)
    g["ogg"](kind,np.tanh(verb(b,{"boss":.18,"night":.2,"story":.6,"dawn":.5}[kind])*1.1),.8);return kind
if __name__=="__main__":
    with ProcessPoolExecutor(4) as ex:
        for k in ex.map(build,["boss","night","story","dawn"]): print(k)
    g["save"]("thunder",fade(np.tanh(3*(lp(nz(3.5),320)*np.minimum(T(3.5)*6,1)*E(3.5,1.3)*(1+.7*np.sin(2*np.pi*1.7*T(3.5)))+lp(nz(3.5),2500)*E(3.5,9)*.4)),4000),.8)
    g["save"]("type",fade(hp(nz(.02),2500)*E(.02,200)),.2)
    t=T(1.6);g["save"]("star",fade(sum(np.sin(2*np.pi*f*t)*np.clip((t-i*.07)*30,0,1)*np.exp(-3*np.clip(t-i*.07,0,9)) for i,f in enumerate([880,1174.7,1396.9,1760]))),.45)
