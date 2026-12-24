/* "Antes e depois": um celular em cena o tempo todo; o perfil fictício se transforma no lugar. */
const DUR=33.5;
/* --- marca fictícia --- */
const SC=(c,s,w=5)=>`<svg width="${s}" height="${s}" viewBox="0 0 100 104" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"><path class="d" pathLength="1" stroke-dasharray="1" d="M20 10 70 80"/><path class="d" pathLength="1" stroke-dasharray="1" d="M80 10 30 80"/><circle class="d" pathLength="1" stroke-dasharray="1" cx="24" cy="88" r="11"/><circle class="d" pathLength="1" stroke-dasharray="1" cx="76" cy="88" r="11"/></svg>`;
const po=(bgc,inner)=>`<div class="post" style="background:${bgc}">${inner}<div class="a" style="left:0;right:0;bottom:56px;text-align:center;font:500 28px Grotesk;letter-spacing:9px;opacity:.75">BARBEARIA CONCEITO</div></div>`;
const tx=(t,y,s,c='#fff')=>`<div class="a" style="left:0;right:0;top:${y}px;text-align:center;font:400 ${s}px/1 Anton;color:${c}">${t}</div>`;
const stripe='repeating-linear-gradient(135deg,#7028FF 0 90px,#fff 90px 180px,#0b0b0c 180px 270px)';
const PO=[art.barber(),
 po('#7028FF',tx('CORTE<br>+ BARBA',230,300)),
 po('#f4f1ff',`<div class="a" style="left:270px;top:200px">${SC('#7028FF',540,6)}</div>`).replace('opacity:.75','color:#090909'),
 po('#0b0b0c',tx('FADE',210,480,'#fff')+tx('NA RÉGUA',720,150,'#A78BFA')),
 po('linear-gradient(150deg,#8a4dff,#4a12c4)',`<div class="a" style="left:355px;top:110px;width:370px;height:760px;transform:rotate(-12deg)">${clipper('#fff')}</div>`),
 po('#0b0b0c',tx('AGENDA',200,300)+tx('ABERTA',530,300,'#7028FF')),
 `<div class="post" style="background:${stripe}"><div class="a" style="left:250px;top:250px;width:580px;height:580px;border-radius:50%;background:#0b0b0c;display:grid;place-items:center">${SC('#fff',330,6)}</div></div>`,
 po('#f4f1ff',tx('ESTILO',170,300,'#090909')+tx('É DETALHE',540,220,'#7028FF')).replace('opacity:.75','color:#090909'),
 po('#7028FF',tx('BARBA',190,370)+tx('BEM FEITA',640,190,'#0b0b0c'))];
