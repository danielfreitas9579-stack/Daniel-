// Partida 2D: campo visto de cima (com leve perspectiva), 5 contra 5, física da bola,
// IA de linha e de goleiro, posse, passe, drible, carrinho e chute. Desenho em Canvas 2D.
import { CHARS, TEAMS } from './data.js';
import { input, consume } from './input.js';
import { sfx, crowdExcite } from './audio.js';

export const W = 100, H = 62;            // campo em metros
const GOAL_HALF = 7, GOAL_DEPTH = 3, GOAL_H = 2.6;
const MATCH_SECONDS = 180;
const ENERGY_MAX = 100;

const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const len = (x, y) => Math.hypot(x, y);
const lerp = (a, b, t) => a + (b - a) * t;
const rand = (a, b) => a + Math.random() * (b - a);

// posições base (time que ataca para a direita); espelhadas para o outro time
const FORMATION = [
  { x: 3, y: 31 },      // goleiro
  { x: 26, y: 20 },     // defensor
  { x: 26, y: 42 },
  { x: 44, y: 24 },     // atacantes
  { x: 44, y: 38 },
];

export class Match {
  constructor(hooks, teamIds = ['konoha', 'akatsuki'], difficulty = 1) {
    this.hooks = hooks;
    this.diff = difficulty;           // 0 fácil, 1 normal, 2 difícil
    this.switchT = 0;               // { onSpecial(player, info), onGoal(team), onEnd() }
    this.players = [];
    this.ball = { x: W / 2, y: H / 2, z: 0, vx: 0, vy: 0, vz: 0, owner: null, spin: 0, glow: 0, trail: [], last: null, lastTeam: 0, hot: 0 };
    this.score = [0, 0];
    this.energy = [40, 40];
    this.time = MATCH_SECONDS;
    this.state = 'kickoff';           // kickoff | play | goal | special | end
    this.stateT = 0;
    this.particles = [];
    this.texts = [];
    this.shake = 0;
    this.cam = { x: W / 2, y: H / 2, zoom: 1, tx: W / 2, ty: H / 2, targetZoom: 1 };
    this.controlled = null;
    this.kickoffTeam = 0;
    for (let t = 0; t < 2; t++) {
      TEAMS[teamIds[t]].roster.forEach((id, i) => {
        const c = CHARS[id];
        this.players.push({
          team: t, idx: i, id, c, keeper: !!c.keeper,
          x: 0, y: 0, vx: 0, vy: 0, fx: t === 0 ? 1 : -1, fy: 0,
          stamina: 1, noPick: 0, protect: 0, stun: 0, act: null, actT: 0, anim: Math.random() * 10,
          holdT: 0, think: Math.random() * 0.3, aiTarget: null, dive: 0,
        });
      });
    }
    this.teamInfo = [TEAMS[teamIds[0]], TEAMS[teamIds[1]]];
    this.resetPositions(0);
  }

  // ------------------------------------------------------------------ utilidades
  side(team) { return team === 0 ? 1 : -1; }       // direção de ataque
  goalX(team) { return team === 0 ? W : 0; }        // gol que o time ATACA
  ownGoalX(team) { return team === 0 ? 0 : W; }
  mates(p) { return this.players.filter((q) => q.team === p.team && q !== p); }
  foes(p) { return this.players.filter((q) => q.team !== p.team); }
  keeperOf(team) { return this.players.find((q) => q.team === team && q.keeper); }

  resetPositions(kickTeam) {
    this.kickoffTeam = kickTeam;
    for (const p of this.players) {
      const f = FORMATION[p.idx];
      const fx = p.team === 0 ? f.x : W - f.x;
      p.x = fx * (p.keeper ? 1 : 0.85); if (p.team === 1 && !p.keeper) p.x = W - f.x * 0.85;
      p.y = f.y; p.vx = p.vy = 0; p.act = null; p.stun = 0; p.dive = 0; p.fx = this.side(p.team); p.fy = 0;
    }
    // quem dá a saída fica na bola
    const kicker = this.players.find((p) => p.team === kickTeam && p.idx === 3);
    kicker.x = W / 2 - this.side(kickTeam) * 0.9; kicker.y = H / 2;
    const b = this.ball;
    Object.assign(b, { x: W / 2, y: H / 2, z: 0, vx: 0, vy: 0, vz: 0, owner: null, glow: 0, trail: [], hot: 0 });
    this.state = 'kickoff'; this.stateT = 0;
    if (!this.controlled || this.controlled.team !== 0 || kickTeam === 0) this.controlled = kickTeam === 0 ? kicker : this.players.find((p) => p.team === 0 && p.idx === 3);
  }

  // ------------------------------------------------------------------ laço principal
  update(dt) {
    this.stateT += dt;
    this.updateFx(dt);
    if (this.state === 'special' || this.state === 'end') return;
    if (this.state === 'kickoff') {
      if (this.stateT > 1.4) { this.state = 'play'; sfx.whistle(); }
      this.updateCamera(dt);
      return;
    }
    if (this.state === 'goal') {
      this.updatePlayers(dt, true);
      this.updateBall(dt);
      if (this.stateT > 3.0) {
        if (this.time <= 0) return this.finish();
        this.resetPositions(this.lastConceded);
      }
      this.updateCamera(dt);
      return;
    }
    this.time -= dt;
    if (this.time <= 0) { this.time = 0; return this.finish(); }
    for (let t = 0; t < 2; t++) this.energy[t] = Math.min(ENERGY_MAX, this.energy[t] + dt * 1.6);
    this.handleUser(dt);
    this.autoSwitch(dt);
    this.updatePlayers(dt, false);
    this.updateBall(dt);
    this.updateCamera(dt);
    crowdExcite(this.ball.owner ? Math.max(0, 1 - Math.abs(this.ball.x - this.goalX(this.ball.owner.team)) / 40) : 0.2);
  }

  finish() {
    if (this.state === 'end') return;
    this.state = 'end';
    sfx.whistle(true);
    this.hooks.onEnd?.();
  }

  // ------------------------------------------------------------------ jogador humano
  handleUser(dt) {
    const p = this.controlled;
    if (!p) return;
    const b = this.ball;
    const has = b.owner === p;
    if (consume('special')) {
      if (has && this.energy[0] >= ENERGY_MAX) return this.startSpecial(p);
      if (has) this.say(p, 'Chakra insuficiente', '#9fb3ff');
    }
    if (consume('shoot')) {
      if (has) this.shoot(p, input.y);
      else this.tackle(p);
    }
    if (consume('pass')) {
      if (has) this.pass(p, input.x || p.fx, input.y || p.fy);
      else this.switchPlayer();
    }
    if (consume('dribble')) {
      if (has) this.dribbleDash(p, input.x || p.fx, input.y || p.fy);
      else this.tackle(p);
    }
  }

  // na defesa, passa o controle para quem está mais perto da bola
  autoSwitch(dt) {
    this.switchT -= dt;
    const b = this.ball, cp = this.controlled;
    if (this.switchT > 0 || !cp || (b.owner && b.owner.team === 0)) return;
    const dc = len(cp.x - b.x, cp.y - b.y);
    if (dc < 9) return;
    let best = null, bd = 1e9;
    for (const q of this.players) {
      if (q.team !== 0 || q.keeper) continue;
      const d = len(q.x - b.x, q.y - b.y);
      if (d < bd) { bd = d; best = q; }
    }
    if (best && best !== cp && bd < dc - 5) { this.controlled = best; this.switchT = 0.8; }
  }

