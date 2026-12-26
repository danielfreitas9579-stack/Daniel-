// Fluxo do jogo: menu → partida 2D → (chute forte) transição → cena 3D → volta ao 2D → fim.
import { Match } from './match.js';
import { CHARS, TEAMS, POWERS } from './data.js';
import { input, setupInput, clearInput, consume } from './input.js';
import { initAudio, sfx, setMuted, crowdExcite } from './audio.js';

const $ = (id) => document.getElementById(id);
const field = $('field');
const g = field.getContext('2d');

const DEFAULTS = { team: 'konoha', diff: 1, mins: 3, quality: 1, short: 0, voice: 1, sound: 1 };
let settings = { ...DEFAULTS };
try { Object.assign(settings, JSON.parse(localStorage.getItem('nus-settings') || '{}')); } catch (e) { /* sem armazenamento */ }
const saveSettings = () => { try { localStorage.setItem('nus-settings', JSON.stringify(settings)); } catch (e) { /* ok */ } };

let match = null;
let state = 'menu';            // menu | play | pause | zoom | cine | back | end
let zoomT = 0, backT = 0, special = null;
let stats = { specials: [0, 0] };
let cineMod = null;
let vw = 0, vh = 0, dpr = 1;

// ---------------------------------------------------------------- tamanho da tela
function resize() {
  vw = innerWidth; vh = innerHeight;
  dpr = Math.min(window.devicePixelRatio || 1, settings.quality ? 2 : 1.25);
  field.width = Math.round(vw * dpr); field.height = Math.round(vh * dpr);
  cineMod?.resize();
  const touch = matchMedia('(pointer: coarse)').matches;
  $('rotate').classList.toggle('hidden', !(touch && vh > vw && !rotateOk && state !== 'menu'));
  if (state === 'menu') drawMenuBg();
}
let rotateOk = false;
addEventListener('resize', resize);

// ---------------------------------------------------------------- menu
function teamOrder() { return settings.team === 'konoha' ? ['konoha', 'akatsuki'] : ['akatsuki', 'konoha']; }

function drawPortraits() {
  for (const card of document.querySelectorAll('.teamCard')) {
    const id = card.dataset.team, cv = card.querySelector('canvas'), c2 = cv.getContext('2d');
    const m = new Match({}, [id, id === 'konoha' ? 'akatsuki' : 'konoha']);
    c2.clearRect(0, 0, cv.width, cv.height);
    const roster = TEAMS[id].roster;
    const order = [roster[1], roster[3], roster[0], roster[4], roster[2]];
    order.forEach((cid, i) => {
      const p = { team: 0, c: CHARS[cid], x: 0, y: 0, vx: 0, vy: 0, fx: [0.4, 0.2, 0, -0.2, -0.4][i], fy: 0.9, anim: i, act: null, stun: 0, keeper: !!CHARS[cid].keeper, dive: 0, stamina: 1 };
      c2.save();
      c2.translate(40 + i * 70, 108);
      c2.scale(26, 26);
      m.drawShadow(c2, 0, 0, 0.8);
      m.drawPlayer(c2, p);
      c2.restore();
    });
  }
}

function drawMenuBg() { g.setTransform(1, 0, 0, 1, 0, 0); g.fillStyle = '#0b0f24'; g.fillRect(0, 0, field.width, field.height); }

function syncMenu() {
  for (const c of document.querySelectorAll('.teamCard')) c.classList.toggle('sel', c.dataset.team === settings.team);
  for (const seg of document.querySelectorAll('.seg')) {
    const k = seg.dataset.opt;
    for (const b of seg.children) b.classList.toggle('on', String(settings[k]) === b.dataset.v);
  }
}