const OR=[0,1,2,4,3,7,5,6,8,1,0,4,8,2,3,5,7,1],BO=[0,3,1,4,2,3,1,0,4,3,2,1,4,0,3,2,1,0];
const tile=(p,i)=>`<div class="tl" style="position:absolute;left:${(i%3)*131}px;top:${(i/3|0)*131}px;width:130px;height:130px;overflow:hidden"><div style="transform:scale(${130/1080});transform-origin:0 0">${p}</div></div>`;
const hi=[['Cortes','M6 5 18 19M18 5 6 19'],['Agenda','M4 7h16v13H4zM4 11h16M9 4v4M15 4v4'],['Barba','M5 8c0 9 3 13 7 13s7-4 7-13M9 13q3-3 6 0'],['Local','M12 21s-7-6-7-11a7 7 0 0 1 14 0c0 5-7 11-7 11zM12 12a2 2 0 1 0 0-4 2 2 0 0 0 0 4z']];
/* perfil: camada ruim (.b) e camada boa (.p), nas mesmas posições */
const prof=()=>`<div class="scr2" style="position:absolute;inset:0;background:#000;color:#fff"><div class="mv" style="position:absolute;inset:0">
<div class="b nm" style="position:absolute;left:18px;top:68px;font:600 19px Inter">meu_negocio_oficial_01</div><div class="p nm" style="position:absolute;left:18px;top:68px;font:700 21px Grotesk">barbeariaconceito</div>
<div class="b av1" style="position:absolute;left:18px;top:108px;width:96px;height:96px;border-radius:50%;background:#7b7b7b;display:grid;place-items:center;font:700 15px Comic;color:#ddd">sem foto</div>
<div class="p av2" style="position:absolute;left:14px;top:104px;width:104px;height:104px;border-radius:50%;background:linear-gradient(45deg,#7028FF,#A78BFA);padding:4px"><div style="width:96px;height:96px;border-radius:50%;background:#0b0b0c;border:3px solid #000;display:grid;place-items:center">${SC('#fff',54,7)}</div></div>
<div class="b bio" style="position:absolute;left:134px;top:116px;font:400 16px/1.55 Inter;color:#bdbdbd">sem bio<br>sem link<br>sem contato</div>
<div class="p bio" style="position:absolute;left:134px;top:112px;font:400 14.5px/1.5 Inter;color:#ddd"><b style="font:700 16px Grotesk;color:#fff">Barbearia Conceito</b><br>Corte, barba e estilo<br><span style="color:#A78BFA;font-weight:600">Agende pelo link</span></div>
<div class="b btn" style="position:absolute;left:18px;top:222px;width:356px;height:42px;border-radius:10px;background:#262626;display:grid;place-items:center;font:600 15px Inter;color:#888">Editar perfil</div>
<div class="p btn" style="position:absolute;left:18px;top:222px;width:356px;height:42px;display:grid;grid-template-columns:1fr 1fr;gap:10px;font:600 15px Inter"><div style="border-radius:10px;background:#7028FF;display:grid;place-items:center">Agendar</div><div style="border-radius:10px;background:#262626;display:grid;place-items:center">Mensagem</div></div>
${[0,1,2,3].map(i=>`<div class="b hl" style="position:absolute;left:${22+i*92}px;top:282px;width:68px;height:68px;border-radius:50%;border:2px dashed #555"></div>`).join('')}
${hi.map((x,i)=>`<div class="p hl" style="position:absolute;left:${22+i*92}px;top:282px;width:68px;text-align:center;font:500 13px Inter"><div style="width:68px;height:68px;border-radius:50%;padding:3px;background:linear-gradient(45deg,#7028FF,#A78BFA);margin-bottom:6px"><div style="width:62px;height:62px;border-radius:50%;background:#0b0b0c;border:3px solid #000;display:grid;place-items:center"><svg width="30" height="30" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="${x[1]}"/></svg></div></div>${x[0]}</div>`).join('')}
<div style="position:absolute;left:0;top:388px">${BO.map((k,i)=>tile(bad[k],i).replace('class="tl"','class="b tl"')).join('')}${OR.map((k,i)=>tile(PO[k],i).replace('class="tl"','class="p tl"')).join('')}</div>
</div><div class="status" style="position:absolute;left:0;right:0;top:0;background:#000"><span>9:41</span><span class="icons"><span class="bat"></span></span></div></div>`;
const body=inner=>`<div class="phone" style="left:0;top:0;zoom:2">${shell(inner)}</div>`;
/* --- cena --- */
const S=h('<div class="sc" style="perspective:2600px"></div>');v.insertBefore(S,fr.canvas);
const A=h(`<div class="a" style="left:0;top:0;width:840px;height:1740px;transform-origin:0 0">${body(prof()+'<div class="cmp" style="position:absolute;inset:0">'+prof()+'</div>')}</div>`,S);
const [pm,pc]=Q(A,'.scr2'),cmp=A.querySelector('.cmp');Q(pc,'.p').forEach(e=>e.remove());
// cópias para o glitch
const GL=[0,1,2].map(i=>{const e=h(`<div class="a" style="left:0;top:0;width:840px;height:1740px;transform-origin:0 0;filter:${['hue-rotate(200deg) saturate(2)','hue-rotate(60deg) saturate(2)','brightness(1.7)'][i]}">${body(prof())}</div>`,S);Q(e,'.p').forEach(x=>x.remove());return e});
// linha do comparador
const ln=h('<div class="a" style="left:0;top:0;width:10px;height:1700px;transform-origin:0 0;background:#fff;border-radius:5px;box-shadow:0 0 50px 14px #7028FF"><div class="a" style="left:-41px;top:700px;width:92px;height:92px;border-radius:50%;background:#fff;display:grid;place-items:center"><svg width="54" height="54" viewBox="0 0 24 24" fill="none" stroke="#7028FF" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M8 6 2 12l6 6M16 6l6 6-6 6"/></svg></div></div>',S);
// marcações do "antes"
const MK=[['SEM LOGO',160,340,150],['SEM PADRÃO',420,1190,390],['SEM LINK',390,310,175]].map((m,i)=>{const e=h(`<div class="a" style="left:0;top:0"><svg class="a" style="left:-260px;top:-260px;overflow:visible" width="520" height="520" viewBox="-260 -260 520 520"><ellipse class="d" pathLength="1" stroke-dasharray="1" rx="${[165,370,215][i]}" ry="${[165,235,125][i]}" fill="none" stroke="#7028FF" stroke-width="16" stroke-linecap="round" transform="rotate(-8)"/></svg><div class="lb a" style="white-space:nowrap;font:400 104px/1.15 Anton;color:#fff;background:#7028FF;padding:4px 30px 8px;border-radius:14px;box-shadow:0 20px 50px rgba(0,0,0,.6)">${m[0]}</div></div>`,S);return e});
// stories
const st=(bgc,a,b,c,btn)=>`<div class="story" style="background:${bgc}"><div class="a" style="inset:0;background:repeating-linear-gradient(135deg,rgba(255,255,255,.045) 0 30px,transparent 30px 60px)"></div><div class="a" style="left:0;right:0;top:230px;display:grid;place-items:center">${SC('#fff',190,6)}</div>${tx(a,520,250)}${tx(b,790,250,c)}<div class="a" style="left:120px;right:120px;top:1130px;text-align:center;font:600 54px/1.35 Inter">${btn[0]}</div><div class="a" style="left:50%;transform:translateX(-50%);top:1480px;white-space:nowrap;padding:36px 90px;border-radius:80px;background:#fff;color:#5a14e6;font:800 50px Inter">${btn[1]}</div></div>`;
const SY=[st('#0b0b0c','NOVO','HORÁRIO','#7028FF',['Agora também<br>à noite','VER HORÁRIOS']),st('linear-gradient(170deg,#7028FF,#3a0d99)','AGENDA','ABERTA','#fff',['Escolha o dia<br>e garanta sua cadeira','RESERVAR']),st('linear-gradient(170deg,#1c1238,#0b0b0c)','CORTE','+ BARBA','#A78BFA',['O combo completo<br>em uma visita','QUERO O COMBO'])];
const SP=[0,2,1].map(k=>{const e=h(`<div class="a" style="left:120px;top:640px;width:840px;height:1740px;transform-origin:420px 870px"><div class="phone" style="left:0;top:0;zoom:2">${phoneStory(SY[k])}</div></div>`,S);e.k=k;return e});
// identidade
const LGH=(c,s)=>`<div style="display:flex;align-items:center;gap:${16*s}px">${SC(c,78*s,7)}<div style="color:${c}"><div style="font:700 ${40*s}px/1 Grotesk;letter-spacing:${2*s}px">BARBEARIA</div><div style="font:500 ${21*s}px Grotesk;letter-spacing:${10*s}px;color:#7028FF">CONCEITO</div></div></div>`;
const ID=[
[`<div class="paper" style="left:70px;top:640px;width:520px;height:720px;background:#f7f5fb;padding:52px">${LGH('#090909',1)}${[88,94,76,90,58].map(w=>`<div style="margin-top:26px;height:10px;width:${w}%;background:#dcd8e6"></div>`).join('')}<div class="a" style="left:0;right:0;bottom:0;height:70px;background:${stripe}"></div></div>`,-6,-900,-300],
[`<div class="paper" style="left:560px;top:620px;width:440px;height:440px;border-radius:50%;background:#0b0b0c;border:14px solid #7028FF;display:grid;place-items:center">${SC('#fff',240,6)}</div>`,0,900,-400],
[`<div class="paper" style="left:440px;top:960px;width:570px;height:320px;border-radius:18px;background:#7028FF;display:grid;place-items:center">${LGH('#fff',1.25).replace(/color:#7028FF/g,'color:#fff')}</div>`,7,900,200],
[`<div class="paper" style="left:110px;top:1130px;width:540px;height:300px;border-radius:18px;background:#0b0b0c;border:1px solid #444;padding:44px"><div style="font:700 40px Grotesk">Seu barbeiro</div><div style="font:600 25px Inter;color:#A78BFA;margin-top:8px">Barbearia Conceito</div><div class="a" style="right:36px;bottom:30px">${SC('#fff',96,6)}</div></div>`,-5,-900,500],
[`<div class="a" style="left:720px;top:1310px;display:flex;gap:16px">${['#0b0b0c','#7028FF','#fff'].map(c=>`<div style="width:88px;height:140px;border-radius:20px;background:${c};border:2px solid #3b2a70"></div>`).join('')}</div>`,0,700,600]].map(a=>[h(a[0],S),...a.slice(1)]);
// site
const siteB=`<div style="width:1600px;height:1000px;position:relative;background:#0b0b0c;font-family:Grotesk;overflow:hidden"><div class="a" style="right:-150px;top:-100px;width:1000px;height:1000px;border-radius:50%;background:radial-gradient(closest-side,rgba(112,40,255,.75),transparent)"></div><div class="a" style="left:70px;top:44px">${LGH('#fff',.95).replace(/color:#7028FF/g,'color:#A78BFA')}</div><div class="a" style="right:70px;top:56px;display:flex;gap:50px;font:500 27px Inter;color:#ccc;align-items:center"><span>Serviços</span><span>Equipe</span><span style="padding:16px 34px;border-radius:40px;background:#fff;color:#090909;font-weight:600">Agendar</span></div><div class="a" style="left:66px;top:270px;font:400 220px/1.02 Anton">CORTE CERTO.<br><span style="color:#A78BFA">ESTILO SEU.</span></div><div class="a" style="left:70px;top:780px;padding:30px 60px;border-radius:60px;background:#7028FF;font:600 36px Inter">Agendar horário</div><div class="a" style="right:150px;top:210px;width:330px;height:640px;transform:rotate(14deg)">${clipper('#A78BFA')}</div></div>
<div style="width:1600px;height:900px;background:#f4f1ff;color:#090909;position:relative"><div class="a" style="left:70px;top:70px;font:700 80px Grotesk">Serviços</div>${['Corte','Barba','Combo'].map((n,i)=>`<div class="a" style="left:${70+i*495}px;top:210px;width:465px;height:520px;border-radius:34px;background:${['#0b0b0c','#7028FF','#fff'][i]};color:${i==2?'#090909':'#fff'};padding:44px"><div>${SC(i==2?'#7028FF':'#fff',150,6)}</div><div style="margin-top:150px;font:400 110px/1 Anton">${n.toUpperCase()}</div></div>`).join('')}</div>`;
const siteM=`<div style="width:392px;height:842px;background:radial-gradient(circle at 90% 60%,#5a14e6,#0b0b0c 60%);position:relative"><div class="a" style="left:24px;top:70px">${LGH('#fff',.55).replace(/color:#7028FF/g,'color:#A78BFA')}</div><div class="a" style="left:24px;top:190px;font:400 82px/1.05 Anton">CORTE<br>CERTO.<br><span style="color:#A78BFA">ESTILO<br>SEU.</span></div><div class="a" style="left:24px;top:570px;width:344px;height:66px;border-radius:40px;background:#fff;color:#5a14e6;display:grid;place-items:center;font:800 21px Inter">Agendar horário</div></div><div style="background:#f4f1ff;padding:24px;height:500px">${['CORTE','BARBA','COMBO'].map((n,i)=>`<div style="height:120px;border-radius:20px;margin-bottom:14px;background:${['#0b0b0c','#7028FF','#0b0b0c'][i]};padding:30px;font:400 48px Anton;color:#fff">${n}</div>`).join('')}</div>`;
const LP=h(`<div class="laptop" style="left:-10px;top:660px;transform-origin:550px 350px"><div class="lid"><div class="scr"><div class="pg" style="transform-origin:0 0">${siteB}</div></div></div><div class="base"></div></div>`,S);
const MB=h(`<div class="a" style="left:560px;top:700px;width:840px;height:1740px;transform-origin:0 0">${body(`<div class="pg">${siteM}</div>`)}</div>`,S);
const scr=h('<div class="a" style="left:0;right:0;top:0;height:780px;background:linear-gradient(#0d0719 68%,rgba(13,7,25,0))"></div>',S);v.insertBefore(sh,fr.canvas);
// textos
const X=(l,top,m,a,b)=>({e:big(l,top,m,S),a,b});
const TX=[X(['SEU INSTAGRAM','ESTÁ *AFASTANDO','*CLIENTES?'],200,165,.03,2.62),X(['OLHA O QUE UM','*DESIGN *PROFISSIONAL','PODE FAZER!'],200,165,5.05,7.75),X(['LOGO *MODERNO'],290,190,8.2,10.25),X(['POSTS','*ORGANIZADOS'],215,190,10.6,12.75),X(['STORIES','*PROMOCIONAIS'],215,190,13.1,15.25),X(['IDENTIDADE','VISUAL *CONSISTENTE'],215,190,15.6,17.75),X(['SITE','*PROFISSIONAL'],215,190,18.1,20.25)];
const AD=['ANTES','DEPOIS'].map((w,i)=>h(`<div class="a" style="top:290px;${i?'right':'left'}:80px;font:400 ${i?140:140}px/1.1 Anton;padding:0 34px 8px;border-radius:20px;background:${i?'#7028FF':'#2a2a30'};color:#fff">${w}</div>`,S));
const F1=X(['MESMO PERFIL.','*OUTRA *PRESENÇA.'],215,190,23.05,25.3);
const tag=h('<div class="tag" style="top:1556px;font-size:28px;background:rgba(9,9,9,.85);color:#fff">Demonstração fictícia · conceito</div>');v.append(cap,tag);cap.style.top='1440px';
// rótulo no celular "toque"
const tap=h('<div class="a" style="left:-60px;top:-60px;width:120px;height:120px;border-radius:50%;background:rgba(255,255,255,.55);border:6px solid #fff"></div>',S);
/* câmera do celular: [t, foco x, foco y (px do celular), escala, tela x, tela y, rotY, rotX, rotZ] */
const CAM=[[0,420,420,1.25,540,1080,-16,10,-5],[.7,420,600,.76,540,1235,-7,4,-1.5],[2.55,420,640,.79,540,1275,6,3,1.5],[2.9,160,340,1.75,430,1000,5,0,-3],[3.27,160,340,1.82,430,1000,3,0,-2],[3.52,420,1190,1.02,540,1040,-6,4,2],[3.92,420,1190,1.06,540,1040,-4,4,2],[4.15,390,310,1.45,540,1020,5,0,-2],[4.9,390,310,1.5,540,1020,4,0,-2],[5.25,420,870,.66,540,1360,0,0,0],[7.7,420,870,.74,540,1410,0,0,0],[8,420,870,.86,540,1230,0,0,0],[8.35,160,340,2.5,540,1000,-14,6,-4],[10.1,160,340,2.8,540,1000,12,2,3],[10.75,420,1190,1.02,540,1030,-10,8,2],[12.7,420,1230,1.08,540,1030,10,4,-2],[13.2,420,640,1.3,540,1000,0,0,0],[13.85,420,640,1.36,540,1000,0,0,0],[14.2,420,870,.5,540,1100,0,0,0]];
const CAM2=[[20.5,420,870,.62,540,1150,-30,6,-6],[21.1,420,800,.71,540,1130,-5,3,-1],[22.9,420,800,.74,540,1130,6,2,1.5],[23.4,420,870,.70,540,1190,-16,8,4],[24.6,420,1000,.86,540,1150,10,4,-3],[25.5,420,1000,1.05,540,1130,18,0,-5]];
function camAt(K,t){let i=0;while(i<K.length-2&&t>=K[i+1][0])i++;const a=K[i],b=K[i+1],p=E.io(cl((t-a[0])/(b[0]-a[0]))),l=cl((t-a[0])/(b[0]-a[0])),q=b[0]-a[0]>1.2?l:p;return a.slice(1).map((x,k)=>mix(x,b[k+1],q))}
const place=(e,c,dx=0,dy=0,z=0)=>T(e,`translate3d(${c[3]+dx}px,${c[4]+dy}px,${z}px) rotateY(${c[5]}deg) rotateX(${c[6]}deg) rotateZ(${c[7]}deg) scale(${c[2]}) translate(${-c[0]}px,${-c[1]}px)`);
// troca ruim -> bom com giro
const sw=(b,p,k)=>{const f=k<.5;b.style.visibility=f?'visible':'hidden';p.style.visibility=f?'hidden':'visible';b.style.transform=p.style.transform=k<=0||k>=1?'none':`perspective(600px) rotateY(${f?k*180:(k-1)*180}deg) scale(${1+.15*Math.sin(k*Math.PI)})`};
const pick=(r,c)=>[Q(r,'.b'+c),Q(r,'.p'+c)];
const Z={nm:pick(pm,'.nm'),av:[[pm.querySelector('.av1')],[pm.querySelector('.av2')]],bio:pick(pm,'.bio'),btn:pick(pm,'.btn'),hl:pick(pm,'.hl'),tl:pick(pm,'.tl')};
const avd=Q(pm.querySelector('.av2'),'.d');
const setd=(e,p)=>Q(e,'.d').forEach(d=>d.style.strokeDashoffset=1-p);[...SP,LP,MB,...ID.map(x=>x[0])].forEach(e=>setd(e,1));Q(pm,'.tl .d').forEach(d=>d.style.strokeDashoffset=0);
const hideAll=e=>{e.style.visibility='hidden'};
function profile(t){ // estado da transformação
 const k=(a,d=.45)=>P(t,a,d,E.io);
 sw(Z.av[0][0],Z.av[1][0],k(8.45,.5));avd.forEach((d,i)=>d.style.strokeDashoffset=1-P(t,8.75+i*.13,.6,E.io));
 sw(Z.nm[0][0],Z.nm[1][0],k(9.3));sw(Z.bio[0][0],Z.bio[1][0],k(9.5));sw(Z.btn[0][0],Z.btn[1][0],k(10.3));
 Z.tl[0].forEach((b,i)=>sw(b,Z.tl[1][i],k(10.95+(i%9)*.12,.42)));Z.hl[0].forEach((b,i)=>sw(b,Z.hl[1][i],k(13.05+i*.1,.4)))}