  switchPlayer() {
    const b = this.ball;
    let best = null, bd = 1e9;
    for (const q of this.players) {
      if (q.team !== 0 || q.keeper || q === this.controlled) continue;
      const d = len(q.x - b.x, q.y - b.y);
      if (d < bd) { bd = d; best = q; }
    }
    if (best) { this.controlled = best; sfx.ui(); }
  }

  // ------------------------------------------------------------------ ações
  shoot(p, aimY, power = 1) {
    const b = this.ball;
    const gx = this.goalX(p.team);
    const ty = H / 2 + clamp(aimY, -1, 1) * (GOAL_HALF - 1.2) + rand(-2.2, 2.2) / (p.c.control);
    const dx = gx - p.x, dy = ty - p.y, d = len(dx, dy);
    const sp = (27 + Math.min(8, d * 0.12)) * p.c.shot * power;
    this.release(p);
    b.vx = dx / d * sp; b.vy = dy / d * sp; b.vz = clamp(d * 0.12, 2, 6) * rand(0.6, 1.1);
    b.hot = 1;
    p.act = 'kick'; p.actT = 0.25;
    this.shake = Math.max(this.shake, 0.25);
    sfx.kick(1.2);
    this.burst(b.x, b.y, '#ffffff', 10, 6);
  }

  pass(p, dirX, dirY) {
    const mates = this.mates(p).filter((q) => !q.keeper || p.keeper);
    const l = len(dirX, dirY) || 1;
    dirX /= l; dirY /= l;
    let best = null, bs = -1e9;
    for (const q of mates) {
      const dx = q.x - p.x, dy = q.y - p.y, d = len(dx, dy) || 1;
      const align = (dx * dirX + dy * dirY) / d;
      let blocked = 0;
      for (const f of this.foes(p)) {
        const t = clamp(((f.x - p.x) * dx + (f.y - p.y) * dy) / (d * d), 0, 1);
        const px = p.x + dx * t, py = p.y + dy * t;
        if (len(f.x - px, f.y - py) < 2.2) blocked++;
      }
      const s = align * 2.2 - d * 0.02 - blocked * 0.9 + (q.keeper ? -2 : 0);
      if (s > bs) { bs = s; best = q; }
    }
    if (!best) return;
    const b = this.ball;
    const lead = 0.35;
    const tx = best.x + best.vx * lead, ty = best.y + best.vy * lead;
    const dx = tx - p.x, dy = ty - p.y, d = len(dx, dy) || 1;
    const sp = clamp(d * 2.1, 14, 30);
    this.release(p);
    b.vx = dx / d * sp; b.vy = dy / d * sp; b.vz = d > 22 ? 5 : 0.8;
    p.act = 'kick'; p.actT = 0.18;
    this.energy[p.team] = Math.min(ENERGY_MAX, this.energy[p.team] + 4);
    best.receiveT = 1.2;
    if (p.team === 0) this.controlled = best;
    sfx.pass();
  }

  dribbleDash(p, dx, dy) {
    if (p.act === 'dash' || p.stamina < 0.2) return;
    const l = len(dx, dy) || 1;
    p.act = 'dash'; p.actT = 0.3; p.protect = 0.55;
    p.vx = dx / l * 19; p.vy = dy / l * 19;
    p.stamina = Math.max(0, p.stamina - 0.2);
    this.energy[p.team] = Math.min(ENERGY_MAX, this.energy[p.team] + 5);
    sfx.dribble();
    this.burst(p.x, p.y, p.c.aura, 8, 4);
  }

  tackle(p) {
    if (p.act === 'tackle' || p.stun > 0 || p.keeper) return;
    let fx = p.fx, fy = p.fy;
    const b = this.ball;
    const tx = b.x - p.x, ty = b.y - p.y, td = len(tx, ty);
    if (td < 6 && td > 0.01) { fx = tx / td; fy = ty / td; }
    p.act = 'tackle'; p.actT = 0.38;
    p.vx = fx * 17; p.vy = fy * 17; p.fx = fx; p.fy = fy;
    sfx.tackle();
    this.burst(p.x, p.y, '#cfe0a8', 10, 4);
  }

  release(p) {
    const b = this.ball;
    if (b.owner === p) { b.owner = null; p.noPick = 0.3; }
    b.last = p; b.lastTeam = p.team;
  }

  steal(from, by) {
    const b = this.ball;
    b.owner = null;
    from.noPick = 0.6; from.stun = 0.45;
    const a = Math.atan2(by.y - from.y, by.x - from.x);
    b.vx = Math.cos(a) * 5 + rand(-2, 2); b.vy = Math.sin(a) * 5 + rand(-2, 2); b.vz = 1.5;
    this.energy[by.team] = Math.min(ENERGY_MAX, this.energy[by.team] + 7);
    sfx.tackle();
    this.say(by, 'ROUBOU!', '#ffd86b');
    this.burst(from.x, from.y, '#ffffff', 12, 6);
  }

  // ------------------------------------------------------------------ chute forte (cena 3D)
  startSpecial(p) {
    const gx = this.goalX(p.team);
    const d = len(gx - p.x, H / 2 - p.y);
    const keeper = this.keeperOf(1 - p.team);
    let chance = 0.78 - Math.max(0, d - 18) * 0.012 + (p.c.shot - 1) * 0.6;
    if (p.team === 1) chance -= [0.25, 0.12, 0.02][this.diff];   // o computador acerta menos
    const goal = Math.random() < clamp(chance, 0.3, 0.9);
    this.energy[p.team] = 0;
    this.state = 'special';
    this.specialInfo = { p, keeper, goal, dist: d };
    this.hooks.onSpecial?.(p, this.specialInfo);
  }

  resolveSpecial() {
    const { p, keeper, goal } = this.specialInfo;
    const b = this.ball;
    b.owner = null; b.trail = [];
    if (goal) {
      b.x = this.goalX(p.team) + this.side(p.team) * 1.6; b.y = H / 2 + rand(-4, 4); b.z = 0.5; b.vx = b.vy = b.vz = 0;
      this.scoreGoal(p.team, true);
    } else {
      // o goleiro fica com a bola dentro do campo, de frente para o jogo
      const sd = this.side(keeper.team);
      keeper.x = this.ownGoalX(keeper.team) + sd * 2.4; keeper.y = clamp(keeper.y, H / 2 - GOAL_HALF, H / 2 + GOAL_HALF);
      keeper.fx = sd; keeper.fy = 0; keeper.vx = keeper.vy = 0; keeper.dive = 0;
      b.x = keeper.x + sd * 0.5; b.y = keeper.y; b.z = 0; b.vx = b.vy = 0;
      b.owner = keeper; keeper.holdT = 0;
      this.state = 'play'; this.stateT = 0;
      this.say(keeper, 'DEFESA!', '#9fe0ff');
    }
  }

