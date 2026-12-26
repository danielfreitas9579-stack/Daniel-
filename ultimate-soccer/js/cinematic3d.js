// Cena cinematográfica 3D do CHUTE FORTE (Three.js).
// Estádio, personagens montados em 3D com material de desenho animado (toon + contorno),
// animação de preparação, aura, carga da bola, chute em câmera lenta, câmera que segue
// a bola, goleiro tentando defender e o resultado (gol ou defesa).
import * as THREE from '../vendor/three.module.min.js';
import { CHARS, POWERS } from './data.js';
import { sfx } from './audio.js';

const V3 = THREE.Vector3;
const rand = (a, b) => a + Math.random() * (b - a);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const easeOut = (t) => 1 - Math.pow(1 - clamp(t, 0, 1), 3);
const easeIn = (t) => Math.pow(clamp(t, 0, 1), 3);
const easeInOut = (t) => { t = clamp(t, 0, 1); return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2; };
const rgb = (hex) => { const c = new THREE.Color(hex); c.convertLinearToSRGB(); return [c.r, c.g, c.b]; };

const GOAL_Z = -28, POST_X = 3.8, BAR_Y = 2.6, NET_Z = -30.2;

let S = null;          // estado da cena (criado uma vez)

// ====================================================================== texturas
function canvasTex(w, h, draw, srgb = true) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  draw(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c);
  if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

function gradientMap() {
  const t = canvasTex(4, 1, (g) => {
    ['#5a5a5a', '#9c9c9c', '#dcdcdc', '#ffffff'].forEach((c, i) => { g.fillStyle = c; g.fillRect(i, 0, 1, 1); });
  }, false);
  t.minFilter = t.magFilter = THREE.NearestFilter; t.generateMipmaps = false;
  return t;
}

function softTex() {
  return canvasTex(64, 64, (g) => {
    const r = g.createRadialGradient(32, 32, 0, 32, 32, 32);
    r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(0.3, 'rgba(255,255,255,0.75)');
    r.addColorStop(0.65, 'rgba(255,255,255,0.18)'); r.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = r; g.fillRect(0, 0, 64, 64);
  }, false);
}

function smokeTex() {
  return canvasTex(64, 64, (g) => {
    for (let i = 0; i < 9; i++) {
      const x = 32 + rand(-10, 10), y = 32 + rand(-10, 10), rr = rand(12, 20);
      const r = g.createRadialGradient(x, y, 0, x, y, rr);
      r.addColorStop(0, 'rgba(255,255,255,0.55)'); r.addColorStop(1, 'rgba(255,255,255,0)');
      g.fillStyle = r; g.fillRect(0, 0, 64, 64);
    }
  }, false);
}

function fieldTex(size) {
  // área de 80 x 80 m: x de -40 a 40, z de -36 a 44
  return canvasTex(size, size, (g, w) => {
    const m = w / 80, Z = (z) => (z + 36) * m, X = (x) => (x + 40) * m;
    for (let i = 0; i < 16; i++) { g.fillStyle = i % 2 ? '#2f8f45' : '#287d3c'; g.fillRect(0, i * 5 * m, w, 5 * m); }
    for (let i = 0; i < 2500; i++) { g.fillStyle = `rgba(${Math.random() < 0.5 ? '0,30,0' : '180,255,160'},0.06)`; g.fillRect(Math.random() * w, Math.random() * w, 2, 2); }
    g.strokeStyle = 'rgba(255,255,255,0.92)'; g.lineWidth = 0.14 * m;
    g.beginPath(); g.moveTo(X(-34), Z(GOAL_Z)); g.lineTo(X(34), Z(GOAL_Z)); g.stroke();
    g.beginPath(); g.moveTo(X(-34), Z(GOAL_Z)); g.lineTo(X(-34), Z(44)); g.moveTo(X(34), Z(GOAL_Z)); g.lineTo(X(34), Z(44)); g.stroke();
    g.strokeRect(X(-20), Z(GOAL_Z), 40 * m, 16.5 * m);
    g.strokeRect(X(-9), Z(GOAL_Z), 18 * m, 5.5 * m);
    g.fillStyle = '#fff'; g.beginPath(); g.arc(X(0), Z(GOAL_Z + 11), 0.25 * m, 0, 7); g.fill();
    g.beginPath(); g.arc(X(0), Z(GOAL_Z + 11), 9 * m, 0.93, Math.PI - 0.93); g.stroke();
    g.beginPath(); g.moveTo(X(-34), Z(26)); g.lineTo(X(34), Z(26)); g.stroke();
    g.beginPath(); g.arc(X(0), Z(26), 9 * m, Math.PI, 0); g.stroke();
  });
}

function crowdTex() {
  return canvasTex(512, 160, (g, w, h) => {
    g.fillStyle = '#141a2e'; g.fillRect(0, 0, w, h);
    const cols = ['#ff7a12', '#2b6bff', '#c4121e', '#f2f2f2', '#ffd23a', '#2f9a3a', '#8f5bff', '#1b1b24'];
    for (let row = 0; row < 10; row++) {
      for (let i = 0; i < 46; i++) {
        const x = i * 11.2 + (row % 2) * 5 + rand(-1.5, 1.5), y = 10 + row * 15;
        g.fillStyle = cols[Math.floor(Math.random() * cols.length)];
        g.fillRect(x - 3.5, y + 2, 7, 8);
        g.fillStyle = ['#f3c9a5', '#d9a47e', '#8a5a3a', '#f1d0b5'][Math.floor(Math.random() * 4)];
        g.beginPath(); g.arc(x, y, 2.8, 0, 7); g.fill();
      }
    }
  });
}

function adTex(team0, team1) {
  return canvasTex(1024, 64, (g, w, h) => {
    const items = [['NARUTO ULTIMATE SOCCER', '#ff7a12', '#10131f'], [team0.name.toUpperCase(), '#ffffff', team0.color], ['JOGO DE FÃ', '#10131f', '#ffd23a'], [team1.name.toUpperCase(), '#ffffff', team1.color]];
    const bw = w / items.length;
    items.forEach(([t, fg, bg], i) => {
      g.fillStyle = bg; g.fillRect(i * bw, 0, bw, h);
      g.fillStyle = fg; g.font = '900 34px "Russo One", Arial Black, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
      g.fillText(t, i * bw + bw / 2, h / 2 + 2, bw - 20);
    });
  });
}

function ballTex() {
  return canvasTex(256, 128, (g, w, h) => {
    g.fillStyle = '#f6f6f6'; g.fillRect(0, 0, w, h);
    g.fillStyle = '#151a26';
    const spots = [[0.1, 0.5], [0.35, 0.5], [0.6, 0.5], [0.85, 0.5], [0.22, 0.12], [0.72, 0.12], [0.22, 0.88], [0.72, 0.88], [0.47, 0.15], [0.47, 0.85], [0.97, 0.15], [0.97, 0.85]];
    for (const [u, v] of spots) {
      g.beginPath();
      for (let k = 0; k < 5; k++) { const a = k / 5 * Math.PI * 2 - Math.PI / 2; g.lineTo(u * w + Math.cos(a) * 15, v * h + Math.sin(a) * 15 * (1 - Math.abs(v - 0.5))); }
      g.closePath(); g.fill();
    }
  });
}

function plateTex(scratched) {
  return canvasTex(128, 48, (g, w, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, '#eef2f8'); gr.addColorStop(1, '#8a94a6');
    g.fillStyle = gr; g.fillRect(0, 0, w, h);
    g.strokeStyle = '#3a4252'; g.lineWidth = 3;
    g.beginPath();   // símbolo em espiral (genérico)
    for (let a = 0; a < 9; a += 0.2) { const r = 2 + a * 1.6; g.lineTo(64 + Math.cos(a) * r, 24 + Math.sin(a) * r * 0.8); }
    g.stroke();
    g.beginPath(); g.moveTo(78, 12); g.lineTo(90, 34); g.lineTo(70, 33); g.stroke();
    if (scratched) { g.strokeStyle = '#20242e'; g.lineWidth = 4; g.beginPath(); g.moveTo(34, 10); g.lineTo(96, 38); g.stroke(); }
    for (const x of [8, 120]) { g.fillStyle = '#596274'; g.beginPath(); g.arc(x, 24, 3, 0, 7); g.fill(); }
  });
}

function cloakTex() {
  return canvasTex(512, 256, (g, w, h) => {
    g.fillStyle = '#121218'; g.fillRect(0, 0, w, h);
    const cloud = (x, y, s) => {
      g.fillStyle = '#f2f2f2';
      for (const [dx, dy, r] of [[0, 0, 1], [1.1, -0.35, 0.85], [2.0, 0.1, 0.8], [0.9, 0.35, 0.8]]) { g.beginPath(); g.arc(x + dx * s, y + dy * s, r * s + 3, 0, 7); g.fill(); }
      g.fillStyle = '#c4121e';
      for (const [dx, dy, r] of [[0, 0, 1], [1.1, -0.35, 0.85], [2.0, 0.1, 0.8], [0.9, 0.35, 0.8]]) { g.beginPath(); g.arc(x + dx * s, y + dy * s, r * s, 0, 7); g.fill(); }
    };
    for (const [x, y, s] of [[40, 70, 16], [210, 150, 18], [360, 60, 15], [120, 200, 14], [430, 190, 16], [290, 230, 12]]) cloud(x, y, s);
    g.fillStyle = '#c4121e'; g.fillRect(0, 0, w, 6);
  });
}

