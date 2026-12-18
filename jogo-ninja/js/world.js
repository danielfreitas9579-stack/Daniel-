// =====================================================================
// world.js — MUNDO ABERTO: terreno, rio, lago, vila, árvores, colisão
// O mapa é gerado sempre igual a partir de uma "semente" (seed).
// =====================================================================
import { CFG } from './config.js';

export function mulberry32(a) {
  return function () {
    a |= 0; a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export const T = { GRASS: 0, GRASS2: 1, WATER: 2, PATH: 3, SAND: 4, TOWN: 5, BRIDGE: 6, FLOWER: 7 };

const W = CFG.world;
const TS = W.tile;
const COLS = Math.ceil(W.w / TS), ROWS = Math.ceil(W.h / TS);
const V = W.village;

export const world = {
  w: W.w, h: W.h, ts: TS, cols: COLS, rows: ROWS,
  tiles: new Uint8Array(COLS * ROWS),
  trees: [],           // { x, y, r }
  houses: [],          // { x, y, w, h, color }
  lanterns: [],        // { x, y }
  board: { x: V.x + 70, y: V.y + 50 },
  village: V,
  spawn: { x: V.x, y: V.y + 140 },
  treeGrid: new Map(), // grade espacial para colisão rápida
};

const riverX = (y) => W.w * 0.78 + Math.sin(y / 300) * 120 + Math.sin(y / 97) * 30;
const lake = { x: W.w * 0.2, y: W.h * 0.8, r: 330 };

function setTile(c, r, t) { if (c >= 0 && r >= 0 && c < COLS && r < ROWS) world.tiles[r * COLS + c] = t; }
export function tileAt(x, y) {
  const c = Math.floor(x / TS), r = Math.floor(y / TS);
  if (c < 0 || r < 0 || c >= COLS || r >= ROWS) return T.WATER;
  return world.tiles[r * COLS + c];
}

export function generate() {
  const rnd = mulberry32(W.seed);
  // 1) grama, rio, lago, areia
  for (let r = 0; r < ROWS; r++) {
    for (let c = 0; c < COLS; c++) {
      const x = c * TS + TS / 2, y = r * TS + TS / 2;
      let t = rnd() < 0.25 ? T.GRASS2 : (rnd() < 0.04 ? T.FLOWER : T.GRASS);
      const dr = Math.abs(x - riverX(y));
      const dl = Math.hypot(x - lake.x, y - lake.y);
      if (dr < 70 || dl < lake.r) t = T.WATER;
      else if (dr < 120 || dl < lake.r + 50) t = T.SAND;
      world.tiles[r * COLS + c] = t;
    }
  }
  // 2) vila (chão de pedra)
  const vc = Math.floor(V.x / TS), vr = Math.floor(V.y / TS), vrad = Math.ceil(V.r / TS);
  for (let r = vr - vrad; r <= vr + vrad; r++)
    for (let c = vc - vrad; c <= vc + vrad; c++)
      if (Math.hypot(c - vc, r - vr) <= vrad - 0.5) setTile(c, r, T.TOWN);
  // 3) estradas em cruz saindo da vila (com pontes sobre a água)
  for (let c = 0; c < COLS; c++) for (const rr of [vr, vr + 1]) {
    const cur = world.tiles[rr * COLS + c];
    if (cur === T.TOWN) continue;
    setTile(c, rr, cur === T.WATER ? T.BRIDGE : T.PATH);
  }
  for (let r = 0; r < ROWS; r++) for (const cc of [vc, vc + 1]) {
    const cur = world.tiles[r * COLS + cc];
    if (cur === T.TOWN || cur === T.BRIDGE) continue;
    setTile(cc, r, cur === T.WATER ? T.BRIDGE : T.PATH);
  }
  // 4) casas da vila
  const colors = ['#7a3b52', '#3b4f7a', '#5a3b7a', '#3b6a7a'];
  [[-250, -230, 150, 110], [90, -240, 170, 120], [-270, 110, 150, 120], [110, 120, 170, 120]]
    .forEach(([dx, dy, w, h], i) => world.houses.push({ x: V.x + dx, y: V.y + dy, w, h, color: colors[i] }));
  // 5) lanternas
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * Math.PI * 2 + Math.PI / 8;
    world.lanterns.push({ x: V.x + Math.cos(a) * (V.r - 50), y: V.y + Math.sin(a) * (V.r - 50) });
  }
  // 6) árvores: uma tentativa por célula de 128 px
  const step = 128;
  for (let y = step / 2; y < W.h; y += step) {
    for (let x = step / 2; x < W.w; x += step) {
      if (rnd() > 0.42) continue;
      const tx = x + (rnd() - 0.5) * 90, ty = y + (rnd() - 0.5) * 90;
      const t = tileAt(tx, ty);
      if (t !== T.GRASS && t !== T.GRASS2 && t !== T.FLOWER) continue;
      if (Math.hypot(tx - V.x, ty - V.y) < V.r + 60) continue;
      if (nearRoad(tx, ty, 60)) continue;
      addTree(tx, ty, 18 + rnd() * 10);
    }
  }
}
function nearRoad(x, y, m) {
  const rx = Math.floor(V.x / TS) * TS, ry = Math.floor(V.y / TS) * TS;
  return (x > rx - m && x < rx + 2 * TS + m) || (y > ry - m && y < ry + 2 * TS + m);
}
function addTree(x, y, r) {
  const tr = { x, y, r };
  world.trees.push(tr);
  const k = gkey(x, y);
  if (!world.treeGrid.has(k)) world.treeGrid.set(k, []);
  world.treeGrid.get(k).push(tr);
}
const gkey = (x, y) => (Math.floor(x / 128) << 16) | Math.floor(y / 128);

/** Árvores perto de (x, y), para colisão e desenho. */
export function treesNear(x, y) {
  const out = [], gx = Math.floor(x / 128), gy = Math.floor(y / 128);
  for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) {
    const a = world.treeGrid.get(((gx + i) << 16) | (gy + j));
    if (a) out.push(...a);
  }
  return out;
}

