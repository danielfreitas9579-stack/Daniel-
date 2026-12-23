import numpy as np,wave
SR=48000;D=44.5;N=int(SR*D);rng=np.random.default_rng(7)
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
# --- acts: Am F C G  (57 53 48/60 55)
CH=[(57,[57,64,69,72]),(53,[53,60,69,72]),(48,[55,60,64,72]),(55,[55,62,67,71])]
# act 1+2 tense: low pulse
for b in np.arange(0,12,.5):
    m=33 if b<6.5 else 29 if b<9 else 31
    put(mus,bass(m,.22),b,.32);put(mus,bass(m,.12),b+.25,.18)
for b in np.arange(0,12.5,1): put(drm,K,b,.6 if b<6.5 else .75)
for b in np.arange(6.5,12.5,.25): put(drm,H,b,.10+.05*(b%1==.5),.3)
for b in np.arange(7,12.5,1): put(drm,C,b-.0,.22)
pads(0,[45,52,57],6.5,700,.9);pads(6.5,[41,48,56],3,900,.9);pads(9.5,[43,50,56],2.9,1300,.9)
for i,b in enumerate(np.arange(1,12,.75)): put(mus,pluck([76,75,72,71][i%4],.5,2600),b,.07,(-1)**i*.5)
# drop from 13.0 to 34.0, bar=2s
full=lambda b:13<=b<34
for bar in range(10):
    t0=13+2*bar;r,ch=CH[bar%4]; lift=bar>=6
    d=min(2,34-t0)
    for q in range(4):
        put(drm,K,t0+q*B,.95)
        for s in range(4):
            # sidechained offbeat bass
            if s: put(mus,bass(r-24 if r>50 else r-12,.115),t0+q*B+s*B/4,.42)
        put(drm,OH,t0+q*B+B/2,.16,.2)
        for s in range(4): put(drm,H,t0+q*B+s*B/4,.07+.05*(s==2),-.3)
    put(drm,C,t0+B,.5);put(drm,C,t0+3*B,.5)
    if bar%2: put(drm,C,t0+3.75*B,.25)
    for st in(0,.75,1.5): pads(t0+st*(.5) if 0 else t0+st,ch,.42 if st<1.5 else .48,3800 if lift else 2800,1.25)
    ar=[ch[0]+12,ch[2],ch[3],ch[1]+12,ch[3]+0,ch[2]+12,ch[1]+12,ch[3]]
    for s in range(16):
        put(mus,pluck(ar[(s*3)%8]+(12 if lift and s%4==0 else 0)),t0+s*B/4,.10,.6*np.sin(s*1.3))
# fill 33-34, break; finale 34->
r,ch=CH[3];pads(33,ch,.9,3500,1.1)
for s in range(8): put(drm,C,33+s*.125,.12+.05*s)
fin=[(34,CH[1]),(36,CH[2]),(38,CH[3]),(40,CH[0])]
for t0,(r,ch) in fin:
    pads(t0,ch,2,3000,1.15)
    for q in range(4):
        put(drm,K,t0+q*B,.8);put(drm,OH,t0+q*B+.25,.12,.2);put(mus,bass(r-24 if r>50 else r-12,.2),t0+q*B+.25,.36)
    put(drm,C,t0+.5,.36);put(drm,C,t0+1.5,.36)
    for s in range(16): put(mus,pluck([ch[0]+12,ch[2],ch[3],ch[1]+12][(s*3)%4]+12*(s%8==0)),t0+s*.125,.085,.6*np.sin(s*1.3))
put(drm,K,42,.9);pads(42,[53,57,60,64],1.1,2600,1.2);put(mus,bass(29,1),42,.4)
put(drm,K,43,1);y=pad([45,57,60,64,69],1.5,2600);i=43*SR;mus[i:i+len(y)]+=(y*np.exp(-np.arange(len(y))/SR*1.8)[:,None])[:N-i]*1.7;put(mus,bass(33,1.3)*np.exp(-T(1.3)*2.2),43,.5)
# fx (matched to picture)
put(fx,imp(),0,.55)
for t in(.25,.7,1.1,1.45,1.75,2.0,2.2,2.4): put(fx,ding(88 if t<1.6 else 90),t,.13,.3);put(fx,buzz(),t,.10)
put(fx,whoosh(),2.65,.3);put(fx,glitch(),4.3,.12);put(fx,whoosh(),4.15,.25)
for t in(6.4,8.5,10.6): put(fx,imp(.7),t,.4);put(fx,glitch(),t,.14);put(fx,whoosh(.4),t-.3,.25)
put(fx,riser(1.9),11.1,.42)
put(fx,imp(),13,.95);put(fx,crash(),13,.32)
for t in(15.95,18.95,21.95): put(fx,whoosh(),t-.3,.38);put(fx,imp(.6),t,.25)
for t in(25,27.25,29.5,31.75): put(fx,whoosh(.45),t-.28,.36);put(fx,imp(.7),t,.3);put(fx,crash(),t,.10)
put(fx,riser(1.4),32.6,.38);put(fx,imp(),34,.9);put(fx,crash(),34,.3)
for t in(37.4,39.1,41.4): put(fx,whoosh(.45),t-.25,.25)
put(fx,crash(),43,.16)
# sidechain pump
g=np.ones(N);tt=np.arange(N)/SR
m=(tt>=13)&(tt<42);g[m]=1-.55*np.exp(-((tt[m]%B))*11)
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
v=env('vo.wav');v=v/np.sqrt((v[np.abs(v)>.02]**2).mean())*.17;e=np.sqrt(np.convolve(v**2,np.ones(4800)/4800,'same'));e=np.convolve(e,np.ones(7200)/7200,'same')
duck=1-.58*np.clip(e/.09,0,1)
bed=(mus*1.0+drm*.42)*.5*duck[:,None]+fx*.5*(1-.35*np.clip(e/.09,0,1))[:,None]
mix=bed*.62+v[:,None]*1.25
f=np.ones(N);f[-int(.5*SR):]=np.linspace(1,0,int(.5*SR))**1.5
mix=np.tanh(mix*1.05)*f[:,None]
print('voice rms',.17*1.25,'bed rms under voice',np.sqrt((bed[e>.07]**2).mean())*.62,'bed rms free',np.sqrt((bed[e<.01]**2).mean())*.62,'peak',np.abs(mix).max())
def sv(p,x):
    w=wave.open(p,'wb');w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes((np.clip(x,-1,1)*32000).astype('<i2').tobytes());w.close()
sv('mix.wav',mix)
en=np.sqrt(np.convolve((mix**2).mean(1),np.ones(480)/480,'same'))