function setupMenu() {
  for (const c of document.querySelectorAll('.teamCard')) c.addEventListener('click', () => { settings.team = c.dataset.team; saveSettings(); syncMenu(); sfx.ui(); });
  for (const seg of document.querySelectorAll('.seg')) {
    seg.addEventListener('click', (e) => {
      const b = e.target.closest('button'); if (!b) return;
      settings[seg.dataset.opt] = Number(b.dataset.v); saveSettings(); syncMenu(); sfx.ui();
      if (seg.dataset.opt === 'sound') setMuted(!settings.sound);
      if (seg.dataset.opt === 'quality') resize();
    });
  }
  $('playBtn').addEventListener('click', () => { initAudio(); setMuted(!settings.sound); startMatch(); });
  $('fullBtn').addEventListener('click', async () => {
    try {
      if (!document.fullscreenElement) await document.documentElement.requestFullscreen();
      else await document.exitFullscreen();
      try { await screen.orientation?.lock?.('landscape'); } catch (e) { /* nem todo aparelho deixa */ }
    } catch (e) { $('fullBtn').textContent = 'Tela cheia indisponível'; }
  });
  $('pauseBtn').addEventListener('click', () => setPause(true));
  $('resumeBtn').addEventListener('click', () => setPause(false));
  $('restartBtn').addEventListener('click', () => startMatch());
  $('menuBtn').addEventListener('click', () => toMenu());
  $('againBtn').addEventListener('click', () => startMatch());
  $('endMenuBtn').addEventListener('click', () => toMenu());
  $('rotateOk').addEventListener('click', () => { rotateOk = true; resize(); });
  $('cine').addEventListener('pointerdown', () => { if (state === 'cine' && cineMod) cineMod.skipSpecial(); });
}

function toMenu() {
  state = 'menu'; match = null;
  for (const id of ['hud', 'controls', 'pause', 'end']) $(id).classList.add('hidden');
  $('menu').classList.remove('hidden');
  drawMenuBg(); snapshot();
}

// ---------------------------------------------------------------- partida
function startMatch(restore) {
  const ids = teamOrder();
  match = new Match({ onSpecial, onGoal, onEnd }, ids, settings.diff);
  match.time = settings.mins * 60;
  if (restore) { match.score = restore.score; match.time = restore.time; }
  stats = { specials: [0, 0] };
  const t0 = TEAMS[ids[0]], t1 = TEAMS[ids[1]];
  $('n0').textContent = t0.short; $('n1').textContent = t1.short;
  document.querySelector('#board .t0 i').style.background = t0.color;
  document.querySelector('#board .t1 i').style.background = t1.color;
  for (const id of ['menu', 'pause', 'end']) $(id).classList.add('hidden');
  $('hud').classList.remove('hidden'); $('controls').classList.remove('hidden');
  state = 'play'; clearInput();
  resize();
  loadCine();     // carrega a cena 3D em segundo plano
  snapshot();
}

function setPause(on) {
  if (on && state === 'play') { state = 'pause'; $('pause').classList.remove('hidden'); }
  else if (!on && state === 'pause') { state = 'play'; $('pause').classList.add('hidden'); clearInput(); }
}

function onGoal(team, special) {
  snapshot();
  if (special) return;          // a cena 3D já mostrou o gol
  const b = $('banner');
  b.textContent = 'GOOOL!';
  b.style.textShadow = `0 0 30px ${match.teamInfo[team].color}`;
  b.classList.add('on');
  setTimeout(() => b.classList.remove('on'), 1900);
}

function onEnd() {
  setTimeout(() => {
    if (!match) return;
    state = 'end';
    const [a, b] = match.score;
    $('endTitle').textContent = a > b ? 'Vitória!' : a < b ? 'Derrota' : 'Empate';
    $('endScore').textContent = `${match.teamInfo[0].short} ${a} × ${b} ${match.teamInfo[1].short}`;
    $('endStats').textContent = `Chutes fortes: você ${stats.specials[0]}, adversário ${stats.specials[1]}`;
    $('end').classList.remove('hidden');
    $('controls').classList.add('hidden');
    snapshot();
  }, 1200);
}

