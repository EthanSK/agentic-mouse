/**
 * The homepage's one live 3D mouse. It composes the shared hardware models, studio lights and idle motion from
 * mouse-model.mjs and mouse-motion.mjs, and adds what the hero needs on top of them. Keys travel when pressed, the
 * printed numbers take the mode's light, and a real press on the model is a real held button.
 *
 * hero-mice.mjs still draws the two smaller mice on Ethan's setup site, so its behaviour is left alone.
 * Only one WebGL context is used here. The other hand's model is downloaded the first time it is chosen. — Claude Opus 5.6
 */
import * as THREE from "three";
import { renderScale } from "./render-scale.mjs?v=__SITE_VERSION__";
import { createMouseModel, lightStudio } from "./mouse-model.mjs?v=__SITE_VERSION__";
import { createMouseMotion } from "./mouse-motion.mjs?v=__SITE_VERSION__";
import { beginHold, endHold, isHolding } from "./thumb-input.mjs?v=__SITE_VERSION__";

const POSE = { x: .52, y: 1.12, z: -.16 }; // The thumb grid faces you while the wheel and top button stay in view. The left-handed mouse mirrors it. — Claude Opus 5.6
const VISIBLE = 2 * Math.tan(THREE.MathUtils.degToRad(16)); // World height seen per unit of camera distance at a 32 degree view. — Claude Opus 5.6

/**
 * `view()` is read on every frame and returns { lit, color, held, down, cue, listening, colorOf(cell) }, so this module
 * keeps no second copy of the button state. `press(cell)` returns the hold handlers for that key. — Claude Opus 5.6
 */