  scoreGoal(team, special = false) {
    this.score[team]++;
    this.lastConceded = 1 - team;
    this.state = 'goal'; this.stateT = 0;
    this.goalFlash = { team, t: 0, special };
    this.shake = 0.8;
    sfx.goal();
    for (let i = 0; i < 70; i++) {
      this.particles.push({ x: this.ball.x, y: this.ball.y, z: rand(0, 3), vx: rand(-12, 12), vy: rand(-12, 12), vz: rand(4, 14),
        life: rand(1.2, 2.4), max: 2.4, c: ['#ffd86b', '#ffffff', this.teamInfo[team].alt, '#7fd8ff'][i % 4], s: rand(0.25, 0.5), confetti: true });
    }
    this.hooks.onGoal?.(team, special);
  }

  // ------------------------------------------------------------------ jogadores
  updatePlayers(dt, celebrating) {
    const b = this.ball;
    const attackTeam = b.owner ? b.owner.team : -1;
    // quem persegue a bola (1 por time)
    const chaser = [null, null];
    for (let t = 0; t < 2; t++) {
      let best = null, bd = 1e9;
      const px = b.x + b.vx * 0.25, py = b.y + b.vy * 0.25;
      for (const q of this.players) {
        if (q.team !== t || q.keeper || q.stun > 0) continue;
        const d = len(q.x - px, q.y - py);
        if (d < bd) { bd = d; best = q; }
      }
      chaser[t] = best;
    }
    for (const p of this.players) {
      p.anim += dt;
      p.noPick = Math.max(0, p.noPick - dt);
      p.protect = Math.max(0, p.protect - dt);
      p.receiveT = Math.max(0, (p.receiveT || 0) - dt);
      if (p.stun > 0) { p.stun -= dt; p.vx *= 0.85; p.vy *= 0.85; this.move(p, dt); continue; }
      if (p.act) {
        p.actT -= dt;
        if (p.act === 'dash' || p.act === 'tackle') {
          p.vx *= Math.pow(0.08, dt); p.vy *= Math.pow(0.08, dt);
          if (p.act === 'tackle') this.checkTackle(p);
        }
        if (p.actT <= 0) p.act = null;
        if (p.act === 'dash' || p.act === 'tackle') { this.move(p, dt); continue; }
      }
      let tx = 0, ty = 0, sprint = false;
      if (celebrating) {
        // comemoração / volta ao campo
        if (this.goalFlash && p.team === this.goalFlash.team && !p.keeper) {
          const s = this.players.find((q) => q.team === p.team && q.idx === 3);
          tx = (s.x + Math.cos(p.idx * 2) * 3) - p.x; ty = (s.y + Math.sin(p.idx * 2) * 3) - p.y;
        }
      } else if (p === this.controlled) {
        tx = input.x; ty = input.y; sprint = input.held.has('sprint');
        const l = len(tx, ty);
        if (l > 1) { tx /= l; ty /= l; }
        this.applyMove(p, tx, ty, l > 0.05 ? Math.min(1, l) : 0, sprint, dt);
        this.move(p, dt);
        continue;
      } else if (p.keeper) {
        this.keeperAI(p, dt);
        this.move(p, dt);
        continue;
      } else {
        const r = this.fieldAI(p, dt, attackTeam, chaser[p.team] === p);
        tx = r.x; ty = r.y; sprint = r.sprint;
      }
      const l = len(tx, ty);
      const urgency = clamp(l / 3, 0, 1);
      this.applyMove(p, l ? tx / l : 0, l ? ty / l : 0, l > 0.4 ? urgency : 0, sprint, dt);
      this.move(p, dt);
    }
    // jogadores não se atravessam
    for (let i = 0; i < this.players.length; i++) {
      for (let j = i + 1; j < this.players.length; j++) {
        const a = this.players[i], c = this.players[j];
        const dx = c.x - a.x, dy = c.y - a.y, d = len(dx, dy);
        if (d > 0 && d < 1.3) {
          const push = (1.3 - d) * 0.5;
          a.x -= dx / d * push; a.y -= dy / d * push; c.x += dx / d * push; c.y += dy / d * push;
        }
      }
    }
    if (!celebrating) this.contactSteals(dt);
  }

  applyMove(p, dx, dy, amount, sprint, dt) {
    const hasBall = this.ball.owner === p;
    let max = 9.2 * p.c.speed * (hasBall ? 0.9 : 1);
    if (p.keeper) max = 8.5;
    if (sprint && p.stamina > 0.05 && amount > 0) { max *= 1.42; p.stamina = Math.max(0, p.stamina - dt * 0.32); }
    else p.stamina = Math.min(1, p.stamina + dt * 0.18);
    const wantX = dx * max * amount, wantY = dy * max * amount;
    const acc = amount > 0 ? 9 : 7;
    p.vx += (wantX - p.vx) * Math.min(1, acc * dt);
    p.vy += (wantY - p.vy) * Math.min(1, acc * dt);
    if (amount > 0.05) { p.fx = dx; p.fy = dy; }
    if (sprint && amount > 0.5 && Math.random() < dt * 14) this.dust(p.x, p.y);
  }

  move(p, dt) {
    p.x += p.vx * dt; p.y += p.vy * dt;
    p.x = clamp(p.x, -1.5, W + 1.5); p.y = clamp(p.y, 0.6, H - 0.6);
  }

  checkTackle(p) {
    const b = this.ball;
    if (b.owner && b.owner.team !== p.team && len(b.owner.x - p.x, b.owner.y - p.y) < 1.7) {
      if (b.owner.protect > 0) { this.say(b.owner, 'DRIBLOU!', '#7dff8a'); p.act = null; p.stun = 0.5; return; }
      this.steal(b.owner, p);
      p.act = null;
    } else if (!b.owner && b.z < 1 && len(b.x - p.x, b.y - p.y) < 1.6) {
      b.vx = p.vx * 1.1; b.vy = p.vy * 1.1;
      b.last = p; b.lastTeam = p.team;
    }
  }

  contactSteals(dt) {
    const b = this.ball;
    if (!b.owner || b.owner.keeper) return;
    const c = b.owner;
    for (const f of this.foes(c)) {
      if (f.keeper || f.stun > 0) continue;
      const d = len(f.x - c.x, f.y - c.y);
      if (d < 1.5 && c.protect <= 0) {
        const rate = f === this.controlled ? 1.5 : (f.team === 1 ? [0.7, 1.15, 1.7][this.diff] : 1.6);
        if (Math.random() < dt * rate) { this.steal(c, f); return; }
      }
    }
  }

