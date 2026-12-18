// =====================================================================
// main.js — JUNTA TUDO: menu, laço do jogo, combate, câmera, desenho
//
// Fluxo de progressão (sempre validado em stats.js):
//   inimigo morre ──► grantXp / grantCoins ──► addXp / addCoins
//   missão completa ──► finish() ──► grantXp / grantCoins
//   jogador confirma atributos ──► spendPoints() (valida) ──► salva
// =====================================================================
import { CFG } from './config.js';
import { newProfile, derive, addXp, addCoins, spendPoints } from './stats.js';
import { SLOTS, saveProfile, loadProfile, deleteProfile, storageWorks } from './save.js';
import { world, generate, solidAt, move, inVillage, drawGround, drawCanopy, buildMini } from './world.js';
import { enemies, initEnemies, updateEnemies, drawEnemies, damageEnemy, nearestEnemy, levelAt } from './enemies.js';
import * as Mis from './missions.js';
import * as UI from './hud.js';
import { initInput, moveDir, consume, isHeld, clearPressed } from './input.js';
import { sfx, muted, setMuted } from './sfx.js';

const $ = (id) => document.getElementById(id);
const cv = $('game'), ctx = cv.getContext('2d');
const P = CFG.player;

// ----------------------------- ESTADO -----------------------------
let slot = -1, p = null, d = null, playing = false;
const pl = { x: 0, y: 0, r: P.radius, hp: 100, chakra: 50, ang: 0, atkT: 0, swingT: 0, jutsuT: 0, hurtT: 0, sinceCombat: 99, dead: false, walk: 0 };
const cam = { x: 0, y: 0, w: 800, h: 600, zoom: 1, shake: 0 };
let shots = [], floaters = [], parts = [];
let time = 0, saveT = 0, miniT = 0, zoneKey = '';
let miniBase = null;

// ----------------------------- TELA -----------------------------
let dpr = 1;
function resize() {
  dpr = Math.min(2, window.devicePixelRatio || 1);
  const w = innerWidth, h = innerHeight;
  cv.width = Math.round(w * dpr); cv.height = Math.round(h * dpr);
  cam.zoom = Math.max(0.72, Math.min(1.25, Math.min(w, h) / 560));
  cam.w = w / cam.zoom; cam.h = h / cam.zoom;
}
addEventListener('resize', resize);

// --------------------------- PROGRESSÃO ---------------------------
function grantXp(n, x, y) {
  const before = p.level;
  const lv = addXp(p, n);
  if (x !== undefined) floater(x, y - 30, `+${n} XP`, '#c79bff');
  if (lv > 0) {
    const old = d;
    d = derive(p);
    pl.hp = d.maxHp; pl.chakra = d.maxChakra; // subir de nível restaura tudo
    UI.showLevelUp(p.level);
    UI.toast(`Nível ${p.level}! +${lv * CFG.pointsPerLevel} pontos de atributo`, 'gold');
    burst(pl.x, pl.y, '#ffcf4a', 30);
    if (old.maxHp !== d.maxHp) pl.hp = d.maxHp;
    save();
  }
  return p.level - before;
}
function grantCoins(n, x, y) {
  if (addCoins(p, n) && x !== undefined) { floater(x, y - 14, `+${n} 🪙`, '#ffcf4a'); sfx('coin'); }
}

function onEnemyKilled(e) {
  sfx('kill');
  burst(e.x, e.y, e.type === 'bandido' ? '#ff4d6d' : '#b06bff', 16);
  p.stats.kills++;
  grantXp(e.xp, e.x, e.y);
  const c = e.coins[0] + Math.floor(Math.random() * (e.coins[1] - e.coins[0] + 1));
  grantCoins(c, e.x, e.y);
  if (Mis.onKill(p, e.type)) {
    const a = p.missions.active, m = Mis.MISSIONS[a.id];
    if (a.progress >= m.need) { UI.toast('Missão concluída! Volte ao quadro da vila.', 'blue'); sfx('mission'); }
  }
}

