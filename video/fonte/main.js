/* Linha do tempo determinística: seek(t) desenha o instante t (segundos). */
const cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)),mix=(a,b,p)=>a+(b-a)*p;
const E={o:p=>1-Math.pow(1-p,4),x:p=>p>=1?1:1-Math.pow(2,-10*p),io:p=>p<.5?8*p**4:1-Math.pow(-2*p+2,4)/2,i:p=>p**3,l:p=>p,
 b:p=>{const c=1.7;return 1+(c+1)*Math.pow(p-1,3)+c*Math.pow(p-1,2)}};
const P=(t,a,d,e=E.o)=>e(cl((t-a)/d));
const v=document.getElementById('v');
function rnd(s){return()=>{s=(s*16807)%2147483647;return(s-1)/2147483646}}
const h=(html,p=v)=>{const d=document.createElement('div');d.innerHTML=html.trim();const e=d.firstChild;p.appendChild(e);return e};
const Q=(e,s)=>[...e.querySelectorAll(s)];
const T=(e,s,o)=>{e.style.transform=s;if(o!==undefined)e.style.opacity=o};
const vis=(e,on)=>{e.style.visibility=on?'visible':'hidden';return on};
/* --- fundo --- */
const cv=z=>{const c=document.createElement('canvas');c.width=1080;c.height=1920;v.appendChild(c);return c.getContext('2d')};
const bg=cv();
const big=(lines,top,max=190,p=v)=>{const e=h(`<div class="big" style="top:${top}px">${lines.map(l=>`<span class="ln" data-m="${max}">${l.split(' ').map(w=>w[0]=='*'?`<span class="w pu">${w.slice(1)}</span>`:`<span class="w">${w}</span>`).join('<span class="w"> </span>')}</span>`).join('')}</div>`,p);return e};
function fit(){for(const l of document.querySelectorAll('.ln')){l.style.display='inline-block';l.style.fontSize='100px';const w=l.getBoundingClientRect().width||l.offsetWidth;const o=l.offsetWidth;l.style.fontSize=Math.min(+l.dataset.m,100*930/o)+'px';l.style.display='block'}}
/* palavras sobem de dentro da linha */
function kin(e,t,a,out=99,st=.07){if(!vis(e,t>=a-.02&&t<out+.3))return;Q(e,'.w').forEach((w,i)=>{const p=P(t,a+i*st/2,.45),q=P(t,out+i*.012,.25,E.i);w.style.transform=`translateY(${(1-p)*115-q*120}%) rotate(${(1-p)*7}deg)`})}
const LOGO='M18 46V18h6l16 18V18h6v28h-6L24 28v18z';
const mark=(s,id='')=>`<svg ${id} width="${s}" height="${s}" viewBox="0 0 64 64" style="display:block;overflow:visible"><rect width="64" height="64" rx="16" fill="#7028FF"/><path d="${LOGO}" fill="#fff"/></svg>`;
const wm=(s)=>`<span class="wm" style="font-size:${s}px">NEXO <span style="color:#A78BFA">DESIGN</span></span>`;
const clean=s=>s.replace(/<div class="likes">.*?<\/div>/,'').replace(/<div class="cap" style="color:#8e8e8e">.*?<\/div>/,'').replace('Patrocinado · Projeto conceitual','Projeto conceitual');
const feed=(a,o)=>clean(phoneFeed(a,o));
const shell=(inner)=>`<div class="island"></div><div class="glare"></div><div class="screen">${inner}</div><div class="btn1"></div><div class="btn2"></div>`;
const card=(html,s,st='')=>`<div class="card" style="width:${s}px;height:${s}px;${st}"><div style="transform:scale(${s/1080});transform-origin:0 0;width:1080px;height:1080px">${html}</div></div>`;
/* ===== artes "antes" (propositalmente ruins) ===== */
const bad=[
`<div class="post" style="background:#ffe600"><div class="a" style="inset:30px;border:22px dashed #e60000"></div><div class="a" style="left:80px;top:120px;font:700 150px/1 Comic;color:#e60000;transform:rotate(-6deg);text-shadow:8px 8px 0 #00a2ff">PROMOÇÃO<br>!!!!!</div><div class="a" style="left:120px;top:520px;font:400 90px/1.1 Lobster;color:#0a7a00">só hoje venha<br>conferir gente</div><div class="a" style="left:560px;top:640px;width:380px;height:300px;background:#00c2ff;border-radius:50%"></div><div class="a" style="left:90px;top:900px;font:700 46px Comic;color:#1b00ff">chama no zap ou liga ou vem aqui</div></div>`,
`<div class="post" style="background:linear-gradient(120deg,#ff3cac,#ffb347,#6dff5c,#33c1ff)"><div class="a" style="left:60px;top:90px;font:400 150px/1.1 Pacifico;color:#fff;-webkit-text-stroke:5px #b300ff">Bom dia<br>clientes</div><div class="a" style="left:200px;top:560px;width:680px;height:330px;background:#b9b9b9;border:14px ridge #ffd900"></div><div class="a" style="left:300px;top:640px;font:700 70px/1 Comic;color:#555">foto<br>embaçada</div><div class="a" style="left:60px;top:940px;font:700 54px Comic;color:#ff0000">boa semana a todos!!</div></div>`,
`<div class="post" style="background:#8a5a2b"><div class="a" style="left:0;top:0;width:1080px;height:260px;background:#00903b"></div><div class="a" style="left:40px;top:60px;font:400 130px/1 Lobster;color:#ffef00">Temos vagas p/ hoje</div><div class="a" style="left:60px;top:330px;font:700 62px/1.35 Comic;color:#fff">corte, barba, sobrancelha,<br>luzes, pezinho, hidratação,<br>progressiva, e muito mais<br>aceitamos cartão pix<br>dinheiro consulte valores</div><div class="a" style="right:40px;bottom:50px;width:300px;height:300px;background:#ff5a00;transform:rotate(20deg)"></div></div>`,
`<div class="post" style="background:#d6d6d6"><div class="a" style="left:120px;top:160px;width:840px;height:560px;background:#9a9a9a"></div><div class="a" style="left:330px;top:380px;font:700 90px Comic;color:#c9c9c9">SEM LOGO</div><div class="a" style="left:120px;top:800px;font:700 70px/1.1 Comic;color:#7a7a7a">texto pequeno que<br>ninguém consegue ler</div></div>`,
`<div class="post" style="background:#001eff"><div class="a" style="left:60px;top:200px;font:700 200px/1 Comic;color:#ff0000">OFERTA</div><div class="a" style="left:60px;top:470px;font:400 130px/1.1 Pacifico;color:#00ff4c">imperdível</div><div class="a" style="left:60px;top:800px;font:700 80px Comic;color:#ffef00">>>> CLIQUE &lt;&lt;&lt;</div></div>`];
const badProfile=`<div style="background:#000;height:100%;color:#fff"><div class="status"><span>9:41</span><span class="icons"><span class="bat"></span></span></div>
<div style="padding:18px 18px 8px;font:600 19px Inter">meu_negocio_oficial_01</div><div style="display:flex;align-items:center;gap:22px;padding:8px 18px"><div style="width:84px;height:84px;border-radius:50%;background:#777;display:grid;place-items:center;font:700 13px Comic;color:#ddd">sem foto</div><div style="font:400 15px/1.5 Inter;color:#cfcfcf">sem bio<br>sem link<br>sem contato</div></div>
<div style="margin:12px 18px;height:40px;border-radius:10px;background:#262626;display:grid;place-items:center;font:600 15px Inter;color:#888">Editar perfil</div>
<div class="grid" style="display:grid;grid-template-columns:repeat(3,1fr);gap:3px;margin-top:14px">${[0,3,1,4,2,3,1,0,4,3,2,1,4,0,3,2,1,0].map(i=>`<div style="height:128px;overflow:hidden"><div style="transform:scale(${129/1080});transform-origin:0 0">${bad[i]}</div></div>`).join('')}</div></div>`;
const badSite=`<div style="width:1056px;height:1300px;background:#c0ffc0;color:#0000cc;font:400 24px 'Times New Roman',serif;position:relative"><div style="background:#ff00c8;color:#ff0;font:700 58px Comic;padding:16px;text-align:center">** BEM-VINDO AO NOSSO SITE **</div><div style="display:flex"><div style="width:260px;background:#ffd000;padding:20px;line-height:2;text-decoration:underline">home<br>pagina 2<br>fotos novas<br>fotos antigas<br>contato (velho)<br>contato (novo)<br>clique aqui</div><div style="padding:22px;width:560px"><div style="font:700 46px Comic;color:#d00">SITE EM CONSTRUÇÃO</div><p style="margin-top:14px;line-height:1.3">Texto muito grande sem espaço nem título explicando tudo ao mesmo tempo e o visitante não sabe onde clicar nem o que a empresa faz ou vende ou onde fica.</p><div style="display:flex;gap:14px;margin-top:20px"><div style="width:240px;height:170px;background:#999;border:6px ridge #f00;display:grid;place-items:center;color:#fff">imagem não carregou</div><div style="width:240px;height:220px;background:#36f;border:3px solid #000"></div></div></div><div style="width:200px;background:#f33;color:#fff;font:700 34px Comic;padding:20px">ANÚN-<br>CIO<br>ANÚN-<br>CIO</div></div></div>`;
/* ===== CENA 1 ===== */
const s1=h('<div class="sc"><div class="cam"></div></div>'),c1=s1.firstChild;
const ic=(c,p)=>`<i style="background:${c}"><svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="${p}"/></svg></i>`;
const Ih='M12 20s-7-4.4-8.8-8.6C2 8.300 4 5.500 7 5.500c2 0 3.500 1 5 2.800 1.500-1.800 3-2.800 5-2.800 3 0 5 2.800 3.800 5.900C19 15.600 12 20 12 20z',Im='M4 5h16v11H9l-5 4z',Iu='M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 20c1-4 4-6 8-6s7 2 8 6',Ib='M6 17V11a6 6 0 0 1 12 0v6l1.500 1.500h-15zM10 21h4';
const N=[['#7028FF',Ib,'Outra loja publicou agora','Veja a novidade'],['#5a14e6',Ih,'Outra marca está em alta','No seu bairro'],['#A78BFA',Iu,'Novo perfil para seguir','Da mesma área que você'],['#7028FF',Im,'Nova mensagem no grupo','“Alguém indica uma loja?”'],['#5a14e6',Ib,'Outra empresa lançou um site','Toque para abrir'],['#7028FF',Ih,'Publicação em destaque','De outro negócio'],['#A78BFA',Im,'Nova mensagem','“Vocês têm Instagram?”'],['#5a14e6',Iu,'Sugestão de perfil','Do mesmo segmento']];
const NT=[.25,.7,1.1,1.45,1.75,2,2.2,2.4];
const ph1=h(`<div class="phone" style="left:330px;top:810px;transform-style:preserve-3d">${shell(`<div class="lock" style="position:absolute;inset:0;background:radial-gradient(circle at 50% 20%,#2b1266,#0c0716 70%)"><div class="a" style="width:100%;top:74px;text-align:center;font:500 22px Grotesk;color:#cbbcff">quarta-feira</div><div class="a" style="width:100%;top:98px;text-align:center;font:700 92px/1 Grotesk">9:41</div>${N.map(n=>`<div class="note">${ic(n[0],n[1])}<div>${n[2]}<small>${n[3]}</small></div></div>`).join('')}</div><div class="prof" style="position:absolute;inset:0">${badProfile}</div>`)}</div>`,c1);
const g1=big(['SEU NEGÓCIO','ESTÁ NA *INTERNET...'],235,200,s1),g2=big(['MAS ESTÁ','*CHAMANDO','*ATENÇÃO?'],205,140,s1);
function scene1(t){if(!vis(s1,t<6.35)){Q(s1,'.note,.big').forEach(e=>e.style.visibility='hidden');ph1.querySelector('.lock').style.visibility='hidden';ph1.querySelector('.prof').style.visibility='hidden';return}
 const intro=P(t,0,1.1,E.x),flip=P(t,2.72,.6,E.io),out=P(t,6.0,.32,E.i);
 const buzz=NT.reduce((s,n)=>s+(t>n&&t<n+.28?Math.sin((t-n)*150)*(1-(t-n)/.28):0),0);
 T(c1,`translateZ(${mix(1250,0,intro)+t*22+flip*90+out*1500}px) rotateX(${mix(24,5,intro)-flip*3}deg) rotateY(${mix(-26,-9,intro)+t*1.6-flip*2}deg)`,1-out);
 T(ph1,`translateX(${buzz*7}px) rotate(${buzz*1.1}deg) rotateY(${flip<.5?flip*180:(flip-1)*180}deg) scale(1.22)`);
 vis(ph1.querySelector('.lock'),flip<.5);const pf=ph1.querySelector('.prof');vis(pf,flip>=.5);
 ph1.querySelector('.grid').parentNode.style.transform=`translateY(${-P(t,3.4,2.6,E.io)*300}px)`;
 Q(ph1,'.note').forEach((n,i)=>{const p=P(t,NT[i],.42,E.b);const older=NT.filter((x,j)=>j>i).reduce((s,x)=>s+P(t,x,.35),0);n.style.visibility=t>NT[i]&&flip<.5?'visible':'hidden';T(n,`translateY(${220+older*88+(1-p)*-130}px) scale(${mix(.7,1,p)})`,cl(p)*(older>6?1-(older-6):1))});
 kin(g1,t,.06,2.62);kin(g2,t,3.0,5.95);
 const gl=(t>4.3&&t<4.5)?1:0;g2.style.textShadow=gl?'14px 0 #7028FF,-14px 0 #A78BFA':'none';g2.style.transform=gl?`translateX(${Math.sin(t*300)*16}px) skewX(${Math.sin(t*170)*7}deg)`:'none'}