/** true se um círculo (x, y, r) bate em algo sólido. */
export function solidAt(x, y, r) {
  if (x < r || y < r || x > W.w - r || y > W.h - r) return true;
  for (const [ox, oy] of [[0, 0], [r, 0], [-r, 0], [0, r], [0, -r]])
    if (tileAt(x + ox * 0.8, y + oy * 0.8) === T.WATER) return true;
  for (const t of treesNear(x, y)) {
    const tr = t.r * 0.45 + r; // só o tronco bloqueia
    if ((x - t.x) ** 2 + (y - t.y) ** 2 < tr * tr) return true;
  }
  for (const h of world.houses)
    if (x + r > h.x && x - r < h.x + h.w && y + r > h.y && y - r < h.y + h.h) return true;
  const b = world.board;
  if (Math.abs(x - b.x) < 24 + r && Math.abs(y - b.y) < 8 + r) return true;
  return false;
}

/** Move um círculo deslizando nas paredes (eixos separados). */
export function move(e, dx, dy) {
  if (dx && !solidAt(e.x + dx, e.y, e.r)) e.x += dx;
  if (dy && !solidAt(e.x, e.y + dy, e.r)) e.y += dy;
}

export function inVillage(x, y) { return Math.hypot(x - V.x, y - V.y) < V.r; }

// ------------------------------- DESENHO -------------------------------
const COL = {
  [T.GRASS]: '#16233a', [T.GRASS2]: '#18273f', [T.FLOWER]: '#16233a', [T.WATER]: '#0d2a52',
  [T.PATH]: '#2b2840', [T.SAND]: '#2a2a3e', [T.TOWN]: '#26223c', [T.BRIDGE]: '#4a3428',
};

