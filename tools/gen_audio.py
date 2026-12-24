"""Synthèse intégrale des sons et de la musique originale (numpy)."""
import numpy as np, wave, subprocess, pathlib
SR=44100; OUT=pathlib.Path(__file__).resolve().parent.parent/"assets"/"audio"; OUT.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(7)
T=lambda d:np.arange(int(SR*d))/SR
def lp(x,fc):
    X=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/SR);return np.fft.irfft(X/(1+(f/fc)**4),len(x))
def hp(x,fc): return x-lp(x,fc)
nz=lambda d:rng.standard_normal(int(SR*d))
def sweep(a,b,d,k=6):
    t=T(d);f=b+(a-b)*np.exp(-k*t/d);return np.sin(2*np.pi*np.cumsum(f)/SR)
def save(n,x,g=.85):
    x=np.asarray(x);x=x/np.abs(x).max()*g
    if x.ndim==1:x=x[:,None]
    with wave.open(str(OUT/f"{n}.wav"),"wb") as w:
        w.setnchannels(x.shape[1]);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype("<i2").tobytes())
E=lambda d,k:np.exp(-k*T(d))
def fade(x,n=400): x=x.copy();x[-n:]*=np.linspace(1,0,n);return x
save("carbine",fade(np.tanh(3*(sweep(1500,120,.22)*E(.22,22)+lp(nz(.22),5000)*E(.22,30)*.8))),.6)
save("smg",fade(np.tanh(2*(sweep(2300,300,.1)*E(.1,40)+hp(nz(.1),1500)*E(.1,55)*.6))),.45)
save("guard",fade(np.tanh(2*(sweep(700,180,.2)*E(.2,20)+lp(nz(.2),3000)*E(.2,35)))),.5)
save("scatter",fade(np.tanh(3*(lp(nz(.5),1800)*E(.5,11)+sweep(220,45,.5)*E(.5,9)))),.8)
save("rail",fade(np.tanh(2.5*(sweep(3800,60,.9,9)*E(.9,6)+lp(nz(.9),2500)*E(.9,10)))),.8)
save("hit",fade(lp(nz(.12),2200)*E(.12,40)+sweep(300,90,.12)*E(.12,30)),.5)
save("boom",fade(np.tanh(4*(lp(nz(1.6),500)*E(1.6,3)+sweep(130,28,1.6)*E(1.6,3)))),.95)
t=T(.9);save("emp",fade(np.sin(2*np.pi*(900*np.exp(-4*t)+70)*t+6*np.sin(2*np.pi*53*t))*E(.9,4)+hp(nz(.9),4000)*E(.9,7)*.3),.7)
save("flare",fade(hp(nz(1.2),1800)*np.minimum(T(1.2)*20,1)*E(1.2,2.5)*.4+sweep(400,900,1.2,2)*E(1.2,4)*.3),.55)
t=T(2.4);save("relay",fade(sum(np.sin(2*np.pi*f*t)*np.clip((t-i*.13)*12,0,1)*np.exp(-1.6*np.clip(t-i*.13,0,9)) for i,f in enumerate([146.8,220,293.7,370,440,587.3]))+lp(nz(2.4),300)*E(2.4,3)),.8)
save("click",fade(np.sin(2*np.pi*1250*T(.05))*E(.05,90)),.35)
save("confirm",fade(np.concatenate([np.sin(2*np.pi*587*T(.07))*E(.07,20),np.sin(2*np.pi*880*T(.2))*E(.2,18)])),.4)
t=T(1.1);save("alert",fade(np.tanh(2*np.sin(2*np.pi*(330+110*(np.sin(2*np.pi*2.7*t)>0))*t))*E(1.1,2)),.5)
save("down",fade(sweep(330,70,.7)*E(.7,4)),.55)
t=T(.5);save("radio",fade(hp(lp(nz(.5),3200),700)*E(.5,8)*.5+np.sin(2*np.pi*1040*t)*(t<.06)),.35)
save("heal",fade(sum(np.sin(2*np.pi*f*T(.6))*E(.6,7) for f in(523,659,784))),.4)
# Musique : 84 bpm, 16 mesures, ré dorien. Boucles par enroulement circulaire.
B=60/84;BAR=4*B;N=int(SR*BAR*16);mid=lambda m:440*2**((m-69)/12)
def add(buf,x,t0,g=1,pan=0):
    i=(int(t0*SR)+np.arange(len(x)))%N
    np.add.at(buf[:,0],i,x*g*(1-pan)**.5);np.add.at(buf[:,1],i,x*g*(1+pan)**.5)