function scene(t){vis(S,t<25.52);const on=t<25.52;const hid=[A,cmp,ln,tap,scr,...GL,...MK,...SP,...ID.map(x=>x[0]),LP,MB,...AD];
 [...TX,F1].forEach(x=>on?kin(x.e,t,x.a,x.b):hideAll(x.e));
 if(!on){hid.forEach(hideAll);Q(S,'.b,.p').forEach(hideAll);return}
 const phoneOn=t<14.35||t>=20.45;const c=camAt(t<20?CAM:CAM2,t);
 let sx=0,sy=0;const g=t>=5&&t<8?cl((t-5)/3):0;const gb=g>0?(Math.sin(t*37)>0.35-g*1.1?1:0):0;
 if(g){sx=gb*Math.sin(t*310)*(10+g*40);sy=gb*Math.cos(t*270)*(6+g*22)}
 if(t>=8&&t<8.6){const q=(1-(t-8)/.6)*26;sx=Math.sin(t*95)*q;sy=Math.cos(t*81)*q}
 if(t<.35){const q=(1-t/.35)*22;sx=Math.sin(t*120)*q}
 vis(A,phoneOn);
 if(phoneOn){A.style.opacity=t<20?1-P(t,14.12,.22):1;place(A,c,sx,sy);profile(t);
  let sc=0;if(t<8)sc=P(t,.75,1.5,E.io)*170-P(t,2.45,.45,E.io)*170;if(t>=23)sc=P(t,23.35,1.9,E.io)*325;
  pm.querySelector('.mv').style.transform=pc.querySelector('.mv').style.transform=`translateY(${-sc}px)`}
 else Q(pm,'.b,.p').forEach(hideAll);
 // comparador
 const cp=t>=20.45&&t<23.2;vis(cmp,cp);Q(pc,'.b').forEach(e=>e.style.visibility=cp?'visible':'hidden');vis(ln,cp&&t>20.7);
 if(cp){const w=t<21?1:mix(mix(1,.2,P(t,21,.75,E.io)),.8,P(t,21.85,.5,E.io))-P(t,22.45,.5,E.io)*.85;const x=cl(w,-.02,1);cmp.style.clipPath=`inset(0 ${(1-x)*100}% 0 0)`;
  const q=c.slice();T(ln,`translate3d(${c[3]}px,${c[4]}px,0) rotateY(${c[5]}deg) rotateX(${c[6]}deg) rotateZ(${c[7]}deg) scale(${c[2]}) translate(${-c[0]+28+784*x-5}px,${-c[1]+20}px)`,x>.0&&x<.999?1:0);
  AD[0].style.visibility='visible';AD[1].style.visibility='visible';const o=1-P(t,22.85,.2);T(AD[0],`translateY(${(1-P(t,20.6,.4,E.b))*-300}px) scale(${.8+.25*cl(x)})`,(.35+.65*cl(x*1.6))*o);T(AD[1],`translateY(${(1-P(t,20.95,.4,E.b))*-300}px) scale(${.8+.25*cl(1-x)})`,(.35+.65*cl((1-x)*1.6))*o)}
 else AD.forEach(hideAll);
 // glitch
 GL.forEach((e,i)=>{const s=Math.floor(t*15)+i*7,r=n=>{const q=Math.sin((s*12.9898+n*78.233))*43758.5453;return q-Math.floor(q)};const on=(g>0&&r(1)<.35+g*.65)||(t<.22);if(!vis(e,on)){Q(e,'.b').forEach(hideAll);return}Q(e,'.b').forEach(x=>x.style.visibility='visible');const y=r(2)*85,hh=4+r(3)*16;e.style.clipPath=`inset(${y}% -10% ${Math.max(0,100-y-hh)}% -10%)`;place(e,c,sx+(r(4)-.5)*(120+g*340),sy,2)});
 // marcações
 const mt=[[2.88,3.36],[3.52,4.0],[4.13,4.95]];MK.forEach((e,i)=>{const[a,b]=mt[i];if(!vis(e,t>=a&&t<b))return;const m=[[160,340],[420,1190],[390,310]][i],sx2=c[3]+(m[0]-c[0])*c[2],sy2=c[4]+(m[1]-c[1])*c[2];T(e,`translate(${sx2}px,${sy2}px)`);const dd=e.querySelector('.d');dd.style.strokeDashoffset=1-P(t,a,.28,E.io);e.querySelector('svg').style.transform=`scale(${[1.55,1.18,1.45][i]})`;const l=e.querySelector('.lb'),p=P(t,a+.06,.25,E.b);l.style.left=[-160,-250,-200][i]+'px';l.style.top=[-520,-480,-420][i]+'px';l.style.transform=`rotate(${[-5,3,-3][i]}deg) scale(${p})`});
 vis(scr,t>=8.15&&t<14.4||t>=23);scr.style.opacity=t>=23?P(t,23,.3)*.96:P(t,8.15,.3)*(1-P(t,14.1,.25))*.96;
 // toque + stories
 if(vis(tap,t>=13.62&&t<14.1)){const p=P(t,13.62,.45);T(tap,`translate(410px,1027px) scale(${mix(1.5,.5,p)})`,1-P(t,13.85,.2))}
 SP.forEach((e,i)=>{if(!vis(e,t>=13.95&&t<15.85))return;const mid=i==2,p=P(t,mid?13.95:14.2,.55,E.b),o=P(t,15.42,.3,E.i),d=i==0?-1:1;T(e,mid?`translate3d(0,${-385+(1-p)*200-o*1900}px,0) rotateY(${(t-14.8)*9}deg) scale(${mix(.2,.54,p)})`:`translate3d(${d*p*330}px,${-370-o*1900}px,-220px) rotateY(${d*-22}deg) rotateZ(${d*7*p}deg) scale(${.52*cl(p*1.4)})`,cl(p*2));const bar=e.querySelector('.screen > .abs:last-child > div');if(bar)bar.style.width=cl((t-14)/1.5)*100+'%'});
 ID.forEach(([e,r,x,y],i)=>{if(!vis(e,t>=15.5&&t<18.4))return;const p=P(t,15.55+i*.13,.65,E.b),o=P(t,17.78,.35,E.i);T(e,`translate3d(${x*(1-p)+x*o*1.3}px,${y*(1-p)+Math.sin(t*1.8+i)*7}px,${i*30+(t-15.5)*25}px) rotate(${r+(1-p)*r*5}deg)`);if(i==1)e.style.transform+=` rotate(${(t-15.5)*14}deg)`});
 if(vis(LP,t>=18)){const p=P(t,18.02,.7,E.b),s=P(t,18.95,1.2,E.io),z=P(t,20.15,.35,E.i);T(LP,`translate3d(0,${(1-p)*900}px,${z*1000}px) rotateX(${(1-p)*-50+3}deg) rotateY(${mix(10,-8,(t-18)/2.5)}deg) scale(.9)`,1-z);LP.querySelector('.pg').style.transform=`scale(.66) translateY(${-s*880}px)`}
 if(vis(MB,t>=18.3)){const p=P(t,18.35,.6,E.b),s=P(t,19.1,1,E.io),z=P(t,20.15,.35,E.i);T(MB,`translate3d(${90+(1-p)*700}px,${40+z*0}px,${120+z*1000}px) rotateY(-14deg) rotate(4deg) scale(.42)`,1-z);MB.querySelector('.pg').style.transform=`translateY(${-s*430}px)`}}
