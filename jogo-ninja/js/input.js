// =====================================================================
// input.js — CONTROLES: teclado (PC) e joystick + botões (celular)
// =====================================================================
const keys = new Set();
const pressed = new Set(); // ações apertadas neste quadro (consumidas uma vez)
const held = new Set();    // ações seguradas (botões de toque)
export const joy = { x: 0, y: 0, active: false };

const KEYMAP = {
  KeyJ: 'attack', Space: 'attack', KeyK: 'jutsu', KeyE: 'interact',
  KeyC: 'attrs', KeyM: 'missions', Escape: 'close',
};

export function initInput() {
  addEventListener('keydown', (e) => {
    if (e.target && /INPUT|TEXTAREA/.test(e.target.tagName)) return;
    if (!keys.has(e.code) && KEYMAP[e.code]) pressed.add(KEYMAP[e.code]);
    keys.add(e.code);
    if (['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'].includes(e.code)) e.preventDefault();
  });
  addEventListener('keyup', (e) => keys.delete(e.code));
  addEventListener('blur', () => { keys.clear(); held.clear(); joy.x = joy.y = 0; joy.active = false; });

  // Botões de toque (data-act="attack" etc.)
  document.querySelectorAll('[data-act]').forEach((b) => {
    const act = b.dataset.act;
    b.addEventListener('pointerdown', (e) => {
      e.preventDefault(); pressed.add(act); held.add(act); b.classList.add('on');
    });
    const up = () => { held.delete(act); b.classList.remove('on'); };
    b.addEventListener('pointerup', up); b.addEventListener('pointercancel', up); b.addEventListener('pointerleave', up);
  });

  // Joystick: aparece onde o dedo tocar na metade esquerda
  const zone = document.getElementById('joyzone'), base = document.getElementById('joy'), knob = base.firstElementChild;
  let pid = null, cx = 0, cy = 0;
  const R = 50;
  zone.addEventListener('pointerdown', (e) => {
    if (pid !== null) return;
    pid = e.pointerId; zone.setPointerCapture(pid);
    cx = e.clientX; cy = e.clientY;
    base.style.left = cx + 'px'; base.style.top = cy + 'px';
    base.classList.add('show'); joy.active = true;
    knob.style.transform = 'translate(-50%,-50%)';
  });
  zone.addEventListener('pointermove', (e) => {
    if (e.pointerId !== pid) return;
    let dx = e.clientX - cx, dy = e.clientY - cy;
    const d = Math.hypot(dx, dy);
    if (d > R) { dx = (dx / d) * R; dy = (dy / d) * R; }
    joy.x = dx / R; joy.y = dy / R;
    knob.style.transform = `translate(calc(-50% + ${dx}px), calc(-50% + ${dy}px))`;
  });
  const end = (e) => {
    if (e.pointerId !== pid) return;
    pid = null; joy.x = joy.y = 0; joy.active = false; base.classList.remove('show');
  };
  zone.addEventListener('pointerup', end); zone.addEventListener('pointercancel', end);
}

/** Direção de movimento (-1..1) somando teclado e joystick. */
export function moveDir() {
  let x = 0, y = 0;
  if (keys.has('KeyA') || keys.has('ArrowLeft')) x -= 1;
  if (keys.has('KeyD') || keys.has('ArrowRight')) x += 1;
  if (keys.has('KeyW') || keys.has('ArrowUp')) y -= 1;
  if (keys.has('KeyS') || keys.has('ArrowDown')) y += 1;
  if (x || y) { const m = Math.hypot(x, y); return { x: x / m, y: y / m }; }
  const m = Math.hypot(joy.x, joy.y);
  if (m < 0.15) return { x: 0, y: 0 };
  return m > 1 ? { x: joy.x / m, y: joy.y / m } : { x: joy.x, y: joy.y };
}

/** true uma única vez por toque/tecla. */
export function consume(act) { const h = pressed.has(act); pressed.delete(act); return h; }
/** true enquanto o botão está segurado (para atacar sem parar). */
export function isHeld(act) {
  return held.has(act) || (act === 'attack' && (keys.has('KeyJ') || keys.has('Space')));
}
export function clearPressed() { pressed.clear(); }
