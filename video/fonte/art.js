const ico={
 heart:'<svg viewBox="0 0 24 24"><path d="M12 21s-7.5-4.6-9.5-9.2C1.2 8.6 3.3 5 6.8 5c2 0 3.6 1.1 5.2 3 1.6-1.9 3.2-3 5.2-3 3.5 0 5.6 3.6 4.3 6.8C19.5 16.4 12 21 12 21z"/></svg>',
 com:'<svg viewBox="0 0 24 24"><path d="M20.5 12a8.5 8.5 0 1 1-3.1-6.6A8.5 8.5 0 0 1 20.5 12l1 7.5-5.2-2.3"/></svg>',
 send:'<svg viewBox="0 0 24 24"><path d="M22 3 9.2 10.6M22 3l-7 18-3.4-8.6L3 9z"/></svg>',
 save:'<svg viewBox="0 0 24 24"><path d="M19 21l-7-5-7 5V4a1 1 0 0 1 1-1h12a1 1 0 0 1 1 1z"/></svg>'
};
const clipper=c=>`<svg viewBox="0 0 120 220" width="100%" height="100%"><rect x="20" y="0" width="80" height="44" rx="8" fill="${c}"/><g fill="#090909">${[0,1,2,3,4,5,6].map(i=>`<rect x="${28+i*10}" y="6" width="5" height="32"/>`).join('')}</g><path d="M14 44h92l-6 150a26 26 0 0 1-26 24H46a26 26 0 0 1-26-24z" fill="#1d1d21"/><rect x="45" y="80" width="30" height="56" rx="15" fill="#2c2c32"/><circle cx="60" cy="96" r="7" fill="${c}"/><rect x="40" y="160" width="40" height="6" rx="3" fill="#2c2c32"/></svg>`;