export function createMouseStage(stage, { sources, view, press, speech, label }) {
  const canvas = stage.querySelector("canvas");
  const toolbar = stage.querySelector(".am-stage-tools");
  const callout = toolbar.querySelector(".am-callout");
  const speechButton = callout.querySelector("[data-speech]");
  const leader = stage.querySelector(".am-leader");
  const line = leader.querySelector("path"), dot = leader.querySelector("circle");
  const tip = stage.querySelector("[data-tip]");
  const resetButton = stage.querySelector("[data-reset-view]"), dragHint = stage.querySelector("[data-drag-hint]");
  const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");

  const renderer = new THREE.WebGLRenderer({ canvas, alpha: true, antialias: true });
  const measureFrame = renderScale(devicePixelRatio, scale => renderer.setPixelRatio(scale));
  const scene = new THREE.Scene();
  lightStudio(renderer, scene, 1.12);
  const camera = new THREE.PerspectiveCamera(32, 1, .1, 60);
  const raycaster = new THREE.Raycaster();
  raycaster.firstHitOnly = true;
  const point = new THREE.Vector3(), pointer = new THREE.Vector2(), tint = new THREE.Color(), modeColor = new THREE.Color("#ffffff");

  const models = new Map(), loading = new Map();
  const turn = { x: 0, y: 0 }; // How far the visitor has turned it away from the resting pose. — Claude Opus 5.6
  let current = null, wanted = null, lost = false;
  let width = 0, height = 0, stageWidth = 0, stageHeight = 0;
  let last = 0, phase = 0, lit = 0, arrive = 0, waveAt = 0;

  /** Give each mouse its own light materials, because the loader shares the originals between copies. — Claude Opus 5.6 */
  async function load(name) {
    if (models.has(name)) return models.get(name);
    if (!loading.has(name)) loading.set(name, prepare(name).finally(() => loading.delete(name)));
    return loading.get(name);
  }

  async function prepare(name) {
    const model = await createMouseModel(name, sources[name]);
    const lights = [], speechParts = [];
    model.group.traverse((part) => {
      if (!part.isMesh) return;
      if (part.userData.speech) {
        part.material = part.material.clone();
        speechParts.push(part.material);
      } else if (/lighting|markings/i.test(part.material.name)) {
        part.material = part.material.clone();
        lights.push({ material: part.material, color: part.material.color.clone(), emissive: part.material.emissive.clone(), intensity: part.material.emissiveIntensity });
      }
    });
    const ready = { ...model, name, lights, speechParts, speechRest: model.speech.position.clone(), travel: new Map([...model.keys.keys()].map((cell) => [cell, 0])) };
    model.group.visible = false;
    scene.add(model.group);
    models.set(name, ready);
    return ready;
  }

  const motion = createMouseMotion(stage, draw, (delta) => {
    phase += delta;
    const settle = Math.exp(-delta * 1.4);
    turn.x *= settle;
    turn.y *= settle; // After you stop looking around, the thumb grid drifts back to face you. — Claude Opus 5.6
    if (Math.abs(turn.x) + Math.abs(turn.y) < .02) showTurned(false);
  }, () => Boolean(current) && !lost && width > 0);

  function showTurned(turned) {
    resetButton.hidden = !turned;
    dragHint.hidden = turned;
  }

  function draw() {
    if (!current || current.name !== wanted || lost || !width || !height) return;
    const now = performance.now();
    measureFrame(now);
    const step = Math.min(.05, last ? (now - last) / 1000 : .016);
    last = now;
    const state = view();
    const { side } = current;
    let busy = false;

    if (arrive > 0) { arrive = reducedMotion.matches ? 0 : Math.max(0, arrive - step / 1.15); busy = true; }
    const swing = arrive ** 3;
    current.group.rotation.set(
      POSE.x + turn.x + Math.sin(phase * .9) * .025 - swing * .5,
      -side * POSE.y + turn.y + Math.sin(phase * .55) * .11 + side * swing * 2.6,
      -side * POSE.z,
      "ZXY",
    );
    current.group.position.set(side * swing * 2.2, -.05 + swing * 1.4, -swing * 5);

    // The LEDs shine through the numbers on the real mice, so a mode colours the numbers and the logo. — Claude Opus 5.6
    const litTarget = state.lit ? 1 : 0;
    const blend = reducedMotion.matches ? 1 : 1 - Math.exp(-step * 9);
    if (state.lit) {
      modeColor.lerp(tint.set(state.color), blend);
      if (Math.abs(modeColor.r - tint.r) + Math.abs(modeColor.g - tint.g) + Math.abs(modeColor.b - tint.b) > .01) busy = true;
    }
    lit += (litTarget - lit) * blend;
    if (Math.abs(litTarget - lit) > .004) busy = true;
    else lit = litTarget;
    for (const light of current.lights) {
      light.material.color.copy(light.color).lerp(modeColor, lit);
      light.material.emissive.copy(light.emissive).lerp(modeColor, lit);
      light.material.emissiveIntensity = THREE.MathUtils.lerp(light.intensity, 1.15, lit);
    }

    // On arrival the twelve keys press themselves once, in printed order, to show that every one of them moves. — Claude Opus 5.6
    let order = 0;
    for (const [cell, key] of current.keys) {
      let target = state.down === cell || state.held === cell ? 1 : 0;
      if (waveAt) {
        const time = now - waveAt - order * 65;
        if (time > 0 && time < 340) target = Math.max(target, Math.sin(time / 340 * Math.PI));
        if (time < 340) busy = true;
      }
      order += 1;
      const before = current.travel.get(cell);
      const amount = reducedMotion.matches ? target : before + (target - before) * (1 - Math.exp(-step * 26));
      current.travel.set(cell, Math.abs(target - amount) < .003 ? target : amount);
      if (Math.abs(target - amount) >= .003) busy = true;
      key.position.copy(key.userData.rest);
      key.position.x -= side * .055 * amount;
      const cued = state.cue === cell ? .42 + (reducedMotion.matches ? 0 : Math.sin(phase * 4.2) * .22) : 0;
      const glow = Math.max(amount, cued);
      tint.set(state.colorOf(cell));
      key.material.color.copy(key.userData.color).lerp(tint, glow * .55);
      key.material.emissive.copy(tint);
      key.material.emissiveIntensity = glow * .42;
    }
    if (waveAt && !busy) waveAt = 0;

    for (const material of current.speechParts) {
      material.emissive.set("#ffffff");
      material.emissiveIntensity = state.listening ? .75 : 0;
    }
    current.speech.position.copy(current.speechRest);
    if (state.listening) current.speech.position.y -= .02;

    camera.updateMatrixWorld();
    current.group.updateMatrixWorld(true);
    connect();
    renderer.render(scene, camera);
    if (busy) queueMicrotask(motion.render); // A press has to finish at full frame rate even while the idle sway is resting. — Claude Opus 5.6
  }

  function toStage(vector) {
    return { x: (vector.x * .5 + .5) * width + canvas.offsetLeft, y: (-vector.y * .5 + .5) * height + canvas.offsetTop };
  }

  /** Join the label to the actual switch behind the wheel, and hide the line when the shell covers that switch. — Claude Opus 5.6 */
  function connect() {
    point.set(0, .052, 0).applyMatrix4(current.speech.matrixWorld).project(camera);
    raycaster.setFromCamera(pointer.set(point.x, point.y), camera);
    const seen = Boolean(raycaster.intersectObjects(current.pickables, false)[0]?.object.userData.speech);
    const end = toStage(point);
    const startX = toolbar.offsetLeft + callout.offsetLeft + callout.offsetWidth / 2;
    const startY = toolbar.offsetTop + callout.offsetTop + callout.offsetHeight;
    const elbow = startY + Math.max(12, (end.y - startY) * .35);
    line.setAttribute("d", `M${startX} ${startY}V${elbow}L${end.x} ${end.y}`);
    dot.setAttribute("cx", end.x);
    dot.setAttribute("cy", end.y);
    leader.style.opacity = seen && !arrive ? "1" : "0";
  }

  function hitAt(event) {
    if (!current || current.name !== wanted || lost) return null;
    const box = canvas.getBoundingClientRect();
    raycaster.setFromCamera(pointer.set((event.clientX - box.left) / box.width * 2 - 1, -(event.clientY - box.top) / box.height * 2 + 1), camera);
    return raycaster.intersectObjects(current.pickables, false)[0]?.object.userData ?? null;
  }

  let grab = null;
  canvas.addEventListener("pointerdown", (event) => {
    if (event.button !== 0 || event.isPrimary === false || !current || lost || current.name !== wanted || grab) return;
    // Give a visitor control immediately, even during the opening turn. — GPT-6.3 Astra
    waveAt = 0;
    tip.hidden = true;
    const hit = hitAt(event);
    grab = { id: event.pointerId, x: event.clientX, y: event.clientY, turnX: turn.x, turnY: turn.y, touch: event.pointerType === "touch", cell: hit?.cell ?? null, speech: Boolean(hit?.speech), moved: false };
    canvas.setPointerCapture(event.pointerId); // A quick drag may leave the canvas before the first move. — GPT-6.3 Astra
    if (grab.cell === null) return;
    beginHold(press(grab.cell), { owner: canvas });
  });
  canvas.addEventListener("pointermove", (event) => {
    if (!grab) { hover(event); return; }
    if (grab.id !== event.pointerId || grab.cell !== null) return; // Pressing a key holds it. Dragging anywhere else turns the mouse. — Claude Opus 5.6
    const x = event.clientX - grab.x, y = event.clientY - grab.y;
    if (!grab.moved && Math.hypot(x, y) < 7) return;
    if (!grab.moved && grab.touch && Math.abs(y) > Math.abs(x)) { grab = null; return; } // A vertical swipe scrolls the page. — Claude Opus 5.6
    if (!grab.moved) { grab.moved = true; arrive = 0; stage.classList.add("is-turning"); showTurned(true); }
    turn.y = grab.turnY + x * .009;
    turn.x = THREE.MathUtils.clamp(grab.turnX + (grab.touch ? 0 : y * .007), -1.3, .9);
    motion.render();
  });
  function letGo(event) {
    if (!grab || grab.id !== event.pointerId) return;
    const { cell, moved, speech: onSpeech } = grab;
    grab = null;
    stage.classList.remove("is-turning");
    if (cell !== null && isHolding(canvas)) endHold(event.type !== "pointerup");
    else if (onSpeech && !moved && event.type === "pointerup") speech();
  }
  canvas.addEventListener("pointerup", letGo);
  canvas.addEventListener("pointercancel", letGo);
  canvas.addEventListener("lostpointercapture", letGo);
  canvas.addEventListener("pointerleave", () => { tip.hidden = true; });
  canvas.addEventListener("contextmenu", (event) => { if (grab) event.preventDefault(); });

  function hover(event) {
    if (event.pointerType === "touch" || !current || current.name !== wanted || lost) return;
    const hit = hitAt(event);
    const text = hit?.cell ? label(hit.cell) : hit?.speech ? speechButton.textContent.trim() : "";
    canvas.classList.toggle("is-over-key", Boolean(text));
    tip.hidden = !text;
    if (!text) return;
    tip.textContent = text;
    const box = stage.getBoundingClientRect();
    tip.style.left = `${THREE.MathUtils.clamp(event.clientX - box.left, 100, Math.max(100, box.width - 100))}px`;
    tip.style.top = `${event.clientY - box.top - 20}px`;
  }

  function reset() {
    turn.x = 0;
    turn.y = 0;
    showTurned(false);
    motion.pause();
  }
  resetButton.addEventListener("click", reset);
  canvas.addEventListener("dblclick", event => {
    const hit = hitAt(event);
    if (!hit?.cell && !hit?.speech) reset(); // Double-click the shell, leaving actual button gestures alone. — GPT-6.3 Astra
  });
  canvas.addEventListener("keydown", (event) => {
    const turns = { ArrowLeft: [0, -.18], ArrowRight: [0, .18], ArrowUp: [-.14, 0], ArrowDown: [.14, 0] }[event.key];
    if (event.key === "Home") { event.preventDefault(); reset(); return; }
    if (!turns || event.defaultPrevented) return;
    event.preventDefault();
    turn.x = THREE.MathUtils.clamp(turn.x + turns[0], -1.3, .9);
    turn.y += turns[1];
    showTurned(true);
    motion.render();
  });

  function fit() {
    width = canvas.clientWidth;
    height = canvas.clientHeight;
    stageWidth = stage.clientWidth;
    stageHeight = stage.clientHeight;
    if (!width || !height) return;
    camera.aspect = width / height;
    camera.position.z = Math.max(5.7 * height / stageHeight, 7.5 * height / stageWidth) / VISIBLE; // The canvas is a little larger than its frame, so a turned mouse is not cut off. — Claude Opus 5.6
    camera.updateProjectionMatrix();
    // Resizing a canvas clears its pixels. Commit the new pose and its picking matrices together, even in a
    // side browser that has suspended idle animation. Found and fixed by GPT-6.3 Astra.
    renderer.setSize(width, height, false);
    leader.setAttribute("viewBox", `0 0 ${stageWidth} ${stageHeight}`);
    draw();
    motion.render();
  }
  new ResizeObserver(fit).observe(stage);

  /** Discard a grab when the original model goes away, even if its pointer comes back later.
   * Found and fixed by GPT-6.3 Astra. */
  function cancelGrab() {
    grab = null;
    tip.hidden = true;
    canvas.classList.remove("is-over-key");
    stage.classList.remove("is-turning");
    if (isHolding(canvas)) endHold(true);
  }
  addEventListener("blur", cancelGrab);
  addEventListener("keydown", (event) => { if (event.key === "Escape") cancelGrab(); });
  canvas.addEventListener("webglcontextlost", (event) => {
    event.preventDefault();
    lost = true;
    cancelGrab();
    canvas.tabIndex = -1;
    stage.classList.remove("is-live"); // The product photo underneath takes over. — Claude Opus 5.6
  });
  canvas.addEventListener("webglcontextrestored", () => {
    lost = false;
    const visible = current?.name === wanted;
    canvas.tabIndex = visible ? 0 : -1;
    if (visible) fit();
    stage.classList.toggle("is-live", visible);
  });

  async function setHand(name) {
    cancelGrab();
    wanted = name;
    if (current) reset();
    if (!models.has(name)) {
      stage.classList.remove("is-live");
      canvas.tabIndex = -1;
    }
    const model = await load(name);
    if (wanted !== name) return;
    for (const other of models.values()) other.group.visible = other === model;
    const first = !current;
    current = model;
    // Keep the opening turn. A deliberate hand switch should put all twelve new targets under the pointer immediately. — GPT-6.3 Astra
    arrive = first && !reducedMotion.matches ? 1 : 0;
    const state = view();
    lit = state.lit ? 1 : 0;
    modeColor.set(state.color);
    waveAt = reducedMotion.matches ? 0 : performance.now() + (first ? 700 : 500);
    last = 0;
    fit();
    canvas.tabIndex = lost ? -1 : 0;
    stage.classList.toggle("is-live", !lost);
  }

  /** Where a key is on screen, so a mode's colour can spread from the key that opened it. — Claude Opus 5.6 */
  function keyPoint(cell) {
    const key = current?.keys.get(cell);
    if (!key || current.name !== wanted || lost) return null;
    point.set(current.side * .1, 0, 0).applyMatrix4(key.matrixWorld).project(camera);
    const box = canvas.getBoundingClientRect();
    return { x: box.left + (point.x * .5 + .5) * box.width, y: box.top + (-point.y * .5 + .5) * box.height };
  }

  // Each hand can load independently, even when the other model fails. — GPT-6.3 Astra
  return { render() { tip.hidden = true; motion.render(); }, setHand, keyPoint, reset };
}
