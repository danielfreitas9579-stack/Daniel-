import numpy as np,wave
SR=48000;D=33.5;N=int(SR*D);rng=np.random.default_rng(7)
BPM=120;B=60/BPM   # beat .5s
mus=np.zeros((N,2));drm=np.zeros((N,2));fx=np.zeros((N,2))
def put(b,x,t,g=1,pan=0):
    i=int(t*SR)
    if i>=N: return
    x=x[:N-i];b[i:i+len(x),0]+=x*g*np.sqrt((1-pan)/2)*1.414;b[i:i+len(x),1]+=x*g*np.sqrt((1+pan)/2)*1.414
def T(d): return np.arange(int(d*SR))/SR
def hz(m): return 440*2**((m-69)/12)
def filt(x,lo=None,hi=None):
    X=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/SR);H=np.ones_like(f)
    if hi: H/=np.sqrt(1+(f/hi)**6)
    if lo: H*=1/np.sqrt(1+(lo/np.maximum(f,1))**6)
    return np.fft.irfft(X*H,len(x))
def saw(f,t,n): # band-limited
    y=0
    for k in range(1,n+1):
        if f*k<16000: y=y+np.sin(2*np.pi*f*k*t+k*.7)/k
    return y*.6
def kick():
    t=T(.42);return np.tanh(2.2*np.sin(2*np.pi*(47*t+ 28*(1-np.exp(-t*32))/ 6.5))*np.exp(-t*8.5))+.25*rng.normal(size=len(t))*np.exp(-t*350)
def clap():
    t=T(.28);n=filt(rng.normal(size=len(t)),900,7500);e=sum(np.where(t>d,np.exp(-(t-d)*q),0) for d,q in((0,160),(.011,160),(.023,20)));return n*e*.9
def hat(d=45): t=T(.12 if d>30 else .3);return filt(rng.normal(size=len(t)),7500)*np.exp(-t*d)
K,C,H,OH=kick(),clap(),hat(),hat(13)
def pad(ms,d,hi):
    t=T(d);y=np.zeros((len(t),2))
    for m in ms:
        for c,de in((0,-.06),(1,.06),(0,.02),(1,-.02)): y[:,c]+=saw(hz(m+de),t,24)
    e=np.minimum(1,t/.06)*np.minimum(1,(d-t)/.08)
    for c in(0,1): y[:,c]=filt(y[:,c],150,hi)*e
    return y*.06
def pads(t0,ms,d,hi,g=1):
    y=pad(ms,d,hi);i=int(t0*SR);y=y[:N-i];mus[i:i+len(y)]+=y*g
def pluck(m,d=.32,hi=5000): t=T(d);return filt(saw(hz(m),t,20)+.5*np.sin(2*np.pi*hz(m+12)*t),200,hi)*np.exp(-t*13)
def bass(m,d): t=T(d);return np.tanh(1.6*(np.sin(2*np.pi*hz(m)*t)+.45*filt(saw(hz(m),t,14),None,900)))*np.minimum(1,t/.004)*np.minimum(1,(d-t)/.02)
def imp(g=1): # boom
    t=T(2.6);y=np.sin(2*np.pi*(34*t+45*(1-np.exp(-t*7))/7*1.6))*np.exp(-t*1.9)+.5*filt(rng.normal(size=len(t)),40,1600)*np.exp(-t*4);return np.tanh(y*1.4)*g
def riser(d):
    t=T(d);p=t/d;n=rng.normal(size=len(t));y=filt(n,300,2500)*(1-p)+filt(n,2500,12000)*p
    s=np.sin(2*np.pi*np.cumsum(180*2**(p*2.6))/SR)*.35;return (y*.5+s)*p**2.4
def whoosh(d=.55):
    t=T(d);p=t/d;return filt(rng.normal(size=len(t)),500,6500)*np.sin(np.pi*p**1.5)**3