// ----------------------------- COMBATE -----------------------------
function tryAttack() {
  if (pl.atkT > 0) return;
  pl.atkT = P.attackCd; pl.swingT = 0.16;
  const target = nearestEnemy(pl.x, pl.y, P.attackRange + 50);
  if (target) pl.ang = Math.atan2(target.y - pl.y, target.x - pl.x);
  sfx('slash');
  let hitAny = false;
  for (const e of enemies) {
    if (e.dead) continue;
    const dx = e.x - pl.x, dy = e.y - pl.y, dist = Math.hypot(dx, dy) - e.r;
    if (dist > P.attackRange) continue;
    const diff = Math.abs(((Math.atan2(dy, dx) - pl.ang + Math.PI * 3) % (Math.PI * 2)) - Math.PI);
    if (diff > 1.2 && dist > 8) continue;
    const crit = Math.random() < 0.1;
    const dmg = Math.max(1, Math.round(d.dmg * (0.9 + Math.random() * 0.2) * (crit ? 1.8 : 1)));
    hitEnemy(e, dmg, crit);
    hitAny = true;
  }
  if (hitAny) { pl.sinceCombat = 0; cam.shake = Math.max(cam.shake, 3); }
}

function tryJutsu() {
  if (pl.jutsuT > 0) return;
  if (pl.chakra < P.jutsuCost) { UI.toast('Chakra insuficiente', 'red'); sfx('error'); return; }
  pl.chakra -= P.jutsuCost; pl.jutsuT = P.jutsuCd;
  const target = nearestEnemy(pl.x, pl.y, 420);
  if (target) pl.ang = Math.atan2(target.y - pl.y, target.x - pl.x);
  shots.push({ x: pl.x + Math.cos(pl.ang) * 20, y: pl.y + Math.sin(pl.ang) * 20, vx: Math.cos(pl.ang) * P.jutsuSpeed, vy: Math.sin(pl.ang) * P.jutsuSpeed, t: 0.9, trail: [] });
  sfx('jutsu');
}

function hitEnemy(e, dmg, crit) {
  floater(e.x, e.y - e.r - 8, (crit ? 'CRÍTICO ' : '') + dmg, crit ? '#ffcf4a' : '#ffffff', crit);
  sfx(crit ? 'crit' : 'hit');
  burst(e.x, e.y, crit ? '#ffcf4a' : '#9bd1ff', 6);
  if (damageEnemy(e, dmg, pl.x, pl.y)) onEnemyKilled(e);
}

function hurtPlayer(e, raw) {
  if (pl.dead || !playing) return;
  const dmg = Math.max(1, Math.round(raw * d.defMult * (0.9 + Math.random() * 0.2)));
  pl.hp -= dmg; pl.hurtT = 0.25; pl.sinceCombat = 0;
  cam.shake = Math.max(cam.shake, 6);
  floater(pl.x, pl.y - 34, '-' + dmg, '#ff6b81');
  sfx('hurt');
  if (pl.hp <= 0) die();
}

function die() {
  pl.hp = 0; pl.dead = true;
  sfx('die');
  const lost = Math.floor(p.coins * P.deathCoinLoss);
  if (lost > 0) addCoins(p, -lost);
  save();
  setTimeout(() => UI.openDeath(lost, respawn), 700);
}
function respawn() {
  pl.dead = false; pl.x = world.spawn.x; pl.y = world.spawn.y;
  pl.hp = d.maxHp; pl.chakra = d.maxChakra;
  shots = [];
  save();
}

// ----------------------------- MISSÕES -----------------------------
const nearBoard = () => Math.hypot(pl.x - world.board.x, pl.y - world.board.y) < CFG.boardRange;
const misApi = {
  accept(id) {
    if (!nearBoard()) return;
    const r = Mis.accept(p, id);
    if (r.ok) { sfx('mission'); UI.toast('Missão aceita: ' + Mis.MISSIONS[id].title, 'blue'); save(); UI.closeModal(); }
    else { UI.toast(r.msg, 'red'); sfx('error'); }
  },
  finish() {
    if (!nearBoard()) return;
    const r = Mis.finish(p);
    if (!r) return;
    sfx('mission');
    UI.toast(`Missão entregue! +${r.xp} XP · +${r.coins} moedas`, 'gold');
    UI.closeModal();
    grantCoins(r.coins, pl.x, pl.y);
    grantXp(r.xp, pl.x, pl.y - 20);
    save();
  },
  abandon() { Mis.abandon(p); UI.toast('Missão abandonada'); save(); UI.closeModal(); },
};

// ------------------------------ SALVAR ------------------------------
function save(manual) {
  if (!p || slot < 0) return;
  if (!pl.dead) p.pos = { x: Math.round(pl.x), y: Math.round(pl.y) };
  const ok = saveProfile(slot, p);
  if (manual) UI.toast(ok ? 'Progresso salvo ✔' : 'Salvo só nesta sessão (armazenamento bloqueado)', ok ? 'blue' : 'red');
}
addEventListener('visibilitychange', () => { if (document.hidden && playing) save(); });
addEventListener('pagehide', () => { if (playing) save(); });