  // ------------------------------------------------------------------ IA de linha
  fieldAI(p, dt, attackTeam, isChaser) {
    const b = this.ball, side = this.side(p.team);
    const gx = this.goalX(p.team);
    const f = FORMATION[p.idx];
    const shift = clamp((b.x - W / 2) * 0.55, -22, 22);
    let homeX = (p.team === 0 ? f.x : W - f.x) + shift;
    let homeY = f.y + (b.y - H / 2) * 0.35;
    if (b.owner === p) {
      // conduz a bola
      p.think -= dt;
      const dGoal = len(gx - p.x, H / 2 - p.y);
      const foes = this.foes(p).filter((q) => !q.keeper);
      let near = null, nd = 1e9;
      for (const q of foes) { const d = len(q.x - p.x, q.y - p.y); if (d < nd) { nd = d; near = q; } }
      if (p.think <= 0) {
        p.think = rand(0.25, 0.45);
        if (this.energy[p.team] >= ENERGY_MAX && dGoal < 34 && Math.random() < 0.7) { this.startSpecial(p); return { x: 0, y: 0 }; }
        const shootLine = dGoal < 21 || (dGoal < 28 && nd > 4);
        if (shootLine && Math.random() < 0.65) { this.shoot(p, rand(-1, 1)); return { x: 0, y: 0 }; }
        if (nd < 3.2 && Math.random() < 0.55) { this.pass(p, side, rand(-0.6, 0.6)); return { x: 0, y: 0 }; }
        if (nd < 2.6 && Math.random() < 0.4) this.dribbleDash(p, side, near && near.y > p.y ? -0.8 : 0.8);
      }
      let dx = gx - p.x, dy = H / 2 - p.y;
      const dl = len(dx, dy) || 1; dx /= dl; dy /= dl;
      if (near && nd < 6) {
        const ax = p.x - near.x, ay = p.y - near.y, al = len(ax, ay) || 1;
        dx += ax / al * 0.9 * (6 - nd) / 6; dy += ay / al * 1.2 * (6 - nd) / 6;
      }
      return { x: dx * 3, y: dy * 3, sprint: nd < 5 && p.stamina > 0.4 };
    }
    if (attackTeam === p.team) {
      // apoio: abre espaço à frente
      homeX += side * 10;
      homeY += (p.idx % 2 ? 6 : -6);
      const owner = b.owner;
      if (owner && len(owner.x - p.x, owner.y - p.y) < 6) homeY += (p.y > owner.y ? 4 : -4);
    } else if (isChaser) {
      const lead = b.owner ? 0.15 : 0.3;
      const tx = b.x + b.vx * lead, ty = b.y + b.vy * lead;
      // IA do adversário dá carrinho às vezes
      const dd = len(tx - p.x, ty - p.y);
      if (b.owner && b.owner.team !== p.team && dd < 3.2 && Math.random() < dt * (p.team === 1 ? 0.9 : 1.2)) this.tackle(p);
      return { x: tx - p.x, y: ty - p.y, sprint: dd > 6 && p.stamina > 0.3 };
    } else if (p.receiveT > 0 && !b.owner) {
      return { x: b.x - p.x, y: b.y - p.y, sprint: true };
    } else {
      // defesa: fica entre a bola e o próprio gol
      const og = this.ownGoalX(p.team);
      const mx = lerp(b.x, og, 0.45), my = lerp(b.y, H / 2, 0.4);
      if (p.idx <= 2) { homeX = lerp(homeX, mx, 0.6); homeY = lerp(homeY, my + (p.idx === 1 ? -4 : 4), 0.5); }
    }
    homeX = clamp(homeX, 4, W - 4); homeY = clamp(homeY, 3, H - 3);
    return { x: homeX - p.x, y: homeY - p.y, sprint: false };
  }

  // ------------------------------------------------------------------ IA do goleiro
  keeperAI(p, dt) {
    const b = this.ball;
    const og = this.ownGoalX(p.team), side = this.side(p.team);
    if (b.owner === p) {
      p.holdT += dt;
      p.vx *= 0.8; p.vy *= 0.8;
      if (p.holdT > 1.1) {
        p.holdT = 0;
        this.pass(p, side, rand(-0.8, 0.8));
        const k = this.ball;
        k.vx *= 1.25; k.vy *= 1.25; k.vz = 6;
      }
      return;
    }
    let ty = clamp(b.y, H / 2 - GOAL_HALF + 1, H / 2 + GOAL_HALF - 1);
    let tx = og + side * clamp(1.6 + Math.max(0, 20 - Math.abs(b.x - og)) * 0.12, 1.6, 4);
    const toward = (og - b.x) * b.vx > 0 && Math.abs(b.vx) > 8 && !b.owner;
    if (toward) {
      const tHit = (og - b.x) / b.vx;
      if (tHit > 0 && tHit < 1.6) ty = clamp(b.y + b.vy * tHit, H / 2 - GOAL_HALF - 1, H / 2 + GOAL_HALF + 1);
    }
    const dx = tx - p.x, dy = ty - p.y, d = len(dx, dy);
    const sp = toward ? 13.5 : 7.5;
    p.vx = d > 0.2 ? dx / d * Math.min(sp, d * 6) : 0;
    p.vy = d > 0.2 ? dy / d * Math.min(sp, d * 6) : 0;
    p.fx = side; p.fy = 0;
    // pega a bola
    const bd = len(b.x - p.x, b.y - p.y);
    if (!b.owner && bd < 2.3 && b.z < GOAL_H + 0.3) {
      const speed = len(b.vx, b.vy);
      const catchChance = clamp(1.35 - speed / 40 - (b.hot > 0.5 ? 0.08 : 0), 0.35, 0.97);
      if (b.keeperTried === p) return;
      b.keeperTried = p;
      if (speed < 10 || Math.random() < catchChance) {
        b.owner = p; p.holdT = 0; b.vx = b.vy = b.vz = 0; b.hot = 0;
        if (speed > 14) { this.say(p, 'DEFESA!', '#9fe0ff'); sfx.save(); this.shake = 0.25; }
        p.dive = speed > 14 ? 0.4 : 0;
      } else {
        // espalma
        b.vx = -b.vx * 0.45 + side * 4; b.vy = (b.y > p.y ? 1 : -1) * rand(6, 11); b.vz = 3;
        p.dive = 0.5;
        this.say(p, 'ESPALMOU!', '#9fe0ff'); sfx.save();
      }
    } else if (bd > 3) b.keeperTried = b.keeperTried === p ? null : b.keeperTried;
    p.dive = Math.max(0, p.dive - dt);
  }