/* ===== CENA 2 ===== */
const s2=h('<div class="sc"><div class="cam"></div></div>'),c2=s2.firstChild;
const b1=[0,1,2,4].map((k,i)=>h(card(bad[k],[470,430,440,400][i],`left:${[70,540,110,560][i]}px;top:${[700,790,1130,1200][i]}px;border-radius:4px`),c2));
const ph2=h(`<div class="phone" style="left:330px;top:760px">${shell(`<div style="position:absolute;inset:0">${badProfile}</div>`)}</div>`,c2);
const lp2=h(`<div class="laptop" style="left:-10px;top:720px"><div class="lid"><div class="scr"><div class="pg">${badSite}</div></div></div><div class="base"></div></div>`,c2);
const q=[big(['POSTS SEM','*IDENTIDADE?'],235,200,s2),big(['SUA MARCA','*NÃO *SE *DESTACA?'],235,200,s2),big(['CLIENTES NÃO','*CONHECEM','*SEU *NEGÓCIO?'],205,145,s2)];
function scene2(t){const on=t>=6.15&&t<13.02;vis(s2,on);if(!on){[...b1,ph2,lp2,...q].forEach(e=>e.style.visibility='hidden');return}
 const suck=P(t,12.1,.9,p=>p**4);
 T(c2,`translateZ(${(t-6.2)*14}px) rotateY(${Math.sin(t*.8)*4}deg) rotate(${suck*50}deg) scale(${1-suck*.985})`);c2.style.transformOrigin='540px 960px';
 const o1=P(t,8.25,.35,E.i);b1.forEach((e,i)=>{if(!vis(e,t<8.65))return;const p=P(t,6.3+i*.13,.6,E.b),r=[-9,8,6,-7][i];T(e,`translate3d(${(1-p)*[-900,900,-900,900][i]-o1*1100}px,${Math.sin(t*2+i)*9}px,${i*40}px) rotate(${r+(1-p)*40+Math.sin(t*1.7+i*2)*1.6}deg)`)});
 if(vis(ph2,t>=8.3&&t<10.8)){const p=P(t,8.35,.55),o=P(t,10.4,.35,E.i);T(ph2,`translate3d(${(1-p)*1000-o*1100}px,0,0) rotateY(${mix(50,-14,p)+(t-8.4)*8}deg) rotateZ(3deg) scale(1.2)`);ph2.querySelector('.grid').parentNode.style.transform=`translateY(${-P(t,8.6,2,E.io)*330}px)`}
 if(vis(lp2,t>=10.4)){const p=P(t,10.45,.55);T(lp2,`translate3d(${(1-p)*1100}px,0,0) rotateY(${mix(40,-10,p)+(t-10.5)*6}deg) rotateX(4deg) scale(.93)`);lp2.querySelector('.pg').style.transform=`translateY(${-P(t,11,1.3,E.io)*170}px)`}
 kin(q[0],t,6.4,8.2);kin(q[1],t,8.5,10.3);kin(q[2],t,10.6,12.1);
 const gl=[6.4,8.5,10.6].some(x=>t>=x&&t<x+.13);T(s2,gl?`translateX(${Math.sin(t*400)*22}px) skewX(${Math.sin(t*230)*3}deg)`:'none')}