// rosto em textura: olhos de anime, sobrancelhas, boca e marcas de cada personagem
function faceTex(c, power) {
  return canvasTex(256, 256, (g) => {
    const ex = c.extras || {};
    const eyeY = 122, EX = [92, 164];
    const type = c.eyeType;
    const drawEye = (x, right) => {
      if (type === 'kakashi' && !right && !power) {   // olho coberto pela bandana
        return;
      }
      const small = type === 'small';
      const rx = small ? 11 : (type === 'round' ? 17 : 16), ry = small ? 9 : (type === 'round' ? 19 : 19);
      g.fillStyle = '#ffffff'; g.beginPath(); g.ellipse(x, eyeY, rx, ry, 0, 0, 7); g.fill();
      let iris = c.eye, pupil = '#101018';
      if (power && c.power === 'rasengan') { iris = '#ff5a12'; }
      if (power && type === 'kakashi' && !right) iris = '#d81e2c';
      const irx = small ? 3 : (type === 'round' ? 5 : 10), iry = small ? 3 : (type === 'round' ? 5 : 14);
      if (type === 'byakugan') {
        g.fillStyle = '#d8d4ee'; g.beginPath(); g.ellipse(x, eyeY + 2, 11, 14, 0, 0, 7); g.fill();
        if (power) { g.strokeStyle = 'rgba(120,110,170,0.8)'; g.lineWidth = 2; for (let k = 0; k < 5; k++) { g.beginPath(); g.moveTo(x + (right ? 16 : -16), eyeY - 6 + k * 4); g.lineTo(x + (right ? 32 : -32), eyeY - 14 + k * 7); g.stroke(); } }
      } else {
        const gr = g.createLinearGradient(0, eyeY - iry, 0, eyeY + iry);
        gr.addColorStop(0, shade(iris, -0.45)); gr.addColorStop(1, iris);
        g.fillStyle = gr; g.beginPath(); g.ellipse(x, eyeY + 2, irx, iry, 0, 0, 7); g.fill();
        if (type === 'rinnegan') {
          g.strokeStyle = '#3a2a5a'; g.lineWidth = 1.6;
          for (const r of [3, 6.5, 10]) { g.beginPath(); g.ellipse(x, eyeY + 2, r * 0.8, r * 1.1, 0, 0, 7); g.stroke(); }
        } else if (type === 'sharingan' || (power && type === 'kakashi' && !right)) {
          g.fillStyle = '#101018'; g.beginPath(); g.arc(x, eyeY + 2, 3.2, 0, 7); g.fill();
          g.strokeStyle = '#101018'; g.lineWidth = 1.2; g.beginPath(); g.ellipse(x, eyeY + 2, 6.5, 8.5, 0, 0, 7); g.stroke();
          if (power && (c.power === 'amaterasu' || c.power === 'susanoo')) {
            g.fillStyle = '#101018';   // padrão em lâminas
            for (let k = 0; k < 3; k++) { const a = k * 2.094; g.beginPath(); g.ellipse(x + Math.cos(a) * 4.5, eyeY + 2 + Math.sin(a) * 6, 2.4, 5.5, a + 0.6, 0, 7); g.fill(); }
          } else {
            for (let k = 0; k < 3; k++) { const a = k * 2.094 + 0.4; g.beginPath(); g.arc(x + Math.cos(a) * 6.5, eyeY + 2 + Math.sin(a) * 8.5, 1.9, 0, 7); g.fill(); }
          }
        } else if (power && c.power === 'rasengan') {
          g.fillStyle = '#101018'; g.beginPath(); g.ellipse(x, eyeY + 2, 2.2, 10, 0, 0, 7); g.fill();     // pupila em fenda
        } else if (!(power && c.power === 'konoha')) {
          g.fillStyle = pupil; g.beginPath(); g.ellipse(x, eyeY + 3, irx * 0.45, iry * 0.5, 0, 0, 7); g.fill();
        }
        if (!(power && c.power === 'konoha')) {
          g.fillStyle = '#ffffff'; g.beginPath(); g.arc(x - irx * 0.35, eyeY - iry * 0.35, Math.max(1.5, irx * 0.28), 0, 7); g.fill();
        }
      }
      if (type === 'gaara') { g.strokeStyle = '#1a1018'; g.lineWidth = 5; g.beginPath(); g.ellipse(x, eyeY, rx + 3, ry + 3, 0, 0, 7); g.stroke(); }
      // contorno e cílio superior
      g.strokeStyle = '#141018'; g.lineWidth = 2.5; g.beginPath(); g.ellipse(x, eyeY, rx, ry, 0, Math.PI, 2 * Math.PI); g.stroke();
      g.lineWidth = 5; g.beginPath(); g.ellipse(x, eyeY - 1, rx + 1, ry, 0, Math.PI * 1.08, Math.PI * 1.92); g.stroke();
    };
    drawEye(EX[0], false); drawEye(EX[1], true);
    if (power && type !== 'byakugan') {         // brilho nos olhos
      g.globalCompositeOperation = 'lighter';
      for (const x of EX) { const r = g.createRadialGradient(x, eyeY, 0, x, eyeY, 26); r.addColorStop(0, 'rgba(255,255,255,0.0)'); r.addColorStop(0.6, hexA(c.aura, 0.25)); r.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = r; g.fillRect(x - 30, eyeY - 30, 60, 60); }
      g.globalCompositeOperation = 'source-over';
    }
    // sobrancelhas
    g.strokeStyle = ex.brows ? '#0a0a0e' : shade(c.hair, -0.35); g.lineCap = 'round';
    g.lineWidth = ex.brows ? 12 : 4;
    if (type !== 'gaara') {
      const angry = power ? 8 : 2;
      g.beginPath(); g.moveTo(EX[0] - 16, 90 - angry * 0.2); g.lineTo(EX[0] + 14, 92 + angry); g.stroke();
      if (type !== 'kakashi') { g.beginPath(); g.moveTo(EX[1] + 16, 90 - angry * 0.2); g.lineTo(EX[1] - 14, 92 + angry); g.stroke(); }
    }
    // nariz
    g.strokeStyle = 'rgba(120,70,50,0.5)'; g.lineWidth = 2; g.beginPath(); g.moveTo(128, 158); g.lineTo(125, 168); g.stroke();
    // marcas
    if (ex.whiskers) {
      g.strokeStyle = '#5a3420'; g.lineWidth = power ? 4 : 2.6;
      for (const sx of [-1, 1]) for (let w = 0; w < 3; w++) { g.beginPath(); g.moveTo(128 + sx * 40, 158 + w * 9); g.lineTo(128 + sx * 66, 154 + w * 11); g.stroke(); }
    }
    if (ex.lines) { g.strokeStyle = '#6a4a3a'; g.lineWidth = 2; for (const x of EX) { g.beginPath(); g.moveTo(x + (x < 128 ? 10 : -10), eyeY + 18); g.lineTo(x + (x < 128 ? 12 : -12), eyeY + 34); g.stroke(); } }
    if (ex.gills) { g.strokeStyle = '#3a5a7a'; g.lineWidth = 2.5; for (const x of EX) for (let k = 0; k < 3; k++) { g.beginPath(); g.moveTo(x - 10 + k * 8, eyeY + 24); g.lineTo(x - 13 + k * 8, eyeY + 36); g.stroke(); } }
    if (ex.tattoo) { g.strokeStyle = '#c8331f'; g.lineWidth = 4; const x = 172, y = 62; g.beginPath(); g.moveTo(x - 10, y); g.lineTo(x + 10, y); g.moveTo(x, y - 10); g.lineTo(x, y + 12); g.moveTo(x - 8, y + 6); g.lineTo(x - 3, y + 12); g.moveTo(x + 8, y + 6); g.lineTo(x + 3, y + 12); g.stroke(); }
    if (ex.piercings) { g.fillStyle = '#c8ccd6'; for (const [x, y] of [[128, 140], [128, 150], [118, 205], [138, 205], [62, 110], [194, 110]]) { g.beginPath(); g.arc(x, y, 3, 0, 7); g.fill(); } }
    // boca ou máscara
    if (ex.mask) {
      g.fillStyle = c.suit; g.beginPath(); g.moveTo(0, 150); g.quadraticCurveTo(128, 140, 256, 150); g.lineTo(256, 256); g.lineTo(0, 256); g.fill();
      g.strokeStyle = 'rgba(0,0,0,0.3)'; g.lineWidth = 2; g.beginPath(); g.moveTo(128, 150); g.lineTo(124, 175); g.stroke();
      if (!power) { g.strokeStyle = '#7a4a3a'; g.lineWidth = 2.5; g.beginPath(); g.moveTo(EX[1] - 2, 95); g.lineTo(EX[1] + 4, 150); g.stroke(); }
    } else if (power) {
      g.fillStyle = '#3a0a12'; g.beginPath(); g.ellipse(128, 200, 18, 14, 0, 0, 7); g.fill();
      g.fillStyle = '#ffffff'; g.fillRect(114, 190, 28, 4);
      if (ex.gills || c.hairStyle === 'spiky' && ex.whiskers) { g.fillStyle = '#fff'; g.beginPath(); g.moveTo(116, 192); g.lineTo(120, 199); g.lineTo(124, 192); g.moveTo(132, 192); g.lineTo(136, 199); g.lineTo(140, 192); g.fill(); }
      g.fillStyle = '#c84a5a'; g.beginPath(); g.ellipse(128, 207, 9, 4, 0, 0, 7); g.fill();
    } else {
      g.strokeStyle = '#5a2a22'; g.lineWidth = 3; g.beginPath();
      if (ex.gills) { for (let k = 0; k < 6; k++) g.lineTo(108 + k * 8, 198 + (k % 2) * 5); }
      else { g.moveTo(116, 198); g.quadraticCurveTo(128, 204, 140, 197); }
      g.stroke();
    }
  });
}

function shade(hex, k) {
  const c = new THREE.Color(hex); c.convertLinearToSRGB();
  const f = (v) => Math.round(clamp(k < 0 ? v * (1 + k) : v + (1 - v) * k, 0, 1) * 255);
  return `rgb(${f(c.r)},${f(c.g)},${f(c.b)})`;
}
function hexA(hex, a) { const [r, g, b] = rgb(hex); return `rgba(${r * 255 | 0},${g * 255 | 0},${b * 255 | 0},${a})`; }

// ====================================================================== materiais
const matCache = new Map();
function toon(color, extra) {
  const key = color + (extra ? JSON.stringify(Object.keys(extra)) + (extra.map ? extra.map.uuid : '') : '');
  if (!extra && matCache.has(key)) return matCache.get(key);
  const m = new THREE.MeshToonMaterial({ color, gradientMap: S.grad, ...(extra || {}) });
  if (!extra) matCache.set(key, m);
  return m;
}

function fresnelMat(color, { power = 2.2, intensity = 1.4, amp = 0, opacity = 1, core = 0.06 } = {}) {
  return new THREE.ShaderMaterial({
    uniforms: { uColor: { value: new V3(...rgb(color)) }, uPow: { value: power }, uInt: { value: intensity }, uTime: { value: 0 }, uAmp: { value: amp }, uOp: { value: opacity }, uCore: { value: core } },
    vertexShader: `uniform float uTime; uniform float uAmp; varying vec3 vN; varying vec3 vV;
      void main(){ vec3 p = position + normal * uAmp * (0.5 + 0.5*sin(position.y*11.0 + uTime*14.0 + position.x*7.0));
        vec4 mv = modelViewMatrix * vec4(p,1.0); vN = normalize(normalMatrix*normal); vV = normalize(-mv.xyz); gl_Position = projectionMatrix*mv; }`,
    fragmentShader: `uniform vec3 uColor; uniform float uPow; uniform float uInt; uniform float uOp; uniform float uCore; varying vec3 vN; varying vec3 vV;
      void main(){ float f = pow(1.0 - abs(dot(normalize(vN), normalize(vV))), uPow);
        gl_FragColor = vec4(uColor * (f + uCore) * uInt * uOp, 1.0); }`,
    transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.FrontSide,
  });
}

// ====================================================================== partículas
class Particles {
  constructor(max, additive, tex) {
    this.max = max; this.i = 0;
    this.pos = new Float32Array(max * 3); this.vel = new Float32Array(max * 3);
    this.col = new Float32Array(max * 4); this.base = new Float32Array(max * 4);
    this.size = new Float32Array(max); this.s0 = new Float32Array(max); this.s1 = new Float32Array(max);
    this.life = new Float32Array(max); this.maxLife = new Float32Array(max);
    this.drag = new Float32Array(max); this.grav = new Float32Array(max);
    this.orb = new Float32Array(max * 6);   // ângulo, raio, altura, velocidade angular, vel. radial, vel. vertical
    this.mode = new Uint8Array(max);
    this.anchor = new V3();
    const geo = new THREE.BufferGeometry();
    this.aPos = new THREE.BufferAttribute(this.pos, 3); this.aCol = new THREE.BufferAttribute(this.col, 4); this.aSize = new THREE.BufferAttribute(this.size, 1);
    for (const a of [this.aPos, this.aCol, this.aSize]) a.setUsage(THREE.DynamicDrawUsage);
    geo.setAttribute('position', this.aPos); geo.setAttribute('pcolor', this.aCol); geo.setAttribute('size', this.aSize);
    this.mat = new THREE.ShaderMaterial({
      uniforms: { map: { value: tex }, uScale: { value: 400 } },
      vertexShader: `attribute float size; attribute vec4 pcolor; varying vec4 vC; uniform float uScale;
        void main(){ vC = pcolor; vec4 mv = modelViewMatrix*vec4(position,1.0); gl_PointSize = size * uScale / max(0.05, -mv.z); gl_Position = projectionMatrix*mv; }`,
      fragmentShader: `uniform sampler2D map; varying vec4 vC;
        void main(){ float a = texture2D(map, gl_PointCoord).a * vC.a; if (a < 0.004) discard; gl_FragColor = vec4(vC.rgb, a); }`,
      transparent: true, depthWrite: false, blending: additive ? THREE.AdditiveBlending : THREE.NormalBlending,
    });
    this.points = new THREE.Points(geo, this.mat);
    this.points.frustumCulled = false;
    this.points.renderOrder = additive ? 3 : 2;
  }
  clear() { this.life.fill(0); this.size.fill(0); this.aSize.needsUpdate = true; }
  spawn(x, y, z, vx, vy, vz, color, alpha, s0, s1, life, drag = 0, grav = 0) {
    const i = this.i; this.i = (this.i + 1) % this.max;
    this.pos[i * 3] = x; this.pos[i * 3 + 1] = y; this.pos[i * 3 + 2] = z;
    this.vel[i * 3] = vx; this.vel[i * 3 + 1] = vy; this.vel[i * 3 + 2] = vz;
    this.base[i * 4] = color[0]; this.base[i * 4 + 1] = color[1]; this.base[i * 4 + 2] = color[2]; this.base[i * 4 + 3] = alpha;
    this.s0[i] = s0; this.s1[i] = s1; this.life[i] = this.maxLife[i] = life; this.drag[i] = drag; this.grav[i] = grav; this.mode[i] = 0;
    return i;
  }
  // partícula que gira em volta do ponto "anchor" (redemoinho)
  orbit(angle, radius, height, w, vr, vy, color, alpha, s0, s1, life) {
    const i = this.spawn(0, 0, 0, 0, 0, 0, color, alpha, s0, s1, life);
    this.mode[i] = 1;
    const o = this.orb; o[i * 6] = angle; o[i * 6 + 1] = radius; o[i * 6 + 2] = height; o[i * 6 + 3] = w; o[i * 6 + 4] = vr; o[i * 6 + 5] = vy;
    return i;
  }
  update(dt) {
    const { pos, vel, col, base, size, life, maxLife, s0, s1, drag, grav, orb, mode, anchor } = this;
    for (let i = 0; i < this.max; i++) {
      if (life[i] <= 0) { if (size[i] !== 0) size[i] = 0; continue; }
      life[i] -= dt;
      const k = clamp(life[i] / maxLife[i], 0, 1);      // 1 → 0
      if (mode[i] === 1) {
        const o = i * 6;
        orb[o] += orb[o + 3] * dt; orb[o + 1] = Math.max(0.02, orb[o + 1] + orb[o + 4] * dt); orb[o + 2] += orb[o + 5] * dt;
        pos[i * 3] = anchor.x + Math.cos(orb[o]) * orb[o + 1];
        pos[i * 3 + 1] = anchor.y + orb[o + 2];
        pos[i * 3 + 2] = anchor.z + Math.sin(orb[o]) * orb[o + 1];
      } else {
        const d = Math.exp(-drag[i] * dt);
        vel[i * 3] *= d; vel[i * 3 + 1] = vel[i * 3 + 1] * d - grav[i] * dt; vel[i * 3 + 2] *= d;
        pos[i * 3] += vel[i * 3] * dt; pos[i * 3 + 1] += vel[i * 3 + 1] * dt; pos[i * 3 + 2] += vel[i * 3 + 2] * dt;
      }
      const fadeIn = Math.min(1, (1 - k) * 8);
      size[i] = lerp(s1[i], s0[i], k);
      col[i * 4] = base[i * 4]; col[i * 4 + 1] = base[i * 4 + 1]; col[i * 4 + 2] = base[i * 4 + 2];
      col[i * 4 + 3] = base[i * 4 + 3] * Math.min(1, k * 2.2) * fadeIn;
    }
    this.aPos.needsUpdate = true; this.aCol.needsUpdate = true; this.aSize.needsUpdate = true;
  }
}