  // ------------------------------------------------------------------ bola
  updateBall(dt) {
    const b = this.ball;
    b.glow = Math.max(0, b.glow - dt);
    b.hot = Math.max(0, b.hot - dt * 0.8);
    if (b.owner) {
      const p = b.owner;
      const fl = len(p.fx, p.fy) || 1;
      const off = p.keeper ? 0.5 : 0.85;
      const tx = p.x + p.fx / fl * off, ty = p.y + p.fy / fl * off;
      b.vx = (tx - b.x) / Math.max(dt, 1e-3) * 0.6; b.vy = (ty - b.y) / Math.max(dt, 1e-3) * 0.6;
      b.x = clamp(lerp(b.x, tx, Math.min(1, dt * 18)), 0.4, W - 0.4); b.y = lerp(b.y, ty, Math.min(1, dt * 18));
      b.z = p.keeper ? 1.0 : 0; b.vz = 0;
      b.spin += len(p.vx, p.vy) * dt * 1.4;
      b.last = p; b.lastTeam = p.team;
      if (p.team === 0 && p !== this.controlled && !p.keeper) this.controlled = p;
    } else {
      b.x += b.vx * dt; b.y += b.vy * dt; b.z += b.vz * dt;
      if (b.z > 0) b.vz -= 22 * dt;
      if (b.z <= 0) {
        b.z = 0;
        if (b.vz < -3) { b.vz = -b.vz * 0.45; sfx.bounce(); } else b.vz = 0;
      }
      const fr = b.z > 0.05 ? 0.12 : 1.05;
      const k = Math.exp(-fr * dt);
      b.vx *= k; b.vy *= k;
      b.spin += len(b.vx, b.vy) * dt * 1.4;
      // laterais (arena com placas)
      if (b.y < 0.4) { b.y = 0.4; b.vy = Math.abs(b.vy) * 0.6; sfx.bounce(); }
      if (b.y > H - 0.4) { b.y = H - 0.4; b.vy = -Math.abs(b.vy) * 0.6; sfx.bounce(); }
      const inMouth = Math.abs(b.y - H / 2) < GOAL_HALF;
      for (const [gx, team] of [[0, 1], [W, 0]]) {
        const beyond = gx === 0 ? b.x < 0 : b.x > W;
        if (!beyond) continue;
        if (inMouth && b.z < GOAL_H && this.state === 'play') { this.scoreGoal(team); break; }
        if (inMouth && this.state === 'goal') {
          // dentro da rede
          const back = gx === 0 ? -GOAL_DEPTH : W + GOAL_DEPTH;
          if ((gx === 0 && b.x < back) || (gx === W && b.x > back)) { b.x = back; b.vx *= -0.2; }
          b.vy *= 0.9;
          continue;
        }
        // linha de fundo: volta (placa)
        b.x = gx === 0 ? 0.4 : W - 0.4; b.vx = -b.vx * 0.55; sfx.bounce();
      }
      // domínio
      if (this.state === 'play' && b.z < 1.3) {
        let best = null, bd = 1e9;
        for (const p of this.players) {
          if (p.noPick > 0 || p.stun > 0 || p.keeper) continue;
          const d = len(p.x - b.x, p.y - b.y);
          const reach = p.act === 'tackle' ? 1.4 : 1.15;
          if (d < reach && d < bd) { bd = d; best = p; }
        }
        if (best) {
          const sp = len(b.vx, b.vy);
          if (sp < 22 || Math.random() < 0.5) {
            b.owner = best; b.hot = 0;
            if (best.team === 0) this.controlled = best;
            if (sp > 16) this.burst(b.x, b.y, '#ffffff', 6, 3);
          } else { best.noPick = 0.25; b.vx *= 0.7; b.vy *= 0.7; }
        }
      }
    }
    if (len(b.vx, b.vy) > 18 || b.hot > 0.2) {
      b.trail.push({ x: b.x, y: b.y, z: b.z, t: 0.25 });
    }
    for (const t of b.trail) t.t -= dt;
    b.trail = b.trail.filter((t) => t.t > 0).slice(-18);
  }

  // ------------------------------------------------------------------ efeitos
  dust(x, y) {
    this.particles.push({ x: x + rand(-0.3, 0.3), y: y + rand(-0.3, 0.3), z: 0, vx: rand(-1, 1), vy: rand(-1, 1), vz: rand(0.5, 1.5), life: 0.45, max: 0.45, c: '#d8e8b0', s: rand(0.25, 0.45), dust: true });
  }

  burst(x, y, c, n, sp) {
    for (let i = 0; i < n; i++) {
      const a = Math.random() * Math.PI * 2, v = rand(sp * 0.4, sp);
      this.particles.push({ x, y, z: 0.5, vx: Math.cos(a) * v, vy: Math.sin(a) * v, vz: rand(1, 4), life: 0.5, max: 0.5, c, s: rand(0.15, 0.3) });
    }
  }

  say(p, text, color) {
    this.texts.push({ x: p.x, y: p.y, text, color, t: 1.1 });
  }

  updateFx(dt) {
    for (const q of this.particles) {
      q.life -= dt; q.x += q.vx * dt; q.y += q.vy * dt; q.z += q.vz * dt;
      q.vz -= (q.confetti ? 9 : 6) * dt;
      if (q.z < 0) { q.z = 0; q.vz = 0; q.vx *= 0.8; q.vy *= 0.8; }
      if (q.confetti) { q.vx *= 0.98; q.vy *= 0.98; }
    }
    this.particles = this.particles.filter((q) => q.life > 0);
    if (this.particles.length > 260) this.particles.splice(0, this.particles.length - 260);
    for (const t of this.texts) { t.t -= dt; }
    this.texts = this.texts.filter((t) => t.t > 0);
    this.shake = Math.max(0, this.shake - dt * 1.6);
    if (this.goalFlash) this.goalFlash.t += dt;
  }

  updateCamera(dt) {
    const b = this.ball, c = this.cam;
    const lookX = b.x + (b.owner ? b.owner.fx * 5 : b.vx * 0.15);
    const lookY = b.y + (b.owner ? b.owner.fy * 3 : b.vy * 0.1);
    c.tx = lookX; c.ty = lookY;
    c.x = lerp(c.x, c.tx, Math.min(1, dt * 3.2));
    c.y = lerp(c.y, c.ty, Math.min(1, dt * 3.2));
    c.zoom = lerp(c.zoom, c.targetZoom, Math.min(1, dt * 6));
  }

  // ------------------------------------------------------------------ desenho
  draw(g, vw, vh, extraZoom = 1, focus = null) {
    const c = this.cam;
    // escala: mostra ~52 m de largura (menos em telas pequenas fica mais perto)
    let s = Math.min(vw / 48, vh / 31) * c.zoom * extraZoom;
    s = Math.max(s, vh / (H + 14) * extraZoom);
    let cx = focus ? lerp(c.x, focus.x, Math.min(1, extraZoom - 1)) : c.x;
    let cy = focus ? lerp(c.y, focus.y, Math.min(1, extraZoom - 1)) : c.y;
    const halfW = vw / 2 / s, halfH = vh / 2 / s;
    cx = clamp(cx, halfW - 6, W + 6 - halfW);
    if (halfW * 2 > W + 12) cx = W / 2;
    cy = clamp(cy, halfH - 5, H + 5 - halfH);
    if (halfH * 2 > H + 10) cy = H / 2;
    const sh = this.shake > 0 ? this.shake * 0.6 : 0;
    const ox = vw / 2 - cx * s + rand(-sh, sh) * s * 0.5, oy = vh / 2 - cy * s + rand(-sh, sh) * s * 0.5;
    this.view = { s, ox, oy };
    g.save();
    g.fillStyle = '#123a22';
    g.fillRect(0, 0, vw, vh);
    g.translate(ox, oy);
    g.scale(s, s);
    this.drawField(g, s);
    // sombras
    for (const p of this.players) this.drawShadow(g, p.x, p.y, p.c.big ? 1.0 : 0.8);
    const b = this.ball;
    this.drawShadow(g, b.x, b.y, 0.38 * (1 / (1 + b.z * 0.25)));
    // trilha da bola
    for (const t of b.trail) {
      const a = t.t / 0.25;
      g.globalAlpha = a * 0.5;
      g.fillStyle = b.hot > 0.2 ? '#ffd86b' : '#ffffff';
      g.beginPath(); g.arc(t.x, t.y - t.z * 0.7, 0.32 * a, 0, Math.PI * 2); g.fill();
    }
    g.globalAlpha = 1;
    // anel do jogador controlado
    const cp = this.controlled;
    if (cp) {
      g.strokeStyle = '#ffe36b'; g.lineWidth = 0.14;
      g.beginPath(); g.ellipse(cp.x, cp.y + 0.1, 1.05, 0.55, 0, 0, Math.PI * 2); g.stroke();
      g.globalAlpha = 0.25 + 0.15 * Math.sin(performance.now() / 150);
      g.fillStyle = '#ffe36b'; g.fill(); g.globalAlpha = 1;
    }
    // poeira no chão
    for (const q of this.particles) if (q.dust) this.drawParticle(g, q);
    // jogadores e bola ordenados por y
    const items = this.players.map((p) => ({ y: p.y, p }));
    items.push({ y: b.y + 0.01, ball: true });
    items.sort((a, c2) => a.y - c2.y);
    for (const it of items) it.ball ? this.drawBall(g) : this.drawPlayer(g, it.p);
    for (const q of this.particles) if (!q.dust) this.drawParticle(g, q);
    // setas sobre o controlado
    if (cp) {
      const bob = Math.sin(performance.now() / 180) * 0.15;
      g.fillStyle = '#ffe36b';
      g.beginPath(); g.moveTo(cp.x - 0.45, cp.y - 3.3 + bob); g.lineTo(cp.x + 0.45, cp.y - 3.3 + bob); g.lineTo(cp.x, cp.y - 2.75 + bob); g.closePath(); g.fill();
    }
    g.restore();
    this.drawLabels(g, s, ox, oy);
  }