def pad(m,d,br=900):
    t=T(d);x=sum(((2*((mid(m)*k*t+rng.random())%1)-1)) for k in(.997,1,1.004));return lp(x,br)*np.minimum(1,np.minimum(t/1.2,(d-t)/1.4))
def pluck(m,d=1.6):
    t=T(d);f=mid(m);return fade((np.sin(2*np.pi*f*t+2.2*np.exp(-9*t)*np.sin(2*np.pi*f*2.01*t))+.3*np.sin(2*np.pi*3*f*t)*np.exp(-6*t))*np.exp(-3.2*t))
def verb(b,g=.35):
    ir=np.zeros((N,2));n=int(SR*3);ir[:n]=rng.standard_normal((n,2))*np.exp(-T(3)*2.2)[:,None]
    for c in(0,1): ir[:,c]=lp(ir[:,c],3500);ir[:,c]/=np.sqrt((ir[:,c]**2).sum())
    return b+g*np.stack([np.fft.irfft(np.fft.rfft(b[:,c])*np.fft.rfft(ir[:,c]),N) for c in(0,1)],1)
CH=[[50,57,62,65],[48,55,64,67],[43,50,59,62],[45,52,60,67]]
def compose(kind):
    b=np.zeros((N,2));r=np.random.default_rng(3)
    for bar in range(16):
        c=CH[(bar//2)%4];t0=bar*BAR
        if bar%2==0:
            for j,m in enumerate(c): add(b,pad(m,2*BAR+1.2,700 if kind!="combat" else 1100),t0,.10 if kind!="combat" else .06,(-.6,.3,-.2,.6)[j])
        if kind=="calm":
            for s in(0,3,6,11): 
                if r.random()<.75: add(b,pluck(r.choice(c[1:])+12),t0+s*B/4,.16,r.uniform(-.6,.6))
            add(b,fade(sweep(90,42,.5)*E(.5,7)),t0,.35)
        if kind=="menu":
            for s,k in enumerate([0,2,3,1,2,3,2,1]): add(b,pluck(c[k]+12,2.4),t0+s*B/2,.17,(-1)**s*.45)
            if bar%4==3: add(b,pluck(c[3]+24,3),t0+2.5*B,.14,.2)
        if kind=="combat":
            for s in range(16):
                f=mid(c[0]-12);t=T(B/4);add(b,fade(lp(np.sign(np.sin(2*np.pi*f*t))*np.exp(-9*t),650+400*(s%4==2))),t0+s*B/4,.34)
                add(b,fade(hp(nz(.06),6000)*E(.06,70)),t0+s*B/4,.08 if s%2 else .13,.3)
            for s in(0,6,8,14): add(b,fade(np.tanh(2*sweep(170,45,.35)*E(.35,9))),t0+s*B/4,.55)
            for s in(4,12): add(b,fade(lp(nz(.3),3500)*E(.3,15)+sweep(260,170,.3)*E(.3,18)),t0+s*B/4,.3)
            if bar%4>1:
                for s in(0,3,6,8,11,14): add(b,pluck(c[(s*5+bar)%4]+12,.6),t0+s*B/4,.15,-.3)
    return np.tanh(verb(b,.2 if kind=="combat" else .5)*1.1)
def ogg(n,x,g):
    save(n,x,g);subprocess.run(["ffmpeg","-y","-loglevel","error","-i",str(OUT/f"{n}.wav"),"-c:a","libvorbis","-q:a","6",str(OUT/f"{n}.ogg")],check=True);(OUT/f"{n}.wav").unlink()
for k in("calm","menu","combat"): ogg(k,compose(k),.8)
n=int(SR*12);X=np.fft.rfft(rng.standard_normal((n,2)),axis=0);f=np.fft.rfftfreq(n,1/SR)[:,None]
ogg("rain",np.fft.irfft(X*(1/(1+(f/2500)**2))*(f/(f+250)),n,axis=0),.5)
print("audio ok")
