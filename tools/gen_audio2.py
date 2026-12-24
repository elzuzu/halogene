"""Sons ajoutés avec l'armurerie et les véhicules : lancement, flamme, effondrement."""
import numpy as np, wave, pathlib
SR=44100; OUT=pathlib.Path(__file__).resolve().parent.parent/"assets"/"audio"; rng=np.random.default_rng(21)
T=lambda d:np.arange(int(SR*d))/SR
def lp(x,fc):
    X=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/SR);return np.fft.irfft(X/(1+(f/fc)**4),len(x))
nz=lambda d:rng.standard_normal(int(SR*d))
def save(n,x,g):
    x[-600:]*=np.linspace(1,0,600);x=x/np.abs(x).max()*g
    with wave.open(str(OUT/f"{n}.wav"),"wb") as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype("<i2").tobytes())
t=T(.7);save("launch",np.tanh(3*(lp(nz(.7),1400)*np.exp(-6*t)+np.sin(2*np.pi*(90+160*t)*t)*np.exp(-9*t))),.75)
t=T(.22);save("flame",lp(nz(.22),1100)*np.sin(np.pi*t/.22)**.5,.35)
t=T(4.);r=lp(nz(4.),260)*np.minimum(t*3,1)*np.exp(-.9*t);c=np.zeros_like(t)
for k in range(46):
    i=int(SR*rng.uniform(.05,2.6));n=int(SR*.35);g=T(.35)
    c[i:i+n]+=lp(rng.standard_normal(n),rng.uniform(300,2200))[:len(c[i:i+n])]*np.exp(-14*g)[:len(c[i:i+n])]*rng.uniform(.2,1)
save("collapse",np.tanh(3*(r*2.2+c*.7)),.95)