  // textos e nomes em coordenadas de tela (fonte nítida em qualquer zoom)
  drawLabels(g, s, ox, oy) {
    const X = (x) => ox + x * s, Y = (y) => oy + y * s;
    g.textAlign = 'center'; g.textBaseline = 'middle';
    const fs = clamp(s * 0.62, 10, 15);
    g.font = `700 ${fs}px Rajdhani, sans-serif`;
    for (const p of this.players) {
      if (p !== this.controlled && !p.keeper) continue;
      const tw = g.measureText(p.c.name).width + 8;
      g.fillStyle = 'rgba(8,12,24,0.62)';
      g.fillRect(X(p.x) - tw / 2, Y(p.y) + s * 0.5, tw, fs + 3);
      g.fillStyle = p.team === 0 ? '#ffe36b' : '#ff9aa8';
      g.fillText(p.c.name, X(p.x), Y(p.y) + s * 0.5 + fs / 2 + 1.5);
    }
    const tf = clamp(s * 1.15, 15, 26);
    g.font = `400 ${tf}px "Russo One", sans-serif`;
    g.lineWidth = 4; g.strokeStyle = '#08101c'; g.lineJoin = 'round';
    for (const t of this.texts) {
      const up = (1.1 - t.t) * 1.4;
      g.globalAlpha = Math.min(1, t.t * 3);
      const x = X(t.x), y = Y(t.y - 3.7 - up);
      g.strokeText(t.text, x, y);
      g.fillStyle = t.color; g.fillText(t.text, x, y);
    }
    g.globalAlpha = 1;
    g.textBaseline = 'alphabetic';
  }

  drawField(g, s) {
    // gramado listrado
    const stripe = 6.25;
    for (let i = -2; i < W / stripe + 2; i++) {
      g.fillStyle = i % 2 ? '#2f8d46' : '#2a8240';
      g.fillRect(i * stripe, -6, stripe, H + 12);
    }
    // placas laterais / arquibancada
    g.fillStyle = '#16243a';
    g.fillRect(-12, -9, W + 24, 6); g.fillRect(-12, H + 3, W + 24, 6);
    g.fillStyle = '#ff8a1e'; g.fillRect(-12, -3.4, W + 24, 0.5);
    g.fillStyle = '#2f6bff'; g.fillRect(-12, H + 2.9, W + 24, 0.5);
    // linhas
    g.strokeStyle = 'rgba(255,255,255,0.85)'; g.lineWidth = 0.22;
    g.strokeRect(0, 0, W, H);
    g.beginPath(); g.moveTo(W / 2, 0); g.lineTo(W / 2, H); g.stroke();
    g.beginPath(); g.arc(W / 2, H / 2, 8, 0, Math.PI * 2); g.stroke();
    g.fillStyle = '#fff'; g.beginPath(); g.arc(W / 2, H / 2, 0.35, 0, Math.PI * 2); g.fill();
    for (const [x, d] of [[0, 1], [W, -1]]) {
      g.strokeRect(Math.min(x, x + d * 15), H / 2 - 18, 15, 36);
      g.strokeRect(Math.min(x, x + d * 5.5), H / 2 - 9, 5.5, 18);
      g.beginPath(); g.arc(x + d * 11, H / 2, 0.3, 0, Math.PI * 2); g.fill();
      g.beginPath(); g.arc(x + d * 11, H / 2, 8, d > 0 ? -0.93 : Math.PI - 0.93, d > 0 ? 0.93 : Math.PI + 0.93); g.stroke();
      // gol com rede
      const gx0 = d > 0 ? -GOAL_DEPTH : W;
      g.fillStyle = 'rgba(255,255,255,0.12)';
      g.fillRect(gx0, H / 2 - GOAL_HALF, GOAL_DEPTH, GOAL_HALF * 2);
      g.strokeStyle = 'rgba(255,255,255,0.35)'; g.lineWidth = 0.06;
      for (let k = 0; k <= GOAL_HALF * 2; k += 0.8) { g.beginPath(); g.moveTo(gx0, H / 2 - GOAL_HALF + k); g.lineTo(gx0 + GOAL_DEPTH, H / 2 - GOAL_HALF + k); g.stroke(); }
      for (let k = 0; k <= GOAL_DEPTH; k += 0.8) { g.beginPath(); g.moveTo(gx0 + k, H / 2 - GOAL_HALF); g.lineTo(gx0 + k, H / 2 + GOAL_HALF); g.stroke(); }
      g.strokeStyle = '#ffffff'; g.lineWidth = 0.35;
      g.beginPath();
      g.moveTo(x, H / 2 - GOAL_HALF); g.lineTo(x - d * GOAL_DEPTH, H / 2 - GOAL_HALF); g.lineTo(x - d * GOAL_DEPTH, H / 2 + GOAL_HALF); g.lineTo(x, H / 2 + GOAL_HALF);
      g.stroke();
      g.strokeStyle = 'rgba(255,255,255,0.85)'; g.lineWidth = 0.22;
    }
  }

  drawShadow(g, x, y, r) {
    g.fillStyle = 'rgba(0,20,10,0.32)';
    g.beginPath(); g.ellipse(x, y + 0.15, r * 1.15, r * 0.55, 0, 0, Math.PI * 2); g.fill();
  }

  drawParticle(g, q) {
    const a = clamp(q.life / q.max, 0, 1);
    g.globalAlpha = q.dust ? a * 0.5 : a;
    g.fillStyle = q.c;
    if (q.confetti) {
      g.save(); g.translate(q.x, q.y - q.z * 0.7); g.rotate(q.life * 9);
      g.fillRect(-q.s / 2, -q.s / 4, q.s, q.s / 2); g.restore();
    } else {
      g.beginPath(); g.arc(q.x, q.y - q.z * 0.7, q.s * (q.dust ? 1.5 - a * 0.5 : a), 0, Math.PI * 2); g.fill();
    }
    g.globalAlpha = 1;
  }