// ====================================================================== personagem 3D
function outline(mesh, t) {
  if (!t || S.quality === 0) return;
  const o = new THREE.Mesh(mesh.geometry, S.outlineMat);
  o.scale.setScalar(1 + t);
  mesh.add(o);
}

function buildChar(id, team) {
  const c = CHARS[id], ex = c.extras || {};
  const root = new THREE.Group();
  const P = { root };
  const topM = toon(c.top || c.suit), pantsM = toon(c.pants || c.suit), skinM = toon(c.skin), trimM = toon(c.trim);
  const shoeM = toon(c.cloak ? '#2a2a34' : '#20263a'), teamM = toon(team.color);
  const geo = S.geo;
  const add = (g, m, parent, x = 0, y = 0, z = 0, ol = 0.06) => { const me = new THREE.Mesh(g, m); me.position.set(x, y, z); parent.add(me); outline(me, ol); return me; };
  const grp = (parent, x = 0, y = 0, z = 0) => { const g = new THREE.Group(); g.position.set(x, y, z); parent.add(g); return g; };

  P.hips = grp(root, 0, 0.92, 0);
  const pelvis = add(geo.sphere, pantsM, P.hips, 0, 0, 0, 0.08); pelvis.scale.set(0.17, 0.13, 0.12);
  // pernas (direita em -x porque o modelo olha para +z)
  for (const [k, sx] of [['R', -1], ['L', 1]]) {
    const leg = grp(P.hips, sx * 0.1, -0.03, 0);
    add(geo.thigh, pantsM, leg, 0, -0.21, 0);
    const knee = grp(leg, 0, -0.43, 0);
    add(geo.shin, pantsM, knee, 0, -0.2, 0);
    if (c.power === 'konoha') add(geo.warmer, toon('#ff8a1e'), knee, 0, -0.3, 0, 0.05);
    else add(geo.wrap, toon('#e6e6ee'), knee, 0, -0.33, 0, 0.04);
    const foot = grp(knee, 0, -0.42, 0);
    add(geo.foot, shoeM, foot, 0, -0.01, 0.05, 0.08);
    P['leg' + k] = leg; P['knee' + k] = knee; P['foot' + k] = foot;
  }
  // tronco
  P.spine = grp(P.hips, 0, 0.06, 0);
  const chest = add(geo.torso, topM, P.spine, 0, 0.25, 0, 0.05); chest.scale.set(1, 1, 0.78);
  add(geo.belt, c.power === 'konoha' ? toon('#c4121e') : trimM, P.spine, 0, 0.04, 0, 0.03).scale.set(1, 1, 0.8);
  if (!ex.cloak && !ex.armor) {
    const sh = add(geo.shrug, ex.vest ? toon(ex.vest) : trimM, P.spine, 0, 0.43, 0, 0.05); sh.rotation.z = Math.PI / 2; sh.scale.set(1, 1, 0.75);
  }
  if (ex.vest) { const v = add(geo.vest, toon(ex.vest), P.spine, 0, 0.24, 0, 0.04); v.scale.set(1, 1, 0.8); }
  if (ex.armor) {
    const am = toon(ex.armor);
    for (const [y, sy] of [[0.36, 0.13], [0.18, 0.1]]) { const b = add(geo.box, am, P.spine, 0, y, 0.02, 0.04); b.scale.set(0.4, sy, 0.3); }
    for (const sx of [-1, 1]) { const pad = add(geo.box, am, P.spine, sx * 0.27, 0.46, 0, 0.05); pad.scale.set(0.16, 0.06, 0.22); pad.rotation.z = -sx * 0.4; }
    for (let i = 0; i < 6; i++) { const a = (i / 6) * Math.PI * 2; const t = add(geo.box, am, P.hips, Math.sin(a) * 0.19, -0.14, Math.cos(a) * 0.15, 0.04); t.scale.set(0.15, 0.22, 0.03); t.rotation.y = a; t.rotation.x = -0.25 * Math.cos(a); t.rotation.z = 0.25 * Math.sin(a); }
  }
  if (ex.cloak) {
    const cm = toon('#ffffff', { map: S.cloakTex, side: THREE.DoubleSide });
    const cl = new THREE.Mesh(geo.cloak, cm); cl.position.set(0, 0.08, 0); P.spine.add(cl);
    const col = new THREE.Mesh(geo.collar, cm); col.position.set(0, 0.55, 0); P.spine.add(col);
  }
  if (ex.gourd) {
    const gm = toon('#c9a26a');
    add(geo.sphere, gm, P.spine, 0, 0.18, -0.3, 0.06).scale.setScalar(0.24);
    add(geo.sphere, gm, P.spine, 0, 0.5, -0.26, 0.07).scale.setScalar(0.14);
    const strap = add(geo.box, toon('#6a4a2a'), P.spine, 0, 0.27, 0.13, 0); strap.scale.set(0.05, 0.62, 0.02); strap.rotation.z = 0.75;
  }
  // cabeça
  P.neck = grp(P.spine, 0, 0.5, 0);
  add(geo.neck, skinM, P.neck, 0, 0.03, 0, 0.04);
  P.head = grp(P.neck, 0, 0.08, 0);
  const R = 0.23;
  P.headMesh = add(geo.head, skinM, P.head, 0, R * 0.95, 0, 0.035);
  P.faceN = faceTex(c, false); P.faceP = faceTex(c, true);
  P.faceMat = new THREE.MeshBasicMaterial({ map: P.faceN, transparent: true });
  const face = new THREE.Mesh(geo.face, P.faceMat); face.position.y = R * 0.95; P.head.add(face);
  if (c.power === 'gaara' || ex.tattoo) { /* sem bandana */ }
  buildHair(c, P.head, R);
  if (ex.band === 'forehead' || ex.band === 'tilted') {
    const band = grp(P.head, 0, R * 0.95, 0);
    band.add(new THREE.Mesh(geo.band, toon(c.cloak ? '#2a2a3a' : '#1b2a4a', { side: THREE.DoubleSide })));
    const plate = new THREE.Mesh(geo.plate, toon('#ffffff', { map: c.cloak ? S.plateX : S.plate }));
    band.add(plate);
    band.children.forEach((m) => { m.position.y = R * 0.43; });
    if (ex.band === 'tilted') { band.rotation.z = -0.38; band.rotation.x = -0.05; }
  }
  if (ex.band === 'waist') {
    const pl = new THREE.Mesh(geo.plate, toon('#ffffff', { map: S.plate })); pl.scale.set(0.82, 0.9, 0.85); pl.position.set(0, 0.04, -0.005); P.spine.add(pl);
  }
  // braços
  for (const [k, sx] of [['R', -1], ['L', 1]]) {
    const sh = grp(P.spine, sx * 0.25, 0.44, 0);
    add(geo.upper, ex.cloak ? toon('#15151c') : topM, sh, 0, -0.14, 0);
    if (k === 'L') add(geo.armband, teamM, sh, 0, -0.1, 0, 0.03);
    const el = grp(sh, 0, -0.3, 0);
    add(geo.fore, ex.cloak ? toon('#15151c') : (c.power === 'konoha' ? toon('#e6e6ee') : topM), el, 0, -0.12, 0);
    const hand = add(c.keeper ? geo.glove : geo.hand, c.keeper ? teamM : skinM, el, 0, -0.29, 0, 0.08);
    P['sh' + k] = sh; P['el' + k] = el; P['hand' + k] = hand;
  }
  if (c.big) root.scale.setScalar(1.13);
  P.c = c;
  return P;
}

function buildHair(c, head, R) {
  const m = toon(c.hair);
  const g = new THREE.Group(); g.position.y = R * 0.95; head.add(g);
  const cap = new THREE.Mesh(S.geo.cap, m); cap.rotation.x = -0.45; g.add(cap); outline(cap, 0.04);
  const up = new V3(0, 1, 0);
  const spike = (dir, len, rad, origin = null) => {
    dir = dir.clone().normalize();
    const cone = new THREE.Mesh(S.geo.cone, m);
    cone.scale.set(rad, len, rad);
    cone.quaternion.setFromUnitVectors(up, dir);
    const o = origin || dir.clone().multiplyScalar(R * 0.82);
    cone.position.copy(o).add(dir.clone().multiplyScalar(len * 0.42));
    g.add(cone); outline(cone, 0.08);
  };
  const st = c.hairStyle;
  let seed = 7;
  const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
  if (st === 'spiky' || st === 'short' || st === 'silver') {
    const n = st === 'short' ? 16 : 22;
    for (let i = 0; i < n; i++) {
      const th = 0.12 + rnd() * (st === 'short' ? 1.3 : 1.65), ph = rnd() * Math.PI * 2;
      let d = new V3(Math.sin(th) * Math.cos(ph), Math.cos(th), Math.sin(th) * Math.sin(ph));
      if (d.z > 0.55 && d.y < 0.6) continue;               // deixa o rosto livre
      if (st === 'silver') d.add(new V3(0.75, 0.35, 0)).normalize();
      if (c.name === 'Kisame' || c.name === 'Pain') d.y += 0.25;
      const len = st === 'short' ? rand(0.1, 0.16) : rand(0.2, 0.34);
      spike(d, len, st === 'short' ? 0.06 : 0.075);
    }
    if (st === 'spiky' && c.extras?.whiskers) {           // franja do Naruto
      for (const x of [-0.12, 0, 0.12]) spike(new V3(x * 2, -0.9, 0.5), 0.2, 0.06, new V3(x, R * 0.62, R * 0.72));
    }
  } else if (st === 'swept') {
    for (let i = 0; i < 12; i++) { const a = -0.9 + i * 0.16; spike(new V3(Math.sin(a) * 0.8, 0.45 + rnd() * 0.3, -0.85), rand(0.22, 0.32), 0.075); }
    for (const sx of [-1, 1]) spike(new V3(sx * 0.15, -1, 0.15), 0.36, 0.06, new V3(sx * R * 0.82, R * 0.35, R * 0.55));
    spike(new V3(0.1, -1, 0.45), 0.22, 0.055, new V3(0.05, R * 0.6, R * 0.7));
  } else if (st === 'long' || st === 'pony' || st === 'wild') {
    for (const sx of [-1, 1]) spike(new V3(sx * 0.12, -1, 0.1), st === 'wild' ? 0.5 : 0.42, 0.065, new V3(sx * R * 0.85, R * 0.3, R * 0.52));
    if (st === 'long') { const back = new THREE.Mesh(S.geo.longHair, m); back.position.set(0, -0.32, -0.15); back.scale.set(1, 1, 0.55); g.add(back); outline(back, 0.05); }
    if (st === 'pony') { const p = new THREE.Mesh(S.geo.pony, m); p.position.set(0, -0.3, -0.21); p.rotation.x = 0.25; g.add(p); outline(p, 0.07); }
    if (st === 'wild') {
      for (let i = 0; i < 18; i++) { const a = Math.PI + (rnd() - 0.5) * 2.4; spike(new V3(Math.sin(a) * 0.7, rand(-0.9, 0.2), Math.cos(a)), rand(0.45, 0.85), 0.11); }
      for (let i = 0; i < 6; i++) spike(new V3(rand(-0.5, 0.5), 1, rand(-0.6, 0.1)), rand(0.15, 0.25), 0.08);
      spike(new V3(0.6, -1, 0.25), 0.24, 0.07, new V3(0.16, R * 0.6, R * 0.68));
    }
  } else if (st === 'bowl') {
    const bowl = new THREE.Mesh(S.geo.bowl, toon(c.hair, { emissive: '#222233' })); bowl.rotation.x = -0.22; g.add(bowl); outline(bowl, 0.04);
  }
}

