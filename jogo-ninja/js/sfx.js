// =====================================================================
// sfx.js — efeitos sonoros gerados na hora (Web Audio, sem arquivos)
// =====================================================================
let ac = null;
export let muted = false;
export function setMuted(v) { muted = v; }

function ctx() {
  if (!ac) { try { ac = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return null; } }
  if (ac.state === 'suspended') ac.resume();
  return ac;
}
// destrava o áudio no primeiro toque (regra dos navegadores)
addEventListener('pointerdown', () => ctx(), { once: true });
addEventListener('keydown', () => ctx(), { once: true });

function tone(f1, f2, dur, type = 'square', vol = 0.08, delay = 0) {
  const a = ctx(); if (!a || muted) return;
  const t = a.currentTime + delay;
  const o = a.createOscillator(), g = a.createGain();
  o.type = type;
  o.frequency.setValueAtTime(f1, t);
  o.frequency.exponentialRampToValueAtTime(Math.max(20, f2), t + dur);
  g.gain.setValueAtTime(vol, t);
  g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  o.connect(g).connect(a.destination);
  o.start(t); o.stop(t + dur + 0.02);
}

export function sfx(name) {
  switch (name) {
    case 'slash': tone(900, 200, 0.09, 'sawtooth', 0.05); break;
    case 'hit': tone(220, 80, 0.12, 'square', 0.07); break;
    case 'crit': tone(1200, 300, 0.12, 'sawtooth', 0.07); tone(300, 90, 0.15, 'square', 0.06, 0.03); break;
    case 'jutsu': tone(300, 1400, 0.25, 'triangle', 0.08); break;
    case 'hurt': tone(160, 60, 0.18, 'square', 0.08); break;
    case 'kill': tone(500, 900, 0.08, 'triangle', 0.07); tone(900, 1300, 0.1, 'triangle', 0.06, 0.08); break;
    case 'coin': tone(1300, 1800, 0.07, 'square', 0.04); tone(1800, 2400, 0.08, 'square', 0.04, 0.06); break;
    case 'level': [523, 659, 784, 1047].forEach((f, i) => tone(f, f * 1.01, 0.22, 'triangle', 0.09, i * 0.11)); break;
    case 'mission': [660, 880, 990].forEach((f, i) => tone(f, f, 0.16, 'triangle', 0.08, i * 0.1)); break;
    case 'click': tone(700, 500, 0.05, 'triangle', 0.05); break;
    case 'error': tone(200, 140, 0.15, 'square', 0.06); break;
    case 'pickup': tone(700, 1400, 0.15, 'triangle', 0.08); break;
    case 'die': tone(400, 50, 0.8, 'sawtooth', 0.08); break;
  }
}