/* ===== CENA 3 ===== */
const s3=h('<div class="sc"><div class="cam"></div></div>'),c3=s3.firstChild;
// 3a transformação
const pro=[art.barber(),art.burger(),art.moda(),art.beleza()];
const f3=[0,1,2,3].map(i=>{const s=430,L=[90,560,90,560][i],Tp=[430,430,900,900][i];const e=h(`<div class="a" style="left:${L}px;top:${Tp}px;width:${s}px;height:${s}px">${card(bad[[0,1,2,4][i]],s,'left:0;top:0;border-radius:4px')}${card(pro[i],s,'left:0;top:0')}</div>`,c3);return e});
const ph3=h(`<div class="phone" style="left:330px;top:510px">${feed(art.barber())}</div>`,c3);
// 3b logos
const LG=[
['BARBEARIA','<path class="d" d="M20 14 70 86M80 14 30 86" /><circle class="d" cx="24" cy="92" r="11"/><circle class="d" cx="76" cy="92" r="11"/>','#0f0f12','#fff','#A78BFA'],
['BURGER','<path class="d" d="M12 46a38 34 0 0 1 76 0z"/><path class="d" d="M8 58q10 10 21 0t21 0 21 0 21 0"/><path class="d" d="M12 72h76v6a12 12 0 0 1-12 12H24a12 12 0 0 1-12-12z"/>','#7028FF','#fff','#fff'],
['ATELIÊ','<path class="d" d="M50 8 88 92H12z"/><path class="d" d="M50 8V92M28 60h44"/>','#f4f1ff','#090909','#7028FF'],
['ESTÉTICA','<path class="d" d="M50 90C10 62 14 24 50 10c36 14 40 52 0 80z"/><path class="d" d="M50 90V38M50 62 32 46M50 62 68 46"/>','#1b1430','#fff','#A78BFA']];
const lg3=LG.map((l,i)=>h(`<div class="card" style="left:${[80,555][i%2]}px;top:${[430,915][i>>1]}px;width:445px;height:455px;background:${l[2]};display:grid;place-items:center;border:1px solid rgba(167,139,250,.35)"><div style="text-align:center"><svg width="210" height="210" viewBox="0 0 100 104" fill="none" stroke="${l[4]}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round">${l[1].replace(/class="d"/g,'class="d" pathLength="1" stroke-dasharray="1"')}</svg><div class="nm" style="font:700 46px Grotesk;letter-spacing:5px;color:${l[3]};margin-top:22px">${l[0]}</div><div class="nm" style="font:500 20px Grotesk;letter-spacing:9px;color:${l[4]};margin-top:4px">CONCEITO</div></div></div>`,c3));
// 3c identidade
const lgc=(c,s=1)=>`<div style="display:flex;align-items:center;gap:${14*s}px"><svg width="${84*s}" height="${52*s}" viewBox="0 0 84 52"><circle cx="26" cy="26" r="24" fill="#7028FF"/><circle cx="56" cy="26" r="22" fill="none" stroke="${c}" stroke-width="6"/></svg><span style="font:700 ${40*s}px Grotesk;letter-spacing:${2*s}px;color:${c}">CONCEITO</span></div>`;
const id3=[
[`<div class="paper" style="left:80px;top:400px;width:560px;height:780px;background:#f6f6f4;padding:60px;color:#111">${lgc('#111',.9)}<div style="margin-top:80px;height:12px;width:70%;background:#ddd"></div>${[90,95,80,92,60,88,94,70].map(w=>`<div style="margin-top:22px;height:9px;width:${w}%;background:#e6e6e6"></div>`).join('')}<div class="a" style="left:60px;right:60px;bottom:60px;height:4px;background:#7028FF"></div></div>`,-6,-900,-200],
[`<div class="paper" style="left:520px;top:440px;width:470px;height:470px;border-radius:26px;background:linear-gradient(150deg,#8a4dff,#5a14e6);display:grid;place-items:center"><div style="font:700 230px/1 Grotesk;color:#fff">Aa</div></div>`,7,900,-300],
[`<div class="paper" style="left:440px;top:840px;width:560px;height:320px;border-radius:16px;background:#0d0d0f;border:1px solid #333;display:grid;place-items:center">${lgc('#fff',1.1)}</div>`,8,900,300],
[`<div class="paper" style="left:120px;top:1050px;width:560px;height:320px;border-radius:16px;background:#f6f6f4;padding:46px;color:#111"><div style="font:700 38px Grotesk">Nome Sobrenome</div><div style="font:600 24px Inter;color:#7028FF;margin-top:6px">Sua função aqui</div><div class="a" style="right:40px;bottom:40px">${lgc('#111',.6)}</div></div>`,-4,-900,500],
[`<div class="a" style="left:740px;top:1190px;display:flex;gap:14px">${['#7028FF','#A78BFA','#FFFFFF'].map(c=>`<div style="width:84px;height:180px;border-radius:20px;background:${c}"></div>`).join('')}</div>`,0,700,600]].map(a=>[h(a[0],c3),...a.slice(1)]);
// 3d site
const lp3=h(`<div class="laptop" style="left:-10px;top:560px"><div class="lid"><div class="scr"><div class="pg"><div style="transform:scale(.66);transform-origin:0 0;width:1600px;height:660px">${art.site()}</div><div style="position:relative;height:500px;padding:60px;background:#7028FF"><div style="font:700 80px Grotesk">Vamos conversar?</div></div></div></div></div><div class="base"></div></div>`,c3);
const pm3=h(`<div class="phone" style="left:610px;top:660px">${shell(`<div class="pg">${art.siteMobile()}<div style="height:260px;background:#7028FF;padding:30px;font:700 34px Grotesk">Vamos conversar?</div></div>`)}</div>`,c3);
const brand=h(`<div class="a" style="left:0;right:0;top:245px;display:flex;justify-content:center;align-items:center;gap:22px">${mark(84)}${wm(64)}</div>`,s3);
const tag3=h('<div class="tag" style="top:1400px">Projetos conceituais</div>',s3);
function scene3(t){const on=t>=13&&t<25.1;vis(s3,on);const all=[...f3,ph3,...lg3,...id3.map(x=>x[0]),lp3,pm3];if(!on){[...all,brand,tag3,...f3.flatMap(e=>[...e.children])].forEach(e=>e.style.visibility='hidden');return}
 const shake=13<=t&&t<13.7?(1-(t-13)/.7)*20:0,b=P(t,13,1,E.x),seg=t<15.95?13:t<18.95?15.95:t<21.95?18.95:21.95,u=t-seg;
 T(c3,`translate(${Math.sin(t*90)*shake}px,${Math.cos(t*77)*shake}px) translateZ(${mix(-1500,0,b)*(seg==13)+u*28}px) rotateY(${mix(-7,7,u/3)}deg) rotateX(${mix(4,-2,u/3)}deg)`);
 vis(brand,true);T(brand,`translateY(${(1-P(t,13.7,.6))*-60}px)`,P(t,13.7,.5));vis(tag3,t<24.9);tag3.style.opacity=P(t,14.2,.5);
 const o=P(t,15.62,.35,E.i);
 f3.forEach((e,i)=>{const on=t<16;vis(e,false);[...e.children].forEach(c=>vis(c,false));if(!on)return;const f=P(t,13.35+i*.14,.55,E.io),z=P(t,14.45,.7,E.io);vis(e.children[f<.5?0:1],true);
  const dx=[-1,1,-1,1][i],dy=[-1,-1,1,1][i];T(e,`translate3d(${dx*(z*60+o*900)}px,${dy*(z*40)}px,${-z*220}px) rotateY(${f<.5?f*180:(f-1)*180}deg) rotate(${dx*dy*z*4}deg)`)});
 if(vis(ph3,t>=14.4&&t<16)){const p=P(t,14.45,.7,E.b);T(ph3,`translate3d(0,${(1-p)*1100}px,${160+o*1400}px) rotateY(${mix(40,-4,p)}deg)`,1-o)}
 const o2=P(t,18.65,.33,E.i);
 lg3.forEach((e,i)=>{if(!vis(e,t>=15.9&&t<19))return;const p=P(t,15.95+i*.12,.65,E.b);T(e,`translate3d(0,${(1-p)*500-o2*0}px,${(1-p)*-900+o2*1500}px) rotateX(${(1-p)*-70}deg)`,cl(p*2)*(1-o2));Q(e,'.d').forEach((d,k)=>d.style.strokeDashoffset=1-P(t,16.3+i*.15+k*.14,.75,E.io));Q(e,'.nm').forEach((n,k)=>T(n,`translateY(${(1-P(t,16.75+i*.12+k*.1,.4))*24}px)`,P(t,16.75+i*.12+k*.1,.4)))});
 const o3=P(t,21.62,.33,E.i);
 id3.forEach(([e,r,x,y],i)=>{if(!vis(e,t>=18.9&&t<22))return;const p=P(t,18.95+i*.15,.75);T(e,`translate3d(${x*(1-p)+x*o3*1.3}px,${y*(1-p)*1.5+Math.sin(t*1.5+i)*6}px,${i*35}px) rotate(${r+(1-p)*r*6}deg)`)});
 if(vis(lp3,t>=21.9)){const p=P(t,21.95,.8),k=P(t,22.8,1.8,E.io),z=P(t,24.75,.3,E.i);T(lp3,`translate3d(0,${(1-p)*700}px,${z*900}px) rotateX(${(1-p)*-60+4}deg) scale(.9)`);lp3.querySelector('.pg').style.transform=`translateY(${-k*330}px)`}
 if(vis(pm3,t>=22.3)){const p=P(t,22.35,.7,E.b),k=P(t,23.1,1.5,E.io),z=P(t,24.75,.3,E.i);T(pm3,`translate3d(${(1-p)*700}px,0,${180+z*900}px) rotateY(-12deg) rotate(4deg) scale(.82)`);pm3.querySelector('.pg').style.transform=`translateY(${-k*150}px)`}}