/* ===== ARTES DOS POSTS ===== */
const art={
barber:()=>`<div class="post" style="background:#0b0b0c">
 <div class="abs" style="inset:0;background:repeating-linear-gradient(135deg,rgba(112,40,255,.07) 0 26px,transparent 26px 52px)"></div>
 <div class="abs" style="right:-160px;top:120px;width:760px;height:760px;border-radius:50%;background:radial-gradient(circle,#7028FF 0,rgba(112,40,255,.35) 45%,transparent 70%)"></div>
 <div class="abs" style="right:110px;top:250px;width:300px;height:560px;transform:rotate(14deg)">${clipper('#A78BFA')}</div>
 <div class="abs" style="left:80px;top:80px;font:500 26px Grotesk;letter-spacing:10px;color:#A78BFA">BARBEARIA CONCEITO</div>
 <div class="abs" style="left:74px;top:170px;font:400 250px/0.86 Anton;color:#fff">LOOK<br>SHARP.</div>
 <div class="abs" style="left:80px;top:640px;font:500 44px Grotesk;color:#fff">Fade · Navalha · Barba</div>
 <div class="abs" style="left:80px;top:720px;width:120px;height:6px;background:#7028FF"></div>
 <div class="abs" style="left:80px;top:860px;padding:26px 54px;border-radius:60px;background:#fff;color:#0b0b0c;font:800 34px Inter">AGENDE SEU HORÁRIO</div>
</div>`,
burger:()=>`<div class="post" style="background:radial-gradient(circle at 50% 60%,#8b45ff,#3a0d99 55%,#1a0547)">
 <div class="abs" style="left:-40px;top:20px;font:400 330px/1 Anton;color:rgba(255,255,255,.06);white-space:nowrap">SMASH SMASH</div>
 <div class="abs" style="width:100%;top:70px;text-align:center;font:400 150px/1 Anton;color:#fff;text-shadow:0 8px 0 #1a0547">SMASH DA CASA</div>
 <div class="abs" style="width:100%;top:235px;text-align:center;font:500 36px Grotesk;letter-spacing:8px;color:#A78BFA">HAMBURGUERIA CONCEITO</div>
 <svg class="abs" style="left:190px;top:330px" width="700" height="520" viewBox="-350 -260 700 520">
  <defs><radialGradient id="bun" cx=".4" cy=".3"><stop offset="0" stop-color="#f7c66b"/><stop offset="1" stop-color="#c97a22"/></radialGradient>
  <linearGradient id="meat" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#6b3a20"/><stop offset="1" stop-color="#3b1d0e"/></linearGradient></defs>
  <ellipse cx="0" cy="235" rx="300" ry="22" fill="#000" opacity=".35"/>
  <path d="M-290 -10a290 230 0 0 1 580 0z" fill="url(#bun)"/>
  ${[[-150,-120],[-60,-170],[40,-150],[140,-100],[-200,-50],[0,-90],[90,-50],[-100,-60],[190,-40]].map(([x,y])=>`<ellipse cx="${x}" cy="${y}" rx="12" ry="6" fill="#fff3d0" transform="rotate(${x%30} ${x} ${y})"/>`).join('')}
  <path d="M-310 0q30 40 60 0q30 40 60 0q30 40 60 0q30 40 60 0q30 40 60 0q30 40 60 0q30 40 60 0q30 40 60 0q30 40 60 0q30 40 60 0q30 40 60 0v26h-620z" fill="#5cbf3a"/>
  <path d="M-300 22h600l-40 40-40-30-40 30-40-30-40 30-40-30-40 30-40-30-40 30-40-30-40 30-40-30-40 30z" fill="#ffcb2f"/>
  <rect x="-300" y="40" width="600" height="80" rx="38" fill="url(#meat)"/>
  <rect x="-280" y="118" width="560" height="26" rx="6" fill="#d8352f"/>
  <path d="M-290 144h580a40 40 0 0 1-40 76h-500a40 40 0 0 1-40-76z" fill="url(#bun)"/>
 </svg>
 <div class="abs" style="right:70px;top:300px;width:190px;height:190px;border-radius:50%;background:#090909;display:grid;place-items:center;text-align:center;font:800 30px/1.1 Inter;transform:rotate(12deg)"><span><span style="color:#A78BFA">COMBO</span><br>+ FRITAS</span></div>
 <div class="abs" style="left:50%;transform:translateX(-50%);bottom:70px;padding:24px 70px;border-radius:60px;background:#fff;color:#5a14e6;font:800 38px Inter">PEÇA AGORA</div>
</div>`,
moda:()=>`<div class="post" style="background:#060606">
 <div class="abs" style="left:0;top:0;width:470px;height:1080px;background:linear-gradient(160deg,#2a2a2d,#0c0c0d)">
  <svg width="470" height="1080" viewBox="0 0 470 1080"><defs><linearGradient id="sk" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#d9d9dc"/><stop offset="1" stop-color="#6d6d72"/></linearGradient></defs>
  <path d="M120 1080c0-260 30-420 115-470 85 50 115 210 115 470z" fill="#141416"/>
  <path d="M175 610q60 60 120 0" stroke="#555" stroke-width="3" fill="none"/>
  <path d="M150 1080 235 700 320 1080M110 900l125-120 125 120" stroke="#3b3b40" stroke-width="2" fill="none"/>
  <rect x="205" y="470" width="60" height="110" fill="url(#sk)"/>
  <ellipse cx="235" cy="390" rx="92" ry="118" fill="url(#sk)"/>
  <path d="M140 390c-10-150 70-190 95-190s110 30 95 190c-15-60-40-120-95-120s-80 60-95 120z" fill="#e8e3d8"/>
  <path d="M140 390c-20 90 0 200 20 240l20-200zM330 390c20 90 0 200-20 240l-20-200z" fill="#e8e3d8"/>
  <circle cx="195" cy="395" r="30" fill="#fff"/><circle cx="275" cy="395" r="30" fill="#fff"/><path d="M225 395h20" stroke="#bbb" stroke-width="4"/>
  </svg></div>
 <div class="abs" style="left:520px;top:70px;font:500 28px Grotesk;letter-spacing:8px;color:#A78BFA">— LOJA CONCEITO —</div>
 <div class="abs" style="left:515px;top:130px;font:700 150px/0.95 Playfair;color:#f1f1f1">Nova<br>coleção</div>
 <svg class="abs" style="left:930px;top:120px" width="110" height="110" viewBox="-50 -50 100 100"><path d="M0-50Q6-6 50 0Q6 6 0 50Q-6 6-50 0Q-6-6 0-50z" fill="#7028FF"/></svg>
 <div class="abs" style="left:520px;top:470px;font:400 80px Anton;color:#7028FF">SALE ESPECIAL</div>
 <div class="abs" style="left:515px;top:620px;font:400 330px/0.9 Anton;color:#7028FF">30</div>
 <div class="abs" style="left:860px;top:650px;font:400 130px/0.95 Anton;color:#7028FF">%<br>OFF</div>
 <div class="abs" style="left:520px;bottom:60px;font:500 26px Grotesk;letter-spacing:6px;color:#888">SÓ NESTE FIM DE SEMANA</div>
</div>`,
beleza:()=>`<div class="post" style="background:#1b1a1d">
 <div class="abs" style="width:100%;top:70px;text-align:center;font:italic 500 46px Cormorant;color:#e9e3f7">Estúdio de Beleza Conceito</div>
 <div class="abs" style="width:100%;top:135px;text-align:center;font:500 92px Cormorant;letter-spacing:6px;color:#fff">TRATAMENTO FACIAL</div>
 <div class="abs" style="left:150px;top:290px;width:780px;height:560px;border-radius:70px 70px 70px 0;overflow:hidden;background:linear-gradient(170deg,#efeaf9,#d5cbef)">
  <div class="abs" style="left:-100px;top:-120px;width:600px;height:500px;background:radial-gradient(closest-side,rgba(255,255,255,.9),transparent)"></div>
  <div class="abs" style="left:0;right:0;bottom:0;height:160px;background:linear-gradient(#e4dcf3,#cbbfea)"></div>
  <svg class="abs" style="left:120px;top:80px" width="560" height="440" viewBox="0 0 560 440">
   <defs><linearGradient id="g1" x1="0" x2="1"><stop offset="0" stop-color="#4a1129"/><stop offset=".45" stop-color="#8a2a4e"/><stop offset="1" stop-color="#3a0c20"/></linearGradient>
   <linearGradient id="g2" x1="0" x2="1"><stop offset="0" stop-color="#2f1606"/><stop offset=".45" stop-color="#6e3b16"/><stop offset="1" stop-color="#2a1305"/></linearGradient>
   <linearGradient id="cap" x1="0" x2="1"><stop offset="0" stop-color="#d9d9d9"/><stop offset=".5" stop-color="#fff"/><stop offset="1" stop-color="#cfcfcf"/></linearGradient>
   <linearGradient id="wood" x1="0" x2="1"><stop offset="0" stop-color="#a0713f"/><stop offset=".5" stop-color="#d2a26b"/><stop offset="1" stop-color="#94673a"/></linearGradient></defs>
   <ellipse cx="280" cy="420" rx="270" ry="18" fill="#8d7bb8" opacity=".35"/>
   <rect x="40" y="110" width="150" height="300" rx="24" fill="url(#g1)"/><rect x="40" y="200" width="150" height="150" fill="#f7f5fb"/>
   <text x="115" y="285" text-anchor="middle" font-family="Cormorant" font-size="30" fill="#5a14e6">SÉRUM</text>
   <rect x="80" y="62" width="70" height="52" rx="8" fill="url(#cap)"/><ellipse cx="115" cy="50" rx="40" ry="30" fill="url(#cap)"/>
   <rect x="225" y="170" width="120" height="240" rx="20" fill="url(#g2)"/><rect x="225" y="240" width="120" height="120" fill="#f7f5fb"/>
   <rect x="255" y="130" width="60" height="44" rx="8" fill="url(#cap)"/><ellipse cx="285" cy="120" rx="32" ry="24" fill="url(#cap)"/>
   <rect x="380" y="300" width="160" height="110" rx="14" fill="#e6e1d8"/><rect x="380" y="270" width="160" height="40" rx="10" fill="url(#wood)"/>
  </svg>
 </div>
 <div class="abs" style="left:70px;top:740px;width:230px;height:230px;border-radius:50%;background:#c8b5fb;display:grid;place-items:center;font:500 80px Cormorant;color:#1b1a1d">-50%</div>
 <div class="abs" style="left:420px;top:900px;padding:18px 50px;border-radius:20px;background:#c8b5fb;color:#1b1a1d;font:500 40px Cormorant">agende pelo WhatsApp</div>
 <svg class="abs" style="right:90px;top:880px" width="70" height="70" viewBox="-35 -35 70 70"><path d="M0-35Q4-4 35 0Q4 4 0 35Q-4 4-35 0Q-4-4 0-35z" fill="#fff"/></svg>
</div>`,
story:()=>`<div class="story" style="background:linear-gradient(170deg,#7028FF,#3a0d99)">
 <div class="abs" style="inset:0;background:repeating-linear-gradient(135deg,rgba(255,255,255,.04) 0 30px,transparent 30px 60px)"></div>
 <div class="abs" style="width:100%;top:260px;text-align:center;font:500 34px Grotesk;letter-spacing:12px;color:#e3d7ff">BARBEARIA CONCEITO</div>
 <div class="abs" style="width:100%;top:380px;text-align:center;font:400 250px/0.9 Anton;color:#fff">AGENDA<br>ABERTA</div>
 <div class="abs" style="left:170px;right:170px;top:960px;display:grid;gap:30px">
  ${['SEG a SEX · 9h às 20h','SÁBADO · 8h às 18h'].map(t=>`<div style="padding:34px;border-radius:24px;background:rgba(9,9,9,.35);border:2px solid rgba(255,255,255,.25);text-align:center;font:600 46px Inter">${t}</div>`).join('')}
 </div>
 <div class="abs" style="left:50%;transform:translateX(-50%);top:1460px;padding:34px 90px;border-radius:80px;background:#fff;color:#5a14e6;font:800 46px Inter">RESERVE AGORA ↑</div>
</div>`,
site:()=>`<div style="width:1600px;height:1000px;background:#090909;position:relative;font-family:Grotesk;overflow:hidden;transform-origin:0 0">
 <div class="abs" style="left:60px;top:40px;font:700 30px Grotesk">ESTÚDIO<span style="color:#A78BFA">.</span></div>
 <div class="abs" style="right:60px;top:38px;display:flex;gap:44px;font:500 22px Inter;color:#aaa;align-items:center"><span style="color:#fff">Início</span><span>Sobre</span><span>Trabalhos</span><span style="padding:12px 26px;border:1px solid #333;border-radius:30px;color:#fff">Contato</span></div>
 <div class="abs" style="left:60px;top:150px;font:500 22px Grotesk;letter-spacing:6px;color:#A78BFA">FOTOGRAFIA · DIREÇÃO DE ARTE</div>
 <div class="abs" style="left:56px;top:190px;font:700 120px/1 Grotesk">Estúdio Conceito</div>
 <div class="abs" style="right:60px;top:210px;text-align:right;font:500 52px/1.15 Grotesk">VAMOS <span style="display:inline-block;width:110px;height:50px;border-radius:30px;background:#7028FF;vertical-align:middle"></span><br>TRABALHAR JUNTOS</div>
 <div class="abs" style="left:0;right:0;top:400px;height:56px;border-block:1px solid #222;display:flex;gap:60px;align-items:center;padding-left:60px;font:500 18px Grotesk;letter-spacing:4px;color:#888;white-space:nowrap">${'RETRATO ✦ PRODUTO ✦ MODA ✦ CAMPANHA ✦ EDITORIAL ✦ RETRATO ✦ PRODUTO'.split(' ').join(' ')}</div>
 <div class="abs" style="left:60px;top:500px;display:grid;grid-template-columns:330px 420px 250px 360px;gap:24px;height:450px">
  <div style="border-radius:14px;background:linear-gradient(160deg,#f2b25a,#c77b1c);position:relative;overflow:hidden"><div class="abs" style="left:80px;top:120px;width:170px;height:170px;border-radius:50%;background:#3a2614"></div><div class="abs" style="left:40px;bottom:-60px;width:250px;height:200px;border-radius:50%;background:#2a1a0c"></div></div>
  <div style="border-radius:14px;background:linear-gradient(160deg,#e3562a,#9c2a0c);position:relative;overflow:hidden"><div class="abs" style="left:130px;top:90px;width:170px;height:200px;border-radius:50%;background:#141414"></div><div class="abs" style="left:70px;bottom:-80px;width:290px;height:240px;border-radius:50%;background:#141414"></div></div>
  <div style="display:grid;gap:24px"><div style="border-radius:14px;background:linear-gradient(#cfe3f5,#8fb5da)"></div><div style="border-radius:14px;background:linear-gradient(#2f5fa8,#14305e)"></div></div>
  <div style="border-radius:14px;background:linear-gradient(160deg,#A78BFA,#5a14e6)"></div>
 </div>
</div>`,
siteMobile:()=>`<div style="width:390px;height:780px;background:#090909;position:relative;font-family:Grotesk;overflow:hidden">
 <div class="abs" style="left:24px;top:64px;font:700 20px Grotesk">ESTÚDIO<span style="color:#A78BFA">.</span></div>
 <div class="abs" style="right:24px;top:66px;width:26px;height:16px;border-block:2px solid #fff"></div>
 <div class="abs" style="left:24px;top:130px;font:500 12px Grotesk;letter-spacing:3px;color:#A78BFA">FOTOGRAFIA</div>
 <div class="abs" style="left:24px;top:152px;font:700 44px/1 Grotesk">Estúdio<br>Conceito</div>
 <div class="abs" style="left:24px;top:270px;font:500 22px/1.2 Grotesk">VAMOS <span style="display:inline-block;width:56px;height:24px;border-radius:14px;background:#7028FF;vertical-align:middle"></span><br>TRABALHAR JUNTOS</div>
 <div class="abs" style="left:24px;right:24px;top:350px;display:grid;grid-template-columns:1fr 1fr;gap:10px">
  <div style="height:170px;border-radius:10px;background:linear-gradient(160deg,#f2b25a,#c77b1c)"></div><div style="height:170px;border-radius:10px;background:linear-gradient(160deg,#e3562a,#9c2a0c)"></div>
  <div style="height:120px;border-radius:10px;background:linear-gradient(#cfe3f5,#8fb5da)"></div><div style="height:120px;border-radius:10px;background:linear-gradient(160deg,#A78BFA,#5a14e6)"></div>
 </div>
 <div class="abs" style="left:24px;top:680px;font:600 16px Grotesk">SOBRE O ESTÚDIO</div>
</div>`
};

