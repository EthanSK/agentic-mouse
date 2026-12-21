// Exercise the homepage with real DOM-style events and no connected hardware. Run with make test-site. — GPT-6.3 Astra
import test from "node:test";
import assert from "node:assert/strict";
import { setTimeout as delay } from "node:timers/promises";

const surface = new EventTarget();
globalThis.window = surface;
globalThis.addEventListener = surface.addEventListener.bind(surface);
globalThis.document = new EventTarget();
const input = await import("../../docs/thumb-input.mjs");

function send(target, type, fields = {}) {
  const e = Object.assign(new Event(type, { cancelable: true }), fields);
  target.dispatchEvent(e);
  return e.defaultPrevented;
}

function key() {
  const button = new EventTarget();
  const events = [];
  const handlers = {
    down: () => events.push("press"),
    long: () => events.push("hold"),
    roll: direction => events.push(direction),
    up: state => events.push(state.cancelled ? "cancel" : "release"),
  };
  input.bindKey(button, handlers);
  return { button, events, handlers };
}

const pointer = { button: 0, pointerId: 9, pointerType: "touch", clientY: 90 };

test("a slide rolls once, releases once and never consumes ordinary page scrolling", () => {
  const { button, events } = key();
  send(button, "pointerdown", pointer);
  send(button, "pointermove", { ...pointer, clientY: 60 });
  send(button, "pointerup", pointer);
  send(button, "click");
  assert.deepEqual(events, ["press", "up", "release"]);
  assert.equal(send(surface, "wheel", { deltaY: 60 }), false);
});

test("each new hold accepts its first notch even immediately after another hold", () => {
  const { button, events } = key();
  for (let press = 0; press < 2; press++) {
    send(button, "pointerdown", pointer);
    assert.equal(send(surface, "wheel", { deltaY: -5, ctrlKey: true }), false);
    assert.equal(send(surface, "wheel", { deltaY: -5 }), true);
    send(button, "pointerup", pointer);
  }
  assert.deepEqual(events, ["press", "up", "release", "press", "up", "release"]);
});

test("Escape, tab hiding and lost capture cancel the gesture and return scrolling", () => {
  const { button, events } = key();
  for (const cancel of [
    () => send(surface, "keydown", { key: "Escape" }),
    () => { document.hidden = true; send(document, "visibilitychange"); document.hidden = false; },
    () => send(button, "lostpointercapture", pointer),
  ]) {
    send(button, "pointerdown", pointer);
    cancel();
    send(button, "pointerup", pointer);
    assert.equal(input.isHolding(), false);
    assert.equal(send(surface, "wheel", { deltaY: 40 }), false);
  }
  assert.deepEqual(events, Array(3).fill(["press", "cancel"]).flat());
});

test("the number row preserves editing, browser shortcuts and the disabled setting", () => {
  const { events, handlers } = key();
  let enabled = true;
  const pressed = [];
  input.listenToNumberRow(number => { pressed.push(number); return handlers; }, () => enabled);
  for (const extra of [{ metaKey: true }, { ctrlKey: true }, { isComposing: true }])
    assert.equal(send(surface, "keydown", { code: "Digit2", ...extra }), false);
  surface.closest = () => true;
  send(surface, "keydown", { code: "Digit2" });
  surface.closest = () => null;
  enabled = false;
  send(surface, "keydown", { code: "Digit2" });
  enabled = true;
  for (const code of ["Digit2", "Digit0", "Minus", "Equal"]) {
    send(surface, "keydown", { code });
    send(surface, "keydown", { code, repeat: true });
    send(surface, "keyup", { code });
  }
  assert.deepEqual(pressed, [2, 10, 11, 12]);
  assert.equal(events.length, 8);
});

test("a long press is cancelled by rolling, and a one-step arrow cannot swallow scroll", async () => {
  const { button, events, handlers } = key();
  input.beginHold(handlers, { threshold: 5 });
  input.rollHeld("down");
  await delay(15);
  input.endHold();
  input.chord(button, handlers, "up", { linger: 5 });
  assert.equal(send(surface, "wheel", { deltaY: -60 }), false);
  await delay(15);
  assert.deepEqual(events, ["press", "down", "release", "press", "up", "release"]);
});

test("only a physical hold can resume 2× after a seek or take a wheel click", async () => {
  const steps = [];
  const handlers = {
    roll: () => steps.push("seek"),
    afterRoll: () => steps.push("resume"),
    middle: held => steps.push(held ? "lock" : "toggle"),
    up: state => steps.push(state.long ? "release" : "tap"),
  };
  assert.equal(send(surface, "mousedown", { button: 1 }), false);
  input.beginHold(handlers, { threshold: 8 });
  input.rollHeld("up");
  input.rollHeld("up");
  await delay(18);
  assert.equal(send(surface, "mousedown", { button: 1 }), true);
  input.endHold();
  input.beginHold(handlers);
  send(surface, "mousedown", { button: 1 });
  input.endHold();
  input.chord("wheel", handlers, "down", { linger: 6 });
  assert.equal(send(surface, "mousedown", { button: 1 }), false);
  await delay(15);
  assert.deepEqual(steps, ["seek", "seek", "resume", "lock", "release", "toggle", "release", "seek", "tap"]);
});
