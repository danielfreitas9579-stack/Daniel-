// Controles: joystick virtual + botões (toque) e teclado (WASD/setas, J chute, K passe, L correr/driblar, Espaço chute forte).
export const input = { x: 0, y: 0, sprint: false, pressed: new Set(), held: new Set() };

const KEYS = {
  KeyJ: 'shoot', KeyK: 'pass', KeyL: 'sprint', Space: 'special', ShiftLeft: 'sprint', KeyU: 'dribble', Escape: 'pause',
};
const keyDir = { up: false, down: false, left: false, right: false };

export function consume(btn) {
  if (input.pressed.has(btn)) { input.pressed.delete(btn); return true; }
  return false;
}

function press(btn) { input.pressed.add(btn); input.held.add(btn); }
function release(btn) { input.held.delete(btn); }

export function clearInput() { input.pressed.clear(); }

function updateKeyDir() {
  const x = (keyDir.right ? 1 : 0) - (keyDir.left ? 1 : 0);
  const y = (keyDir.down ? 1 : 0) - (keyDir.up ? 1 : 0);
  const l = Math.hypot(x, y) || 1;
  if (x || y) { input.x = x / l; input.y = y / l; input._kb = true; } else if (input._kb) { input.x = 0; input.y = 0; }
}

export function setupInput(onFirst) {
  addEventListener('keydown', (e) => {
    onFirst();
    const k = e.code;
    if (k === 'KeyW' || k === 'ArrowUp') keyDir.up = true;
    else if (k === 'KeyS' || k === 'ArrowDown') keyDir.down = true;
    else if (k === 'KeyA' || k === 'ArrowLeft') keyDir.left = true;
    else if (k === 'KeyD' || k === 'ArrowRight') keyDir.right = true;
    else if (KEYS[k] && !e.repeat) press(KEYS[k]);
    if (k === 'Space' || k.startsWith('Arrow')) e.preventDefault();
    updateKeyDir();
  });
  addEventListener('keyup', (e) => {
    const k = e.code;
    if (k === 'KeyW' || k === 'ArrowUp') keyDir.up = false;
    else if (k === 'KeyS' || k === 'ArrowDown') keyDir.down = false;
    else if (k === 'KeyA' || k === 'ArrowLeft') keyDir.left = false;
    else if (k === 'KeyD' || k === 'ArrowRight') keyDir.right = false;
    else if (KEYS[k]) release(KEYS[k]);
    updateKeyDir();
  });

  // joystick
  const zone = document.getElementById('stickZone');
  const base = document.getElementById('stick');
  const knob = document.getElementById('knob');
  let sid = null, cx = 0, cy = 0;
  const R = () => base.offsetWidth * 0.42;
  zone.addEventListener('pointerdown', (e) => {
    onFirst();
    sid = e.pointerId; zone.setPointerCapture(sid);
    const r = zone.getBoundingClientRect();
    cx = e.clientX; cy = e.clientY;
    base.style.left = (cx - r.left) + 'px'; base.style.top = (cy - r.top) + 'px';
    base.classList.add('on'); input._kb = false;
    move(e);
  });
  const move = (e) => {
    if (e.pointerId !== sid) return;
    let dx = e.clientX - cx, dy = e.clientY - cy;
    const l = Math.hypot(dx, dy), rr = R();
    if (l > rr) { dx = dx / l * rr; dy = dy / l * rr; }
    knob.style.transform = `translate(${dx}px, ${dy}px)`;
    const m = Math.min(1, l / rr);
    const dead = 0.12;
    if (m < dead) { input.x = 0; input.y = 0; } else { input.x = dx / rr; input.y = dy / rr; }
  };
  zone.addEventListener('pointermove', move);
  const up = (e) => {
    if (e.pointerId !== sid) return;
    sid = null; input.x = 0; input.y = 0;
    knob.style.transform = 'translate(0,0)'; base.classList.remove('on');
  };
  zone.addEventListener('pointerup', up);
  zone.addEventListener('pointercancel', up);

  for (const b of document.querySelectorAll('[data-btn]')) {
    const id = b.dataset.btn;
    b.addEventListener('pointerdown', (e) => { onFirst(); e.preventDefault(); b.setPointerCapture(e.pointerId); b.classList.add('down'); press(id); });
    const rel = () => { b.classList.remove('down'); release(id); };
    b.addEventListener('pointerup', rel);
    b.addEventListener('pointercancel', rel);
    b.addEventListener('contextmenu', (e) => e.preventDefault());
  }
}