// ----------------------------- EFEITOS -----------------------------
function floater(x, y, text, color, big) { floaters.push({ x, y, text, color, t: 1, big }); }
function burst(x, y, color, n) {
  for (let i = 0; i < n; i++) {
    const a = Math.random() * 6.283, s = 60 + Math.random() * 160;
    parts.push({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, t: 0.4 + Math.random() * 0.4, color });
  }
  if (parts.length > 400) parts.splice(0, parts.length - 400);
}

// ------------------------------ UPDATE ------------------------------
function update(dt) {
  time += dt;
  if (UI.isModalOpen()) { clearPressed(); return; } // jogo pausa com janela aberta

  if (consume('attrs')) { openAttrs(); return; }
  if (consume('missions')) { UI.openMissions(p, nearBoard(), misApi); return; }

  pl.atkT = Math.max(0, pl.atkT - dt); pl.swingT = Math.max(0, pl.swingT - dt);
  pl.jutsuT = Math.max(0, pl.jutsuT - dt); pl.hurtT = Math.max(0, pl.hurtT - dt);
  pl.sinceCombat += dt;

  if (!pl.dead) {
    const dir = moveDir();
    if (dir.x || dir.y) {
      move(pl, dir.x * d.speed * dt, dir.y * d.speed * dt);
      pl.ang = Math.atan2(dir.y, dir.x);
      pl.walk += dt * d.speed / 20;
    }
    if (consume('attack') || isHeld('attack')) tryAttack();
    if (consume('jutsu')) tryJutsu();
    const near = nearBoard();
    $('bInteract').style.display = near ? 'flex' : 'none';
    if (consume('interact') && near) UI.openMissions(p, true, misApi);

    pl.chakra = Math.min(d.maxChakra, pl.chakra + (P.chakraRegen + p.attrs.chakra * P.chakraRegenPerPt) * dt);
    if (pl.sinceCombat > P.hpRegenDelay) pl.hp = Math.min(d.maxHp, pl.hp + d.maxHp * P.hpRegenPct * dt);
    if (inVillage(pl.x, pl.y)) pl.hp = Math.min(d.maxHp, pl.hp + d.maxHp * 0.1 * dt);

    if (Mis.checkPickup(p, pl.x, pl.y)) {
      sfx('pickup'); burst(pl.x, pl.y, '#ffcf4a', 14);
      const a = p.missions.active, m = Mis.MISSIONS[a.id];
      UI.toast(`Pergaminho encontrado (${a.progress}/${m.need})`, 'gold');
      if (a.progress >= m.need) { UI.toast('Missão concluída! Volte ao quadro da vila.', 'blue'); sfx('mission'); }
      save();
    }
  }
  clearPressed();

  updateEnemies(dt, pl, { hurtPlayer });

  // jutsus
  for (const s of shots) {
    s.trail.push({ x: s.x, y: s.y }); if (s.trail.length > 8) s.trail.shift();
    s.x += s.vx * dt; s.y += s.vy * dt; s.t -= dt;
    for (const e of enemies) {
      if (e.dead || s.t <= 0) continue;
      if (Math.hypot(e.x - s.x, e.y - s.y) < e.r + 10) {
        const crit = Math.random() < 0.1;
        hitEnemy(e, Math.round(d.jutsuDmg * (0.9 + Math.random() * 0.2) * (crit ? 1.8 : 1)), crit);
        burst(s.x, s.y, '#3fa9ff', 12);
        s.t = 0; pl.sinceCombat = 0;
      }
    }
    if (s.t > 0 && projBlocked(s)) { s.t = 0; burst(s.x, s.y, '#3fa9ff', 6); }
  }
  shots = shots.filter((s) => s.t > 0);
  for (const f of floaters) { f.t -= dt; f.y -= 34 * dt; }
  floaters = floaters.filter((f) => f.t > 0);
  for (const q of parts) { q.x += q.vx * dt; q.y += q.vy * dt; q.vx *= 0.9; q.vy *= 0.9; q.t -= dt; }
  parts = parts.filter((q) => q.t > 0);

  // região atual
  const key = inVillage(pl.x, pl.y) ? 'vila' : 'nv' + levelAt(pl.x, pl.y);
  if (key !== zoneKey) {
    if (zoneKey) UI.showZone(key === 'vila' ? 'VILA DA NÉVOA · ZONA SEGURA' : `FLORESTA DA NÉVOA · INIMIGOS NV ${levelAt(pl.x, pl.y)}`);
    zoneKey = key;
  }

  saveT += dt;
  if (saveT > CFG.autosaveEvery) { saveT = 0; save(); }
}
// jutsu passa por cima da água, mas bate em árvores, casas e na borda do mapa
function projBlocked(s) {
  if (s.x < 0 || s.y < 0 || s.x > world.w || s.y > world.h) return true;
  for (const h of world.houses) if (s.x > h.x && s.x < h.x + h.w && s.y > h.y && s.y < h.y + h.h) return true;
  return treeHit(s);
}
function treeHit(s) {
  for (const t of world.trees) if (Math.abs(t.x - s.x) < 40 && Math.abs(t.y - s.y) < 40 && Math.hypot(t.x - s.x, t.y - s.y) < t.r * 0.45 + 2) return true;
  return false;
}