  drawBall(g) {
    const b = this.ball;
    const x = b.x, y = b.y - b.z * 0.7, r = 0.36;
    if (b.hot > 0.2) {
      g.globalAlpha = 0.35 * b.hot;
      g.fillStyle = '#ffd86b'; g.beginPath(); g.arc(x, y, r * 2.2, 0, Math.PI * 2); g.fill();
      g.globalAlpha = 1;
    }
    g.fillStyle = '#ffffff';
    g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.fill();
    g.save(); g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.clip();
    g.fillStyle = '#1b2230';
    const sp = b.spin;
    for (let i = 0; i < 5; i++) {
      const a = i * 1.2566 + sp;
      const px = x + Math.cos(a) * r * 0.62, py = y + Math.sin(a * 0.7 + sp * 0.3) * r * 0.55;
      g.beginPath(); g.arc(px, py, r * 0.24, 0, Math.PI * 2); g.fill();
    }
    g.restore();
    g.strokeStyle = 'rgba(0,0,0,0.5)'; g.lineWidth = 0.06;
    g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.stroke();
    g.fillStyle = 'rgba(255,255,255,0.7)';
    g.beginPath(); g.arc(x - r * 0.35, y - r * 0.35, r * 0.22, 0, Math.PI * 2); g.fill();
  }

  // personagem estilo anime "chibi" visto de cima com leve perspectiva
  drawPlayer(g, p) {
    const c = p.c, k = c.big ? 1.18 : 1;
    const speed = len(p.vx, p.vy);
    const run = speed > 0.6 ? p.anim * (8 + speed * 0.7) : 0;
    const bob = speed > 0.6 ? Math.abs(Math.sin(run)) * 0.12 : Math.sin(p.anim * 2) * 0.03;
    const face = p.fx, faceY = p.fy;
    const back = faceY < -0.55;           // de costas (indo para cima)
    const x = p.x, y = p.y;
    g.save();
    g.translate(x, y);
    g.scale(k, k);
    const sliding = p.act === 'tackle';
    const diving = p.keeper && p.dive > 0;
    if (sliding || diving) g.rotate((face >= 0 ? 1 : -1) * (diving ? 1.2 : 1.0));
    if (p.stun > 0) g.rotate(Math.sin(p.anim * 30) * 0.15);
    const lw = 0.08;
    g.lineJoin = 'round'; g.lineCap = 'round';
    // pernas
    const legSwing = Math.sin(run) * 0.38;
    const kick = p.act === 'kick' ? 1 : 0;
    g.strokeStyle = c.suit; g.lineWidth = 0.34;
    g.beginPath(); g.moveTo(-0.2, -0.8); g.lineTo(-0.22 + legSwing * 0.5, -0.05); g.stroke();
    g.beginPath(); g.moveTo(0.2, -0.8); g.lineTo(0.22 - legSwing * 0.5 + kick * face * 0.55, -0.05 - kick * 0.25); g.stroke();
    g.fillStyle = '#1a1a22';
    g.beginPath(); g.ellipse(-0.22 + legSwing * 0.5, 0, 0.2, 0.12, 0, 0, Math.PI * 2); g.fill();
    g.beginPath(); g.ellipse(0.22 - legSwing * 0.5 + kick * face * 0.55, -kick * 0.25, 0.2, 0.12, 0, 0, Math.PI * 2); g.fill();
    // corpo
    g.translate(0, -bob);
    const ex = c.extras || {};
    g.strokeStyle = '#0a0d16'; g.lineWidth = lw;
    if (ex.gourd) {        // cabaça de areia nas costas
      g.fillStyle = '#c9a26a';
      g.beginPath(); g.arc(-face * 0.35, -1.75, 0.42, 0, Math.PI * 2); g.fill(); g.stroke();
    }
    if (ex.cloak) {
      // manto preto com nuvens vermelhas
      g.fillStyle = '#15151c';
      g.beginPath(); g.moveTo(-0.45, -1.78); g.lineTo(0.45, -1.78); g.lineTo(0.62, -0.45); g.lineTo(-0.62, -0.45); g.closePath(); g.fill(); g.stroke();
      g.fillStyle = '#c4121e';
      for (const [cx, cy] of [[-0.22, -1.35], [0.25, -0.85]]) {
        g.beginPath(); g.arc(cx, cy, 0.12, 0, Math.PI * 2); g.arc(cx + 0.13, cy - 0.03, 0.1, 0, Math.PI * 2); g.fill();
      }
    } else {
      g.fillStyle = c.suit;
      roundRect(g, -0.42, -1.75, 0.84, 1.05, 0.28); g.fill(); g.stroke();
      if (ex.vest) { g.fillStyle = ex.vest; roundRect(g, -0.36, -1.7, 0.72, 0.7, 0.18); g.fill(); }
      if (ex.armor) {
        g.fillStyle = ex.armor;
        roundRect(g, -0.44, -1.6, 0.88, 0.42, 0.1); g.fill(); g.stroke();
        roundRect(g, -0.44, -1.12, 0.88, 0.3, 0.1); g.fill(); g.stroke();
      }
      if (c.suit2 !== c.suit) { g.fillStyle = c.suit2; g.fillRect(-0.18, -1.75, 0.36, 0.3); }
      g.fillStyle = c.trim;
      g.fillRect(-0.42, -0.95, 0.84, 0.1);
    }
    // faixa do time no peito
    g.fillStyle = this.teamInfo[p.team].color;
    g.fillRect(-0.42, -1.22, 0.84, 0.12);
    // braços
    const armSwing = Math.sin(run + Math.PI) * 0.35;
    g.strokeStyle = c.suit; g.lineWidth = 0.22;
    g.beginPath(); g.moveTo(-0.42, -1.55); g.lineTo(-0.6 + armSwing * 0.3, -1.0); g.stroke();
    g.beginPath(); g.moveTo(0.42, -1.55); g.lineTo(0.6 - armSwing * 0.3, -1.0); g.stroke();
    g.fillStyle = c.skin;
    g.beginPath(); g.arc(-0.6 + armSwing * 0.3, -0.98, 0.11, 0, Math.PI * 2); g.fill();
    g.beginPath(); g.arc(0.6 - armSwing * 0.3, -0.98, 0.11, 0, Math.PI * 2); g.fill();
    // cabeça grande (anime)
    const hx = face * 0.06, hy = -2.35;
    g.fillStyle = c.skin; g.strokeStyle = '#0a0d16'; g.lineWidth = lw;
    g.beginPath(); g.arc(hx, hy, 0.62, 0, Math.PI * 2); g.fill(); g.stroke();
    this.drawHair(g, c, hx, hy, face, back);
    // bandana com placa do time
    g.fillStyle = this.teamInfo[p.team].color;
    g.fillRect(hx - 0.62, hy - 0.32, 1.24, 0.2);
    if (!back) {
      g.fillStyle = '#c9d3e6';
      g.fillRect(hx - 0.22 + face * 0.12, hy - 0.34, 0.44, 0.24);
      // olhos
      const ex = face * 0.16;
      g.fillStyle = '#ffffff';
      for (const sx of [-0.21, 0.21]) { g.beginPath(); g.ellipse(hx + ex + sx, hy + 0.05, 0.11, 0.16, 0, 0, Math.PI * 2); g.fill(); }
      g.fillStyle = c.eye;
      for (const sx of [-0.21, 0.21]) { g.beginPath(); g.ellipse(hx + ex * 1.3 + sx, hy + 0.08, 0.07, 0.12, 0, 0, Math.PI * 2); g.fill(); }
      if (c.extras?.whiskers) {
        g.strokeStyle = '#7a4a2a'; g.lineWidth = 0.035;
        for (const sx of [-1, 1]) for (let w = 0; w < 3; w++) {
          g.beginPath(); g.moveTo(hx + ex + sx * 0.32, hy + 0.22 + w * 0.07); g.lineTo(hx + ex + sx * 0.5, hy + 0.2 + w * 0.08); g.stroke();
        }
      }
      if (c.extras?.mask) { g.fillStyle = c.suit; g.fillRect(hx - 0.55, hy + 0.2, 1.1, 0.38); }
      g.fillStyle = '#ffffff';
      for (const sx of [-0.21, 0.21]) { g.beginPath(); g.arc(hx + ex * 1.3 + sx + 0.03, hy + 0.02, 0.03, 0, Math.PI * 2); g.fill(); }
    }
    // aura de chakra quando a energia do time está cheia e ele tem a bola
    if (this.ball.owner === p && this.energy[p.team] >= ENERGY_MAX) {
      g.globalAlpha = 0.35 + 0.2 * Math.sin(p.anim * 12);
      g.strokeStyle = c.aura; g.lineWidth = 0.18;
      g.beginPath(); g.ellipse(0, -1.3, 1.1, 1.75, 0, 0, Math.PI * 2); g.stroke();
      g.globalAlpha = 1;
    }
    g.restore();
    // barra de fôlego
    if (p === this.controlled && p.stamina < 0.98) {
      g.fillStyle = 'rgba(0,0,0,0.4)'; g.fillRect(x - 0.8, y + 1.75, 1.6, 0.2);
      g.fillStyle = p.stamina > 0.3 ? '#7dff8a' : '#ff6a5a'; g.fillRect(x - 0.8, y + 1.75, 1.6 * p.stamina, 0.2);
    }
  }