def ding(m=88): t=T(.5);return (np.sin(2*np.pi*hz(m)*t)+.6*np.sin(2*np.pi*hz(m+7)*np.maximum(0,t-.07))*(t>.07))*np.exp(-t*9)
def buzz(): t=T(.3);return np.tanh(3*np.sin(2*np.pi*150*t))*(np.sin(2*np.pi*22*t)>-.3)*np.minimum(1,(.3-t)/.05)*.4
def crash(): t=T(2.2);return filt(rng.normal(size=len(t)),4500)*np.exp(-t*2.2)
def glitch():
    t=T(.22);return np.sign(np.sin(2*np.pi*np.repeat(rng.uniform(90,1800,11),len(t)//11+1)[:len(t)]*t))*np.repeat(rng.random(11)>.3,len(t)//11+1)[:len(t)]*.4

# trap/phonk original em la menor, 120 bpm (meio tempo)
def s808(m0,d,m1=None):
    t=T(d);f=hz(m0)*np.ones(len(t))
    if m1 is not None: f=hz(m0+(m1-m0)*np.clip((t-d*.55)/(d*.2),0,1))
    f=f*(1+1.6*np.exp(-t*38));return np.tanh(2.6*np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*1.1))*np.minimum(1,(d-t)/.03)
def bell(m,d=.34):
    t=T(d);q=lambda f:np.sign(np.sin(2*np.pi*f*t));f=hz(m);return filt(q(f)+q(f*1.504)*.8,450,5200)*np.exp(-t*12)*.6
def snare():
    t=T(.32);return np.sin(2*np.pi*190*t)*np.exp(-t*22)*.6+filt(rng.normal(size=len(t)),1200,9000)*np.exp(-t*14)*.8
SN=snare()
MEL=[(0,69),(.375,69),(.75,72),(1.0,69),(1.5,67),(1.75,64),(2,69),(2.375,69),(2.75,74),(3.0,72),(3.5,71),(3.75,67)]
B8=[(0,33,.7,None),(.75,33,.45,None),(1.25,36,.7,31),(2,29,.7,None),(2.75,29,.45,None),(3.25,31,.7,33)]
# intro: so clima, relogio e bell filtrado
pads(0,[45,52,57],2.5,700,1);pads(2.5,[41,48,56],2.45,900,1)
for b in np.arange(0,4.9,.5): put(drm,H,b,.10,.4*(-1)**int(b*2))
for b in np.arange(0,4.9,.25): put(mus,bass(33 if b<2.5 else 29,.11),b,.16)
put(drm,K,0,.8);put(drm,K,2.5,.8)
for o,m0 in MEL:
    if o<4: put(mus,filt(bell(m0-12),None,1500),.5+o,.16,.3)
# build 5-8
pads(5,[43,50,55],1.5,1300,1);pads(6.5,[44,52,56],1.45,2200,1.1)
for b in np.arange(5,6.5,.5): put(drm,K,b,.8)
for b in np.arange(6.5,7.5,.25): put(drm,SN,b,.18+.12*(b-6.5))
for b in np.arange(7.5,7.95,.125): put(drm,SN,b,.4)
def loop(t0,t1,oct=0,g=1,bells=True):
    n=int(np.ceil((t1-t0)/4))
    for r in range(n):
        s=t0+r*4
        for o,m0,d,m1 in B8:
            if s+o<t1: put(mus,s808(m0,min(d,t1-s-o),m1),s+o,.52*g);put(drm,K,s+o,.75*g)
        if bells:
            for o,m0 in MEL:
                if s+o<t1: put(mus,bell(m0+oct),s+o,.24*g,.25*np.sin(o*5))
        for o in(1,3):
            if s+o<t1: put(drm,SN,s+o,.62*g);put(drm,C,s+o,.35*g)
        for k in range(32):
            o=k*.125
            if s+o<t1: put(drm,H,s+o,(.17 if k%2==0 else .10)*g,-.25)
        for o in(1.75,3.625):
            for z in range(4):
                if s+o+z*.0625<t1: put(drm,H,s+o+z*.0625,.12*g,.35)
        for k,ch in enumerate([[57,60,64],[53,57,60]]):
            if s+k*2<t1: pads(s+k*2,ch,min(2,t1-s-k*2),1800,.8*g)
loop(8,20.4);loop(20.5,25.4,12);loop(25.5,32.5,0,.95)
put(drm,K,32.5,1);y=pad([45,57,60,64,69],1,2600);i=int(32.5*SR);mus[i:i+len(y)]+=(y*np.exp(-np.arange(len(y))/SR*2)[:,None])[:N-i]*1.8;put(mus,s808(33,.95)*np.exp(-T(.95)*2),32.5,.5)
# efeitos casados com a imagem
put(fx,imp(),0,.7);put(fx,glitch(),.0,.15)
for t in(2.85,3.55,4.25): put(fx,imp(.6),t,.35);put(fx,whoosh(.35),t-.2,.3)
for t in(5,5.35,5.8,6.2,6.55,6.9,7.2,7.45,7.7): put(fx,glitch(),t,.2)
put(fx,imp(),5,.6);put(fx,riser(2.9),5.1,.5)
put(fx,imp(),8,1);put(fx,crash(),8,.35)
for t in(10.5,13,15.5,18): put(fx,whoosh(.5),t-.3,.42);put(fx,imp(.7),t,.35);put(fx,crash(),t,.09)
for k in range(9): put(fx,ding(76+[0,3,5,7,10,12,15,17,19][k])[:int(.16*SR)],10.95+k*.12,.12)
put(fx,ding(84),8.9,.16);put(fx,ding(81),13.75,.14)
put(fx,riser(.8),19.7,.3);put(fx,imp(),20.5,.7);put(fx,whoosh(.8),20.9,.3);put(fx,whoosh(.8),22,.3)
put(fx,riser(1.2),24.3,.4);put(fx,imp(),25.5,.95);put(fx,crash(),25.5,.32)
for t in(28.1,30.2,30.9): put(fx,whoosh(.45),t-.25,.3)
put(fx,crash(),32.5,.15)
# sidechain pump
g=np.ones(N);tt=np.arange(N)/SR
m=(tt>=8)&(tt<32.5);g[m]=1-.55*np.exp(-((tt[m]%B))*11)
mus*=g[:,None]
# reverb
def rev(x,wet):
    L=int(1.6*SR);o=np.zeros_like(x)
    for c in(0,1):
        ir=rng.normal(size=L)*np.exp(-np.arange(L)/SR*4.2);ir=filt(ir,300,6000);n=N+L
        o[:,c]=np.fft.irfft(np.fft.rfft(x[:,c],n)*np.fft.rfft(ir,n),n)[:N]
    return x+o/np.abs(o).max()*np.abs(x).max()*wet
mus=rev(mus,.28);fx=rev(fx,.25)
def env(p,n=N):
    w=wave.open(p);x=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768
    if w.getnchannels()==2: x=x[::2]
    x=np.pad(x,(0,max(0,n-len(x))))[:n];return x
v=env('vo3.wav');v=v/np.sqrt((v[np.abs(v)>.02]**2).mean())*.17;e=np.sqrt(np.convolve(v**2,np.ones(4800)/4800,'same'));e=np.convolve(e,np.ones(7200)/7200,'same')
duck=1-.58*np.clip(e/.09,0,1)
bed=(mus*1.0+drm*.42)*.5*duck[:,None]+fx*.5*(1-.35*np.clip(e/.09,0,1))[:,None]
mix=bed*.62+v[:,None]*1.25
f=np.ones(N);f[-int(.5*SR):]=np.linspace(1,0,int(.5*SR))**1.5
mix=np.tanh(mix*1.05)*f[:,None]
print('voice rms',.17*1.25,'bed rms under voice',np.sqrt((bed[e>.07]**2).mean())*.62,'bed rms free',np.sqrt((bed[e<.01]**2).mean())*.62,'peak',np.abs(mix).max())
def sv(p,x):
    w=wave.open(p,'wb');w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes((np.clip(x,-1,1)*32000).astype('<i2').tobytes());w.close()
sv('mix3.wav',mix)
en=np.sqrt(np.convolve((mix**2).mean(1),np.ones(480)/480,'same'))