/* --- encerramento (reaproveita a cena do logotipo) --- */
const e1=big(['SUA MARCA','MERECE','*DESTAQUE!'],745,185,c5),e2=big(['VAMOS TRANSFORMAR','SEU *INSTAGRAM?'],735,140,c5),k0=kin;
l2.innerHTML=wa.replace(/74/g,'92')+'<div style="font:700 66px/1.1 Grotesk;letter-spacing:-1.5px"><div style="font:800 40px Inter;letter-spacing:0">WhatsApp:</div>(27) 99794-4659</div>';l2.style.top='1205px';l1.style.top='1050px';l2.style.height='200px';
kin=(e,t,a,o,s)=>{if(e===t5||e===t6){hideAll(e);return}k0(e,t,a,o,s)};
function end(o){const t=o+8.5;scene5(t);if(o<25.5){[e1,e2].forEach(hideAll);return}
 k0(e1,o,26.0,27.85);k0(e2,o,28.15);
 if(vis(l1,o>=30.2)){const p=P(o,30.22,.5,E.b);T(l1,`translateX(${(1-p)*-1000}px)`,1)}
 if(vis(l2,o>=30.9)){const p=P(o,30.92,.5,E.b),pl=o>31.6?1+Math.max(0,Math.sin((o-31.6)*Math.PI*2))*.022:1;T(l2,`translateX(${(1-p)*1000}px) scale(${pl})`,1)}
 if(o>32.5)T(lo,`scale(${1+.1*Math.exp(-(o-32.5)*5)})`)}