// ---------------------------------------------------------------- poses
function resetPose(P) {
  for (const k of ['hips', 'spine', 'neck', 'head', 'legR', 'legL', 'kneeR', 'kneeL', 'footR', 'footL', 'shR', 'shL', 'elR', 'elL']) P[k].rotation.set(0, 0, 0);
  P.hips.position.y = 0.92;
  P.shR.rotation.z = -0.12; P.shL.rotation.z = 0.12;
}

function poseIdle(P, t) {
  resetPose(P);
  const b = Math.sin(t * 3) * 0.015;
  P.hips.position.y = 0.92 + b;
  P.elR.rotation.x = -0.3; P.elL.rotation.x = -0.3;
}

function poseRun(P, t, amt = 1) {
  resetPose(P);
  const s = Math.sin(t * 16) * amt;
  P.legR.rotation.x = s * 0.9; P.legL.rotation.x = -s * 0.9;
  P.kneeR.rotation.x = Math.max(0, -s) * 1.4 + 0.2; P.kneeL.rotation.x = Math.max(0, s) * 1.4 + 0.2;
  P.spine.rotation.x = 0.35 * amt;
  P.shR.rotation.x = 1.2 * amt; P.shL.rotation.x = 1.2 * amt;     // corrida ninja: braços para trás
  P.shR.rotation.z = -0.25; P.shL.rotation.z = 0.25;
  P.hips.position.y = 0.88 + Math.abs(s) * 0.05;
}

// preparação: k de 0 (em pé) a 1 (agachado, perna e braço para trás)
function poseWindup(P, k, t) {
  resetPose(P);
  const e = easeInOut(k);
  P.hips.position.y = 0.92 - 0.13 * e + Math.sin(t * 20) * 0.004 * e;
  P.legL.rotation.x = -0.45 * e; P.kneeL.rotation.x = 0.75 * e;
  P.legR.rotation.x = 0.85 * e; P.kneeR.rotation.x = 1.35 * e;
  P.spine.rotation.x = 0.28 * e; P.spine.rotation.y = 0.45 * e;
  P.head.rotation.y = -0.4 * e; P.head.rotation.x = -0.2 * e;
  P.shL.rotation.x = -0.9 * e; P.shL.rotation.z = 0.12 + 0.9 * e;
  P.shR.rotation.x = 0.9 * e; P.shR.rotation.z = -0.12 - 0.6 * e;
  P.elL.rotation.x = -0.7 * e; P.elR.rotation.x = -0.9 * e;
}

// chute: k de 0 (preparado) a 1 (finalização); contato em k ≈ 0.62
function poseKick(P, k, t) {
  poseWindup(P, 1, t);
  const a = easeIn(clamp(k / 0.62, 0, 1));
  const f = clamp((k - 0.62) / 0.38, 0, 1);
  P.legR.rotation.x = lerp(0.85, -1.2, a) - 0.25 * easeOut(f);
  P.kneeR.rotation.x = lerp(1.35, 0.12, easeOut(clamp(k / 0.62, 0, 1) * 1.1));
  P.spine.rotation.y = lerp(0.45, -0.35, a);
  P.spine.rotation.x = lerp(0.28, -0.12, a);
  P.head.rotation.y = lerp(-0.4, 0.2, a);
  P.shL.rotation.x = lerp(-0.9, 0.7, a); P.shR.rotation.x = lerp(0.9, -0.9, a);
  P.shR.rotation.z = -0.12 - 0.6 - 0.4 * a;
  P.hips.position.y = 0.79 + 0.06 * a;
  P.legL.rotation.x = lerp(-0.45, 0.1, a);
}

// goleiro: pronto (k = 0) ou mergulho (dir = ±1, k 0→1)
function poseKeeper(P, t, dive, dir) {
  resetPose(P);
  if (dive <= 0) {
    const b = Math.sin(t * 8) * 0.02;
    P.hips.position.y = 0.8 + b;
    P.legR.rotation.x = -0.5; P.kneeR.rotation.x = 0.9; P.legL.rotation.x = -0.5; P.kneeL.rotation.x = 0.9;
    P.legR.rotation.z = -0.2; P.legL.rotation.z = 0.2;
    P.spine.rotation.x = 0.35;
    P.shR.rotation.z = -0.9; P.shL.rotation.z = 0.9; P.shR.rotation.x = -0.6; P.shL.rotation.x = -0.6;
    P.elR.rotation.x = -0.8; P.elL.rotation.x = -0.8;
    return;
  }
  const e = easeOut(dive);
  P.hips.position.y = 0.85;
  P.shR.rotation.z = -0.12 - 2.6 * e; P.shL.rotation.z = 0.12 + 2.6 * e;
  P.shR.rotation.x = -0.3 * e; P.shL.rotation.x = -0.3 * e;
  P.legR.rotation.z = -0.25 * e * dir; P.legL.rotation.z = 0.25 * e;
  P.kneeR.rotation.x = 0.3; P.kneeL.rotation.x = 0.5;
}

// ====================================================================== cena
function initScene(canvas, quality) {
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: quality > 0, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, quality > 0 ? 1.6 : 1));
  renderer.setClearColor('#0a1030');
  S = { renderer, quality, scene: new THREE.Scene() };
  S.grad = gradientMap();
  S.outlineMat = new THREE.MeshBasicMaterial({ color: '#0a0a14', side: THREE.BackSide });
  const scene = S.scene;
  S.camera = new THREE.PerspectiveCamera(48, 16 / 9, 0.05, 400);
  scene.fog = new THREE.Fog('#1a1c40', 45, 140);

  // geometrias compartilhadas
  const Cap = (r, l) => new THREE.CapsuleGeometry(r, l, 4, 10);
  S.geo = {
    sphere: new THREE.SphereGeometry(1, 18, 12), box: new THREE.BoxGeometry(1, 1, 1),
    thigh: Cap(0.078, 0.28), shin: Cap(0.066, 0.3), warmer: new THREE.CylinderGeometry(0.085, 0.09, 0.16, 12), wrap: new THREE.CylinderGeometry(0.072, 0.075, 0.1, 10),
    foot: new THREE.BoxGeometry(0.12, 0.08, 0.24), torso: Cap(0.17, 0.26), belt: new THREE.CylinderGeometry(0.17, 0.17, 0.07, 16),
    shrug: Cap(0.085, 0.33), vest: Cap(0.185, 0.2), neck: new THREE.CylinderGeometry(0.06, 0.065, 0.12, 10),
    head: new THREE.SphereGeometry(0.23, 26, 18),
    face: new THREE.SphereGeometry(0.23 * 1.012, 28, 18, Math.PI / 2 - 1.1, 2.2, Math.PI * 0.3, Math.PI * 0.5),
    cap: new THREE.SphereGeometry(0.23 * 1.07, 24, 14, 0, Math.PI * 2, 0, Math.PI * 0.5),
    bowl: new THREE.SphereGeometry(0.23 * 1.09, 24, 14, 0, Math.PI * 2, 0, Math.PI * 0.52),
    cone: new THREE.ConeGeometry(1, 1, 6),
    longHair: Cap(0.17, 0.42), pony: Cap(0.06, 0.2),
    band: new THREE.CylinderGeometry(0.23 * 0.94, 0.23 * 0.95, 0.075, 28, 1, true),
    plate: new THREE.CylinderGeometry(0.23 * 0.98, 0.23 * 0.99, 0.085, 12, 1, true, -0.55, 1.1),
    upper: Cap(0.062, 0.18), fore: Cap(0.056, 0.16), hand: new THREE.SphereGeometry(0.065, 12, 8), glove: new THREE.SphereGeometry(0.095, 12, 8),
    armband: new THREE.CylinderGeometry(0.07, 0.07, 0.06, 12),
    cloak: new THREE.CylinderGeometry(0.21, 0.42, 0.95, 18, 1, true, 0.32, Math.PI * 2 - 0.64),
    collar: new THREE.CylinderGeometry(0.17, 0.2, 0.2, 18, 1, true),
    ball: new THREE.SphereGeometry(0.17, 24, 16),
  };
  S.geo.cloak.translate(0, -0.05, 0);
  S.cloakTex = cloakTex(); S.plate = plateTex(false); S.plateX = plateTex(true);
  S.soft = softTex(); S.smoke = smokeTex();

  // céu
  S.skyU = { top: { value: new V3(...rgb('#070b26')) }, mid: { value: new V3(...rgb('#3a2a6a')) }, bot: { value: new V3(...rgb('#ff9a5a')) } };
  const sky = new THREE.Mesh(new THREE.SphereGeometry(200, 24, 12), new THREE.ShaderMaterial({
    uniforms: S.skyU, side: THREE.BackSide, depthWrite: false, fog: false,
    vertexShader: 'varying vec3 vP; void main(){ vP = position; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.0); }',
    fragmentShader: 'uniform vec3 top; uniform vec3 mid; uniform vec3 bot; varying vec3 vP; void main(){ float h = normalize(vP).y; vec3 c = h > 0.08 ? mix(mid, top, pow(clamp((h-0.08)*1.6,0.0,1.0),0.7)) : mix(bot, mid, clamp((h+0.05)*7.0,0.0,1.0)); gl_FragColor = vec4(c,1.0); }',
  }));
  scene.add(sky);
  // gramado
  const ft = fieldTex(quality > 0 ? 2048 : 1024); ft.anisotropy = renderer.capabilities.getMaxAnisotropy();
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(80, 80), new THREE.MeshLambertMaterial({ map: ft }));
  ground.rotation.x = -Math.PI / 2; ground.position.set(0, 0, 4); scene.add(ground);
  const outside = new THREE.Mesh(new THREE.PlaneGeometry(300, 300), new THREE.MeshLambertMaterial({ color: '#1f5a2c' }));
  outside.rotation.x = -Math.PI / 2; outside.position.y = -0.02; scene.add(outside);
  // arquibancadas
  const ct = crowdTex(); ct.wrapS = THREE.RepeatWrapping; ct.repeat.set(5, 1);
  S.crowdMat = new THREE.MeshBasicMaterial({ map: ct, fog: true });
  const stand = (w, x, z, ry) => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, 20), S.crowdMat);
    m.position.set(x, 8.5, z); m.rotation.order = 'YXZ'; m.rotation.y = ry; m.rotation.x = -0.55; scene.add(m);
    const base = new THREE.Mesh(new THREE.BoxGeometry(w, 1.6, 1), new THREE.MeshLambertMaterial({ color: '#232842' }));
    base.position.set(x, 0.8, z); base.rotation.y = ry; scene.add(base);
  };
  stand(110, 0, -40, 0); stand(110, -42, 4, Math.PI / 2); stand(110, 42, 4, -Math.PI / 2);
  // placas de propaganda
  S.adMeshes = [];
  const ad = (w, x, z, ry) => { const m = new THREE.Mesh(new THREE.BoxGeometry(w, 0.9, 0.2), new THREE.MeshBasicMaterial({ color: '#ffffff' })); m.position.set(x, 0.45, z); m.rotation.y = ry; scene.add(m); S.adMeshes.push(m); };
  ad(60, 0, -33.5, 0); ad(70, -36, 2, Math.PI / 2); ad(70, 36, 2, -Math.PI / 2);
  // torres de luz
  const glowMat = new THREE.SpriteMaterial({ map: S.soft, color: '#fff6d8', blending: THREE.AdditiveBlending, depthWrite: false, fog: false });
  for (const [x, z] of [[-34, -38], [34, -38], [-40, 30], [40, 30]]) {
    const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.5, 26, 8), new THREE.MeshLambertMaterial({ color: '#3a3f58' }));
    pole.position.set(x, 13, z); scene.add(pole);
    const panel = new THREE.Mesh(new THREE.BoxGeometry(5, 3, 0.4), new THREE.MeshBasicMaterial({ color: '#fffbe8', fog: false }));
    panel.position.set(x, 26.5, z); panel.lookAt(0, 0, 0); scene.add(panel);
    const gl = new THREE.Sprite(glowMat); gl.position.set(x, 26.5, z); gl.scale.set(22, 22, 1); scene.add(gl);
  }
  // gol
  const postM = toon('#ffffff');
  const goal = new THREE.Group(); scene.add(goal);
  const postG = new THREE.CylinderGeometry(0.07, 0.07, BAR_Y, 12);
  for (const x of [-POST_X, POST_X]) { const p = new THREE.Mesh(postG, postM); p.position.set(x, BAR_Y / 2, GOAL_Z); goal.add(p); outline(p, 0.3); }
  const bar = new THREE.Mesh(new THREE.CylinderGeometry(0.07, 0.07, POST_X * 2 + 0.14, 12), postM); bar.rotation.z = Math.PI / 2; bar.position.set(0, BAR_Y, GOAL_Z); goal.add(bar);
  S.net = buildNet(); goal.add(S.net.mesh);
  // luzes
  scene.add(new THREE.HemisphereLight('#c8d8ff', '#3a6a3a', 1.6));
  const sun = new THREE.DirectionalLight('#fff4e0', 2.2); sun.position.set(10, 18, 8); scene.add(sun);
  const back = new THREE.DirectionalLight('#8aa8ff', 1.0); back.position.set(-8, 6, -20); scene.add(back);
  S.energyLight = new THREE.PointLight('#4fc3ff', 0, 9, 1.4); scene.add(S.energyLight);
  S.auraLight = new THREE.PointLight('#ff8a1e', 0, 7, 1.4); scene.add(S.auraLight);
  // bola
  S.ball = new THREE.Mesh(S.geo.ball, toon('#ffffff', { map: ballTex() })); outline(S.ball, 0.08); scene.add(S.ball);
  S.ballGlow = new THREE.Sprite(new THREE.SpriteMaterial({ map: S.soft, color: '#ffffff', blending: THREE.AdditiveBlending, depthWrite: false, transparent: true }));
  scene.add(S.ballGlow);
  // sombras falsas (círculos escuros no chão)
  const shTex = canvasTex(64, 64, (g) => { const r = g.createRadialGradient(32, 32, 0, 32, 32, 32); r.addColorStop(0, 'rgba(0,0,0,0.55)'); r.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = r; g.fillRect(0, 0, 64, 64); }, false);
  S.shadowMat = new THREE.MeshBasicMaterial({ map: shTex, transparent: true, depthWrite: false });
  S.shadowGeo = new THREE.PlaneGeometry(1, 1);
  S.ballShadow = shadowMesh(0.6);
  // efeitos de malha
  S.shell = new THREE.Mesh(new THREE.SphereGeometry(1, 32, 20), fresnelMat('#4fc3ff', { power: 1.6, intensity: 1.6, amp: 0.04 }));
  S.shell.renderOrder = 4; scene.add(S.shell);
  S.rings = [0, 1, 2].map((i) => { const r = new THREE.Mesh(new THREE.TorusGeometry(1, 0.035, 8, 48), new THREE.MeshBasicMaterial({ color: '#e8f8ff', transparent: true, blending: THREE.AdditiveBlending, depthWrite: false })); r.renderOrder = 5; scene.add(r); return r; });
  const sandTex = canvasTex(128, 64, (g, w, h) => {
    g.fillStyle = '#c99a52'; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 2200; i++) { g.fillStyle = ['#e8c27a', '#a8783a', '#d9b06a', '#8a5a2a'][i % 4]; g.fillRect(Math.random() * w, Math.random() * h, 1.5, 1.5); }
    g.strokeStyle = 'rgba(110,70,30,0.6)'; g.lineWidth = 2;
    for (let i = 0; i < 9; i++) { g.beginPath(); g.moveTo(0, i * 7 + 3); for (let x = 0; x <= w; x += 8) g.lineTo(x, i * 7 + 3 + Math.sin(x * 0.15 + i) * 3); g.stroke(); }
  });
  S.sandShell = new THREE.Mesh(new THREE.IcosahedronGeometry(1, 3), toon('#ffffff', { map: sandTex }));
  scene.add(S.sandShell);
  S.auraShell = new THREE.Mesh(new THREE.CapsuleGeometry(0.55, 1.1, 6, 16), fresnelMat('#ff8a1e', { power: 2.8, intensity: 1.0, amp: 0.1, core: 0 }));
  S.auraShell.renderOrder = 4; scene.add(S.auraShell);
  S.ghostGiant = buildGiant(); scene.add(S.ghostGiant.root);
  S.dome = new THREE.Mesh(new THREE.SphereGeometry(1, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2), fresnelMat('#bfe4ff', { power: 1.4, intensity: 1.5, amp: 0.05 }));
  S.dome.renderOrder = 4; scene.add(S.dome);
  S.waves = [];
  for (let i = 0; i < 8; i++) {
    const w = new THREE.Mesh(new THREE.RingGeometry(0.86, 1, 64), new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide }));
    w.visible = false; w.renderOrder = 5; scene.add(w); S.waves.push({ m: w, t: 0, dur: 1, max: 1 });
  }
  S.shockSphere = new THREE.Mesh(new THREE.SphereGeometry(1, 24, 16), fresnelMat('#ffffff', { power: 2.0, intensity: 1.3, core: 0 }));
  S.shockSphere.visible = false; S.shockSphere.renderOrder = 4; scene.add(S.shockSphere);
  const crTex = canvasTex(256, 256, (g) => {
    g.strokeStyle = 'rgba(20,14,10,0.85)'; g.lineCap = 'round';
    for (let i = 0; i < 14; i++) { let x = 128, y = 128, a = i / 14 * 7; g.lineWidth = 6; g.beginPath(); g.moveTo(x, y); for (let k = 0; k < 7; k++) { a += rand(-0.5, 0.5); x += Math.cos(a) * 16; y += Math.sin(a) * 16; g.lineTo(x, y); g.lineWidth = 6 - k * 0.7; } g.stroke(); }
    const r = g.createRadialGradient(128, 128, 0, 128, 128, 70); r.addColorStop(0, 'rgba(30,20,10,0.8)'); r.addColorStop(1, 'rgba(30,20,10,0)'); g.fillStyle = r; g.fillRect(0, 0, 256, 256);
  }, false);
  S.crater = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: crTex, transparent: true, depthWrite: false }));
  S.crater.rotation.x = -Math.PI / 2; S.crater.position.y = 0.015; scene.add(S.crater);
  // partículas
  const n = quality > 0 ? 2600 : 1100;
  S.add = new Particles(n, true, S.soft); S.norm = new Particles(Math.floor(n * 0.6), false, S.smoke);
  scene.add(S.norm.points); scene.add(S.add.points);
  S.ghosts = [];
  S.models = new Map();
  S.clock = 0;
}

