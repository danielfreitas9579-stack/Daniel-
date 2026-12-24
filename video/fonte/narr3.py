import sys,json,subprocess;sys.argv=['x'];from tts import *
from faster_whisper import WhisperModel
t=make();m=WhisperModel('wm',device='cpu',compute_type='int8',cpu_threads=4);SR=44100
S=[("Seu Instagram está afastando clientes?",.25,1.02),("Sem logo, sem padrão, sem link.",2.85,1.05),("Olha o que um design profissional pode fazer!",5.2,1.02),("Logo moderno.",8.25,1.0),("Posts organizados.",10.7,1.0),("Stories promocionais.",13.2,1.0),("Identidade visual consistente.",15.65,1.02),("E um site profissional.",18.2,1.0),("O mesmo perfil, com outra presença.",20.75,1.0),("Tudo com a mesma cara.",23.4,1.0),("Sua marca merece destaque!",25.95,1.0),("Vamos transformar seu Instagram?",28.15,1.02),("Link do site na bio, ou chama no WhatsApp!",30.35,1.05)]
def asr(x):
    save('s.wav',x,SR);a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i','s.wav','-ac','1','-ar','16000','-f','f32le','-'],capture_output=True).stdout,np.float32)
    s,_=m.transcribe(np.concatenate([np.zeros(4800,np.float32),a,np.zeros(4800,np.float32)]),language='pt',beam_size=5,word_timestamps=True,initial_prompt="Nexo Design.");return [q for g in s for q in g.words]
vo=np.zeros(int(33.5*SR),np.float32);W=[]
for l,s0,sp in S:
    x,_=gen(t,l,6,sp,24);e=np.convolve(np.abs(x),np.ones(400)/400,'same');k=np.where(e>.004)[0];x=x[max(0,k[0]-1500):k[-1]+2500]
    x=x/np.sqrt((x[np.abs(x)>.02]**2).mean())*.14;D=len(x)/SR
    if s0 is None: s0=5.8-D
    w=asr(x);o=l.split();print(round(s0,2),round(D,2),[q.word for q in w])
    if len(w)==len(o): W.append([[b,round(s0+max(0,q.start-.3),2),round(s0+min(D,q.end-.3),2)] for b,q in zip(o,w)])
    else:
        n=[len(b) for b in o];c=np.cumsum([0]+n)/sum(n);W.append([[b,round(s0+D*c[i],2),round(s0+D*c[i+1],2)] for i,b in enumerate(o)])
    x[:300]*=np.linspace(0,1,300);x[-900:]*=np.linspace(1,0,900);i=int(s0*SR);vo[i:i+len(x)]+=x
save('vo3_raw.wav',vo/abs(vo).max()*.85,SR);json.dump(W,open('words3.json','w'),ensure_ascii=False,default=float);print(json.dumps(W,ensure_ascii=False,default=float))