/* ===== CENA 4 ===== */
const st4=[25,27.25,29.5,31.75,34];
const s4=[['ARTES PARA','INSTAGRAM'],['LOGOTIPOS'],['IDENTIDADE','VISUAL'],['CRIAÇÃO','DE SITES']].map((l,i)=>{const pu=i%2==0;const e=h(`<div class="sc" style="background:${pu?'radial-gradient(circle at 50% 65%,#8a4dff,#7028FF 45%,#4a12c4)':'radial-gradient(circle at 50% 65%,#2a1160,#090909 65%)'}"><div class="a gh" style="left:0;top:900px;white-space:nowrap;font:400 620px/1 Anton;color:rgba(255,255,255,.05)">${l.join(' ')} ${l.join(' ')}</div><div class="a nn" style="left:0;right:0;top:240px;text-align:center;font:700 34px Grotesk;letter-spacing:6px;color:${pu?'#fff':'#A78BFA'}">0${i+1} / 04</div><div class="cam"></div></div>`);
 e.c=e.querySelector('.cam');e.b=big(l,300,i==1?230:172,e);return e});
// 01 colunas de posts
const cols=[0,1,2].map(c=>h(`<div class="a" style="left:${[-20,365,750][c]}px;top:0;width:350px">${[0,1,2,3,0,1,2,3].map(k=>card(pro[(k+c)%4],350,'position:relative;margin-bottom:34px')).join('')}</div>`,s4[0].c));
const mask1=h('<div class="a" style="left:0;right:0;top:0;height:940px;background:linear-gradient(#5f1ce6 72%,rgba(95,28,230,0))"></div>',s4[0]);s4[0].append(s4[0].querySelector('.nn'),s4[0].b);
// 02 construção do logo
const lgx=h(`<svg class="a" style="left:190px;top:680px;overflow:visible" width="700" height="700" viewBox="0 0 64 64"><g class="gr" stroke="#A78BFA" stroke-width=".18" opacity=".55">${[0,18,24,40,46,64].map(x=>`<path class="d" pathLength="1" stroke-dasharray="1" d="M${x} -8V72"/>`).join('')}${[0,18,28,36,46,64].map(x=>`<path class="d" pathLength="1" stroke-dasharray="1" d="M-8 ${x}H72"/>`).join('')}<circle class="d" pathLength="1" stroke-dasharray="1" cx="32" cy="32" r="32" fill="none"/></g><rect class="rf" width="64" height="64" rx="16" fill="#7028FF"/><rect class="d2" pathLength="1" stroke-dasharray="1" width="64" height="64" rx="16" fill="none" stroke="#A78BFA" stroke-width=".7"/><path class="nf" d="${LOGO}" fill="#fff"/><path class="d2" pathLength="1" stroke-dasharray="1" d="${LOGO}" fill="none" stroke="#fff" stroke-width=".7"/></svg>`,s4[1].c);
// 03 identidade: mosaico
const mz=[[70,720,450,330,'#090909',`<div style="display:flex;align-items:center;gap:18px">${mark(80)}${wm(42)}</div>`],[550,720,460,330,'#fff','<div style="font:400 210px/1 Anton;color:#090909">Aa</div>'],[70,1080,215,330,'#A78BFA',''],[305,1080,215,330,'#090909',`<svg width="150" height="150" viewBox="0 0 64 64"><path d="${LOGO}" fill="#fff"/></svg>`],[550,1080,460,330,'#A78BFA',`<svg width="460" height="330">${Array.from({length:15},(_,i)=>`<svg x="${(i%5)*96-8}" y="${(i/5|0)*112+4}" width="92" height="100" viewBox="10 10 44 44"><path d="${LOGO}" fill="${i%2?'#7028FF':'#fff'}"/></svg>`).join('')}</svg>`]].map(m=>h(`<div class="card" style="left:${m[0]}px;top:${m[1]+45}px;width:${m[2]}px;height:${m[3]}px;background:${m[4]};display:grid;place-items:center">${m[5]}</div>`,s4[2].c));
// 04 site montando
const br=h(`<div class="card" style="left:90px;top:765px;width:900px;height:680px;background:#111116;border:2px solid #3a2b66"><div style="height:58px;background:#1c1a26;display:flex;align-items:center;gap:12px;padding:0 24px">${['#7028FF','#A78BFA','#fff'].map(c=>`<span style="width:16px;height:16px;border-radius:50%;background:${c}"></span>`).join('')}<span style="margin-left:20px;flex:1;height:32px;border-radius:16px;background:#0b0b0f;font:500 18px/32px Inter;padding-left:18px;color:#A78BFA">seunegocio</span></div>
<div class="bl a" style="left:40px;top:96px;display:flex;align-items:center;gap:12px;font:700 28px Grotesk"><span style="width:38px;height:38px;border-radius:10px;background:#7028FF"></span>Seu negócio</div><div class="bl a" style="right:40px;top:104px;display:flex;gap:26px;font:500 20px Inter;color:#aaa"><span>Início</span><span>Serviços</span><span>Contato</span></div>
<div class="bl a" style="left:40px;top:185px;font:700 62px/1.05 Grotesk">Sua marca,<br>do jeito certo.</div><div class="bl a" style="left:40px;top:345px;padding:18px 34px;border-radius:40px;background:#7028FF;font:600 24px Inter" id="cta">Pedir orçamento</div>
<div class="bl a" style="left:530px;top:180px;width:328px;height:230px;border-radius:22px;background:linear-gradient(150deg,#A78BFA,#5a14e6)"></div>
${[0,1,2].map(i=>`<div class="bl a" style="left:${40+i*280}px;top:450px;width:258px;height:190px;border-radius:20px;background:#1d1a2a;padding:24px"><div style="width:48px;height:48px;border-radius:14px;background:${['#7028FF','#A78BFA','#fff'][i]}"></div><div style="height:12px;width:80%;background:#5a5470;border-radius:6px;margin-top:26px"></div><div style="height:12px;width:55%;background:#3b364d;border-radius:6px;margin-top:14px"></div></div>`).join('')}</div>`,s4[3].c);
const cur=h('<svg class="a" style="left:0;top:0" width="70" height="70" viewBox="0 0 24 24"><path d="M4 2l15 10-7 1.500L8.500 20z" fill="#fff" stroke="#090909" stroke-width="1.300"/></svg>',s4[3].c);
function scene4(t){s4.forEach((e,i)=>{const a=st4[i],b=st4[i+1],on=t>=a-.02&&t<b+(i==3?0:.4);vis(e,on);if(!on){e.b.style.visibility='hidden';return}
 const u=t-a,p=P(t,a-.02,.42,E.io),o=i==3?P(t,33.6,.4,E.i):0;
 e.style.clipPath=i%2?`inset(0 0 0 ${(1-p)*100}%)`:`polygon(0 ${(1-p)*125}%,100% ${(1-p)*125-25+p*25}%,100% 100%,0 100%)`;
 T(e.c,`translateZ(${mix(-260,0,P(t,a,.7))+u*42}px) rotateY(${mix(8,-5,cl(u/2.3))}deg) rotateX(${i==0?16:4}deg) scale(${1-o})`);e.b.style.opacity=1-o;
 e.querySelector('.gh').style.transform=`translateX(${-u*170-100}px)`;kin(e.b,t,a+.12);e.querySelector('.nn').style.opacity=P(t,a+.2,.4)*(1-o)});
 let u=t-25;if(u>-.1&&u<3)cols.forEach((c,i)=>T(c,`translate3d(0,${i==1?-1300+u*230+(1-P(t,25,.8))*-400:430-u*230+(1-P(t,25,.8))*400-(i==2?160:0)}px,0)`));
 if(t>27&&t<30){Q(lgx,'.d').forEach((d,k)=>d.style.strokeDashoffset=1-P(t,27.35+k*.025,.5,E.io));Q(lgx,'.d2').forEach((d,k)=>d.style.strokeDashoffset=1-P(t,27.6+k*.15,.65,E.io));lgx.querySelector('.rf').style.opacity=P(t,28.2,.35);lgx.querySelector('.nf').style.opacity=P(t,28.3,.35);T(lgx,`scale(${mix(.86,1,P(t,28.2,.5,E.b))})`)}
 if(t>29.4&&t<32.3)mz.forEach((m,i)=>{const p=P(t,29.7+i*.12,.6,E.b);T(m,`translate3d(${[-1,1,-1,0,1][i]*(1-p)*500}px,${[-1,-1,1,1,1][i]*(1-p)*400}px,0) rotate(${(1-p)*20}deg) scale(${mix(.4,1,p)})`,cl(p*2))});
 if(t>31.7&&t<34.1){Q(br,'.bl').forEach((m,i)=>{const p=P(t,31.98+i*.09,.45,E.b);m.style.transform=`translateY(${(1-p)*60}px) scale(${mix(.8,1,p)})`;m.style.opacity=cl(p*1.5)});const c=P(t,32.4,.75,E.io),k=t>33.15&&t<33.3?.85:1;T(cur,`translate(${mix(1000,330,c)}px,${mix(1450,1150,c)}px) scale(${k})`);const bt=br.querySelector('#cta');if(t>33.15)bt.style.transform=`scale(${t<33.3?.93:1.04})`}}