function shadowMesh(size) {
  const m = new THREE.Mesh(S.shadowGeo, S.shadowMat); m.rotation.x = -Math.PI / 2; m.scale.setScalar(size); m.position.y = 0.012; S.scene.add(m); return m;
}

function buildNet() {
  const pts = [], base = [];
  const step = 0.28;
  const line = (a, b) => { pts.push(a.x, a.y, a.z, b.x, b.y, b.z); };
  const back = (x, y) => new V3(x, y * 0.92, NET_Z + (1 - y / BAR_Y) * 0.0);
  for (let x = -POST_X; x <= POST_X + 0.01; x += step) { line(new V3(x, BAR_Y, GOAL_Z), new V3(x, BAR_Y * 0.92, NET_Z)); line(back(x, BAR_Y), back(x, 0)); }
  for (let y = 0; y <= BAR_Y + 0.01; y += step) { line(back(-POST_X, y), back(POST_X, y)); for (const sx of [-1, 1]) line(new V3(sx * POST_X, y, GOAL_Z), new V3(sx * POST_X, y * 0.92, NET_Z)); }
  for (let z = GOAL_Z; z >= NET_Z - 0.01; z -= step) { line(new V3(-POST_X, BAR_Y - (GOAL_Z - z) * 0.1, z), new V3(POST_X, BAR_Y - (GOAL_Z - z) * 0.1, z)); for (const sx of [-1, 1]) line(new V3(sx * POST_X, 0, z), new V3(sx * POST_X, BAR_Y - (GOAL_Z - z) * 0.1, z)); }
  const arr = new Float32Array(pts); base.push(...pts);
  const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.BufferAttribute(arr, 3));
  const mesh = new THREE.LineSegments(geo, new THREE.LineBasicMaterial({ color: '#e8eef8', transparent: true, opacity: 0.55 }));
  return { mesh, base: new Float32Array(base), arr, hit: new V3(0, 1.2, NET_Z), bulge: 0, vel: 0 };
}

function updateNet(dt) {
  const n = S.net;
  n.vel += (-n.bulge * 70 - n.vel * 7) * dt; n.bulge += n.vel * dt;
  if (Math.abs(n.bulge) < 0.001 && Math.abs(n.vel) < 0.001) { if (n.dirty) { n.arr.set(n.base); n.mesh.geometry.attributes.position.needsUpdate = true; n.dirty = false; } return; }
  n.dirty = true;
  const a = n.arr, b = n.base, h = n.hit;
  for (let i = 0; i < a.length; i += 3) {
    const dx = b[i] - h.x, dy = b[i + 1] - h.y, depth = (GOAL_Z - b[i + 2]) / (GOAL_Z - NET_Z);
    const f = Math.exp(-(dx * dx + dy * dy) / 1.6) * clamp(depth, 0, 1);
    a[i] = b[i]; a[i + 1] = b[i + 1]; a[i + 2] = b[i + 2] - n.bulge * f;
  }
  n.mesh.geometry.attributes.position.needsUpdate = true;
}

// gigante espectral (Susanoo) atrás do Madara
function buildGiant() {
  const root = new THREE.Group();
  const mat = fresnelMat('#b04aff', { power: 1.5, intensity: 1.1, amp: 0.12 });
  const parts = [];
  const add = (geo, x, y, z, sx = 1, sy = 1, sz = 1) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.scale.set(sx, sy, sz); m.renderOrder = 3; root.add(m); parts.push(m); return m; };
  add(new THREE.SphereGeometry(1, 20, 14), 0, 6.2, 0, 1.1, 1.25, 1.0);
  add(new THREE.CapsuleGeometry(1.4, 1.6, 6, 14), 0, 3.6, 0, 1.25, 1, 0.75);
  for (const sx of [-1, 1]) {
    const arm = add(new THREE.CapsuleGeometry(0.45, 2.4, 6, 10), sx * 2.3, 3.5, 0.4); arm.rotation.z = sx * 0.5; arm.rotation.x = -0.3;
    const horn = add(new THREE.ConeGeometry(0.25, 1.4, 8), sx * 0.7, 7.4, 0.1); horn.rotation.z = -sx * 0.5;
  }
  for (let i = 0; i < 4; i++) add(new THREE.TorusGeometry(1.2 - i * 0.05, 0.07, 6, 24, Math.PI), 0, 4.4 - i * 0.45, 0.25, 1.1, 1, 0.7).rotation.z = Math.PI;
  root.visible = false;
  return { root, mat };
}

// ====================================================================== efeitos
function wave(pos, color, maxScale, dur, normal = null) {
  const w = S.waves.find((x) => !x.m.visible) || S.waves[0];
  w.m.visible = true; w.t = 0; w.dur = dur; w.max = maxScale;
  w.m.material.color.set(color);
  w.m.position.copy(pos);
  w.m.rotation.set(0, 0, 0);
  if (normal === 'ground') w.m.rotation.x = -Math.PI / 2;
  else if (normal) w.m.lookAt(pos.clone().add(normal));
  w.m.scale.setScalar(0.1);
}

function updateWaves(dt) {
  for (const w of S.waves) {
    if (!w.m.visible) continue;
    w.t += dt;
    const k = w.t / w.dur;
    if (k >= 1) { w.m.visible = false; continue; }
    w.m.scale.setScalar(0.1 + easeOut(k) * w.max);
    w.m.material.opacity = (1 - k) * 0.95;
  }
  const sp = S.shockSphere;
  if (sp.visible) {
    sp.userData.t += dt; const k = sp.userData.t / sp.userData.dur;
    if (k >= 1) sp.visible = false;
    else { sp.scale.setScalar(0.2 + easeOut(k) * sp.userData.max); sp.material.uniforms.uOp.value = (1 - k) * 0.7; }
  }
}

function shockSphere(pos, color, max, dur) {
  const sp = S.shockSphere; sp.visible = true; sp.position.copy(pos);
  sp.userData = { t: 0, dur, max };
  sp.material.uniforms.uColor.value.set(...rgb(color));
}

function burst(sys, pos, n, color, speed, size, life, opts = {}) {
  const c = rgb(color);
  for (let i = 0; i < n; i++) {
    const d = new V3(rand(-1, 1), rand(-1, 1) * (opts.flat ? 0.3 : 1) + (opts.up || 0), rand(-1, 1)).normalize().multiplyScalar(speed * rand(0.3, 1));
    sys.spawn(pos.x, pos.y, pos.z, d.x, d.y, d.z, c, opts.alpha ?? 1, size * rand(0.6, 1.2), opts.end ?? size * 0.1, life * rand(0.6, 1.2), opts.drag ?? 2.2, opts.grav ?? 0);
  }
}

// raio: partículas ao longo de um caminho em zigue-zague
function bolt(from, to, color, width = 1) {
  const pts = [from.clone(), to.clone()];
  for (let pass = 0; pass < 4; pass++) {
    for (let i = pts.length - 1; i > 0; i--) {
      const a = pts[i - 1], b = pts[i], m = a.clone().lerp(b, 0.5);
      const d = a.distanceTo(b) * 0.35;
      m.add(new V3(rand(-d, d), rand(-d, d), rand(-d, d)));
      pts.splice(i, 0, m);
    }
  }
  const core = rgb('#ffffff'), glow = rgb(color);
  for (let i = 0; i < pts.length - 1; i++) {
    const a = pts[i], b = pts[i + 1], n = Math.max(1, Math.ceil(a.distanceTo(b) / 0.055));
    for (let k = 0; k < n; k++) {
      const p = a.clone().lerp(b, k / n);
      S.add.spawn(p.x, p.y, p.z, 0, 0, 0, core, 0.75, 0.055 * width, 0.04 * width, 0.07);
      if (k % 3 === 0) S.add.spawn(p.x, p.y, p.z, 0, 0, 0, glow, 0.32, 0.24 * width, 0.18 * width, 0.09);
    }
  }
}