// ------------------------------ DESENHO ------------------------------
function render() {
  const z = cam.zoom * dpr;
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.fillStyle = '#0b0a1a'; ctx.fillRect(0, 0, cv.width, cv.height);
  if (!p) return;
  cam.x = pl.x - cam.w / 2; cam.y = pl.y - cam.h / 2;
  cam.x = Math.max(0, Math.min(world.w - cam.w, cam.x));
  cam.y = Math.max(0, Math.min(world.h - cam.h, cam.y));
  if (cam.shake > 0) { cam.x += (Math.random() - 0.5) * cam.shake; cam.y += (Math.random() - 0.5) * cam.shake; cam.shake *= 0.85; if (cam.shake < 0.3) cam.shake = 0; }
  ctx.setTransform(z, 0, 0, z, 0, 0);

  drawGround(ctx, cam, time);
  Mis.drawScrolls(ctx, cam, time);
  drawEnemies(ctx, cam, time);
  drawPlayer();
  for (const s of shots) {
    s.trail.forEach((t, i) => {
      ctx.fillStyle = `rgba(63,169,255,${(i / s.trail.length) * 0.4})`;
      ctx.beginPath(); ctx.arc(t.x - cam.x, t.y - cam.y, 4 + i, 0, 7); ctx.fill();
    });
    const x = s.x - cam.x, y = s.y - cam.y;
    const g = ctx.createRadialGradient(x, y, 1, x, y, 20);
    g.addColorStop(0, '#ffffff'); g.addColorStop(0.35, '#7bc4ff'); g.addColorStop(1, 'rgba(63,169,255,0)');
    ctx.fillStyle = g; ctx.beginPath(); ctx.arc(x, y, 20, 0, 7); ctx.fill();
  }
  for (const q of parts) {
    ctx.globalAlpha = Math.min(1, q.t * 2); ctx.fillStyle = q.color;
    ctx.fillRect(q.x - cam.x - 2, q.y - cam.y - 2, 4, 4);
  }
  ctx.globalAlpha = 1;
  drawCanopy(ctx, cam, time);
  ctx.textAlign = 'center';
  for (const f of floaters) {
    ctx.globalAlpha = Math.min(1, f.t * 2);
    ctx.font = `700 ${f.big ? 20 : 16}px Rajdhani, sans-serif`;
    ctx.fillStyle = '#000'; ctx.fillText(f.text, f.x - cam.x + 1, f.y - cam.y + 1);
    ctx.fillStyle = f.color; ctx.fillText(f.text, f.x - cam.x, f.y - cam.y);
  }
  ctx.globalAlpha = 1;
  drawPointer();

  // névoa nas bordas
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  const W = cv.width, H = cv.height;
  const g = ctx.createRadialGradient(W / 2, H / 2, Math.min(W, H) * 0.35, W / 2, H / 2, Math.max(W, H) * 0.75);
  g.addColorStop(0, 'rgba(11,10,26,0)'); g.addColorStop(1, 'rgba(11,10,26,.65)');
  ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
}