/* ===== CENA 5 ===== */
const s5=h('<div class="sc"><div class="cam"></div></div>'),c5=s5.firstChild;
const lo=h(`<div class="a" style="left:400px;top:250px;width:280px;height:280px"><svg width="280" height="280" viewBox="0 0 64 64" style="overflow:visible"><defs><clipPath id="cpl"><rect width="64" height="64" rx="16"/></clipPath><linearGradient id="swp"><stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset=".5" stop-color="#fff" stop-opacity=".75"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient></defs><rect class="rf" width="64" height="64" rx="16" fill="#7028FF"/><path class="nf" d="${LOGO}" fill="#fff"/><rect class="d" pathLength="1" stroke-dasharray="1" width="64" height="64" rx="16" fill="none" stroke="#A78BFA" stroke-width="1"/><path class="d" pathLength="1" stroke-dasharray="1" d="${LOGO}" fill="none" stroke="#fff" stroke-width="1"/><g clip-path="url(#cpl)"><rect class="sw" y="-10" width="26" height="84" fill="url(#swp)" transform="skewX(-18)"/></g></svg></div>`,c5);
const w5=h(`<div class="a" style="left:0;right:0;top:560px;text-align:center">${[...'NEXO DESIGN'].map((c,i)=>`<span class="ch" style="display:inline-block;white-space:pre;font:700 118px/1.1 Grotesk;color:${i>4?'#A78BFA':'#fff'}">${c}</span>`).join('')}</div>`,c5);
const t5=big(['CHEGOU A HORA','DE DAR *DESTAQUE','*À *SUA *MARCA!'],760,185,c5);
const t6=big(['CONHEÇA A','*NEXO *DESIGN'],735,122,c5);
const wa='<svg width="74" height="74" viewBox="0 0 32 32"><path d="M16 3a13 13 0 0 0-11.200 19.500L3 29l6.700-1.700A13 13 0 1 0 16 3z" fill="#fff"/><path d="M11.500 9.500c.6 0 1 .1 1.300.8l.9 2.100c.1.400 0 .7-.9 1.800.9 1.900 2.700 3.500 4.700 4.300 1.200-1.300 1.300-1.500 1.800-1.300l2.300 1.100c.5.300.5.500.4 1.200-.3 1.600-1.800 2.500-3.300 2.300-4.600-.6-8.900-4.800-9.700-8.900-.3-1.500.9-3.400 2.500-3.400z" fill="#7028FF"/></svg>';
const l1=h(`<div class="a" style="left:110px;width:860px;top:1065px;height:128px;border-radius:64px;border:3px solid #A78BFA;background:#130a2a;display:flex;align-items:center;justify-content:center;gap:24px;font:800 52px Inter"><svg width="54" height="54" viewBox="0 0 24 24" fill="none" stroke="#A78BFA" stroke-width="2.400" stroke-linecap="round"><path d="M10 14a5 5 0 0 0 7 0l3-3a5 5 0 0 0-7-7l-1.500 1.500M14 10a5 5 0 0 0-7 0l-3 3a5 5 0 0 0 7 7l1.500-1.500"/></svg>LINK DO SITE NA BIO</div>`,c5);
const l2=h(`<div class="a" style="left:110px;width:860px;top:1222px;height:220px;border-radius:44px;background:#7028FF;display:flex;align-items:center;justify-content:center;gap:28px">${wa}<div><div style="font:800 36px Inter">ORÇAMENTOS PELO WHATSAPP</div><div style="font:700 78px/1.15 Grotesk;letter-spacing:-1px">(27) 99794-4659</div></div></div>`,c5);
function scene5(t){const on=t>=33.95;vis(s5,on);if(!on){[lo,w5,t5,t6,l1,l2].forEach(e=>e.style.visibility='hidden');return}
 const u=t-34,sh=u<.6?(1-u/.6)*16:0;T(c5,`translate(${Math.sin(t*90)*sh}px,${Math.cos(t*70)*sh}px) translateZ(${mix(-500,0,P(t,34,1.1,E.x))+u*7}px) rotateY(${Math.sin(u*.55)*5}deg) rotateX(${Math.cos(u*.45)*2.5}deg)`);
 vis(lo,true);Q(lo,'.d').forEach((d,k)=>{d.style.strokeDashoffset=1-P(t,34+k*.15,.6,E.io);d.style.opacity=1-P(t,34.9,.4)});lo.querySelector('.rf').style.opacity=lo.querySelector('.nf').style.opacity=P(t,34.4,.4);
 const beat=t>42.95?1+.10*Math.exp(-(t-42.95)*5):1;T(lo,`scale(${mix(.5,1,P(t,34,.8,E.b))*beat}) rotateY(${(1-P(t,34,1))*-120}deg)`);
 const sw=[35,37.6,41.6].reduce((s,x)=>t>x?cl((t-x)/.8):s,0);lo.querySelector('.sw').setAttribute('x',-45+sw*150);
 vis(w5,true);Q(w5,'.ch').forEach((c,i)=>T(c,`translateY(${(1-P(t,34.35+i*.035,.5,E.b))*70}px)`,P(t,34.35+i*.035,.3)));
 kin(t5,t,34.75,37.15);
 kin(t6,t,37.45);
 if(vis(l1,t>39)){const p=P(t,39.1,.55,E.b);T(l1,`translateX(${(1-p)*-1000}px)`,1)}
 if(vis(l2,t>41.3)){const p=P(t,41.4,.55,E.b),pl=t>42?1+Math.max(0,Math.sin((t-42)*Math.PI*2))*.018:1;T(l2,`translateX(${(1-p)*1000}px) scale(${pl})`,1)}}