  drawHair(g, c, hx, hy, face, back) {
    g.fillStyle = c.hair; g.strokeStyle = '#0a0d16'; g.lineWidth = 0.07;
    g.beginPath();
    if (c.hairStyle === 'spiky') {
      const n = 7;
      g.moveTo(hx - 0.68, hy - 0.05);
      for (let i = 0; i <= n; i++) {
        const a = Math.PI + (i / n) * Math.PI;
        const r = i % 2 ? 0.7 : 1.05;
        g.lineTo(hx + Math.cos(a) * r * 0.9 - face * 0.05, hy + Math.sin(a) * r * 0.85 - 0.08);
      }
      g.lineTo(hx + 0.68, hy - 0.05);
    } else if (c.hairStyle === 'swept') {
      g.moveTo(hx - 0.66, hy);
      g.quadraticCurveTo(hx - 0.7, hy - 0.85, hx + 0.1, hy - 0.8);
      g.lineTo(hx + 0.95 * (face >= 0 ? 1 : -1), hy - 0.55);
      g.lineTo(hx + 0.62, hy - 0.2);
      g.quadraticCurveTo(hx + 0.4, hy - 0.45, hx, hy - 0.4);
      g.lineTo(hx - 0.3, hy + 0.15);
    } else if (c.hairStyle === 'ponytail') {
      g.moveTo(hx - 0.66, hy + 0.05);
      g.arc(hx, hy - 0.05, 0.68, Math.PI, 0);
      g.lineTo(hx + 0.66, hy + 0.05);
      g.quadraticCurveTo(hx, hy - 0.3, hx - 0.66, hy + 0.05);
      g.moveTo(hx - face * 0.5, hy - 0.5);
      g.quadraticCurveTo(hx - face * 1.4, hy - 0.2, hx - face * 1.2, hy + 0.6);
      g.quadraticCurveTo(hx - face * 0.9, hy, hx - face * 0.4, hy - 0.3);
    } else if (c.hairStyle === 'long') {
      g.moveTo(hx - 0.7, hy + 0.7);
      g.lineTo(hx - 0.72, hy - 0.1);
      g.arc(hx, hy - 0.08, 0.72, Math.PI, 0);
      g.lineTo(hx + 0.7, hy + 0.7);
      g.lineTo(hx + 0.45, hy + 0.2);
      g.quadraticCurveTo(hx, hy - 0.3, hx - 0.45, hy + 0.2);
    } else if (c.hairStyle === 'bowl') {
      g.moveTo(hx - 0.7, hy + 0.15);
      g.arc(hx, hy - 0.05, 0.7, Math.PI * 1.03, Math.PI * 1.97);
      g.lineTo(hx + 0.7, hy + 0.15); g.lineTo(hx + 0.55, hy - 0.12); g.lineTo(hx - 0.55, hy - 0.12);
    } else if (c.hairStyle === 'silver') {
      g.moveTo(hx - 0.66, hy - 0.05);
      g.quadraticCurveTo(hx - 0.7, hy - 0.8, hx - 0.1, hy - 0.85);
      for (let i = 0; i < 4; i++) { g.lineTo(hx + 0.35 + i * 0.22, hy - 1.25 + i * 0.12); g.lineTo(hx + 0.2 + i * 0.22, hy - 0.8 + i * 0.12); }
      g.lineTo(hx + 0.66, hy - 0.05);
    } else if (c.hairStyle === 'pony' || c.hairStyle === 'wild') {
      const wild = c.hairStyle === 'wild';
      g.moveTo(hx - 0.7, hy + (wild ? 0.9 : 0.35));
      g.lineTo(hx - 0.72, hy - 0.1);
      g.arc(hx, hy - 0.08, 0.72, Math.PI, 0);
      g.lineTo(hx + 0.7, hy + (wild ? 0.9 : 0.35));
      g.lineTo(hx + 0.42, hy + 0.1);
      g.quadraticCurveTo(hx, hy - 0.35, hx - 0.42, hy + 0.1);
      if (wild) for (let i = 0; i < 5; i++) { g.moveTo(hx - 0.8 + i * 0.4, hy - 0.5); g.lineTo(hx - 1.0 + i * 0.5, hy - 1.15); g.lineTo(hx - 0.55 + i * 0.4, hy - 0.6); }
    } else {
      g.arc(hx, hy - 0.06, 0.66, Math.PI * 1.02, Math.PI * 1.98);
      g.quadraticCurveTo(hx, hy - 0.38, hx - 0.64, hy - 0.12);
    }
    g.closePath(); g.fill(); g.stroke();
    if (back) { g.beginPath(); g.arc(hx, hy + 0.05, 0.6, 0, Math.PI * 2); g.fill(); }
  }
}

function roundRect(g, x, y, w, h, r) {
  g.beginPath();
  g.moveTo(x + r, y); g.lineTo(x + w - r, y); g.quadraticCurveTo(x + w, y, x + w, y + r);
  g.lineTo(x + w, y + h - r); g.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
  g.lineTo(x + r, y + h); g.quadraticCurveTo(x, y + h, x, y + h - r);
  g.lineTo(x, y + r); g.quadraticCurveTo(x, y, x + r, y);
  g.closePath();
}
