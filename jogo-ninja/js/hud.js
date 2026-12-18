// =====================================================================
// hud.js — INTERFACE: barras, moedas, pontos, janelas, avisos, minimapa
// A interface só MOSTRA dados e PEDE ações. Quem decide e valida é
// stats.js / missions.js (chamados pelo main.js).
// =====================================================================
import { CFG } from './config.js';
import { ATTR_KEYS, derive } from './stats.js';
import { MISSIONS, reward } from './missions.js';
import { sfx } from './sfx.js';

const $ = (id) => document.getElementById(id);
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const fmt = (n) => Math.floor(n).toLocaleString('pt-BR');

export const ATTR_INFO = {
  forca:      { name: 'Força',      ico: '👊', color: '#ff6b6b', desc: 'Aumenta o dano físico' },
  defesa:     { name: 'Defesa',     ico: '🛡', color: '#7bc4ff', desc: 'Reduz o dano recebido' },
  vida:       { name: 'Vida',       ico: '❤', color: '#ff4d6d', desc: 'Aumenta a vida máxima' },
  chakra:     { name: 'Chakra',     ico: '✦', color: '#3fa9ff', desc: 'Mais chakra e jutsu mais forte' },
  velocidade: { name: 'Velocidade', ico: '💨', color: '#7dffb0', desc: 'Aumenta a velocidade de movimento' },
};

function effectText(k, d) {
  switch (k) {
    case 'forca': return `Dano ${d.dmg}`;
    case 'defesa': return `Dano recebido ${Math.round(d.defMult * 100)}%`;
    case 'vida': return `Vida máx. ${d.maxHp}`;
    case 'chakra': return `Chakra ${d.maxChakra} · Jutsu ${d.jutsuDmg}`;
    case 'velocidade': return `Velocidade ${d.speed}`;
  }
}

// -------------------------------- HUD --------------------------------
const last = {};
function setIf(key, val, fn) { if (last[key] !== val) { last[key] = val; fn(val); } }

export function updateHud(p, d, pl) {
  setIf('name', p.name, (v) => { $('hName').textContent = v; $('hAva').textContent = v[0].toUpperCase(); });
  setIf('lv', p.level, (v) => { $('hLv').textContent = v; });
  const hp = Math.ceil(pl.hp), ck = Math.floor(pl.chakra);
  setIf('hp', hp + '/' + d.maxHp, (v) => { $('hHp').style.width = (hp / d.maxHp) * 100 + '%'; $('hHpT').textContent = v; });
  setIf('ck', ck + '/' + d.maxChakra, (v) => { $('hCk').style.width = (ck / d.maxChakra) * 100 + '%'; $('hCkT').textContent = v; });
  const need = p.level >= CFG.maxLevel ? 0 : CFG.xpToNext(p.level);
  setIf('xp', p.xp + '/' + need, () => {
    $('hXp').style.width = (need ? (p.xp / need) * 100 : 100) + '%';
    $('hXpT').textContent = need ? `${fmt(p.xp)}/${fmt(need)} XP` : 'NÍVEL MÁXIMO';
  });
  setIf('coins', p.coins, (v) => {
    const el = $('hCoins');
    if (last.coinsInit) { el.parentElement.classList.remove('bump'); void el.offsetWidth; el.parentElement.classList.add('bump'); }
    last.coinsInit = true;
    el.textContent = fmt(v);
  });
  setIf('pts', p.points, (v) => {
    $('hPts').style.display = v > 0 ? 'grid' : 'none';
    $('hPts').textContent = v;
    $('bAttr').classList.toggle('glow', v > 0);
  });
  setIf('jutsuOff', pl.chakra < CFG.player.jutsuCost, (v) => $('bJutsu').classList.toggle('off', v));
  setIf('low', pl.hp / d.maxHp < 0.3 && !pl.dead, (v) => $('vignette').classList.toggle('low', v));
}
export function resetHudCache() { for (const k in last) delete last[k]; }

export function updateTracker(p) {
  const a = p.missions.active, el = $('tracker');
  if (!a) { el.style.display = 'none'; return; }
  const m = MISSIONS[a.id], done = a.progress >= m.need;
  const html = `<b>📜 ${esc(m.title)}</b>` + (done
    ? `<span class="tp">Concluída! Volte ao quadro da vila.</span>`
    : `<span class="tp">${a.progress}/${m.need}</span> ${m.kind === 'kill' ? (m.target === 'bandido' ? 'Bandidos' : 'Espíritos') : 'Pergaminhos'}`);
  setIf('tracker', html, (v) => { el.innerHTML = v; el.style.display = 'block'; el.classList.toggle('ready', done); });
}

