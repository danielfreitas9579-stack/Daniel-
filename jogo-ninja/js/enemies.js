// =====================================================================
// enemies.js — INIMIGOS: zonas de spawn, nível por distância, IA, desenho
// Quanto mais longe da vila, mais forte o inimigo (e mais XP ele dá).
// =====================================================================
import { CFG } from './config.js';
import { world, mulberry32, solidAt, move, inVillage, onScreen } from './world.js';

export const enemies = [];
const zones = [];
let nextId = 1;

/** Nível do inimigo de acordo com a distância da vila. */
export function levelAt(x, y) {
  const V = world.village;
  const d = Math.max(0, Math.hypot(x - V.x, y - V.y) - V.r);
  return 1 + Math.floor(d / CFG.enemyScale.levelEvery);
}

export function initEnemies() {
  const rnd = mulberry32(CFG.world.seed * 31);
  const V = world.village;
  let tries = 0;
  while (zones.length < CFG.spawn.zones && tries++ < 5000) {
    const x = 150 + rnd() * (world.w - 300), y = 150 + rnd() * (world.h - 300);
    if (Math.hypot(x - V.x, y - V.y) < V.r + 280) continue;
    if (solidAt(x, y, 30)) continue;
    if (zones.some((z) => Math.hypot(z.x - x, z.y - y) < 380)) continue;
    // espíritos aparecem mais do lado leste (perto do rio) e nas zonas distantes
    const type = (x > world.w * 0.6 || levelAt(x, y) >= 4) && rnd() < 0.7 ? 'espirito' : (rnd() < 0.25 ? 'espirito' : 'bandido');
    zones.push({ x, y, type, lvl: levelAt(x, y) });
  }
  for (const z of zones) for (let i = 0; i < CFG.spawn.perZone; i++) spawn(z, rnd);
}

function spawn(z, rnd = Math.random) {
  const base = CFG.enemies[z.type], S = CFG.enemyScale;
  const L = z.lvl, k = L - 1;
  let x = z.x, y = z.y;
  for (let t = 0; t < 20; t++) {
    const a = rnd() * 6.283, d = rnd() * 120;
    const nx = z.x + Math.cos(a) * d, ny = z.y + Math.sin(a) * d;
    if (!solidAt(nx, ny, base.radius)) { x = nx; y = ny; break; }
  }
  const e = {
    id: nextId++, type: z.type, name: base.name, zone: z, lvl: L,
    x, y, r: base.radius,
    maxHp: Math.round(base.hp * (1 + S.hp * k)),
    dmg: Math.round(base.dmg * (1 + S.dmg * k)),
    speed: base.speed, aggro: base.aggro, range: base.range, atkCd: base.atkCd,
    xp: Math.round(base.xp * (1 + S.xp * k)),
    coins: [Math.round(base.coins[0] * (1 + S.coins * k)), Math.round(base.coins[1] * (1 + S.coins * k))],
    state: 'idle', atkT: 0.5, hitT: 0, dead: false, respawnT: 0,
    wanderT: rnd() * 3, tx: x, ty: y, face: 1, phase: rnd() * 6,
  };
  e.hp = e.maxHp;
  enemies.push(e);
  return e;
}

/** Aplica dano a um inimigo. Retorna true se ele morreu. */
export function damageEnemy(e, dmg, fromX, fromY) {
  if (e.dead) return false;
  e.hp -= dmg;
  e.hitT = 0.15;
  e.state = 'chase';
  // empurrão leve
  const a = Math.atan2(e.y - fromY, e.x - fromX);
  move(e, Math.cos(a) * 14, Math.sin(a) * 14);
  if (e.hp <= 0) {
    e.hp = 0; e.dead = true; e.respawnT = CFG.spawn.respawn;
    return true;
  }
  return false;
}

export function updateEnemies(dt, player, hooks) {
  for (const e of enemies) {
    if (e.dead) {
      e.respawnT -= dt;
      if (e.respawnT <= 0 && Math.hypot(player.x - e.zone.x, player.y - e.zone.y) > 450) {
        const i = enemies.indexOf(e);
        enemies.splice(i, 1);
        spawn(e.zone);
      }
      continue;
    }
    e.hitT = Math.max(0, e.hitT - dt);
    e.atkT = Math.max(0, e.atkT - dt);
    e.phase += dt;
    const dP = Math.hypot(player.x - e.x, player.y - e.y);
    const dHome = Math.hypot(e.x - e.zone.x, e.y - e.zone.y);
    const playerSafe = player.dead || inVillage(player.x, player.y);

    if (e.state === 'return') {
      if (dHome < 60) { e.state = 'idle'; }
    } else if (!playerSafe && dP < e.aggro) {
      e.state = 'chase';
    } else if (e.state === 'chase' && (playerSafe || dP > e.aggro * 1.6)) {
      e.state = 'return';
    }
    if (dHome > CFG.spawn.leash) e.state = 'return';

    let mx = 0, my = 0, sp = e.speed;
    if (e.state === 'chase') {
      if (dP > e.range + player.r) { mx = player.x - e.x; my = player.y - e.y; }
      else if (e.atkT <= 0) {
        e.atkT = e.atkCd;
        e.lunge = 0.15;
        hooks.hurtPlayer(e, e.dmg);
      }
    } else if (e.state === 'return') {
      mx = e.zone.x - e.x; my = e.zone.y - e.y; sp *= 1.3;
      e.hp = Math.min(e.maxHp, e.hp + e.maxHp * 0.5 * dt); // cura voltando
    } else {
      e.wanderT -= dt;
      if (e.wanderT <= 0) {
        e.wanderT = 2 + Math.random() * 3;
        const a = Math.random() * 6.283, d = Math.random() * 140;
        e.tx = e.zone.x + Math.cos(a) * d; e.ty = e.zone.y + Math.sin(a) * d;
      }
      if (Math.hypot(e.tx - e.x, e.ty - e.y) > 8) { mx = e.tx - e.x; my = e.ty - e.y; sp *= 0.4; }
    }
    e.lunge = Math.max(0, (e.lunge || 0) - dt);
    const m = Math.hypot(mx, my);
    if (m > 0.01) {
      if (mx) e.face = mx > 0 ? 1 : -1;
      move(e, (mx / m) * sp * dt, (my / m) * sp * dt);
    }
  }
  // separação para não empilharem
  for (let i = 0; i < enemies.length; i++) {
    const a = enemies[i]; if (a.dead) continue;
    for (let j = i + 1; j < enemies.length; j++) {
      const b = enemies[j]; if (b.dead) continue;
      const dx = b.x - a.x, dy = b.y - a.y, min = a.r + b.r;
      const d2 = dx * dx + dy * dy;
      if (d2 > 0 && d2 < min * min) {
        const d = Math.sqrt(d2), p = (min - d) / 2;
        move(a, (-dx / d) * p, (-dy / d) * p);
        move(b, (dx / d) * p, (dy / d) * p);
      }
    }
  }
}