export function drawGround(ctx, cam, time) {
  const c0 = Math.max(0, Math.floor(cam.x / TS)), r0 = Math.max(0, Math.floor(cam.y / TS));
  const c1 = Math.min(COLS - 1, Math.floor((cam.x + cam.w) / TS)), r1 = Math.min(ROWS - 1, Math.floor((cam.y + cam.h) / TS));
  for (let r = r0; r <= r1; r++) {
    for (let c = c0; c <= c1; c++) {
      const t = world.tiles[r * COLS + c];
      const x = c * TS - cam.x, y = r * TS - cam.y;
      ctx.fillStyle = COL[t];
      ctx.fillRect(x, y, TS + 1, TS + 1);
      const h = (c * 73856093) ^ (r * 19349663);
      if (t === T.WATER) {
        ctx.fillStyle = 'rgba(90,160,255,.10)';
        const o = Math.sin(time * 1.5 + c * 0.7 + r) * 8;
        ctx.fillRect(x + 10 + o, y + 20, 22, 2);
        ctx.fillRect(x + 30 - o, y + 44, 18, 2);
      } else if (t === T.FLOWER) {
        ctx.fillStyle = (h & 1) ? '#9b5cff' : '#3fa9ff';
        for (let i = 0; i < 4; i++) ctx.fillRect(x + ((h >> (i * 4)) & 47) + 6, y + ((h >> (i * 3 + 2)) & 47) + 6, 3, 3);
      } else if (t === T.GRASS || t === T.GRASS2) {
        ctx.fillStyle = 'rgba(120,170,255,.06)';
        ctx.fillRect(x + (h & 31) + 8, y + ((h >> 5) & 31) + 8, 2, 6);
        ctx.fillRect(x + ((h >> 10) & 31) + 20, y + ((h >> 15) & 31) + 16, 2, 5);
      } else if (t === T.TOWN) {
        ctx.strokeStyle = 'rgba(155,92,255,.10)';
        ctx.strokeRect(x + 2, y + 2, TS - 4, TS - 4);
      } else if (t === T.BRIDGE) {
        ctx.fillStyle = '#5c4232';
        for (let i = 0; i < TS; i += 12) ctx.fillRect(x, y + i, TS, 8);
      } else if (t === T.PATH) {
        ctx.fillStyle = 'rgba(255,255,255,.03)';
        ctx.fillRect(x + (h & 40), y + ((h >> 6) & 40), 10, 6);
      }
    }
  }
  // casas
  for (const h of world.houses) {
    if (!onScreen(cam, h.x, h.y, h.w, h.h + 40)) continue;
    const x = h.x - cam.x, y = h.y - cam.y;
    ctx.fillStyle = 'rgba(0,0,0,.35)'; ctx.fillRect(x + 8, y + 10, h.w, h.h);
    ctx.fillStyle = '#1d1b30'; ctx.fillRect(x, y, h.w, h.h);
    ctx.fillStyle = h.color; ctx.fillRect(x - 8, y - 14, h.w + 16, 34); // telhado
    ctx.fillStyle = 'rgba(255,255,255,.08)'; ctx.fillRect(x - 8, y - 14, h.w + 16, 6);
    ctx.fillStyle = '#ffcf4a'; ctx.globalAlpha = 0.75;
    ctx.fillRect(x + 18, y + 40, 22, 18); ctx.fillRect(x + h.w - 40, y + 40, 22, 18);
    ctx.globalAlpha = 1;
    ctx.fillStyle = '#3a2a22'; ctx.fillRect(x + h.w / 2 - 14, y + h.h - 40, 28, 40);
  }
  // quadro de missões
  const b = world.board;
  if (onScreen(cam, b.x - 40, b.y - 60, 80, 80)) {
    const x = b.x - cam.x, y = b.y - cam.y;
    ctx.fillStyle = '#3a2a22'; ctx.fillRect(x - 22, y - 6, 6, 16); ctx.fillRect(x + 16, y - 6, 6, 16);
    ctx.fillStyle = '#5c4232'; ctx.fillRect(x - 28, y - 46, 56, 42);
    ctx.fillStyle = '#e8dcc0'; ctx.fillRect(x - 22, y - 40, 20, 14); ctx.fillRect(x + 2, y - 38, 20, 16); ctx.fillRect(x - 12, y - 22, 22, 12);
    ctx.fillStyle = '#ffcf4a'; ctx.font = 'bold 22px Rajdhani, sans-serif'; ctx.textAlign = 'center';
    ctx.globalAlpha = 0.6 + Math.sin(time * 4) * 0.4;
    ctx.fillText('!', x, y - 54);
    ctx.globalAlpha = 1;
  }
}

