// Sons sintetizados com Web Audio (sem arquivos): chute, apito, torcida, carga, impacto, gol.
let ctx = null, master = null, crowdGain = null, musicTimer = null;
let enabled = true;

export function initAudio() {
  if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
  try {
    ctx = new (window.AudioContext || window.webkitAudioContext)();
  } catch (e) { ctx = null; return; }
  master = ctx.createGain();
  master.gain.value = 0.8;
  master.connect(ctx.destination);
  startCrowd();
  startMusic();
}

export function setMuted(m) {
  enabled = !m;
  if (master) master.gain.value = m ? 0 : 0.8;
}

function noiseBuffer(sec) {
  const b = ctx.createBuffer(1, Math.floor(ctx.sampleRate * sec), ctx.sampleRate);
  const d = b.getChannelData(0);
  for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  return b;
}

function env(g, t, a, peak, d) {
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(peak, t + a);
  g.gain.exponentialRampToValueAtTime(0.0001, t + a + d);
}

function tone(freq, dur, type = 'sine', vol = 0.3, slideTo = null, when = 0) {
  if (!ctx || !enabled) return;
  const t = ctx.currentTime + when;
  const o = ctx.createOscillator(); const g = ctx.createGain();
  o.type = type; o.frequency.setValueAtTime(freq, t);
  if (slideTo) o.frequency.exponentialRampToValueAtTime(slideTo, t + dur);
  env(g, t, 0.005, vol, dur);
  o.connect(g); g.connect(master); o.start(t); o.stop(t + dur + 0.05);
}

function noise(dur, lo, hi, vol = 0.3, when = 0, attack = 0.005) {
  if (!ctx || !enabled) return;
  const t = ctx.currentTime + when;
  const s = ctx.createBufferSource(); s.buffer = noiseBuffer(dur + 0.1);
  const f = ctx.createBiquadFilter(); f.type = 'bandpass';
  f.frequency.setValueAtTime(lo, t); f.frequency.exponentialRampToValueAtTime(hi, t + dur); f.Q.value = 0.8;
  const g = ctx.createGain(); env(g, t, attack, vol, dur);
  s.connect(f); f.connect(g); g.connect(master); s.start(t); s.stop(t + dur + 0.1);
}

export const sfx = {
  kick(power = 1) { tone(160, 0.12, 'sine', 0.5 * power, 50); noise(0.06, 2000, 800, 0.25 * power); },
  pass() { tone(220, 0.08, 'sine', 0.3, 90); noise(0.05, 1800, 900, 0.12); },
  bounce() { tone(120, 0.06, 'sine', 0.15, 70); },
  tackle() { noise(0.25, 600, 200, 0.35); tone(90, 0.15, 'triangle', 0.2, 50); },
  dribble() { noise(0.18, 600, 3000, 0.15, 0, 0.04); },
  whistle(long = false) {
    if (!ctx || !enabled) return;
    const t = ctx.currentTime; const o = ctx.createOscillator(); const g = ctx.createGain();
    const lfo = ctx.createOscillator(); const lg = ctx.createGain();
    o.type = 'sine'; o.frequency.value = 2900; lfo.frequency.value = 38; lg.gain.value = 140;
    lfo.connect(lg); lg.connect(o.frequency);
    const d = long ? 0.9 : 0.35;
    g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.18, t + 0.02);
    g.gain.setValueAtTime(0.18, t + d - 0.05); g.gain.exponentialRampToValueAtTime(0.0001, t + d);
    o.connect(g); g.connect(master); o.start(t); lfo.start(t); o.stop(t + d + 0.05); lfo.stop(t + d + 0.05);
  },
  charge(sec = 1.6) { tone(110, sec, 'sawtooth', 0.08, 880); tone(220, sec, 'sine', 0.1, 1320); noise(sec, 300, 4000, 0.12, 0, sec * 0.8); },
  zap() { for (let i = 0; i < 6; i++) noise(0.03, 5000, 2500, 0.22, i * 0.05); },
  impact() { tone(70, 1.4, 'sine', 0.9, 25); noise(0.9, 3000, 120, 0.6); noise(0.12, 6000, 3000, 0.4); },
  whoosh() { noise(0.6, 400, 4000, 0.35, 0, 0.15); },
  save() { tone(180, 0.2, 'square', 0.15, 90); noise(0.3, 1500, 300, 0.3); },
  goal() { cheer(2.8, 0.55); [523, 659, 784, 1046].forEach((f, i) => tone(f, 0.35, 'triangle', 0.18, null, i * 0.1)); },
  ui() { tone(880, 0.05, 'sine', 0.12); },
};

function cheer(sec, vol) {
  if (!ctx || !enabled) return;
  noise(sec, 500, 1800, vol, 0, 0.25);
  noise(sec * 0.8, 1200, 3000, vol * 0.5, 0.15, 0.3);
}

function startCrowd() {
  const s = ctx.createBufferSource(); s.buffer = noiseBuffer(4); s.loop = true;
  const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 900; f.Q.value = 0.5;
  crowdGain = ctx.createGain(); crowdGain.gain.value = 0.035;
  s.connect(f); f.connect(crowdGain); crowdGain.connect(master); s.start();
}

export function crowdExcite(level) {
  if (!crowdGain || !ctx) return;
  crowdGain.gain.setTargetAtTime(0.035 + 0.12 * Math.min(1, level), ctx.currentTime, 0.3);
}

// trilha curta em laço: baixo + percussão + melodia pentatônica (original)
function startMusic() {
  const bpm = 128, beat = 60 / bpm;
  const scale = [0, 3, 5, 7, 10];
  const root = 57;
  let step = 0;
  const midi = (m) => 440 * Math.pow(2, (m - 69) / 12);
  const prog = [0, 0, 5, 3];
  musicTimer = setInterval(() => {
    if (!ctx || !enabled || ctx.state !== 'running' || document.hidden) return;
    const bar = Math.floor(step / 8) % 4;
    const r = root + prog[bar];
    if (step % 2 === 0) tone(midi(r - 12), beat * 0.9, 'triangle', 0.09);
    if (step % 4 === 0) { tone(120, 0.12, 'sine', 0.16, 45); }
    if (step % 4 === 2) noise(0.06, 3000, 6000, 0.05);
    if (Math.random() < 0.45) {
      const n = r + 12 + scale[Math.floor(Math.random() * scale.length)];
      tone(midi(n), beat * 0.45, 'square', 0.025);
    }
    step++;
  }, (beat / 2) * 1000);
}