function drawPlayer() {
  if (pl.dead) return;
  const x = pl.x - cam.x, y = pl.y - cam.y;
  const moving = pl.walk % 1000;
  const bob = Math.sin(moving) * 2;
  const fx = Math.cos(pl.ang) >= 0 ? 1 : -1;
  ctx.fillStyle = 'rgba(0,0,0,.35)';
  ctx.beginPath(); ctx.ellipse(x, y + 13, 15, 6, 0, 0, 7); ctx.fill();
  // aura de chakra
  const aura = ctx.createRadialGradient(x, y - 4, 4, x, y - 4, 34);
  aura.addColorStop(0, 'rgba(63,169,255,.25)'); aura.addColorStop(1, 'rgba(63,169,255,0)');
  ctx.fillStyle = aura; ctx.beginPath(); ctx.arc(x, y - 4, 34, 0, 7); ctx.fill();
  // cachecol esvoaçante
  ctx.strokeStyle = '#9b5cff'; ctx.lineWidth = 5; ctx.lineCap = 'round';
  ctx.beginPath(); ctx.moveTo(x - fx * 6, y - 2 + bob);
  ctx.quadraticCurveTo(x - fx * 18, y - 6 + Math.sin(time * 8) * 4, x - fx * 28, y + 2 + Math.sin(time * 6) * 5); ctx.stroke();
  // corpo
  ctx.fillStyle = pl.hurtT > 0 ? '#ff9aae' : '#1e2f6e';
  ctx.beginPath(); ctx.arc(x, y - 4 + bob, 15, 0, 7); ctx.fill();
  ctx.strokeStyle = '#3fa9ff'; ctx.lineWidth = 2; ctx.stroke();
  // faixa ninja
  ctx.fillStyle = '#2a2250'; ctx.fillRect(x - 15, y - 14 + bob, 30, 6);
  ctx.fillStyle = '#c9d6ff'; ctx.fillRect(x + fx * 2 - 5, y - 14 + bob, 10, 6);
  // olhos
  ctx.fillStyle = '#e9f4ff';
  ctx.fillRect(x + fx * 4 - 2, y - 6 + bob, 4, 3); ctx.fillRect(x + fx * 10 - 2, y - 6 + bob, 3, 3);
  // golpe
  if (pl.swingT > 0) {
    const k = 1 - pl.swingT / 0.16;
    ctx.strokeStyle = `rgba(200,180,255,${1 - k})`; ctx.lineWidth = 4;
    ctx.beginPath(); ctx.arc(x, y - 4, P.attackRange - 8, pl.ang - 1.1 + k * 0.4, pl.ang + 1.1 + k * 0.4); ctx.stroke();
    ctx.strokeStyle = `rgba(63,169,255,${0.6 * (1 - k)})`; ctx.lineWidth = 10;
    ctx.beginPath(); ctx.arc(x, y - 4, P.attackRange - 16, pl.ang - 0.9, pl.ang + 0.9); ctx.stroke();
  }
}

// seta indicando o próximo objetivo (pergaminho ou quadro para entregar)
function drawPointer() {
  let tx = null, ty = null;
  if (Mis.isComplete(p)) { tx = world.board.x; ty = world.board.y; }
  else if (Mis.scrolls.length) {
    let bd = 1e9;
    for (const s of Mis.scrolls) { const dd = Math.hypot(s.x - pl.x, s.y - pl.y); if (dd < bd) { bd = dd; tx = s.x; ty = s.y; } }
  }
  if (tx === null) return;
  const dx = tx - pl.x, dy = ty - pl.y, dist = Math.hypot(dx, dy);
  if (dist < 160) return;
  const a = Math.atan2(dy, dx);
  const x = pl.x - cam.x + Math.cos(a) * 54, y = pl.y - cam.y - 4 + Math.sin(a) * 54;
  ctx.save(); ctx.translate(x, y); ctx.rotate(a);
  ctx.fillStyle = '#ffcf4a'; ctx.globalAlpha = 0.6 + Math.sin(time * 5) * 0.3;
  ctx.beginPath(); ctx.moveTo(10, 0); ctx.lineTo(-6, -7); ctx.lineTo(-2, 0); ctx.lineTo(-6, 7); ctx.closePath(); ctx.fill();
  ctx.restore();
}

// ------------------------------- LAÇO -------------------------------
let lastT = performance.now();
function frame(now) {
  const dt = Math.min(0.05, (now - lastT) / 1000); lastT = now;
  if (playing) {
    update(dt);
    UI.updateHud(p, d, pl);
    UI.updateTracker(p);
    miniT -= dt;
    if (miniT <= 0) { miniT = 0.15; UI.drawMini(miniBase, world, pl, Mis.scrolls); }
  }
  render();
  requestAnimationFrame(frame);
}