/* Celular com feed contendo um post */
function phoneFeed(postHtml,{user='barbeariaconceito',ini='BC',likes='1.284',cap='Agende pelo link da bio.'}={}){
 const w=392, s=w/1080;
 return `<div class="island"></div><div class="glare"></div><div class="screen"><div class="feed">
 <div class="status"><span>9:41</span><span class="icons">●●● <span class="bat"></span></span></div>
 <div class="top"><span>Feed</span><span style="font-size:22px">♡ &nbsp;✉</span></div>
 <div class="user"><div class="av"><div>${ini}</div></div><div>${user}<small>Patrocinado · Projeto conceitual</small></div><span style="margin-left:auto">•••</span></div>
 <div style="width:${w}px;height:${w}px;overflow:hidden"><div style="transform:scale(${s});transform-origin:0 0">${postHtml}</div></div>
 <div class="acts">${ico.heart}${ico.com}${ico.send}<span style="margin-left:auto">${ico.save}</span></div>
 <div class="likes">${likes} curtidas</div>
 <div class="cap"><b>${user}</b> ${cap}</div>
 <div class="cap" style="color:#8e8e8e">Ver todos os 48 comentários</div>
 <div class="user" style="margin-top:6px"><div class="av"><div>NX</div></div><div>nexodesign<small>Projeto conceitual</small></div><span style="margin-left:auto">•••</span></div>
 <div style="height:200px;background:linear-gradient(160deg,#7028FF,#2a0f66)"></div>
 <div class="abs" style="left:0;right:0;bottom:0;height:78px;background:#000;border-top:1px solid #222;display:flex;justify-content:space-around;align-items:flex-start;padding-top:16px">
  ${['M3 11 12 3l9 8v10h-6v-6H9v6H3z','M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14zm10 17-5-5','M12 5v14M5 12h14','M3 5h18v14H3zM10 9l5 3-5 3z'].map(d=>`<svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="1.9"><path d="${d}"/></svg>`).join('')}
  <div style="width:28px;height:28px;border-radius:50%;background:linear-gradient(45deg,#7028FF,#A78BFA)"></div>
 </div>
 </div></div><div class="btn1"></div><div class="btn2"></div>`;
}
function phoneStory(html,w=392,h=842){
 const k=h/1920, off=(w-1080*k)/2;
 return `<div class="island"></div><div class="glare"></div><div class="screen"><div style="position:absolute;left:${off}px;top:0;transform:scale(${k});transform-origin:0 0">${html}</div>
 <div class="abs" style="top:50px;left:14px;right:14px;height:3px;border-radius:2px;background:rgba(255,255,255,.4)"><div style="width:40%;height:100%;background:#fff"></div></div></div><div class="btn1"></div><div class="btn2"></div>`;
}
function scaled(html,size,s){return `<div style="width:${size}px;height:${size}px;overflow:hidden"><div style="transform:scale(${s});transform-origin:0 0">${html}</div></div>`}
