"""Sons de la Veillée : braise, niveau, coffre, série, vague, phalène."""
import numpy as np, wave, pathlib
SR=44100; OUT=pathlib.Path(__file__).resolve().parent.parent/"assets"/"audio"; rng=np.random.default_rng(5)
T=lambda d:np.arange(int(SR*d))/SR
def lp(x,fc): X=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/SR);return np.fft.irfft(X/(1+(f/fc)**4),len(x))
nz=lambda d:rng.standard_normal(int(SR*d))
def save(n,x,g):
    x[-400:]*=np.linspace(1,0,400);x=x/np.abs(x).max()*g
    with wave.open(str(OUT/f"{n}.wav"),"wb") as w: w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype("<i2").tobytes())
def bell(f,d,k=6,m=(1,.45,.22,.12),r=(1,2.01,3.02,4.7)):
    t=T(d);return sum(a*np.sin(2*np.pi*f*q*t)*np.exp(-k*q**.6*t) for a,q in zip(m,r))
def mix(L,d):
    o=np.zeros(int(SR*d))
    for s,x in L: i=int(s*SR);x=x[:len(o)-i];o[i:i+len(x)]+=x
    return o
save("ember",bell(1175,.13,26)*np.minimum(T(.13)*900,1),.35)
save("level",mix([(i*.075,bell(f,1.1,4.5)) for i,f in enumerate((392,494,587,784,988))]+[(0,.5*lp(nz(.5),900)*np.exp(-7*T(.5)))],1.6),.6)
save("streak",mix([(0,bell(880,.5,8)),(.06,bell(1319,.6,8))],.75),.45)
t=T(1.0);rum=lp(nz(1.0),180)*t**1.5*3
save("chest",mix([(0,rum)]+[(.1+.11*k,.35*lp(nz(.05),3000)*np.exp(-60*T(.05))) for k in range(8)]+[(.95+i*.05,bell(f,1.5,3)) for i,f in enumerate((523,659,784,1047,1319))]+[(.95,.8*lp(nz(.6),500)*np.exp(-6*T(.6)))],2.9),.65)
t=T(.7);save("wave",lp(nz(.7),1500)*np.sin(np.pi*np.minimum(t/.7,1))**2*np.exp(-2*t),.5)
t=T(.16);save("moth",lp(nz(.16),3800)*np.exp(-26*t)*(1+.8*np.sin(2*np.pi*160*t))+.5*np.sin(2*np.pi*(700-2600*t)*t)*np.exp(-22*t),.5)
