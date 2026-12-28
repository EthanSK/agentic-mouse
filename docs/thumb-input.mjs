/**
 * Held-button input for the homepage. "Hold a side button and roll the wheel" is the gesture the whole product is
 * built on, so the 3D mouse, the legend cards, the workflow keycaps and the number row all share this one version of it.
 *
 * Terms used here:
 *  - hold   one button that is physically down right now. There is only ever one.
 *  - notch  one step of the wheel.
 *  - chord  a complete press, notch and release, used by the on-screen wheel arrows for trackpads, touch and keyboards.
 *
 * The page takes over the wheel only while a button is physically down. A clicked or finished button never keeps it,
 * so ordinary scrolling cannot get stuck. — Claude Opus 5.6
 */
const NOTCH_GAP = 60; // Trackpads send events every 8 to 16 ms, so a longer silence means a new, deliberate notch. — Claude Opus 5.6
const NOTCH_PIXELS = 60;
const NOTCH_INTERVAL = 90;
const QUIET_CLICK = 400; // The browser's own click after a handled press is ignored for this long. — Claude Opus 5.6

let active = null;
let chordTimer = 0;
let travel = 0, lastWheel = 0, lastNotch = 0, lastDirection = null;

/** On the homepage the legend is also the input. Explain the Mac's toggle without
 * taking away the visitor's buttons. Exit on the same key still changes modes.
 * Reported by Ethan S-K. Fixed by GPT-6.3 Astra. */
export function pressDemoButton(simulator, cell) {
  const control = simulator.control(cell);
  if (control.effect === "toggleLegend" && !control.next) simulator.record("Shortcut legend");
  else simulator.press(cell);
  return control;
}

/** A stale release from the previous pointer must never finish its replacement.
 * Found and fixed by GPT-6.3 Astra. */
export const isHolding = (owner) => Boolean(active && (owner === undefined || active.owner === owner));

/** Start one hold. Handlers are { down, long, roll, up }. `long` returns false when a slow press means nothing special. — Claude Opus 5.6 */
export function beginHold(handlers, { owner = handlers, threshold = 350, takesWheel = true, chorded = false } = {}) {
  endHold(true);
  const hold = { owner, handlers, chorded, threshold, rolled: false, long: false, timer: 0, startedAt: performance.now() };
  active = hold;
  if (takesWheel) window.addEventListener("wheel", onWheel, { passive: false });
  handlers.down?.();
  if (active === hold && handlers.long && !chorded) {
    hold.timer = setTimeout(() => {
      if (active === hold && !hold.rolled) hold.long = handlers.long() !== false;
    }, threshold);
  }
}

export function rollHeld(direction) {
  if (!active) return false;
  active.rolled = true;
  clearTimeout(active.timer);
  const hold = active;
  hold.handlers.roll?.(direction);
  // Ethan keeps the YouTube button down after scrubbing to go back to 2×. — GPT-6.3 Astra
  if (!hold.chorded && hold.handlers.afterRoll && active === hold) {
    hold.timer = setTimeout(() => {
      if (active === hold) hold.handlers.afterRoll();
    }, hold.threshold);
  }
  return true;
}

export function endHold(cancelled = false) {
  const hold = active;
  if (!hold) return;
  active = null;
  travel = 0;
  lastDirection = null; // A fresh press must accept its first notch even during the previous wheel burst. — GPT-6.3 Astra
  clearTimeout(hold.timer);
  window.removeEventListener("wheel", onWheel);
  hold.handlers.up?.({ cancelled, rolled: hold.rolled, long: hold.long, duration: performance.now() - hold.startedAt });
}

/** Press, roll and let go from one on-screen arrow. Repeated arrows join the same hold unless the control allows one step per hold. — Claude Opus 5.6 */
export function chord(owner, handlers, direction, { fresh = false, linger = 320 } = {}) {
  if (active?.owner === owner && !active.chorded) { rollHeld(direction); return; }
  clearTimeout(chordTimer);
  if (active?.owner !== owner || fresh) beginHold(handlers, { owner, takesWheel: false, chorded: true });
  rollHeld(direction);
  const hold = active;
  chordTimer = setTimeout(() => { if (active === hold) endHold(); }, linger);
}

// A wheel click belongs to the example only while its button is physically held. — GPT-6.3 Astra
addEventListener("mousedown", event => {
  const hold = active;
  if (event.button !== 1 || !hold?.handlers.middle || hold.chorded) return;
  event.preventDefault();
  clearTimeout(hold.timer);
  hold.handlers.middle(hold.long || hold.rolled);
  hold.long = true; // Releasing a chord must never send a second tap. — GPT-6.3 Astra
});

/** Turn mixed mouse and trackpad events into notches. The first event acts at once and a reversal is immediate. — Claude Opus 5.6 */
function onWheel(event) {
  if (event.ctrlKey) return; // Pinch zoom belongs to the browser. — Claude Opus 5.6
  event.preventDefault();
  if (!event.deltaY) return;
  const now = performance.now();
  const pixels = event.deltaY * (event.deltaMode === 1 ? 16 : event.deltaMode === 2 ? 400 : 1);
  const up = (pixels < 0) !== Boolean(event.webkitDirectionInvertedFromDevice); // Natural scrolling flips the page, while the labels describe the physical wheel. — Claude Opus 5.6
  const direction = up ? "up" : "down";
  const fresh = now - lastWheel > NOTCH_GAP || direction !== lastDirection;
  travel = fresh ? 0 : travel + Math.abs(pixels);
  lastWheel = now;
  lastDirection = direction;
  if (!fresh && (travel < NOTCH_PIXELS || now - lastNotch < NOTCH_INTERVAL)) return;
  travel = 0;
  lastNotch = now;
  rollHeld(direction);
}