/** Copas das árvores e lanternas (desenhadas por cima dos personagens). */
export function drawCanopy(ctx, cam, time) {
  for (const t of world.trees) {
    if (!onScreen(cam, t.x - t.r * 2, t.y - t.r * 2.6, t.r * 4, t.r * 4)) continue;
    const x = t.x - cam.x, y = t.y - cam.y;
    ctx.fillStyle = 'rgba(0,0,0,.3)';
    ctx.beginPath(); ctx.ellipse(x + 6, y + 8, t.r * 1.3, t.r * 0.6, 0, 0, 7); ctx.fill();
    ctx.fillStyle = '#3a2a2a'; ctx.fillRect(x - 4, y - 8, 8, 16);
    const sway = Math.sin(time + t.x) * 2;
    ctx.fillStyle = '#123b3a';
    ctx.beginPath(); ctx.arc(x + sway, y - t.r * 0.9, t.r * 1.25, 0, 7); ctx.fill();
    ctx.fillStyle = '#185049';
    ctx.beginPath(); ctx.arc(x + sway - t.r * 0.3, y - t.r * 1.2, t.r * 0.8, 0, 7); ctx.fill();
  }
  for (const l of world.lanterns) {
    if (!onScreen(cam, l.x - 60, l.y - 60, 120, 120)) continue;
    const x = l.x - cam.x, y = l.y - cam.y;
    const g = ctx.createRadialGradient(x, y - 22, 2, x, y - 22, 60);
    g.addColorStop(0, 'rgba(255,190,90,.35)'); g.addColorStop(1, 'rgba(255,190,90,0)');
    ctx.fillStyle = g; ctx.fillRect(x - 60, y - 82, 120, 120);
    ctx.fillStyle = '#2a2236'; ctx.fillRect(x - 2, y - 20, 4, 24);
    ctx.fillStyle = '#ff8a3d'; ctx.fillRect(x - 7, y - 32, 14, 14);
  }
}

export function onScreen(cam, x, y, w, h) {
  return x + w > cam.x && y + h > cam.y && x < cam.x + cam.w && y < cam.y + cam.h;
}

/** Minimapa (desenhado uma vez). */
export function buildMini(size) {
  const cv = document.createElement('canvas');
  cv.width = cv.height = size;
  const g = cv.getContext('2d');
  const sx = size / COLS;
  const MC = { ...COL, [T.GRASS]: '#1c2d4a', [T.GRASS2]: '#1c2d4a', [T.FLOWER]: '#1c2d4a', [T.WATER]: '#1d5aa8', [T.PATH]: '#4a4466', [T.TOWN]: '#6a4aa8', [T.BRIDGE]: '#7a5a40', [T.SAND]: '#33334d' };
  for (let r = 0; r < ROWS; r++) for (let c = 0; c < COLS; c++) {
    g.fillStyle = MC[world.tiles[r * COLS + c]];
    g.fillRect(c * sx, r * sx, sx + 0.5, sx + 0.5);
  }
  g.fillStyle = '#0f3d36';
  for (const t of world.trees) g.fillRect(t.x / W.w * size - 0.5, t.y / W.h * size - 0.5, 1.2, 1.2);
  return cv;
}
