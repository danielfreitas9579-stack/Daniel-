import sys,json;sys.argv=['x'];from tts import *
import subprocess
t=make();SR=44100
starts=[0.3,6.5,13.75,25.4,34.7]
vo=np.zeros(int(44.5*SR),np.float32);segs=[]
for i,l in enumerate(L):
    x,sr=gen(t,l,6,1.01,20)
    e=np.convolve(np.abs(x),np.ones(400)/400,'same');k=np.where(e>.004)[0];x=x[max(0,k[0]-2500):k[-1]+3000]
    f=300;x[:f]*=np.linspace(0,1,f);x[-1500:]*=np.linspace(1,0,1500)
    x=x/np.sqrt((x[np.abs(x)>.02]**2).mean())*.14
    s=int(starts[i]*SR);vo[s:s+len(x)]+=x;segs.append((starts[i],len(x)/SR));save(f'f{i}.wav',x/abs(x).max()*.8,SR)
save('vo_raw.wav',vo/abs(vo).max()*.85,SR);print(segs)
from faster_whisper import WhisperModel
m=WhisperModel('wm',device='cpu',compute_type='int8',cpu_threads=4);W=[]
for i,l in enumerate(L):
    a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'f{i}.wav','-ac','1','-ar','16000','-f','f32le','-'],capture_output=True).stdout,np.float32)
    a=np.concatenate([np.zeros(4800,np.float32),a])
    s,_=m.transcribe(a,language='pt',beam_size=5,word_timestamps=True,initial_prompt="Nexo Design, barbearias, lanchonetes.")
    w=[x for g in s for x in g.words];o=l.split();print(i,len(w),len(o),' '.join(x.word.strip() for x in w))
    import difflib,re
    n=lambda q:re.sub(r'\W','',q.lower());A=[n(q) for q in o];B=[n(x.word) for x in w];T=[None]*len(o)
    for op,i1,i2,j1,j2 in difflib.SequenceMatcher(None,A,B,False).get_opcodes():
        if i2-i1==j2-j1:
            for k in range(i2-i1): T[i1+k]=[w[j1+k].start-.3,w[j1+k].end-.3]
    for k in range(len(o)):
        if T[k] is None:
            nx=next((T[q][0] for q in range(k+1,len(o)) if T[q]),0);T[k]=[max(0,nx-.12),nx]
    W.append([[b,round(starts[i]+max(0,x[0]),2),round(starts[i]+x[1],2)] for b,x in zip(o,T)])
json.dump(W,open('words.json','w'),ensure_ascii=False);print(json.dumps(W,ensure_ascii=False))
