// =====================================================================
// stats.js — NÚCLEO DA PROGRESSÃO (perfil, XP, níveis, moedas, atributos)
//
// Regra de ouro: NENHUMA outra parte do jogo altera level, xp, coins,
// points ou attrs diretamente. Tudo passa por estas funções, que validam
// os valores. Quando o jogo ganhar um servidor (versão online), estas
// mesmas regras são as que rodam no servidor.
// =====================================================================
import { CFG } from './config.js';

export const ATTR_KEYS = ['forca', 'defesa', 'vida', 'chakra', 'velocidade'];

/** Cria um perfil novo com os valores iniciais. */
export function newProfile(name) {
  return {
    v: CFG.version,
    name: cleanName(name),
    level: CFG.start.level,
    xp: CFG.start.xp,
    coins: CFG.start.coins,
    points: 0,
    attrs: { forca: 0, defesa: 0, vida: 0, chakra: 0, velocidade: 0 },
    missions: { active: null, done: {} },
    stats: { kills: 0 },
    pos: null,
    created: Date.now(),
  };
}

export function cleanName(n) {
  const s = String(n || '').replace(/[\u0000-\u001f<>]/g, '').replace(/\s+/g, ' ').trim().slice(0, 16);
  return s || 'Ninja';
}

/** Valores derivados dos atributos (o que realmente afeta o jogo). */
export function derive(p) {
  const a = p.attrs, P = CFG.player;
  return {
    maxHp: P.baseHp + a.vida * P.hpPerVida,
    maxChakra: P.baseChakra + a.chakra * P.chakraPerPt,
    dmg: P.baseDmg + a.forca * P.dmgPerForca,
    jutsuDmg: 18 + a.chakra * 2 + a.forca,
    speed: Math.min(P.maxSpeed, P.baseSpeed + a.velocidade * P.speedPerPt),
    defMult: 100 / (100 + a.defesa * P.defK), // multiplicador do dano recebido
  };
}

/**
 * Adiciona XP. Sobe quantos níveis forem necessários.
 * Cada nível dá CFG.pointsPerLevel pontos de atributo.
 * @returns número de níveis ganhos
 */
export function addXp(p, amount) {
  amount = Math.floor(Number(amount));
  if (!Number.isFinite(amount) || amount <= 0 || p.level >= CFG.maxLevel) return 0;
  let gained = 0;
  p.xp += amount;
  while (p.level < CFG.maxLevel && p.xp >= CFG.xpToNext(p.level)) {
    p.xp -= CFG.xpToNext(p.level);
    p.level += 1;
    p.points += CFG.pointsPerLevel;
    gained += 1;
  }
  if (p.level >= CFG.maxLevel) p.xp = 0;
  return gained;
}

/** Soma (ou subtrai) moedas. Nunca deixa o saldo negativo. */
export function addCoins(p, n) {
  n = Math.floor(Number(n));
  if (!Number.isFinite(n) || n === 0) return false;
  if (p.coins + n < 0) return false;
  p.coins += n;
  return true;
}

/**
 * Distribui pontos de atributo. Recebe { forca: 2, vida: 3, ... }.
 * Valida: atributos existentes, inteiros >= 0, total <= pontos disponíveis.
 */
export function spendPoints(p, alloc) {
  if (!alloc || typeof alloc !== 'object') return { ok: false, msg: 'Pedido inválido' };
  let total = 0;
  for (const k of Object.keys(alloc)) {
    if (!ATTR_KEYS.includes(k)) return { ok: false, msg: 'Atributo inválido' };
    const v = alloc[k];
    if (!Number.isInteger(v) || v < 0) return { ok: false, msg: 'Valor inválido' };
    total += v;
  }
  if (total === 0) return { ok: false, msg: 'Distribua pelo menos 1 ponto' };
  if (total > p.points) return { ok: false, msg: 'Pontos insuficientes' };
  for (const k of Object.keys(alloc)) p.attrs[k] += alloc[k];
  p.points -= total;
  return { ok: true };
}

/**
 * Limpa e confere um perfil carregado do armazenamento.
 * Corrige tipos, limites e a regra principal:
 *   soma dos atributos + pontos livres = (nível - 1) × pontos por nível
 * Se a regra não fechar (dado alterado), os pontos são devolvidos.
 */
export function sanitize(raw) {
  if (!raw || typeof raw !== 'object') return null;
  const int = (v, min, max) => {
    const n = Math.floor(Number(v));
    return Number.isFinite(n) ? Math.max(min, Math.min(max, n)) : min;
  };
  const p = newProfile(raw.name);
  p.level = int(raw.level, 1, CFG.maxLevel);
  p.xp = int(raw.xp, 0, Math.max(0, CFG.xpToNext(p.level) - 1));
  p.coins = int(raw.coins, 0, 1e9);
  p.points = int(raw.points, 0, 1e6);
  for (const k of ATTR_KEYS) p.attrs[k] = int(raw.attrs && raw.attrs[k], 0, 1e6);

  const expected = (p.level - 1) * CFG.pointsPerLevel;
  const used = ATTR_KEYS.reduce((s, k) => s + p.attrs[k], 0);
  if (used + p.points !== expected) {
    for (const k of ATTR_KEYS) p.attrs[k] = 0;
    p.points = expected;
    p.repaired = true;
  }

  const m = raw.missions || {};
  if (m.active && typeof m.active.id === 'string') {
    p.missions.active = { id: m.active.id, progress: int(m.active.progress, 0, 1000) };
  }
  if (m.done && typeof m.done === 'object') {
    for (const [k, v] of Object.entries(m.done)) p.missions.done[String(k)] = int(v, 0, 1e6);
  }
  p.stats.kills = int(raw.stats && raw.stats.kills, 0, 1e9);
  if (raw.pos && Number.isFinite(raw.pos.x) && Number.isFinite(raw.pos.y)) {
    p.pos = { x: raw.pos.x, y: raw.pos.y };
  }
  p.created = int(raw.created, 0, 1e15) || Date.now();
  return p;
}