// ---------------------------------------------------------------- chute forte: 2D → 3D
function loadCine() {
  if (!cineMod) {
    cineMod = import('./cinematic3d.js').then((m) => {
      m.initCinematic($('cine3d'), settings.quality);
      cineMod = m; m.resize();
      return m;
    }).catch((e) => { console.error(e); cineMod = null; });
  }
  return cineMod;
}

function onSpecial(p, info) {
  special = { p, info };
  stats.specials[p.team]++;
  state = 'zoom'; zoomT = 0;
  $('zoomFx').classList.remove('hidden');
  sfx.whoosh(); sfx.charge(0.6);
  crowdExcite(1);
}

async function startCine() {
  const { p, info } = special;
  let m = cineMod;
  if (m && typeof m.then === 'function') { $('loading').classList.remove('hidden'); m = await m; $('loading').classList.add('hidden'); }
  if (!m || !m.playSpecial) { match.resolveSpecial(); state = 'play'; $('zoomFx').classList.add('hidden'); return; }   // sem 3D: resolve direto
  m.setVoice(!!settings.voice);
  state = 'cine';
  $('zoomFx').classList.add('hidden');
  const cine = $('cine'); cine.classList.remove('hidden', 'bars', 'invert');
  $('controls').classList.add('hidden'); $('hud').classList.add('hidden');
  whiteout(1, 0); requestAnimationFrame(() => whiteout(0, 0.35));
  m.resize();
  m.playSpecial({
    shooter: p.id, keeper: info.keeper.id, goal: info.goal,
    teams: [match.teamInfo[p.team], match.teamInfo[1 - p.team]], short: !!settings.short,
  }, cineUI, () => {
    cine.classList.add('hidden');
    $('cineResult').classList.remove('on'); $('cineTitle').classList.remove('on');
    match.resolveSpecial();
    state = 'back'; backT = 0;
    $('controls').classList.remove('hidden'); $('hud').classList.remove('hidden');
    whiteout(0, 0.45);
    clearInput();
  });
}

function whiteout(op, sec) { const w = $('whiteout'); w.style.transition = `opacity ${sec}s`; w.style.opacity = op; }

// interface da cena (textos, flash, barras de cinema)
const cineUI = {
  start(c, pw, team) {
    const t = $('cineTitle'); t.classList.remove('on');
    t.style.setProperty('--c', team.color);
    t.querySelector('.who').textContent = c.name.toUpperCase();
    t.querySelector('.tech').textContent = pw.label;
    t.querySelector('.sub').textContent = pw.sub;
    $('cineResult').classList.remove('on');
    $('cineLines').classList.remove('on');
    $('cineSkip').style.opacity = 1;
    setTimeout(() => $('cine').classList.add('bars'), 30);
  },
  title(on = true) { $('cineTitle').classList.toggle('on', on); },
  cut() { const f = $('cineFlash'); f.style.transition = 'none'; f.style.opacity = 0.35; requestAnimationFrame(() => { f.style.transition = 'opacity 0.18s'; f.style.opacity = 0; }); },
  flash(a = 1) { const f = $('cineFlash'); f.style.transition = 'none'; f.style.opacity = a; requestAnimationFrame(() => { f.style.transition = 'opacity 0.3s'; f.style.opacity = 0; }); },
  lines(on, sec) { const l = $('cineLines'); l.classList.toggle('on', on); if (on && sec) setTimeout(() => l.classList.remove('on'), sec * 1000); },
  impact() {
    const c = $('cine');
    this.flash(1);
    setTimeout(() => c.classList.add('invert'), 60);
    setTimeout(() => c.classList.remove('invert'), 200);
    navigator.vibrate?.(80);
  },
  result(goal, c, tech) {
    const r = $('cineResult');
    r.style.setProperty('--c', goal ? match.teamInfo[special.p.team].color : '#4fc3ff');
    r.querySelector('.big').textContent = goal ? 'GOOOL!' : (tech ? tech.label + '!' : 'DEFENDEU!');
    r.querySelector('.small').textContent = goal ? `${c.name} marca com ${POWERS[c.power].label}` : `${c.name} segurou o chute`;
    r.classList.add('on');
    $('cineSkip').style.opacity = 0;
  },
  end(goal, cb) { whiteout(1, 0.22); setTimeout(cb, 240); },
};