// ------------------------------- AVISOS ------------------------------
export function toast(msg, cls = '') {
  const box = $('toasts');
  const t = document.createElement('div');
  t.className = 'toast ' + cls; t.textContent = msg;
  box.appendChild(t);
  while (box.children.length > 4) box.firstChild.remove();
  setTimeout(() => t.classList.add('out'), 2200);
  setTimeout(() => t.remove(), 2700);
}
export function showLevelUp(lvl) {
  const el = $('lvlup');
  $('lvlNum').textContent = lvl;
  el.classList.remove('show'); void el.offsetWidth; el.classList.add('show');
  sfx('level');
}
let zoneTimer = 0;
export function showZone(text) {
  const el = $('zoneTag');
  el.textContent = text; el.classList.add('show');
  clearTimeout(zoneTimer); zoneTimer = setTimeout(() => el.classList.remove('show'), 2200);
}

// ------------------------------- JANELAS -----------------------------
let onCloseCb = null;
export function isModalOpen() { return !$('modal').classList.contains('hidden'); }
export function openModal(html, onClose) {
  $('mbox').innerHTML = html;
  $('modal').classList.remove('hidden');
  onCloseCb = onClose || null;
  $('mbox').querySelectorAll('[data-close]').forEach((b) => b.addEventListener('click', () => { sfx('click'); closeModal(); }));
}
export function closeModal() {
  if (!isModalOpen()) return;
  $('modal').classList.add('hidden');
  $('mbox').innerHTML = '';
  const cb = onCloseCb; onCloseCb = null; if (cb) cb();
}
$('modal').addEventListener('pointerdown', (e) => { if (e.target.id === 'modal' && !$('modal').dataset.lock) closeModal(); });

/**
 * Janela de atributos. O jogador escolhe (+/−) e só no "Confirmar"
 * o pedido vai para spendPoints(), que valida tudo.
 */
export function openAttrs(p, onConfirm) {
  const stage = { forca: 0, defesa: 0, vida: 0, chakra: 0, velocidade: 0 };
  const render = () => {
    const used = ATTR_KEYS.reduce((s, k) => s + stage[k], 0);
    const left = p.points - used;
    const cur = derive(p);
    const prev = derive({ attrs: Object.fromEntries(ATTR_KEYS.map((k) => [k, p.attrs[k] + stage[k]])) });
    const rows = ATTR_KEYS.map((k) => {
      const I = ATTR_INFO[k];
      const now = effectText(k, cur), nxt = effectText(k, prev);
      return `<div class="attr">
        <div class="ico" style="background:${I.color}22;border:1px solid ${I.color}66">${I.ico}</div>
        <div class="ai"><b>${I.name}</b><small>${I.desc}</small>
          <small class="eff">${stage[k] ? `${now} → <em>${nxt.replace(/^[^\d]*/, '')}</em>` : now}</small></div>
        <button class="pm" data-k="${k}" data-d="-1" ${stage[k] ? '' : 'disabled'}>−</button>
        <div class="val">${p.attrs[k] + stage[k]}${stage[k] ? `<em>+${stage[k]}</em>` : ''}</div>
        <button class="pm" data-k="${k}" data-d="1" ${left > 0 ? '' : 'disabled'}>+</button>
      </div>`;
    }).join('');
    const d = derive(p);
    openModal(`
      <div class="mhead"><h2>Atributos</h2><button class="mx" data-close>×</button></div>
      <div class="ptsBox">Pontos disponíveis: <b>${left}</b></div>
      ${rows}
      <div class="stats">
        <div><span>Nível</span> ${p.level}</div><div><span>Inimigos derrotados</span> ${fmt(p.stats.kills)}</div>
        <div><span>Dano</span> ${d.dmg}</div><div><span>Jutsu</span> ${d.jutsuDmg}</div>
      </div>
      ${p.points === 0 ? '<p class="mtip" style="margin-top:12px">Suba de nível para ganhar +5 pontos.</p>' : ''}
      <div class="mfoot">
        <button class="btn" id="aReset" ${used ? '' : 'disabled'}>Desfazer</button>
        <button class="btn main" id="aOk" ${used ? '' : 'disabled'}>Confirmar</button>
      </div>`);
    $('mbox').querySelectorAll('.pm').forEach((b) => b.addEventListener('click', () => {
      const k = b.dataset.k, dd = +b.dataset.d;
      if (dd > 0 && left <= 0) return;
      if (dd < 0 && stage[k] <= 0) return;
      stage[k] += dd; sfx('click'); render();
    }));
    $('aReset').addEventListener('click', () => { for (const k of ATTR_KEYS) stage[k] = 0; sfx('click'); render(); });
    $('aOk').addEventListener('click', () => {
      const alloc = {};
      for (const k of ATTR_KEYS) if (stage[k]) alloc[k] = stage[k];
      const r = onConfirm(alloc);
      if (r.ok) { for (const k of ATTR_KEYS) stage[k] = 0; render(); }
      else { toast(r.msg, 'red'); sfx('error'); }
    });
  };
  render();
}