/* ===== partículas, luz, transições ===== */
const R=rnd(42),PT=Array.from({length:150},()=>({x:R()*1080,y:R()*1920,z:.3+R()*1.4,s:R()*6.28,v:14+R()*46,c:R()<.3?'255,255,255':R()<.6?'167,139,250':'112,40,255'}));
const BU=Array.from({length:260},()=>({a:R()*6.283,v:300+R()*1700,r:1.5+R()*5.500,d:.6+R()*1.4,c:R()<.3?'255,255,255':R()<.6?'167,139,250':'112,40,255'}));
const glow=(g,x,y,r,c,a)=>{if(a<=0)return;const G=g.createRadialGradient(x,y,0,x,y,r);G.addColorStop(0,`rgba(${c},${a})`);G.addColorStop(.5,`rgba(${c},${a*.35})`);G.addColorStop(1,`rgba(${c},0)`);g.fillStyle=G;g.fillRect(0,0,1080,1920)};
const fr=cv();
const sh=h('<div class="a" style="left:0;right:0;bottom:0;height:560px;background:linear-gradient(rgba(9,9,9,0),rgba(9,9,9,.8) 35%,rgba(9,9,9,.88))"></div>');v.append(fr.canvas,tag3);
const noise=document.createElement('canvas');noise.width=noise.height=256;{const n=noise.getContext('2d'),d=n.createImageData(256,256);for(let i=0;i<d.data.length;i+=4){const k=R()*255;d.data[i]=d.data[i+1]=d.data[i+2]=k;d.data[i+3]=16}n.putImageData(d,0,0)}
function parts(g,t,k){for(const p of PT){const y=((p.y-t*p.v*p.z)%1960+1960)%1960-20,x=p.x+Math.sin(t*.7+p.s)*34,a=(.35+.35*Math.sin(t*2+p.s))*k;g.fillStyle=`rgba(${p.c},${a})`;g.beginPath();g.arc(x,y,2.300*p.z,0,7);g.fill()}}
function burst(g,t,t0,cy,k){const u=t-t0;if(u<0||u>2.2)return;for(const b of BU){const l=u/b.d;if(l>1)continue;const d=b.v*(1-Math.exp(-u*2.6))/1.5*k,x=540+Math.cos(b.a)*d,y=cy+Math.sin(b.a)*d+u*u*50;g.strokeStyle=`rgba(${b.c},${(1-l)*.95})`;g.lineWidth=b.r*(1-l*.6);g.lineCap='round';g.beginPath();g.moveTo(x,y);const q=Math.max(4,b.v*.055*Math.exp(-u*2.6));g.lineTo(x-Math.cos(b.a)*q,y-Math.sin(b.a)*q);g.stroke()}
 for(const [k2,w] of[[1500,30],[1100,12]]){const r=k2*(1-Math.exp(-u*2.4));g.strokeStyle=`rgba(167,139,250,${cl(1-u*1.3)})`;g.lineWidth=w*cl(1-u);g.beginPath();g.arc(540,cy,r,0,7);g.stroke()}}