// ---------------------------------------------------------------- HUD
let lastHud = '';
function updateHud() {
  const m = match;
  const t = Math.ceil(m.time), mm = Math.floor(t / 60), ss = String(t % 60).padStart(2, '0');
  const key = `${m.score[0]}|${m.score[1]}|${mm}:${ss}|${Math.floor(m.energy[0])}`;
  const owner = m.ball.owner;
  const has = owner && owner === m.controlled;
  $('bShoot').textContent = has ? 'CHUTE' : 'CARRINHO';
  $('bPass').textContent = has ? 'PASSE' : 'TROCAR';
  const full = m.energy[0] >= 100;
  $('bSpecial').classList.toggle('ready', full && has);
  $('chakra').classList.toggle('full', full);
  $('chakraTxt').textContent = full ? (has ? 'CHUTE FORTE PRONTO!' : 'CHAKRA CHEIO · PEGUE A BOLA') : 'CHAKRA';
  if (key === lastHud) return;
  lastHud = key;
  $('s0').textContent = m.score[0]; $('s1').textContent = m.score[1];
  $('clock').textContent = `${mm}:${ss}`;
  $('chakraFill').style.width = `${Math.min(100, m.energy[0])}%`;
}

// ---------------------------------------------------------------- laço
let last = performance.now();
function loop(now) {
  const dt = Math.min(0.05, (now - last) / 1000); last = now;
  if (match && state !== 'menu') {
    if (consume('pause')) { state === 'play' ? setPause(true) : setPause(false); }
    if (state === 'play' || state === 'end') { match.update(dt); updateHud(); }
    if (state === 'back') { backT += dt; match.update(dt); updateHud(); if (backT > 0.45) state = 'play'; }
    let zoom = 1, focus = null;
    if (state === 'zoom') {
      zoomT += dt;
      const k = Math.min(1, zoomT / 0.55);
      zoom = 1 + 2.6 * k * k; focus = special.p;
      match.updateFx(dt);
      if (zoomT >= 0.55) { state = 'cine-wait'; whiteout(1, 0.08); setTimeout(startCine, 90); }
    } else if (state === 'back') {
      const k = Math.min(1, backT / 0.45);
      zoom = 1 + 1.6 * (1 - k) * (1 - k); focus = match.ball;
    }
    if (state !== 'cine') {
      g.setTransform(dpr, 0, 0, dpr, 0, 0);
      match.draw(g, vw, vh, zoom, focus);
    }
  }
  requestAnimationFrame(loop);
}

// ---------------------------------------------------------------- guardar estado (recarregar a página)
function snapshot() {
  window.claude?.hot?.snapshot?.(() => ({
    settings,
    match: match && state !== 'end' ? { score: match.score.slice(), time: match.time } : null,
  }));
}

function boot(data) {
  if (data?.settings) Object.assign(settings, data.settings);
  setupInput(() => initAudio());
  setupMenu(); syncMenu();
  resize();
  document.fonts?.ready?.then(drawPortraits);
  drawPortraits();
  if (data?.match) startMatch(data.match);
  addEventListener('visibilitychange', () => { if (document.hidden) setPause(true); });
  setInterval(snapshot, 5000);
  requestAnimationFrame(loop);
  window.__nus = { get match() { return match; }, get state() { return state; }, settings, startMatch, forceSpecial: (id, goal) => {
    const p = (id && match.players.find((q) => q.id === id)) || match.controlled;
    match.ball.owner = p; match.energy[p.team] = 100; match.startSpecial(p);
    if (goal !== undefined) match.specialInfo.goal = goal;
  } };
}

window.claude?.hot?.ready ? window.claude.hot.ready(boot) : boot(window.claude?.hot?.data ?? {});