function spawnGhost(P, color, opacity = 0.45) {
  const g = P.root.clone(true);
  const mat = new THREE.MeshBasicMaterial({ color, transparent: true, opacity, blending: THREE.AdditiveBlending, depthWrite: false });
  g.traverse((o) => { if (o.isMesh) { o.material = mat; } });
  S.scene.add(g);
  S.ghosts.push({ g, mat, t: 0, dur: 0.45, op: opacity });
}

function updateGhosts(dt) {
  for (const gh of S.ghosts) { gh.t += dt; gh.mat.opacity = gh.op * Math.max(0, 1 - gh.t / gh.dur); }
  S.ghosts = S.ghosts.filter((gh) => { if (gh.t >= gh.dur) { S.scene.remove(gh.g); gh.mat.dispose(); return false; } return true; });
}

// ---------------------------------------------------------------- efeitos de cada poder
const LOOK = {
  rasengan: { aura: '#ff8a1e', aura2: '#ffd23a', energy: '#4fc3ff', sky: ['#060a2a', '#1a2a7a', '#ff9a4a'] },
  chidori: { aura: '#8f5bff', aura2: '#5a3aff', energy: '#9fe4ff', sky: ['#05061a', '#22184a', '#6a4aff'] },
  raikiri: { aura: '#7fd8ff', aura2: '#c8f0ff', energy: '#e8f6ff', sky: ['#050a1a', '#18305a', '#7fd8ff'] },
  amaterasu: { aura: '#c4121e', aura2: '#2a0010', energy: '#ff2a3a', sky: ['#050005', '#2a0610', '#8a0a1a'] },
  susanoo: { aura: '#ff2a3a', aura2: '#b04aff', energy: '#c060ff', sky: ['#0a0010', '#3a0a2a', '#ff3a3a'] },
  konoha: { aura: '#4dff6a', aura2: '#c8ff7a', energy: '#9aff9a', sky: ['#04140a', '#1a4a2a', '#c8ff7a'] },
  areia: { aura: '#e0b060', aura2: '#f2d48a', energy: '#f2c46a', sky: ['#1a0e04', '#5a3a1a', '#ffb050'] },
  shinra: { aura: '#a070ff', aura2: '#e8dcff', energy: '#c8b0ff', sky: ['#08061a', '#2a2050', '#a070ff'] },
};

function auraTick(dt, P, power, k) {
  const L = LOOK[power]; const pos = P.root.position;
  const n = Math.floor((S.quality > 0 ? 110 : 55) * k * dt + Math.random());
  const c1 = rgb(L.aura), c2 = rgb(L.aura2);
  for (let i = 0; i < n; i++) {
    const a = Math.random() * Math.PI * 2, r = rand(0.15, 0.45);
    const x = pos.x + Math.cos(a) * r, z = pos.z + Math.sin(a) * r, y = rand(0.1, 1.7);
    if (power === 'amaterasu') {
      S.norm.spawn(x, y, z, 0, rand(1.2, 2.6), 0, rgb('#040006'), 0.95, rand(0.45, 0.8), 0.15, rand(0.5, 0.8), 1, -0.5);
      if (Math.random() < 0.4) S.add.spawn(x, y, z, 0, rand(1.5, 3), 0, c1, 0.5, 0.25, 0.05, 0.5);
    } else if (power === 'areia') {
      S.norm.spawn(x, y * 0.4, z, -Math.sin(a) * 2, rand(0.3, 1.2), Math.cos(a) * 2, rgb(Math.random() < 0.5 ? '#d9b06a' : '#b8904a'), 0.8, rand(0.08, 0.16), 0.04, rand(0.6, 1.1), 0.5, 0.3);
    } else {
      S.add.spawn(x, y, z, rand(-0.2, 0.2), rand(1.6, 3.4), rand(-0.2, 0.2), Math.random() < 0.6 ? c1 : c2, 0.5, rand(0.35, 0.7), 0.08, rand(0.35, 0.7), 1.5, -1);
      if (power === 'konoha' && Math.random() < 0.25) S.norm.spawn(x, y, z, 0, rand(1, 2), 0, rgb('#f0f8ff'), 0.4, 0.3, 0.9, 1.0, 1, -0.3);
    }
  }
  S.auraShell.visible = power !== 'areia';
  S.auraShell.position.set(pos.x, 0.95, pos.z);
  S.auraShell.material.uniforms.uColor.value.set(...rgb(power === 'amaterasu' ? '#c4121e' : L.aura));
  S.auraShell.material.uniforms.uOp.value = 0.16 * k; S.auraShell.material.uniforms.uTime.value = S.clock;
  S.auraShell.scale.set(1 + 0.2 * k, 1 + 0.15 * k, 1 + 0.2 * k);
  S.auraLight.color.set(L.aura); S.auraLight.intensity = 5 * k; S.auraLight.position.set(pos.x, 1.2, pos.z - 0.8);
}

function ballTick(dt, power, k, bp, flying = false) {
  const L = LOOK[power];
  const e = rgb(L.energy);
  S.add.anchor.copy(bp); S.norm.anchor.copy(bp);
  S.ballGlow.position.copy(bp);
  S.ballGlow.material.color.set(power === 'amaterasu' ? '#ff2a3a' : L.energy);
  const near = S.camera.position.distanceTo(bp) < 2.6 ? 0.55 : 1;
  S.ballGlow.scale.setScalar((0.5 + 1.5 * k * (0.9 + Math.random() * 0.2)) * near);
  S.ballGlow.material.opacity = (power === 'amaterasu' ? 0.45 : 0.6) * near;
  S.energyLight.color.set(L.energy); S.energyLight.intensity = 8 * k; S.energyLight.position.copy(bp);
  S.clock += dt;
  const shellOn = (size, color, amp) => {
    S.shell.visible = true; S.shell.position.copy(bp); S.shell.scale.setScalar(size * (1 + Math.sin(S.clock * 30) * 0.03));
    const u = S.shell.material.uniforms; u.uColor.value.set(...rgb(color)); u.uTime.value = S.clock; u.uAmp.value = amp; u.uOp.value = 0.75;
  };
  if (power === 'rasengan') {
    shellOn(0.25 + 0.95 * k, '#3aa8ff', 0.05);
    S.rings.forEach((r, i) => {
      r.visible = true; r.position.copy(bp); const s = (0.3 + 0.95 * k) * (0.85 + i * 0.1); r.scale.setScalar(s);
      r.rotation.set(S.clock * (7 + i * 3), S.clock * (5 - i * 2), i * 1.1);
      r.material.color.set(i === 1 ? '#bfeaff' : '#4fb8ff'); r.material.opacity = 0.55;
    });
    const n = Math.round(60 * dt * (1 + 3 * k));
    for (let i = 0; i < n; i++) S.add.orbit(rand(0, 6.28), (0.4 + 1.1 * k) * rand(0.9, 1.3), rand(-1, 1) * (0.3 + 0.7 * k), rand(9, 16), -rand(1.5, 3), 0, Math.random() < 0.7 ? e : rgb('#ffffff'), 0.5, rand(0.1, 0.2), 0.04, rand(0.25, 0.45));
  } else if (power === 'chidori' || power === 'raikiri') {
    S.shell.visible = true; shellOn(0.22 + 0.3 * k, power === 'chidori' ? '#5aa8ff' : '#7fc8ff', 0.1); S.shell.material.uniforms.uOp.value = 0.5;
    const n = Math.random() < 0.55 ? Math.ceil(1 + 2.2 * k) : 0;
    for (let i = 0; i < n; i++) {
      const d = new V3(rand(-1, 1), rand(-0.6, 1), rand(-1, 1)).normalize().multiplyScalar(rand(0.5, 1.0 + 2.2 * k));
      bolt(bp, bp.clone().add(d), power === 'chidori' ? (Math.random() < 0.4 ? '#8f5bff' : L.energy) : L.energy, 0.8 + k * 0.6);
    }
    if (Math.random() < dt * 9) sfx.zap();
    if (flying) for (let i = 0; i < 2; i++) S.add.spawn(bp.x + rand(-0.2, 0.2), bp.y + rand(-0.2, 0.2), bp.z + rand(-0.2, 0.2), 0, 0, 0, e, 0.5, 0.4, 0.1, 0.25);
  } else if (power === 'amaterasu') {
    const n = Math.round(150 * dt * (1 + 2 * k));
    for (let i = 0; i < n; i++) {
      const a = rand(0, 6.28), r = rand(0.05, 0.2 + 0.45 * k);
      S.norm.spawn(bp.x + Math.cos(a) * r, bp.y + rand(-0.25, 0.15), bp.z + Math.sin(a) * r, rand(-0.25, 0.25), rand(1.2, 2.8), rand(-0.25, 0.25), rgb(Math.random() < 0.85 ? '#030005' : '#1a0012'), 1, rand(0.3, 0.6) * (0.6 + k), 0.08, rand(0.35, 0.65), 1.2, -0.8);
      if (Math.random() < 0.18) S.add.spawn(bp.x + Math.cos(a) * r, bp.y, bp.z + Math.sin(a) * r, 0, rand(1, 2), 0, rgb(Math.random() < 0.5 ? '#ff2a3a' : '#8a2aff'), 0.45, 0.16, 0.04, 0.4);
    }
    S.shell.visible = true; shellOn(0.2 + 0.18 * k, '#c4121e', 0.25); S.shell.material.uniforms.uOp.value = 0.3;
  } else if (power === 'susanoo') {
    shellOn(0.3 + 0.9 * k, Math.sin(S.clock * 8) > 0 ? '#ff2a3a' : '#b04aff', 0.15);
    const n = Math.round(50 * dt * (1 + 3 * k));
    for (let i = 0; i < n; i++) S.add.orbit(rand(0, 6.28), rand(0.5, 1.6) * (0.5 + k), rand(-0.8, 1.2), rand(-6, 6), -rand(0.5, 1.5), rand(0, 1), rgb(Math.random() < 0.5 ? '#ff2a3a' : '#b04aff'), 0.8, rand(0.2, 0.4), 0.05, rand(0.4, 0.7));
    if (Math.random() < dt * 6 * k) bolt(bp, bp.clone().add(new V3(rand(-2, 2), rand(0, 2), rand(-2, 2))), '#ff2a3a', 1.2);
  } else if (power === 'konoha') {
    const n = Math.round(70 * dt * (1 + 2 * k));
    for (let i = 0; i < n; i++) S.add.orbit(rand(0, 6.28), rand(0.6, 1.2) * (0.6 + k), rand(-0.3, 1.6), rand(10, 18), -rand(0.2, 0.6), rand(0.5, 2), rgb(Math.random() < 0.6 ? '#4dff6a' : '#ffffff'), 0.7, rand(0.12, 0.22), 0.04, rand(0.3, 0.6));
    if (Math.random() < dt * 14) S.norm.orbit(rand(0, 6.28), rand(0.8, 1.6), rand(0, 1.5), rand(6, 10), -0.5, 1, rgb(Math.random() < 0.5 ? '#3a9a2a' : '#7acc3a'), 1, 0.12, 0.1, 0.8);
    S.shell.visible = true; shellOn(0.2 + 0.25 * k, '#7dff8a', 0.05);
  } else if (power === 'areia') {
    const n = Math.round(110 * dt * (1 + 2 * k));
    for (let i = 0; i < n; i++) S.norm.orbit(rand(0, 6.28), rand(1.2, 2.2) * (1 - 0.55 * k), rand(-0.35, 1.4) * (1 - 0.5 * k), rand(5, 9) * (Math.random() < 0.5 ? 1 : 1), -rand(0.8, 1.8), rand(-0.3, 0.3), rgb(Math.random() < 0.5 ? '#d9b06a' : '#a8803a'), 0.9, rand(0.08, 0.18), 0.05, rand(0.5, 0.9));
    S.sandShell.visible = k > 0.35;
    const s = flying ? 0.42 : clamp((k - 0.35) / 0.65, 0, 1) * 0.42;
    S.sandShell.position.copy(bp); S.sandShell.scale.setScalar(Math.max(0.01, s)); S.sandShell.rotation.y += dt * 4; S.sandShell.rotation.x += dt * 2;
    S.shell.visible = false;
  } else if (power === 'shinra') {
    shellOn(0.2 + 0.6 * k, '#c8b0ff', 0.08);
    const n = Math.round(70 * dt * (1 + 2 * k));
    if (!flying) for (let i = 0; i < n; i++) {
      const d = new V3(rand(-1, 1), rand(-0.3, 1), rand(-1, 1)).normalize(), r = rand(2.5, 4.5);
      const p = bp.clone().add(d.clone().multiplyScalar(r));
      S.add.spawn(p.x, p.y, p.z, -d.x * r * 2.2, -d.y * r * 2.2, -d.z * r * 2.2, rgb(Math.random() < 0.5 ? '#a070ff' : '#ffffff'), 0.7, 0.12, 0.25, 0.42);
    }
    if (Math.random() < dt * 3) wave(bp, '#c8b0ff', 2.5 * (1 - k * 0.5), 0.5, new V3(0, 0, 1));
  }
  if (flying) {   // rastro
    const c = power === 'amaterasu' ? rgb('#ff2a3a') : e;
    for (let i = 0; i < 6; i++) S.add.spawn(bp.x + rand(-0.15, 0.15), bp.y + rand(-0.15, 0.15), bp.z + rand(-0.15, 0.15), rand(-0.5, 0.5), rand(-0.5, 0.5), rand(-0.5, 0.5), c, 0.5, rand(0.35, 0.6) * (power === 'rasengan' ? 1.6 : 1), 0.05, rand(0.25, 0.45));
    if (power === 'amaterasu') for (let i = 0; i < 4; i++) S.norm.spawn(bp.x, bp.y, bp.z, rand(-0.4, 0.4), rand(0.5, 1.5), rand(-0.4, 0.4), rgb('#050008'), 0.9, rand(0.5, 0.9), 0.15, 0.6, 1, -0.5);
    if (power === 'areia') for (let i = 0; i < 5; i++) S.norm.spawn(bp.x, bp.y, bp.z, rand(-1, 1), rand(-0.5, 0.5), rand(-1, 1), rgb('#d9b06a'), 0.85, rand(0.12, 0.25), 0.05, 0.8, 1, 2);
  }
}