export function drawEnemies(ctx, cam, time) {
  for (const e of enemies) {
    if (e.dead || !onScreen(cam, e.x - 40, e.y - 60, 80, 100)) continue;
    const x = e.x - cam.x, y = e.y - cam.y;
    ctx.fillStyle = 'rgba(0,0,0,.35)';
    ctx.beginPath(); ctx.ellipse(x, y + e.r * 0.8, e.r, e.r * 0.4, 0, 0, 7); ctx.fill();
    const flash = e.hitT > 0;
    if (e.type === 'bandido') {
      const bob = Math.sin(e.phase * 8) * (e.state === 'idle' ? 0.5 : 2);
      ctx.fillStyle = flash ? '#fff' : '#3a1f2b';
      ctx.beginPath(); ctx.arc(x, y - 4 + bob, e.r, 0, 7); ctx.fill();
      ctx.fillStyle = flash ? '#fff' : '#8a2b3c'; // bandana
      ctx.fillRect(x - e.r, y - 12 + bob, e.r * 2, 6);
      ctx.fillRect(x - e.r * e.face - (e.face > 0 ? 10 : -4), y - 12 + bob, 6, 12);
      ctx.fillStyle = '#ff4d6d'; // olhos
      ctx.fillRect(x + e.face * 4 - 2, y - 6 + bob, 4, 3);
      ctx.fillRect(x + e.face * 10 - 2, y - 6 + bob, 3, 3);
      if (e.lunge > 0) { // golpe
        ctx.strokeStyle = 'rgba(255,120,140,.9)'; ctx.lineWidth = 3;
        ctx.beginPath(); ctx.arc(x + e.face * 14, y - 4, 16, -1, 1); ctx.stroke();
      }
    } else {
      const fl = Math.sin(e.phase * 3) * 4;
      const g = ctx.createRadialGradient(x, y - 8 + fl, 2, x, y - 8 + fl, e.r * 2.2);
      g.addColorStop(0, flash ? 'rgba(255,255,255,.9)' : 'rgba(180,120,255,.85)');
      g.addColorStop(1, 'rgba(120,60,255,0)');
      ctx.fillStyle = g;
      ctx.beginPath(); ctx.arc(x, y - 8 + fl, e.r * 2.2, 0, 7); ctx.fill();
      ctx.fillStyle = flash ? '#fff' : '#2a1a4a';
      ctx.beginPath(); ctx.arc(x, y - 8 + fl, e.r * 0.8, 0, 7); ctx.fill();
      ctx.fillStyle = '#7ef0ff';
      ctx.fillRect(x - 5, y - 11 + fl, 3, 4); ctx.fillRect(x + 2, y - 11 + fl, 3, 4);
      if (e.lunge > 0) {
        ctx.strokeStyle = 'rgba(160,110,255,.9)'; ctx.lineWidth = 3;
        ctx.beginPath(); ctx.arc(x, y - 8, e.r * 2.4, 0, 7); ctx.stroke();
      }
    }
    // barra de vida + nível
    const bw = 38, pct = e.hp / e.maxHp;
    ctx.fillStyle = 'rgba(0,0,0,.6)'; ctx.fillRect(x - bw / 2, y - e.r - 22, bw, 5);
    ctx.fillStyle = '#ff4d6d'; ctx.fillRect(x - bw / 2, y - e.r - 22, bw * pct, 5);
    ctx.font = '700 11px Rajdhani, sans-serif'; ctx.textAlign = 'center';
    ctx.fillStyle = e.state === 'chase' ? '#ff9aae' : '#c9c3ff';
    ctx.fillText('Nv ' + e.lvl, x, y - e.r - 26);
  }
}

/** Inimigo vivo mais próximo dentro do raio. */
export function nearestEnemy(x, y, maxD) {
  let best = null, bd = maxD;
  for (const e of enemies) {
    if (e.dead) continue;
    const d = Math.hypot(e.x - x, e.y - y) - e.r;
    if (d < bd) { bd = d; best = e; }
  }
  return best;
}
