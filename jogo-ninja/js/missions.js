// =====================================================================
// missions.js — MISSÕES do quadro da vila
// O progresso é contado pelo próprio jogo (abates reais e itens coletados);
// a recompensa só é entregue quando o objetivo está completo.
// =====================================================================
import { world, mulberry32, solidAt } from './world.js';

export const MISSIONS = {
  m_bandidos: {
    title: 'Limpar a estrada',
    desc: 'Bandidos da Névoa estão atacando viajantes. Derrote 5 deles.',
    kind: 'kill', target: 'bandido', need: 5, xp: 80, coins: 40,
  },
  m_espiritos: {
    title: 'Sombras no rio',
    desc: 'Espíritos Sombrios surgiram perto do rio. Derrote 4 deles.',
    kind: 'kill', target: 'espirito', need: 4, xp: 110, coins: 55,
  },
  m_pergaminhos: {
    title: 'Pergaminhos perdidos',
    desc: 'O mensageiro perdeu 3 pergaminhos fora da vila. Encontre todos.',
    kind: 'collect', need: 3, xp: 90, coins: 45,
  },
};

/** Recompensa cresce com o nível do jogador e com quantas vezes já completou. */
export function reward(id, p) {
  const m = MISSIONS[id];
  const done = p.missions.done[id] || 0;
  const rep = 1 + 0.25 * Math.min(done, 8);
  return {
    xp: Math.round(m.xp * rep * (1 + 0.15 * (p.level - 1))),
    coins: Math.round(m.coins * rep),
  };
}

export let scrolls = []; // pergaminhos no chão (só existem com a missão ativa)

function placeScrolls(p) {
  const m = p.missions.active;
  scrolls = [];
  if (!m || MISSIONS[m.id].kind !== 'collect') return;
  const rnd = mulberry32(9001 + (p.missions.done[m.id] || 0) * 17 + p.created % 1000);
  const V = world.village;
  const all = [];
  let guard = 0;
  while (all.length < MISSIONS[m.id].need && guard++ < 2000) {
    const a = rnd() * 6.283, d = V.r + 350 + rnd() * 900;
    const x = V.x + Math.cos(a) * d, y = V.y + Math.sin(a) * d;
    if (solidAt(x, y, 20) || all.some((s) => Math.hypot(s.x - x, s.y - y) < 400)) continue;
    all.push({ x, y });
  }
  scrolls = all.slice(m.progress); // os já coletados não reaparecem
}

export function restore(p) {
  if (p.missions.active && !MISSIONS[p.missions.active.id]) p.missions.active = null;
  if (p.missions.active) {
    p.missions.active.progress = Math.min(p.missions.active.progress, MISSIONS[p.missions.active.id].need);
  }
  placeScrolls(p);
}

export function accept(p, id) {
  if (!MISSIONS[id]) return { ok: false, msg: 'Missão desconhecida' };
  if (p.missions.active) return { ok: false, msg: 'Você já tem uma missão ativa' };
  p.missions.active = { id, progress: 0 };
  placeScrolls(p);
  return { ok: true };
}

export function abandon(p) {
  p.missions.active = null;
  scrolls = [];
}

/** Chamado quando o jogador derrota um inimigo. Retorna true se avançou. */
export function onKill(p, type) {
  const a = p.missions.active;
  if (!a) return false;
  const m = MISSIONS[a.id];
  if (m.kind === 'kill' && m.target === type && a.progress < m.need) { a.progress++; return true; }
  return false;
}

/** Coleta pergaminhos encostando neles. */
export function checkPickup(p, x, y) {
  const a = p.missions.active;
  if (!a || MISSIONS[a.id].kind !== 'collect') return false;
  for (let i = 0; i < scrolls.length; i++) {
    if (Math.hypot(scrolls[i].x - x, scrolls[i].y - y) < 34) {
      scrolls.splice(i, 1);
      a.progress = Math.min(MISSIONS[a.id].need, a.progress + 1);
      return true;
    }
  }
  return false;
}

export function isComplete(p) {
  const a = p.missions.active;
  return !!a && a.progress >= MISSIONS[a.id].need;
}

/** Entrega a missão. Só funciona se estiver completa. Retorna a recompensa. */
export function finish(p) {
  if (!isComplete(p)) return null;
  const id = p.missions.active.id;
  const r = reward(id, p);
  p.missions.done[id] = (p.missions.done[id] || 0) + 1;
  p.missions.active = null;
  scrolls = [];
  return { id, ...r };
}

export function drawScrolls(ctx, cam, time) {
  for (const s of scrolls) {
    const x = s.x - cam.x, y = s.y - cam.y + Math.sin(time * 3 + s.x) * 3;
    if (x < -40 || y < -40 || x > cam.w + 40 || y > cam.h + 40) continue;
    const g = ctx.createRadialGradient(x, y, 2, x, y, 30);
    g.addColorStop(0, 'rgba(255,207,74,.5)'); g.addColorStop(1, 'rgba(255,207,74,0)');
    ctx.fillStyle = g; ctx.fillRect(x - 30, y - 30, 60, 60);
    ctx.fillStyle = '#e8dcc0'; ctx.fillRect(x - 10, y - 5, 20, 10);
    ctx.fillStyle = '#8a2b3c'; ctx.fillRect(x - 12, y - 6, 4, 12); ctx.fillRect(x + 8, y - 6, 4, 12);
  }
}