function hideFx() {
  S.shell.visible = false; S.rings.forEach((r) => (r.visible = false)); S.sandShell.visible = false; S.auraShell.visible = false;
  S.ghostGiant.root.visible = false; S.dome.visible = false; S.crater.visible = false;
  S.energyLight.intensity = 0; S.auraLight.intensity = 0; S.ballGlow.scale.setScalar(0.01);
  for (const w of S.waves) w.m.visible = false;
  S.shockSphere.visible = false;
  S.add.clear(); S.norm.clear();
  for (const gh of S.ghosts) S.scene.remove(gh.g);
  S.ghosts = [];
}

// ====================================================================== sequência
let run = null;

export function cinematicReady() { return !!S; }

export function initCinematic(canvas, quality) {
  if (S) return;
  initScene(canvas, quality);
}

export function playSpecial(info, ui, onDone) {
  // info: { shooter: id, keeper: id, goal: bool, teams: [shooterTeam, keeperTeam], short: bool }
  const shooterTeam = info.teams[0], keeperTeam = info.teams[1];
  S.adMeshes.forEach((m) => { m.material.map?.dispose?.(); m.material.map = adTex(shooterTeam, keeperTeam); m.material.needsUpdate = true; });
  for (const P of S.models.values()) P.root.visible = false;
  const getModel = (id, team) => {
    const key = id + '|' + team.name;
    if (!S.models.has(key)) { const P = buildChar(id, team); S.scene.add(P.root); P.shadow = shadowMesh(0.9); S.models.set(key, P); }
    const P = S.models.get(key); P.root.visible = true; P.shadow.visible = true; return P;
  };
  for (const P of S.models.values()) if (P.shadow) P.shadow.visible = false;
  const K = getModel(info.shooter, shooterTeam), G = getModel(info.keeper, keeperTeam);
  const power = CHARS[info.shooter].power || 'rasengan';
  const L = LOOK[power];
  hideFx();
  S.skyU.top.value.set(...rgb(L.sky[0])); S.skyU.mid.value.set(...rgb(L.sky[1])); S.skyU.bot.value.set(...rgb(L.sky[2]));
  S.scene.fog.color.set(L.sky[1]);
  K.root.position.set(0, 0, 0); K.root.rotation.set(0, Math.PI, 0); K.faceMat.map = K.faceN;
  G.root.position.set(0, 0, GOAL_Z + 0.9); G.root.rotation.set(0, 0, 0); G.faceMat.map = G.faceN;
  resetPose(K); resetPose(G);
  K.root.updateMatrixWorld(true);
  const hover = K.root.localToWorld(new V3(-0.1, 0.55, 0.8));
  const ground = K.root.localToWorld(new V3(-0.1, 0.17, 0.75));
  S.ball.position.copy(ground); S.ball.visible = true;
  // destino da bola
  const side = Math.random() < 0.5 ? -1 : 1;
  const target = info.goal ? new V3(side * rand(1.6, 3.1), rand(0.7, 2.1), NET_Z + 0.3) : new V3(side * rand(1.0, 2.4), rand(0.9, 1.7), GOAL_Z + 1.1);
  const wrongSide = info.goal && Math.random() < 0.4;
  const diveX = info.goal ? (wrongSide ? -side * rand(1.4, 2.4) : target.x * 0.5) : target.x - side * 0.55;
  const ctrl = hover.clone().lerp(target, 0.5).add(new V3(-side * rand(1.5, 3), rand(1.2, 2.5), 0));
  const shots = info.short
    ? [['prep', 1.0], ['charge', 1.0], ['kick', 0.9], ['flight', 1.35], ['result', 1.35]]
    : [['prep', 1.4], ['face', 1.05], ['charge', 1.35], ['kick', 1.25], ['flight', 1.7], ['result', 1.75]];
  const total = shots.reduce((a, s) => a + s[1], 0);
  const pw = POWERS[power];
  run = {
    t: 0, shot: -1, done: false, slow: 1, shake: 0, impact: false, kick: K, keep: G, power, info, ui, onDone,
    hover, ground, target, ctrl, diveX, side, total, shots, ballPos: ground.clone(), camPos: new V3(), camLook: new V3(), lastGhost: 0, fading: 0, resultFx: false,
  };
  ui.start(CHARS[info.shooter], pw, shooterTeam);
  speak(pw.voice, pw.pt, 'ja-JP');
  resize();
  run.last = performance.now();
  requestAnimationFrame(frame);
}

export function skipSpecial() {
  if (!run || run.done) return;
  run.t = run.total; // salta para o fim
}

function shotAt(t) {
  let acc = 0;
  for (let i = 0; i < run.shots.length; i++) {
    const [name, d] = run.shots[i];
    if (t < acc + d) return { i, name, k: (t - acc) / d, dur: d };
    acc += d;
  }
  return null;
}

function frame(now) {
  if (!run || run.done) return;
  const realDt = Math.min(0.05, (now - run.last) / 1000); run.last = now;
  run.t += realDt;
  const sh = shotAt(run.t);
  if (!sh) { finish(); return; }
  const first = sh.i !== run.shot;
  if (first) { run.shot = sh.i; run.ui.cut(); }
  const dt = realDt;
  run.slow = 1;
  SHOTS[sh.name](sh.k, dt, first, sh.dur);
  const pdt = dt * run.slow;
  S.add.update(pdt); S.norm.update(pdt);
  updateWaves(pdt); updateGhosts(dt); updateNet(pdt);
  // sombras
  for (const P of [run.kick, run.keep]) { P.shadow.position.set(P.root.position.x, 0.012, P.root.position.z); }
  S.ball.position.copy(run.ballPos);
  S.ballShadow.position.set(run.ballPos.x, 0.013, run.ballPos.z);
  S.ballShadow.scale.setScalar(0.55 / (1 + run.ballPos.y * 0.4));
  // câmera com tremor
  run.shake = Math.max(0, run.shake - dt * 2.2);
  const c = S.camera;
  c.position.copy(run.camPos);
  if (run.shake > 0) c.position.add(new V3(rand(-1, 1), rand(-1, 1), rand(-1, 1)).multiplyScalar(run.shake * 0.12));
  c.lookAt(run.camLook);
  S.add.mat.uniforms.uScale.value = S.norm.mat.uniforms.uScale.value = S.renderer.domElement.height / (2 * Math.tan(c.fov * Math.PI / 360));
  S.renderer.render(S.scene, c);
  requestAnimationFrame(frame);
}

function finish() {
  if (run.done) return;
  run.done = true;
  const r = run;
  r.ui.end(r.info.goal, () => { hideFx(); r.onDone(); });
}

export function resize() {
  if (!S) return;
  const el = S.renderer.domElement;
  const w = el.clientWidth || innerWidth, h = el.clientHeight || innerHeight;
  S.renderer.setSize(w, h, false);
  S.camera.aspect = w / h;
  S.camera.fov = w / h < 1.2 ? 62 : 48;
  S.camera.updateProjectionMatrix();
}

function headPos(P) { return P.headMesh.getWorldPosition(new V3()); }