/** Janela de missões. Aceitar/entregar só perto do quadro da vila. */
export function openMissions(p, nearBoard, api) {
  const a = p.missions.active;
  const list = Object.entries(MISSIONS).map(([id, m]) => {
    const r = reward(id, p);
    const isAct = a && a.id === id;
    const done = p.missions.done[id] || 0;
    let btn = '';
    if (isAct) {
      const complete = a.progress >= m.need;
      btn = complete
        ? `<button class="btn main" data-fin ${nearBoard ? '' : 'disabled'}>${nearBoard ? 'Entregar missão' : 'Volte ao quadro para entregar'}</button>`
        : `<div class="mfoot" style="margin:0"><button class="btn" disabled>Progresso: ${a.progress}/${m.need}</button><button class="btn" data-ab>Desistir</button></div>`;
    } else if (!a) {
      btn = `<button class="btn main" data-acc="${id}" ${nearBoard ? '' : 'disabled'}>${nearBoard ? 'Aceitar' : 'Aceite no quadro da vila'}</button>`;
    }
    return `<div class="mis ${isAct ? 'active' : ''}">
      <h3>${esc(m.title)}</h3><p>${esc(m.desc)}</p>
      <div class="rw">Recompensa: ${fmt(r.xp)} XP · ${fmt(r.coins)} moedas${done ? ` · feita ${done}x` : ''}</div>
      ${btn}</div>`;
  }).join('');
  openModal(`
    <div class="mhead"><h2>Missões</h2><button class="mx" data-close>×</button></div>
    <p class="mtip">${nearBoard ? 'Quadro de missões da Vila da Névoa' : 'Vá até o quadro <b style="color:#ffcf4a">!</b> no centro da vila para aceitar e entregar.'}</p>
    ${list}`);
  const box = $('mbox');
  box.querySelectorAll('[data-acc]').forEach((b) => b.addEventListener('click', () => api.accept(b.dataset.acc)));
  const fin = box.querySelector('[data-fin]'); if (fin) fin.addEventListener('click', () => api.finish());
  const ab = box.querySelector('[data-ab]'); if (ab) ab.addEventListener('click', () => api.abandon());
}

export function openDeath(lost, onRespawn) {
  $('modal').dataset.lock = '1';
  openModal(`
    <div class="mhead"><h2 style="color:#ff9aae;text-shadow:0 0 10px #ff4d6d">Você foi derrotado</h2></div>
    <p class="mtip" style="font-size:15px">Você acorda na Vila da Névoa.${lost ? ` Perdeu ${fmt(lost)} moedas.` : ''}<br>Seu nível e XP continuam iguais.</p>
    <div class="mfoot"><button class="btn main" id="dOk">Voltar à vila</button></div>`, () => { delete $('modal').dataset.lock; onRespawn(); });
  $('dOk').addEventListener('click', () => closeModal());
}

export function openPause(p, api) {
  openModal(`
    <div class="mhead"><h2>Menu</h2><button class="mx" data-close>×</button></div>
    <div class="stats" style="margin:0 0 14px">
      <div><span>Ninja</span> ${esc(p.name)}</div><div><span>Nível</span> ${p.level}</div>
      <div><span>Moedas</span> ${fmt(p.coins)}</div><div><span>Abates</span> ${fmt(p.stats.kills)}</div>
    </div>
    <div style="display:flex;flex-direction:column;gap:8px">
      <button class="btn" id="pSnd">${api.muted() ? '🔇 Som desligado' : '🔊 Som ligado'}</button>
      <button class="btn" id="pSave">💾 Salvar agora</button>
      <button class="btn" id="pExit">🏠 Salvar e voltar ao início</button>
      <button class="btn main" data-close>Continuar</button>
    </div>`);
  $('pSnd').addEventListener('click', () => { api.toggleMute(); openPause(p, api); });
  $('pSave').addEventListener('click', () => { api.save(true); });
  $('pExit').addEventListener('click', () => { closeModal(); api.exit(); });
}

