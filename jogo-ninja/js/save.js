// =====================================================================
// save.js — SALVAMENTO DOS PERFIS (3 espaços)
//
// Cada perfil é salvo com uma assinatura (hash). Se alguém editar o
// save na mão, a assinatura não bate e o jogo usa a cópia de segurança.
// Ao carregar, o perfil ainda passa por sanitize() (stats.js).
// Obs.: num jogo 100% local isso dificulta trapaças simples, mas não é
// uma proteção total — ela só existe com servidor (versão online).
// =====================================================================
import { sanitize } from './stats.js';

export const SLOTS = 3;
const PREFIX = 'nevoa-azul:v1:slot';
const SALT = 'nv@az#2026:caminho-ninja';
const mem = {}; // usado se o navegador bloquear o localStorage

const store = {
  get(k) { try { return localStorage.getItem(k); } catch (e) { return mem[k] ?? null; } },
  set(k, v) { try { localStorage.setItem(k, v); return true; } catch (e) { mem[k] = v; return false; } },
  del(k) { try { localStorage.removeItem(k); } catch (e) { /* sem acesso */ } delete mem[k]; },
};

function hash(s) { // FNV-1a 32 bits
  let h = 2166136261;
  for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); }
  return (h >>> 0).toString(36);
}
function pack(p) {
  const d = JSON.stringify(p);
  return JSON.stringify({ d, h: hash(SALT + d) });
}
function unpack(str) {
  if (!str) return null;
  try {
    const o = JSON.parse(str);
    if (typeof o.d !== 'string' || o.h !== hash(SALT + o.d)) return { bad: true };
    const p = sanitize(JSON.parse(o.d));
    return p ? { p } : { bad: true };
  } catch (e) { return { bad: true }; }
}

/** Salva o perfil. Antes, guarda a versão anterior como backup. */
export function saveProfile(slot, p) {
  const k = PREFIX + slot;
  const prev = store.get(k);
  const cur = unpack(prev);
  if (cur && cur.p) store.set(k + ':bak', prev);
  const copy = { ...p };
  delete copy.repaired;
  return store.set(k, pack(copy));
}

/** Carrega: { p } | { p, restored:true } | { bad:true } | null (vazio) */
export function loadProfile(slot) {
  const k = PREFIX + slot;
  const a = unpack(store.get(k));
  if (a && a.p) return { p: a.p };
  const b = unpack(store.get(k + ':bak'));
  if (b && b.p) return { p: b.p, restored: true };
  if (a && a.bad) return { bad: true };
  return null;
}

export function deleteProfile(slot) {
  store.del(PREFIX + slot);
  store.del(PREFIX + slot + ':bak');
}

export function storageWorks() {
  try { localStorage.setItem('nv-test', '1'); localStorage.removeItem('nv-test'); return true; }
  catch (e) { return false; }
}