const SHOTS = {
  // 1. preparação: câmera gira em volta do jogador, aura começa
  prep(k, dt, first) {
    const r = run, K = r.kick;
    if (first) { sfx.whoosh(); r.ui.title(); if (r.power === 'susanoo') r.giantT = 0; }
    if (r.power === 'konoha') {
      // Rock Lee chega correndo a toda velocidade, deixando imagens para trás
      const a = clamp(k / 0.55, 0, 1);
      K.root.position.z = lerp(14, 0, easeOut(a));
      if (a < 1) { poseRun(K, S.clock * 1.6 + k * 10, 1); r.lastGhost += dt; if (r.lastGhost > 0.035) { r.lastGhost = 0; spawnGhost(K, '#4dff6a', 0.4); } for (let i = 0; i < 3; i++) S.norm.spawn(rand(-0.3, 0.3), 0.05, K.root.position.z + 0.3, rand(-1, 1), rand(0.5, 1.5), rand(1, 3), rgb('#c8d8a8'), 0.5, 0.3, 1.0, 0.7, 2, 0.5); }
      else poseWindup(K, (k - 0.55) / 0.45 * 0.6, S.clock);
    } else poseWindup(K, k * 0.55, S.clock);
    poseKeeper(r.keep, S.clock, 0, 0);
    S.clock += dt;
    auraTick(dt, K, r.power, 0.2 + k * 0.5);
    if (r.power === 'susanoo') giantTick(dt, k * 0.4);
    const a = lerp(-1.25, -0.25, easeInOut(k)), rad = lerp(4.6, 3.3, k);
    r.camPos.set(Math.sin(a) * rad, lerp(0.7, 1.35, k), -Math.cos(a) * rad);
    r.camLook.set(K.root.position.x, 1.05, K.root.position.z);
  },
  // 2. close no rosto: olhos mudam, linhas de velocidade
  face(k, dt, first) {
    const r = run, K = r.kick;
    if (first) { K.faceMat.map = K.faceP; r.ui.flash(0.5); r.ui.lines(true); sfx.charge(1.0); r.shake = 0.3; }
    poseWindup(K, 0.6, S.clock); S.clock += dt;
    auraTick(dt, K, r.power, 0.85);
    if (r.power === 'susanoo') giantTick(dt, 0.6);
    const hp = headPos(K);
    const fwd = new V3(0, 0, 1).applyQuaternion(K.head.getWorldQuaternion(new THREE.Quaternion()));
    const dist = lerp(1.0, 0.62, easeOut(k));
    r.camPos.copy(hp).add(fwd.multiplyScalar(dist)).add(new V3(0.05, 0.03, 0));
    r.camLook.copy(hp);
  },
  // 3. a bola sobe e acumula energia
  charge(k, dt, first, dur) {
    const r = run, K = r.kick;
    if (first) { r.ui.lines(false); sfx.charge(dur); K.faceMat.map = K.faceP; }
    poseWindup(K, 0.6 + 0.4 * easeOut(k), S.clock); S.clock += dt;
    poseKeeper(r.keep, S.clock, 0, 0);
    auraTick(dt, K, r.power, 0.9 + 0.1 * k);
    if (r.power === 'susanoo') giantTick(dt, 0.6 + 0.4 * k);
    const up = easeOut(clamp(k * 1.4, 0, 1));
    r.ballPos.copy(r.ground).lerp(r.hover, up);
    S.ball.rotation.y += dt * (6 + 30 * k); S.ball.rotation.x += dt * 4;
    ballTick(dt, r.power, clamp(k * 1.1, 0, 1), r.ballPos);
    const a = lerp(0.9, -0.6, easeInOut(k)), rad = lerp(2.5, 1.9, k);
    r.camPos.set(r.ballPos.x + Math.sin(a) * rad, 0.35 + 0.25 * k, r.ballPos.z - Math.cos(a) * rad);
    r.camLook.copy(r.ballPos).add(new V3(0, 0.25, 0.4));
  },
  // 4. chute em câmera lenta, close no pé
  kick(k, dt, first) {
    const r = run, K = r.kick;
    if (first) { r.ui.title(false); }
    const hitK = 0.62, swingEnd = 0.7;
    const kk = k < swingEnd ? easeIn(k / swingEnd) * hitK : hitK + (k - swingEnd) / (1 - swingEnd) * (1 - hitK);
    if (r.power === 'konoha') { poseKick(K, kk, S.clock); K.root.rotation.y = Math.PI + easeInOut(clamp(k / swingEnd, 0, 1)) * Math.PI * 2; }
    else poseKick(K, kk, S.clock);
    r.slow = k < swingEnd ? 0.25 : 0.12 + (k - swingEnd) * 1.2;
    S.clock += dt * r.slow;
    auraTick(dt * r.slow, K, r.power, 1);
    if (r.power === 'susanoo') giantTick(dt, 1);
    ballTick(dt * r.slow, r.power, 1, r.ballPos);
    S.ball.rotation.y += dt * 10;
    if (r.power === 'konoha' && k < swingEnd) { r.lastGhost += dt; if (r.lastGhost > 0.06) { r.lastGhost = 0; spawnGhost(K, '#4dff6a', 0.35); } }
    if (!r.impact && kk >= hitK) impact();
    // câmera baixa ao lado da bola olhando para o pé
    const bp = r.ballPos;
    r.camPos.set(bp.x + 1.35, 0.32 + k * 0.1, bp.z - 1.1);
    r.camLook.set(bp.x - 0.05, bp.y + 0.05, bp.z + 0.35);
  },
  // 5. a bola voa até o gol; câmera acompanha; goleiro pula
  flight(k, dt, first) {
    const r = run, K = r.kick, G = r.keep;
    if (first) { sfx.whoosh(); r.ui.lines(true, 0.5); r.start = r.ballPos.clone(); }
    const u = k < 0.9 ? k / 0.9 : 1;
    let end = r.target;
    // na defesa, a bola termina exatamente nas luvas do goleiro
    if (!r.info.goal && u > 0.75) { const h = G.handR.getWorldPosition(new V3()).add(G.handL.getWorldPosition(new V3())).multiplyScalar(0.5); end = r.target.clone().lerp(h, (u - 0.75) / 0.25); }
    const p = bezier(r.start, r.ctrl, end, u);
    const prev = r.ballPos.clone(); r.ballPos.copy(p);
    const dir = p.clone().sub(prev); if (dir.lengthSq() < 1e-6) dir.set(0, 0, -1); dir.normalize();
    S.ball.rotation.x -= dt * 30;
    ballTick(dt, r.power, 1, p, true);
    poseKick(K, 1, S.clock); S.clock += dt;
    auraTick(dt, K, r.power, 0.6 * (1 - k));
    if (r.power === 'susanoo') giantTick(dt, 1 - k);
    // goleiro
    const d = clamp((u - 0.5) / 0.5, 0, 1);
    const dirX = Math.sign(r.diveX) || 1;
    poseKeeper(G, S.clock, d, dirX);
    G.root.position.x = lerp(0, r.diveX, easeOut(d));
    G.root.position.y = Math.sin(d * Math.PI) * 0.35;
    G.root.rotation.z = -dirX * 1.25 * easeOut(d);
    if (r.info.goal === false && r.keep.c.save === 'kaiten' && u > 0.6) kaitenTick(dt, (u - 0.6) / 0.4);
    if (r.info.goal === false && r.keep.c.save === 'agua' && u > 0.6) waterTick(dt, (u - 0.6) / 0.4);
    if (k < 0.62) {
      const back = dir.clone().multiplyScalar(r.power === 'rasengan' || r.power === 'susanoo' ? -3.6 : -2.6);
      const want = p.clone().add(back).add(new V3(1.7 * -r.side, 1.05, 0));
      r.camPos.lerp(want, first ? 1 : Math.min(1, dt * 10));
      r.camLook.copy(p).add(dir.clone().multiplyScalar(4));
    } else {
      if (!r.cutKeeper) { r.cutKeeper = true; r.ui.cut(); r.ui.lines(false); }
      r.camPos.set(-r.side * 3.4, 1.15, GOAL_Z + 6.5);
      r.camLook.set(G.root.position.x * 0.5, 1.1, GOAL_Z + 0.5);
    }
  },
  // 6. resultado: gol (rede estufa, explosão) ou defesa
  result(k, dt, first) {
    const r = run, G = r.keep;
    if (first) {
      r.resultFx = true;
      if (r.info.goal) {
        S.net.hit.copy(r.ballPos); S.net.vel = 9;
        r.shake = 1.1; sfx.impact(); setTimeout(() => sfx.goal(), 150);
        explode(r.ballPos, 1.2);
        r.ui.result(true, r.kick.c, null);
        speak('Goooool!', 'Goooool!', 'pt-BR', 1.3);
        r.ballVel = new V3(0, -1, -1.5);
      } else {
        r.shake = 0.7; sfx.save(); sfx.impact();
        explode(r.ballPos, 0.6);
        const tech = G.c.save ? POWERS[G.c.save] : null;
        r.ui.result(false, G.c, tech);
        if (tech) speak(tech.voice, tech.pt, 'ja-JP');
      }
    }
    S.clock += dt;
    if (r.info.goal) {
      r.ballVel.y -= 9 * dt; r.ballPos.addScaledVector(r.ballVel, dt);
      if (r.ballPos.y < 0.17) { r.ballPos.y = 0.17; r.ballVel.y *= -0.4; }
      if (r.ballPos.z < NET_Z + 0.2) { r.ballPos.z = NET_Z + 0.2; r.ballVel.z = 0; }
      // goleiro caído
      G.root.position.y = Math.max(0, G.root.position.y - dt * 2);
      ballTick(dt, r.power, Math.max(0, 1 - k * 2), r.ballPos);
      const confetti = ['#ffd23a', '#ff7a12', '#ffffff', r.info.teams[0].color];
      for (let i = 0; i < 6; i++) S.norm.spawn(rand(-8, 8), rand(6, 9), GOAL_Z + rand(-3, 6), rand(-1, 1), rand(-1, 0), rand(-1, 1), rgb(confetti[i % 4]), 1, 0.12, 0.12, 2.2, 0.8, 1.2);
      r.camPos.set(r.side * 2.6 + Math.sin(k * 1.2) * 0.5, 1.6, NET_Z - 2.6);
      r.camLook.set(r.ballPos.x * 0.6, 1.0, GOAL_Z + 2);
    } else {
      const h = G.handR.getWorldPosition(new V3()).add(G.handL.getWorldPosition(new V3())).multiplyScalar(0.5);
      // goleiro cai segurando a bola
      G.root.position.y = Math.max(0, G.root.position.y - dt * 1.5);
      G.root.position.z = Math.max(GOAL_Z + 0.35, G.root.position.z - dt * 0.6);
      r.ballPos.copy(h);
      ballTick(dt, r.power, Math.max(0, 0.6 - k), r.ballPos);
      if (G.c.save === 'kaiten') kaitenTick(dt, 1 - k * 0.8);
      if (G.c.save === 'agua') waterTick(dt, 1 - k);
      r.camPos.set(-r.side * 2.2, 1.1, GOAL_Z + 3.6);
      r.camLook.copy(h).add(new V3(0, -0.2, 0));
    }
  },
};

function impact() {
  const r = run; r.impact = true;
  const bp = r.ballPos, L = LOOK[r.power];
  r.ui.impact(); sfx.impact(); sfx.kick(2);
  r.shake = 1.2;
  wave(bp, L.energy, 3.5, 0.5, new V3(0, 0, 1));
  wave(bp, '#ffffff', 2.2, 0.35, new V3(0, 0, 1));
  wave(new V3(bp.x, 0.05, bp.z), L.aura, 5, 0.8, 'ground');
  shockSphere(bp, L.energy, 2.2, 0.45);
  burst(S.add, bp, S.quality > 0 ? 160 : 80, L.energy, 14, 0.26, 0.6, { alpha: 0.7 });
  burst(S.add, bp, 40, '#ffffff', 18, 0.14, 0.4, { alpha: 0.8 });
  burst(S.norm, new V3(bp.x, 0.1, bp.z), 50, '#c8c0a8', 6, 0.5, 0.9, { flat: true, up: 0.4, end: 1.4, alpha: 0.6 });
  if (r.power === 'susanoo' || r.power === 'shinra') { S.crater.visible = true; S.crater.position.set(bp.x, 0.015, bp.z + 0.3); S.crater.scale.setScalar(4.5); wave(new V3(bp.x, 0.05, bp.z), '#ffffff', 9, 1.0, 'ground'); }
  if (r.power === 'areia') burst(S.norm, bp, 120, '#d9b06a', 9, 0.18, 1.0, { grav: 3, alpha: 0.95 });
  if (r.power === 'amaterasu') burst(S.norm, bp, 90, '#050008', 6, 0.6, 1.0, { alpha: 0.9, end: 0.2 });
}

function explode(p, power) {
  const L = LOOK[run.power];
  wave(p, L.energy, 4 * power, 0.6, new V3(0, 0, 1));
  wave(p, '#ffffff', 2.5 * power, 0.4, new V3(0, 0, 1));
  shockSphere(p, L.energy, 3.2 * power, 0.7);
  burst(S.add, p, Math.round((S.quality > 0 ? 220 : 110) * power), L.energy, 16 * power, 0.32, 0.8);
  burst(S.add, p, 60, '#ffffff', 22 * power, 0.16, 0.5);
  burst(S.norm, p, 40, run.power === 'amaterasu' ? '#050008' : (run.power === 'areia' ? '#d9b06a' : '#e8e8f0'), 5, 0.6, 1.2, { end: 1.6, alpha: 0.5 });
}

function giantTick(dt, k) {
  const g = S.ghostGiant; g.root.visible = k > 0.02;
  g.root.position.set(0, 0, 2.2); g.root.rotation.y = Math.PI;
  g.root.scale.setScalar(0.55 + 0.1 * k);
  g.mat.uniforms.uOp.value = k * 0.75; g.mat.uniforms.uTime.value = S.clock;
  g.mat.uniforms.uColor.value.set(...rgb(Math.sin(S.clock * 5) > 0.3 ? '#ff3a4a' : '#b04aff'));
}

function kaitenTick(dt, k) {
  const G = run.keep, d = S.dome;
  d.visible = k > 0.02; d.position.set(G.root.position.x, 0, G.root.position.z); d.scale.set(2.2, 2.0, 2.2);
  d.rotation.y += dt * 18;
  d.material.uniforms.uOp.value = clamp(k, 0, 1); d.material.uniforms.uTime.value = S.clock;
  for (let i = 0; i < 6; i++) { const a = rand(0, 6.28); S.add.spawn(d.position.x + Math.cos(a) * 2.1, rand(0, 1.8), d.position.z + Math.sin(a) * 2.1, -Math.sin(a) * 9, 0, Math.cos(a) * 9, rgb('#e8f6ff'), 0.6, 0.2, 0.05, 0.25); }
}

function waterTick(dt, k) {
  const G = run.keep;
  const n = Math.round(160 * dt * clamp(k, 0, 1));
  for (let i = 0; i < n; i++) {
    const x = G.root.position.x + rand(-3, 3);
    S.norm.spawn(x, 0, G.root.position.z + rand(0.4, 1.0), rand(-0.3, 0.3), rand(5, 9), rand(-0.3, 0.3), rgb(Math.random() < 0.5 ? '#3aa8ff' : '#bfe8ff'), 0.75, rand(0.3, 0.6), 0.8, rand(0.6, 0.9), 0.5, 7);
  }
}

function bezier(a, b, c, t) {
  const u = 1 - t;
  return new V3(u * u * a.x + 2 * u * t * b.x + t * t * c.x, u * u * a.y + 2 * u * t * b.y + t * t * c.y, u * u * a.z + 2 * u * t * b.z + t * t * c.z);
}

// voz do aparelho gritando o golpe (se houver voz japonesa; senão, em português)
let voices = [];
function loadVoices() { try { voices = speechSynthesis.getVoices(); } catch (e) { voices = []; } }
try { loadVoices(); speechSynthesis.onvoiceschanged = loadVoices; } catch (e) { /* sem voz */ }
export let voiceOn = true;
export function setVoice(on) { voiceOn = on; }
function speak(text, fallback, lang, rate = 1.05) {
  if (!voiceOn || !window.speechSynthesis) return;
  try {
    speechSynthesis.cancel();
    let v = voices.find((x) => x.lang && x.lang.toLowerCase().startsWith(lang.slice(0, 2).toLowerCase()));
    let t = text;
    if (!v) { v = voices.find((x) => x.lang && x.lang.toLowerCase().startsWith('pt')); t = fallback; }
    const u = new SpeechSynthesisUtterance(t);
    if (v) { u.voice = v; u.lang = v.lang; } else u.lang = 'pt-BR';
    u.rate = rate; u.pitch = 1.15; u.volume = 1;
    speechSynthesis.speak(u);
  } catch (e) { /* voz indisponível */ }
}