/* --- fundo e frente --- */
function back3(t){const g=bg;g.globalCompositeOperation='source-over';g.fillStyle='#090909';g.fillRect(0,0,1080,1920);g.globalCompositeOperation='lighter';
 if(t<5){glow(g,540,1050,900,'70,60,110',.38);parts(g,t,.3)}
 else if(t<8){const s=(t-5)/3;glow(g,540,1150,700+s*600,'112,40,255',.25+s*.6);rays(g,t*2,1150,s*.6);for(const b of BU){const l=((b.d*3+t*1.5)%1),d=(1-l)*1300;g.fillStyle=`rgba(${b.c},${s*l})`;g.beginPath();g.arc(540+Math.cos(b.a+l)*d,1150+Math.sin(b.a+l)*d,b.r,0,7);g.fill()}}
 else if(t<25.5){const b=Math.exp(-(t-8)*1.5),pu=Math.exp(-((t-8)%1)*4)*.14;rays(g,t,1000,.32+b);glow(g,540,1000,1150,'112,40,255',.5+pu+b*.5);glow(g,mix(100,980,(Math.sin(t*.7)+1)/2),400,700,'138,77,255',.22);parts(g,t,1);burst(g,t,8,1150,1)}
 else{const b=Math.exp(-(t-25.5)*1.4);rays(g,t,390,.4+b*.6);glow(g,540,390,850,'112,40,255',.62+.08*Math.sin(t*3)+b*.3);glow(g,540,1500,900,'90,20,230',.22);parts(g,t,1.35);burst(g,t,25.5,390,.9);burst(g,t,32.5,390,.7)}}