function rays(g,t,cy,a){if(a<=0)return;g.save();g.translate(540,cy);for(let i=0;i<14;i++){g.rotate(6.283/14);const w=.05+.045*Math.sin(t*1.3+i*2.1),G=g.createRadialGradient(0,0,60,0,0,1300);G.addColorStop(0,`rgba(167,139,250,${a*.5})`);G.addColorStop(1,'rgba(112,40,255,0)');g.fillStyle=G;g.save();g.rotate(t*.12);g.beginPath();g.moveTo(0,0);g.lineTo(1400*Math.cos(-w),1400*Math.sin(-w));g.lineTo(1400*Math.cos(w),1400*Math.sin(w));g.fill();g.restore()}g.restore()}
function back(t){const g=bg;g.globalCompositeOperation='source-over';g.fillStyle='#090909';g.fillRect(0,0,1080,1920);g.globalCompositeOperation='lighter';
 if(t<6.2){const pulse=NT.reduce((s,n)=>s+(t>n?Math.exp(-(t-n)*6):0),0);glow(g,540,1150,900,'112,40,255',.28+.22*cl(pulse));glow(g,200+t*90,300,600,'90,20,230',.18);parts(g,t,.6)}
 else if(t<13){const s=P(t,11.3,1.7,E.i);glow(g,300+Math.sin(t)*200,1000,800,'60,50,90',.4);glow(g,540,960,300+s*700,'112,40,255',s);if(s>0)for(const b of BU){const l=((b.d*3+t*1.6)%1),d=(1-l)*1200;g.fillStyle=`rgba(${b.c},${s*l})`;g.beginPath();g.arc(540+Math.cos(b.a+l)*d,960+Math.sin(b.a+l)*d,b.r,0,7);g.fill()}}
 else if(t<25){const b=Math.exp(-(t-13)*1.5),k=.5+.08*Math.sin(t*6.28);rays(g,t,960,.35+b);glow(g,540,960,1150,'112,40,255',k+b*.5);glow(g,mix(100,1000,((t-13)/3)%1),350,700,'138,77,255',.25);parts(g,t,1);burst(g,t,13,960,1)}
 else if(t>=33.7){const b=Math.exp(-Math.max(0,t-34)*1.4);rays(g,t,390,.4+b*.6);glow(g,540,390,850,'112,40,255',.62+.08*Math.sin(t*3)+b*.3);glow(g,540,1500,900,'90,20,230',.22);parts(g,t,1.35);if(t>=34)burst(g,t,34,390,.9);if(t>=43)burst(g,t,43,390,.7)}}