// ------------------------- BOTÕES DO HUD -------------------------
function openAttrs() {
  UI.openAttrs(p, (alloc) => {
    const oldMax = d.maxHp, oldCk = d.maxChakra;
    const r = spendPoints(p, alloc); // validação central
    if (r.ok) {
      d = derive(p);
      pl.hp = Math.min(d.maxHp, pl.hp + (d.maxHp - oldMax));
      pl.chakra = Math.min(d.maxChakra, pl.chakra + (d.maxChakra - oldCk));
      sfx('mission'); UI.toast('Atributos distribuídos!', 'blue');
      save();
    }
    return r;
  });
}
$('bAttr').addEventListener('click', () => { if (playing && !UI.isModalOpen()) { sfx('click'); openAttrs(); } });
$('bMis').addEventListener('click', () => { if (playing && !UI.isModalOpen()) { sfx('click'); UI.openMissions(p, nearBoard(), misApi); } });
$('bMenu').addEventListener('click', () => {
  if (!playing || UI.isModalOpen()) return;
  sfx('click');
  UI.openPause(p, {
    muted: () => muted,
    toggleMute: () => { setMuted(!muted); try { localStorage.setItem('nevoa-azul:mute', muted ? '1' : '0'); } catch (e) { /* ok */ } },
    save: () => save(true),
    exit: () => { save(); showMenu(); },
  });
});
addEventListener('keydown', (e) => {
  if (e.code === 'Escape' && UI.isModalOpen() && !$('modal').dataset.lock) UI.closeModal();
});

// ------------------------------- MENU -------------------------------
function showMenu() {
  playing = false; p = null; slot = -1;
  ['hud', 'touch', 'keys'].forEach((id) => $(id).classList.add('hidden'));
  $('menu').classList.remove('hidden');
  const list = [];
  for (let i = 0; i < SLOTS; i++) list.push(loadProfile(i));
  UI.renderMenu(list, {
    onNew: (i) => UI.openNewName((name) => { const np = newProfile(name); saveProfile(i, np); start(i, { p: np }, true); }),
    onPlay: (i) => start(i, list[i]),
    onDelete: (i) => UI.openConfirm('Apagar este ninja? Todo o progresso dele será perdido.', 'Apagar', () => { deleteProfile(i); showMenu(); }),
  });
  if (!storageWorks()) $('menuNote').textContent = 'Aviso: este navegador bloqueou o salvamento. O progresso vale só enquanto a página estiver aberta.';
}

function start(i, loaded, isNew) {
  slot = i; p = loaded.p; d = derive(p);
  Mis.restore(p);
  const pos = p.pos && !solidAt(p.pos.x, p.pos.y, P.radius) ? p.pos : world.spawn;
  pl.x = pos.x; pl.y = pos.y; pl.hp = d.maxHp; pl.chakra = d.maxChakra; pl.dead = false;
  pl.atkT = pl.jutsuT = 0; shots = []; floaters = []; parts = [];
  zoneKey = ''; saveT = 0;
  UI.resetHudCache();
  $('menu').classList.add('hidden');
  $('hud').classList.remove('hidden');
  $('touch').classList.remove('hidden');
  if (matchMedia('(hover: hover) and (pointer: fine)').matches) $('keys').classList.remove('hidden');
  playing = true;
  if (isNew) {
    UI.toast(`Bem-vindo, ${p.name}! Vá ao quadro "!" para pegar uma missão.`, 'blue');
  } else {
    UI.toast(`Bem-vindo de volta, ${p.name}!`, 'blue');
  }
  if (loaded.restored) UI.toast('Save danificado: carregamos a cópia de segurança.', 'red');
  if (p.repaired) { UI.toast('Atributos inválidos detectados: pontos devolvidos.', 'red'); delete p.repaired; save(); }
  if (p.points > 0) setTimeout(() => playing && UI.toast(`Você tem ${p.points} pontos de atributo para distribuir!`, 'gold'), 1600);
}

// ------------------------------- INÍCIO -------------------------------
try { setMuted(localStorage.getItem('nevoa-azul:mute') === '1'); } catch (e) { /* ok */ }
resize();
generate();
initEnemies();
miniBase = buildMini(240);
initInput();
showMenu();
requestAnimationFrame(frame);

// Modo app (PWA): funciona offline quando instalado. Não roda dentro do Claude.
if ('serviceWorker' in navigator && location.protocol === 'https:' && !/claude|anthropic/.test(location.hostname)) {
  navigator.serviceWorker.register('sw.js').catch(() => {});
}

// Ganchos de teste: só existem rodando no próprio computador (localhost)
if (/^(localhost|127\.0\.0\.1)$/.test(location.hostname)) {
  window.__nevoa = { get p() { return p; }, get d() { return d; }, pl, enemies, world, grantXp: (n) => grantXp(n), save };
}
