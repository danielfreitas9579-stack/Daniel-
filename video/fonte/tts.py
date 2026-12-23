import sherpa_onnx as so,numpy as np,wave,sys
M='model/'
def make():
    c=so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(supertonic=so.OfflineTtsSupertonicModelConfig(M+'duration_predictor.onnx',M+'text_encoder.onnx',M+'vector_estimator.onnx',M+'vocoder.onnx',M+'tts.json',M+'unicode_indexer.bin',M+'voice.bin'),num_threads=4))
    return so.OfflineTts(c)
L=["Você tem um negócio, mas sente que sua marca ainda não transmite profissionalismo?",
"Uma apresentação visual fraca pode fazer seu negócio passar despercebido.",
"A Nexo Design chegou para transformar suas ideias em uma presença digital mais profissional, com criatividade, identidade e qualidade visual.",
"Criamos soluções visuais para barbearias, lojas, lanchonetes e empresas que querem destacar sua marca.",
"Não deixe sua marca passar despercebida. Conheça a Nexo Design, acesse nosso site pelo link na bio e solicite seu orçamento!"]
def gen(t,text,sid,speed=1.0,steps=16):
    g=so.GenerationConfig(); g.sid=sid; g.speed=speed; g.num_steps=steps; g.extra={'lang':'pt'}
    a=t.generate(text,g); return np.array(a.samples,dtype=np.float32),a.sample_rate
def save(p,x,sr):
    w=wave.open(p,'wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes());w.close()
def f0(x,sr):
    r=[];n=int(.04*sr)
    for i in range(0,len(x)-n,n):
        s=x[i:i+n]
        if np.sqrt((s**2).mean())<.03: continue
        s=s-s.mean();ac=np.correlate(s,s,'full')[n-1:]
        lo,hi=int(sr/400),int(sr/65);k=lo+ac[lo:hi].argmax()
        if ac[k]>.5*ac[0]: r.append(sr/k)
    return np.median(r),np.std(np.log2(r))*12
if __name__=='__main__':
    t=make();print('speakers',t.num_speakers,t.sample_rate)
    for sid in range(t.num_speakers):
        d=[];parts=[]
        for l in L:
            x,sr=gen(t,l,sid);d.append(round(len(x)/sr,2));parts.append(x)
        a=np.concatenate(parts);save(f'v{sid}.wav',a,sr);print(sid,d,'f0 %.0f var %.1f st'%f0(a,sr),'peak %.2f'%abs(a).max(),flush=True)