function front3(t){const g=fr;g.globalCompositeOperation='source-over';g.clearRect(0,0,1080,1920);
 if(t>=5&&t<8){const s=(t-5)/3,f=Math.floor(t*15),r=n=>{const q=Math.sin(f*12.9898+n*78.233)*43758.5453;return q-Math.floor(q)};for(let i=0;i<4+s*12;i++){if(r(i+50)>.3+s*.5)continue;const y=620+r(i)*1300;g.fillStyle=['rgba(112,40,255,.85)','rgba(167,139,250,.7)','rgba(255,255,255,.8)'][i%3];g.fillRect(r(i+9)*900-60,y,80+r(i+3)*520,4+r(i+5)*22)}g.fillStyle='rgba(9,9,9,.16)';for(let y=0;y<1920;y+=8)g.fillRect(0,y,1080,3)}
 g.globalCompositeOperation='lighter';for(let i=0;i<9;i++){const p=PT[i],y=((p.y-t*p.v*2.5)%2100+2100)%2100-90,x=(p.x+t*20*(i%2?1:-1)+2160)%1080;glowS(g,x,y,26+p.z*34,.14)}
 if(t>=8)burst(g,t,8,1150,1.25);
 for(const x of[2.8,3.6,4.35,10.5,13,15.5,18,20.45,23.1]){const u=(t-x+.12)/.42;if(u>0&&u<1){const X=mix(-500,1580,u),G=g.createLinearGradient(X-380,0,X+380,160);G.addColorStop(0,'rgba(112,40,255,0)');G.addColorStop(.5,`rgba(170,130,255,${.7*Math.sin(u*3.14)})`);G.addColorStop(1,'rgba(112,40,255,0)');g.fillStyle=G;g.fillRect(0,0,1080,1920)}}
 for(const [x,a,k] of[[0,.55,6],[5,.6,5],[8,1,3.2],[20.45,.35,5],[25.5,1,3.4],[32.5,.25,5]])if(t>=x){const f=a*Math.exp(-(t-x)*k*1.6);if(f>.01){g.fillStyle=`rgba(${Math.round(mix(110,255,f*f))},${Math.round(mix(40,245,f*f))},255,${f})`;g.fillRect(0,0,1080,1920)}}
 g.globalCompositeOperation='source-over';if(t>7.75&&t<8){g.fillStyle=`rgba(235,225,255,${E.i((t-7.75)/.25)})`;g.fillRect(0,0,1080,1920)}
 const f=Math.round(t*30);g.fillStyle=g.createPattern(noise,'repeat');g.save();g.translate((f*97)%256-256,(f*57)%256-256);g.fillRect(0,0,1400,2300);g.restore();
 const V=g.createRadialGradient(540,960,700,540,960,1200);V.addColorStop(0,'rgba(0,0,0,0)');V.addColorStop(1,'rgba(0,0,0,.45)');g.fillStyle=V;g.fillRect(0,0,1080,1920)}
window.seek=t=>{scene1(99);scene2(99);scene3(99);scene4(99);end(t);scene(t);back3(t);front3(t);sh.style.opacity=t>=25.5?0:.9;vis(tag,t<25.5);cap.style.top=t<25.5?'1440px':'1490px';caps(t)};