function front(t){const g=fr;g.globalCompositeOperation='source-over';g.clearRect(0,0,1080,1920);
 g.globalCompositeOperation='lighter';
 // poeira em primeiro plano e feixe de luz
 for(let i=0;i<9;i++){const p=PT[i],y=((p.y-t*p.v*2.5)%2100+2100)%2100-90,x=(p.x+t*20*(i%2?1:-1)+2160)%1080;glowS(g,x,y,26+p.z*34,.16)}
 if(t>=13)burst(g,t,13,960,1.25);
 for(const x of[2.72,6.1,15.8,18.8,21.8,25,27.25,29.5,31.75]){const u=(t-x+.12)/.42;if(u>0&&u<1){const X=mix(-500,1580,u),G=g.createLinearGradient(X-380,0,X+380,160);G.addColorStop(0,'rgba(112,40,255,0)');G.addColorStop(.5,`rgba(190,160,255,${.75*Math.sin(u*3.14)})`);G.addColorStop(1,'rgba(112,40,255,0)');g.fillStyle=G;g.fillRect(0,0,1080,1920)}}
 g.globalCompositeOperation='source-over';
 for(const [x,a,k] of[[0,.0,1],[13,1,3.2],[34,.95,3.6],[43,.25,5]]){if(t>=x){const f=a*Math.exp(-(t-x)*k*1.6);if(f>.01){g.globalCompositeOperation='lighter';g.fillStyle=`rgba(${Math.round(mix(110,255,f*f))},${Math.round(mix(40,245,f*f))},255,${f})`;g.fillRect(0,0,1080,1920);g.globalCompositeOperation='source-over'}}}
 if(t>12.7&&t<13){g.fillStyle=`rgba(255,250,255,${E.i((t-12.7)/.3)})`;g.fillRect(0,0,1080,1920)}
 const f=Math.round(t*30);g.fillStyle=g.createPattern(noise,'repeat');g.save();g.translate((f*97)%256-256,(f*57)%256-256);g.fillRect(0,0,1400,2300);g.restore();
 const V=g.createRadialGradient(540,960,700,540,960,1200);V.addColorStop(0,'rgba(0,0,0,0)');V.addColorStop(1,'rgba(0,0,0,.45)');g.fillStyle=V;g.fillRect(0,0,1080,1920)}
function glowS(g,x,y,r,a){const G=g.createRadialGradient(x,y,0,x,y,r);G.addColorStop(0,`rgba(167,139,250,${a})`);G.addColorStop(1,'rgba(112,40,255,0)');g.fillStyle=G;g.fillRect(x-r,y-r,2*r,2*r)}
/* ===== legendas ===== */
const cap=h('<div class="cap"></div>');
const CH=[];for(const L of WORDS){let c=[];const ln=c=>c.map(w=>w[0]).join(' ').length;for(const w of L){if(c.length&&(ln(c)+w[0].length+1>25||/[,.?!]$/.test(c[c.length-1][0])&&ln(c)>9)){CH.push(c);c=[]}c.push(w)}if(c.length)CH.push(c)}
CH.forEach((c,i)=>{const n=CH[i+1];c.s=c[0][1]-.06;c.e=Math.min(c[c.length-1][2]+.45,n?n[0][1]-.06:99)});
function caps(t){const c=CH.find(c=>t>=c.s&&t<c.e);if(!c){cap.innerHTML='';return}
 let k=0;c.forEach((w,i)=>{if(t>=w[1]-.03)k=i});cap.innerHTML=c.map((w,i)=>`<span style="${i==k?'background:#7028FF':''}">${w[0]}</span>`).join('');T(cap,`scale(${mix(.88,1,P(t,c.s,.18,E.b))})`)}
window.seek=t=>{back(t);scene1(t);scene2(t);scene3(t);scene4(t);scene5(t);front(t);sh.style.opacity=t>=34?0:t>=13&&t<13.8?.2:1;caps(t)};
window.ready=(async()=>{await Promise.all([...document.fonts].map(f=>f.load()));fit();return CH.map(c=>c.map(w=>w[0]).join(' '))})();