/**
 * Make a keycap or legend card behave like the physical button for mouse, pen, touch and keyboard.
 * Sliding up or down while pressing also rolls, which gives phones and trackpads the same gesture. — Claude Opus 5.6
 */
export function bindKey(button, handlers) {
  let slide = null, quietUntil = 0, keyDown = null;
  const finish = (cancelled) => {
    slide = null;
    quietUntil = performance.now() + QUIET_CLICK;
    if (active?.owner === button) endHold(cancelled);
  };
  button.addEventListener("pointerdown", (event) => {
    if (event.button !== 0 || event.isPrimary === false) return;
    try { button.setPointerCapture(event.pointerId); } catch { /* The press still works without capture. */ }
    slide = { id: event.pointerId, y: event.clientY, step: event.pointerType === "mouse" ? 44 : 26 };
    beginHold(handlers, { owner: button });
  });
  button.addEventListener("pointermove", (event) => {
    if (slide?.id !== event.pointerId || !isHolding(button)) return;
    const distance = event.clientY - slide.y;
    if (Math.abs(distance) < slide.step) return;
    slide.y += Math.sign(distance) * slide.step;
    rollHeld(distance < 0 ? "up" : "down");
  });
  button.addEventListener("pointerup", (event) => { if (slide?.id === event.pointerId) finish(false); });
  for (const type of ["pointercancel", "lostpointercapture"])
    button.addEventListener(type, (event) => { if (slide?.id === event.pointerId) finish(true); });
  button.addEventListener("contextmenu", (event) => { if (slide) event.preventDefault(); }); // A long touch is a hold here. — Claude Opus 5.6
  button.addEventListener("keydown", (event) => {
    if (keyDown && isHolding(button) && (event.key === "ArrowUp" || event.key === "ArrowDown")) {
      event.preventDefault();
      rollHeld(event.key === "ArrowUp" ? "up" : "down");
      return;
    }
    if (event.key !== " " && event.key !== "Enter") return;
    event.preventDefault();
    if (event.repeat || (keyDown && isHolding(button))) return;
    keyDown = event.key;
    beginHold(handlers, { owner: button });
  });
  button.addEventListener("keyup", (event) => {
    if (event.key !== keyDown) return;
    event.preventDefault();
    keyDown = null;
    finish(false);
  });
  button.addEventListener("blur", () => { if (keyDown) { keyDown = null; finish(true); } });
  button.addEventListener("click", (event) => {
    if ((event.detail !== 0 && performance.now() < quietUntil) || active) return;
    beginHold(handlers, { owner: button }); // Screen readers can send a click with no press before it. — Claude Opus 5.6
    endHold(false);
  });
}

/** On-screen arrow for one wheel step. — Claude Opus 5.6 */
export function bindRoll(button, owner, handlers, direction, options) {
  button.addEventListener("click", () => chord(owner, handlers, direction, options?.()));
}

/**
 * Many 12-button mice type 1 to 9, 0, - and = from the thumb grid before any setup, so the number row can stand in
 * for the real buttons. `press(printed)` returns handlers for the section on screen, or nothing. — Claude Opus 5.6
 */
export function listenToNumberRow(press, enabled) {
  const printed = { Digit0: 10, Minus: 11, Equal: 12 };
  for (let digit = 1; digit <= 9; digit += 1) printed[`Digit${digit}`] = digit;
  let down = null;
  addEventListener("keydown", (event) => {
    const number = printed[event.code];
    if (!number || !enabled() || event.metaKey || event.ctrlKey || event.altKey || event.shiftKey || event.isComposing) return;
    if (event.target.closest?.("input, select, textarea, [contenteditable]")) return;
    if (event.repeat) { if (down === event.code) event.preventDefault(); return; }
    const handlers = press(number);
    if (!handlers) return;
    event.preventDefault();
    down = event.code;
    beginHold(handlers, { owner: `row-${number}` });
  });
  addEventListener("keydown", (event) => {
    if (!down || !isHolding(`row-${printed[down]}`) || event.metaKey || event.ctrlKey || event.altKey || event.shiftKey) return;
    if (event.key !== "ArrowUp" && event.key !== "ArrowDown") return;
    event.preventDefault();
    rollHeld(event.key === "ArrowUp" ? "up" : "down");
  }, true);
  addEventListener("keyup", (event) => {
    if (event.code !== down) return;
    const owner = `row-${printed[down]}`;
    down = null;
    if (active?.owner === owner) endHold();
  });
}

addEventListener("blur", () => endHold(true)); // Switching windows loses the release event, so let go for the visitor. — Claude Opus 5.6
document.addEventListener("visibilitychange", () => { if (document.hidden) endHold(true); });
addEventListener("keydown", (event) => { if (event.key === "Escape") endHold(true); });