export function openNewName(onOk) {
  openModal(`
    <div class="mhead"><h2>Novo ninja</h2><button class="mx" data-close>×</button></div>
    <p class="mtip">Como seu ninja vai se chamar?</p>
    <input class="name" id="nName" maxlength="16" placeholder="Ex.: Kaito" autocomplete="off">
    <div class="mfoot"><button class="btn main" id="nOk">Começar jornada</button></div>`);
  const inp = $('nName');
  setTimeout(() => inp.focus(), 50);
  const go = () => { const v = inp.value.trim(); if (!v) { inp.focus(); return; } closeModal(); onOk(v); };
  $('nOk').addEventListener('click', go);
  inp.addEventListener('keydown', (e) => { if (e.key === 'Enter') go(); });
}

export function openConfirm(text, okLabel, onOk) {
  openModal(`
    <div class="mhead"><h2>Confirmar</h2></div>
    <p class="mtip" style="font-size:15px">${text}</p>
    <div class="mfoot"><button class="btn" data-close>Cancelar</button><button class="btn main" id="cOk">${okLabel}</button></div>`);
  $('cOk').addEventListener('click', () => { closeModal(); onOk(); });
}

// -------------------------------- MENU --------------------------------
export function renderMenu(slots, h) {
  const box = $('slots');
  box.innerHTML = slots.map((s, i) => {
    if (!s) return `<button class="panel slot empty" data-new="${i}">＋ Novo ninja</button>`;
    if (s.bad) return `<div class="panel slot"><div class="si"><b>Save corrompido</b><small>Não foi possível ler este espaço</small></div><button class="del" data-del="${i}">🗑</button></div>`;
    const p = s.p;
    return `<div class="panel slot" data-play="${i}" role="button">
      <div class="ava">${esc(p.name[0].toUpperCase())}</div>
      <div class="si"><b>${esc(p.name)}</b><small>Nível ${p.level} · ${fmt(p.coins)} moedas${p.points ? ` · ${p.points} pts` : ''}</small></div>
      <button class="del" data-del="${i}" title="Apagar">🗑</button></div>`;
  }).join('');
  box.querySelectorAll('[data-new]').forEach((b) => b.addEventListener('click', () => { sfx('click'); h.onNew(+b.dataset.new); }));
  box.querySelectorAll('[data-play]').forEach((b) => b.addEventListener('click', (e) => {
    if (e.target.closest('[data-del]')) return; sfx('click'); h.onPlay(+b.dataset.play);
  }));
  box.querySelectorAll('[data-del]').forEach((b) => b.addEventListener('click', (e) => { e.stopPropagation(); h.onDelete(+b.dataset.del); }));
}

// ------------------------------ MINIMAPA ------------------------------
export function drawMini(base, world, pl, scrolls) {
  const cv = $('mini'), g = cv.getContext('2d'), S = cv.width;
  const span = 1400; // área mostrada em px do mundo
  const sc = S / span, bs = base.width / world.w;
  g.save();
  g.clearRect(0, 0, S, S);
  g.beginPath(); g.arc(S / 2, S / 2, S / 2, 0, 7); g.clip();
  g.fillStyle = '#0e1628'; g.fillRect(0, 0, S, S);
  g.imageSmoothingEnabled = false;
  const sx = (pl.x - span / 2) * bs, sy = (pl.y - span / 2) * bs;
  g.drawImage(base, sx, sy, span * bs, span * bs, 0, 0, S, S);
  const to = (x, y) => [S / 2 + (x - pl.x) * sc, S / 2 + (y - pl.y) * sc];
  // quadro de missões
  let [bx, by] = to(world.board.x, world.board.y);
  bx = Math.max(6, Math.min(S - 6, bx)); by = Math.max(6, Math.min(S - 6, by));
  g.fillStyle = '#ffcf4a'; g.font = 'bold 12px sans-serif'; g.textAlign = 'center'; g.fillText('!', bx, by + 4);
  g.fillStyle = '#ffcf4a';
  for (const s of scrolls) { const [x, y] = to(s.x, s.y); g.fillRect(x - 2, y - 2, 4, 4); }
  g.fillStyle = '#fff'; g.shadowColor = '#3fa9ff'; g.shadowBlur = 6;
  g.beginPath(); g.arc(S / 2, S / 2, 3.5, 0, 7); g.fill();
  g.restore();
}
