/**
 * Homepage composition. One MouseSimulator holds the main mouse's state, and the 3D mouse, both legends, the selected
 * button, the number row and the page colour are all views of it. The workflow examples keep their own small state in
 * workflows.mjs, so playing with one never changes the mode you left open in the hero. — Claude Opus 5.6; GPT-6.3 Astra
 */
import { MouseSimulator } from "./simulator.mjs?v=__SITE_VERSION__";
import { createNativeHUD } from "./native-hud.mjs?v=__SITE_VERSION__";
import { bindKey, chord, endHold, isHolding, rollHeld, listenToNumberRow } from "./thumb-input.mjs?v=__SITE_VERSION__";
import { createWorkflows, inkFor } from "./workflows.mjs?v=__SITE_VERSION__";

const one = (selector) => document.querySelector(selector);
const all = (selector) => [...document.querySelectorAll(selector)];
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
const root = document.documentElement;

let userScrolled = false;
for (const type of ["wheel", "touchstart", "keydown"]) addEventListener(type, () => { userScrolled = true; }, { once: true, passive: true });

async function loadMap() {
  const response = await fetch(one('meta[name="mouse-map"]').content);
  if (!response.ok) throw new Error(`Mouse map could not load (${response.status})`);
  return response.json();
}
const map = await loadMap().catch((error) => {
  root.classList.add("is-offline");
  console.warn("The button map is unavailable.", error);
  return null;
});

if (map) initialise();

function initialise() {
  const simulator = new MouseSimulator(map);
  const initialApp = simulator.app;
  const MICE = {
    corsair: { name: "Corsair Scimitar", photo: "./assets/corsair.webp?v=__SITE_VERSION__" },
    razer: { name: "Razer Naga", photo: "./assets/razer.webp?v=__SITE_VERSION__" },
  };

  let down = null;
  let lastCell = null;
  let opened = null;
  let stage = null;
  let listening = false;

  let pendingTimer = 0;
  const feedbackTimers = new Map();
  const readout = { title: one("[data-readout]"), detail: one("[data-readout-detail]") };

  const plain = (title) => title.replace(/\s+/g, " ").trim();
  const appTitle = (id) => map.apps.find((app) => app.id === id)?.title;
  const cellFor = (printed) => simulator.mode.controls.find((control) => control.printed === printed)?.cell;
  const appEntry = () => map.sources[simulator.hand].defaults[simulator.app].controls.find((control) => control.followsApp && control.next);

  function tell(title, detail = "") {
    readout.title.textContent = plain(title) || "Space";
    readout.detail.textContent = detail;
  }

  /** Show the same gesture labels as the app, including buttons that do something different on a tap. — GPT-6.3 Astra */
  function describe(control) {
    if (control.next === "default") return "Return to the default shortcuts.";
    if (control.next) return `Open ${plain(map.sources[simulator.hand].modes[control.next].title)}.`;
    if (control.keypad) {
      if (control.keypad.cycle.length) return `Tap to cycle through ${control.keypad.cycle.join(" ")}. Hold for ${control.keypad.digit}.`;
      return control.keypad.hold ? "Tap for Backspace. Hold for Return." : "Tap to type a space.";
    }
    if (control.wheel) {
      const { up, down: lower, clickTitle } = control.wheel;
      return [clickTitle && `Tap for ${clickTitle}.`, up && `↑ ${plain(up)}`, lower && `↓ ${plain(lower)}`].filter(Boolean).join("  ");
    }
    if (control.effect === "toggleLegend") return "Show or hide this mouse’s shortcuts.";
    if (control.title === "Spare") return "No shortcut assigned.";
    if (control.unavailable) return "Unavailable in this mode.";
    if (simulator.state.mode === "websites") return `Open ${plain(control.title)} in Chrome.`;
    if (control.doublePress) return `Press twice to ${control.doublePress.replace(/([a-z])([A-Z])/g, "$1 $2").toLowerCase()}.`;
    return appTitle(simulator.state.mode) ?? plain(simulator.mode.title);
  }

  /* The page colour ------------------------------------------------------------------------------------------------- */

  /** Where a press happened inside one section, from the 3D key or from its legend card. — Claude Opus 5.6 */
  function pressPoint(section) {
    const fromKey = section.id === "top" && lastCell !== null ? stage?.keyPoint(lastCell) : null;
    if (fromKey) return fromKey;
    const card = section.querySelector(`.native-hud-card[data-cell="${lastCell}"]`)?.getBoundingClientRect();
    if (card?.width) return { x: card.left + card.width / 2, y: card.top + card.height / 2 };
    return { x: innerWidth / 2, y: innerHeight / 2 };
  }

  /** Flood a section with the colour the real mouse shows in this mode, starting at the button that opened it. — Claude Opus 5.6 */
  function light() {
    for (const section of all("[data-lit]")) {
      const color = simulator.state.mode === "default" ? getComputedStyle(section).getPropertyValue("--base").trim() : simulator.mode.color;
      if (section.dataset.color === color) continue;
      const first = !section.dataset.color;
      section.dataset.color = color;
      section.style.setProperty("--ink", inkFor(color));
      if (section.id === "top") one('meta[name="theme-color"]').content = color;
      const layer = section.querySelector("[data-flood]");
      const box = section.getBoundingClientRect();
      if (first || reducedMotion.matches || box.bottom < 0 || box.top > innerHeight || !layer.animate) {
        layer.replaceChildren();
        section.style.setProperty("--lit", color);
        continue;
      }
      const start = pressPoint(section);
      const x = start.x - box.left, y = start.y - box.top;
      const reach = Math.hypot(Math.max(x, box.width - x), Math.max(y, box.height - y));
      const wash = document.createElement("i");
      wash.style.background = color;
      layer.append(wash);
      wash.animate(
        [{ clipPath: `circle(0px at ${x}px ${y}px)` }, { clipPath: `circle(${Math.ceil(reach)}px at ${x}px ${y}px)` }],
        { duration: 760, easing: "cubic-bezier(.32,0,.16,1)", fill: "forwards" },
      ).onfinish = () => {
        if (!wash.isConnected) return;
        section.style.setProperty("--lit", color);
        while (layer.firstChild !== wash) layer.firstChild.remove(); // Quick mode changes stack up, and each finished colour clears only the ones beneath it. — Claude Opus 5.6
        wash.remove();
      };
    }
  }

  /* The main mouse -------------------------------------------------------------------------------------------------- */

  const mainHandlers = new Map();
  /** Keep the keycap, 3D lighting and both legends on the button the visitor actually pressed.
   * A mode change can immediately put a different action under that same number. The result
   * names what just happened, while the button always describes its next press.
   * Found by Ethan S-K. Fixed by GPT-6.3 Astra. */
  function select(cell) {
    if (listening) setListening(false);
    lastCell = cell;
    opened = null;
    simulator.state.selected = cell;
    const control = simulator.control(cell);
    tell(plain(control.title), describe(control));
    return control;
  }

  /** Share one press lifecycle across the model, both grids, keycaps and number row. — GPT-6.3 Astra */
  function main(cell) {
    if (mainHandlers.has(cell)) return mainHandlers.get(cell);
    let result = null;
    const handlers = {
      down() {
        const control = select(cell);
        result = null;
        down = cell;
        if (control.wheel) {
          simulator.hold(cell);
          tell(`Holding ${control.printed}`, describe(control));
        }
        render();
      },
      long() {
        const key = simulator.control(cell).keypad;
        if (!key?.digit && !key?.hold) return false;
        simulator.hold(cell);
        tell(simulator.state.output, "Keypad");
        render();
        return true;
      },
      roll(direction) {
        const control = simulator.control(cell);
        if (simulator.state.held !== cell) {
          tell(plain(control.title), "Use this button without the wheel.");
          return;
        }
        simulator.wheel(direction);
        result = simulator.state.output;
        tell(result, `Button ${control.printed} · Wheel ${direction}`);
        render();
      },
      up({ cancelled, rolled, long }) {
        down = null;
        const control = simulator.control(cell);
        if (simulator.state.held === cell) {
          simulator.release();
          if (rolled && result) simulator.state.feedback = result;
          else if (!cancelled && control.wheel.clickTitle) {
            if (!control.wheel.utilityClick) simulator.record(control.wheel.clickTitle);
            tell(control.wheel.clickTitle, describe(control));
          } else if (!cancelled) tell(plain(control.title), describe(control));
        } else if (!cancelled && !long && !rolled) act(cell);
        if (cancelled && !rolled && !long) tell("Cancelled", plain(control.title));
        render();
      },
    };
    mainHandlers.set(cell, handlers);
    return handlers;
  }

  function act(cell) {
    const control = simulator.control(cell);
    simulator.press(cell);
    if (control.next) {
      opened = plain(simulator.mode.title);
      const next = simulator.control(cell);
      tell(opened, next.next === "default" ? `Press ${next.printed} again to return to Default.` : `Button ${next.printed} · ${plain(next.title)}`);
    } else {
      const { state } = simulator;
      const title = control.effect === "holdShift" ? "Shift" : state.output;
      tell(title, control.keypad ? "Keypad" : describe(control));
    }
  }

  /** A keycap that stands for whichever button is current. It keeps the button it started with until you let go. — Claude Opus 5.6 */
  function follow(button, pick) {
    let target = null;
    bindKey(button, {
      down() { target = main(pick() ?? simulator.state.selected); target.down(); },
      long: () => target.long(),
      roll: (direction) => target.roll(direction),
      up: (info) => target.up(info),
    });
  }

  /** One wheel arrow is a whole press, roll and release, unless the button is already being held for you. — Claude Opus 5.6 */
  function rollSelected(direction) {
    const { state } = simulator;
    const cell = state.held ?? state.selected;
    const control = simulator.control(cell);
    if (!control.wheel) { tell(`${control.printed} does not use the wheel`, "Pick a button with an up and down arrow."); return; }
    if (down === cell && isHolding()) { rollHeld(direction); return; }
    chord(`main-${cell}`, main(cell), direction, { fresh: control.wheel.oncePerHold });
  }

  /* Views ----------------------------------------------------------------------------------------------------------- */

  const huds = all("[data-native-hud]").map((element) => createNativeHUD(element, simulator, {
    activate() {}, // bindKey handles presses, holds and screen reader clicks for every card. — Claude Opus 5.6
    bindHold: (button, cell) => bindKey(button, main(cell)),
    keydown(event, cell, buttons) {
      const steps = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -4, ArrowDown: 4 };
      if (isHolding() || !Object.hasOwn(steps, event.key)) return; // While a card is held, the arrows roll the wheel instead. — Claude Opus 5.6
      event.preventDefault();
      const order = simulator.rows().flat();
      buttons.get(order[Math.max(0, Math.min(11, order.indexOf(cell) + steps[event.key]))]).focus();
    },
    preview(cell) {
      if (!document.activeElement?.matches(".native-hud-card:focus-visible") || Number(document.activeElement.dataset.cell) !== cell) return;
      if (isHolding() || lastCell === cell) return;
      select(cell);
      render();
    },
  }));

  const cueKey = one("[data-cue-key]"), cueText = one("[data-cue-text]");
  const explain = { number: one("[data-selected-number]"), title: one("[data-explain-title]"), text: one("[data-explain]"), typed: one("[data-typed]") };
  const dock = one("[data-dock]"), modes = one("[data-modes]");

  for (const app of map.apps) {
    const button = document.createElement("button");
    button.type = "button";
    button.dataset.app = app.id;
    button.setAttribute("aria-label", app.title);
    const icon = document.createElement("img");
    icon.src = `./assets/apps/${app.id}.png?v=__SITE_VERSION__`;
    icon.alt = "";
    icon.width = 128;
    icon.height = 128;
    icon.loading = "lazy";
    const name = document.createElement("span");
    name.textContent = app.title;
    button.append(icon, name);
    button.addEventListener("click", () => {
      endHold(true);
      if (listening) setListening(false);
      // Choosing an icon explicitly asks to see its shortcuts, even for the app already in front.
      // Resolve through the same physical mode entry that a thumb press uses. — GPT-6.3 Astra
      if (app.id !== simulator.app) simulator.chooseApp(app.id);
      const mode = appEntry()?.next;
      if (mode && mode !== simulator.state.mode) simulator.chooseMode(mode, true);
      lastCell = null;
      tell(plain(simulator.mode.title), "Select a button to see what it does.");
      render();
    });
    dock.append(button);
  }

  /** Shortcuts into each mode. The app button stays first and changes with the dock. — Claude Opus 5.6 */
  const modeButtons = ["default", "app", ...Object.keys(map.sources.corsair.modes).filter((id) => id !== "default" && id !== "unsupported" && !appTitle(id))].map((id) => {
    const button = document.createElement("button");
    button.type = "button";
    button.addEventListener("click", () => {
      endHold(true);
      const mode = id === "app" ? appEntry()?.next : id;
      if (!mode || mode === simulator.state.mode) return;
      lastCell = null;
      if (listening) setListening(false);
      simulator.chooseMode(mode, id === "app");
      tell(simulator.mode.title, "Select a button to see what it does.");
      render();
    });
    modes.append(button);
    return { id, button };
  });

  function renderExplorer() {
    const { state } = simulator;
    const control = simulator.control(state.selected);
    explain.number.textContent = control.printed;
    one("[data-selected-key]").hidden = lastCell === null;
    explain.title.textContent = lastCell === null ? plain(simulator.mode.title) : plain(control.title);
    explain.text.textContent = lastCell === null ? "Select a button to see what it does." : describe(control);
    one("[data-selected-key]").setAttribute("aria-label", `Press ${control.printed}, ${plain(control.title)}`);
    explain.typed.hidden = state.mode !== "keypad";
    explain.typed.textContent = `${state.text}${state.pending?.character ?? ""}` || "What you type shows up here";
    explain.typed.classList.toggle("is-empty", !state.text && !state.pending);
    for (const button of all("[data-act]")) {
      const action = button.dataset.act;
      button.hidden = lastCell === null || !(action === "long" ? control.keypad?.digit || control.keypad?.hold : action === "double" ? control.doublePress : control.wheel?.[action]);
    }
    for (const button of dock.children) button.setAttribute("aria-pressed", String(button.dataset.app === simulator.app));
    const entry = appEntry();
    for (const { id, button } of modeButtons) {
      const mode = id === "app" ? entry?.next : id;
      const definition = mode && map.sources[simulator.hand].modes[mode];
      button.hidden = !definition || mode === "unsupported";
      if (button.hidden) continue;
      button.textContent = id === "app" ? plain(entry.title) : plain(definition.title);
      button.style.setProperty("--mode", definition.color);
      button.setAttribute("aria-pressed", String(mode === state.mode));
    }
  }

  function render() {
    const { state } = simulator;
    const focused = document.activeElement?.closest?.("[data-native-hud]");
    for (const draw of huds) draw();
    for (const card of all(".native-hud-card")) card.classList.toggle("is-down", Number(card.dataset.cell) === down || Number(card.dataset.cell) === state.held);
    for (const note of all("[data-legend-hidden]")) note.hidden = state.mode !== "default" || state.legend;
    if (focused?.hidden) focused.nextElementSibling.querySelector("button").focus({ preventScroll: true }); // Hiding the legend with its own card must not lose keyboard focus. — Claude Opus 5.6
    const selected = lastCell !== null ? simulator.control(lastCell) : null;
    cueKey.disabled = !selected;
    one("[data-cue-number]").textContent = selected?.printed ?? "";
    cueKey.setAttribute("aria-label", selected ? `Press ${selected.printed}, ${plain(selected.title)}` : "No button selected");
    cueText.textContent = selected ? (opened ?? plain(selected.title)) : listening ? speechLabel : "Try any thumb button";
    for (const arrow of all("[data-main-roll]")) arrow.disabled = !selected?.wheel?.[arrow.dataset.mainRoll];
    renderExplorer();
    light();
    stage?.render();
    scheduleTimers();
  }

  /** The keypad commits a letter after a pause and the legend's status clears after four seconds, as they do in the app. — Claude Opus 5.6 */
  function scheduleTimers() {
    clearTimeout(pendingTimer);
    const deadline = Math.min(...Object.values(simulator.states).map((state) => state.pending?.deadline ?? Infinity));
    if (Number.isFinite(deadline)) pendingTimer = setTimeout(() => { simulator.tick(); render(); }, Math.max(0, deadline - performance.now()) + 10);
    const { hand, state } = simulator;
    clearTimeout(feedbackTimers.get(hand));
    if (state.feedback) feedbackTimers.set(hand, setTimeout(() => { state.feedback = null; for (const draw of huds) draw(); }, 4000));
  }

  /* Speech example --------------------------------------------------------------------------------------------------- */

  const heroWords = one("[data-hero-words]"), heard = one("[data-heard]"), speechButton = one("[data-speech]");
  const speechLabel = speechButton.textContent.trim();
  const flowLink = one(".am-flow-link");
  // A link to #buttons can put the tooltip behind the fixed navigation. — GPT-6.3 Astra
  function showFlowTip() {
    flowLink.removeAttribute("data-dismissed");
    const space = flowLink.getBoundingClientRect().top - one(".am-nav").getBoundingClientRect().bottom;
    flowLink.toggleAttribute("data-tip-below", space < flowLink.querySelector(".am-link-tip").offsetHeight + 12);
  }
  flowLink.addEventListener("pointerenter", showFlowTip);
  flowLink.addEventListener("focus", showFlowTip);
  document.addEventListener("keydown", event => {
    if (event.key === "Escape" && flowLink.matches(":hover, :focus-visible")) flowLink.setAttribute("data-dismissed", "");
  });
  const phrases = ["Make the button bigger, then run the tests.", "Find this morning’s bug and fix it.", "Show me the changes side by side."];
  let phrase = 0, speechTimer = 0;

  /** The headline makes room for the words, so it is clear that speech becomes text. The microphone is never requested. — Claude Opus 5.6 */
  function setListening(on) {
    clearTimeout(speechTimer);
    listening = on;
    heroWords.classList.toggle("is-hearing", on);
    speechButton.setAttribute("aria-pressed", String(on));
    stage?.render();
    if (!on) {
      tell(speechLabel, "Agent Flow types what you say.");
      render();
      return;
    }
    endHold(true);
    lastCell = null;
    tell("Example dictation", "Your microphone is off.");
    render();
    heard.replaceChildren();
    const words = phrases[phrase % phrases.length].split(" ");
    phrase += 1;
    const say = () => {
      const word = words.shift();
      if (word === undefined) { speechTimer = setTimeout(setListening, 2400, false); return; }
      const element = document.createElement("span");
      element.textContent = word;
      heard.append(element, " ");
      speechTimer = setTimeout(say, 190 + word.length * 26);
    };
    speechTimer = setTimeout(say, 420);
  }
  speechButton.addEventListener("click", () => setListening(!listening));

  /* Page controls ---------------------------------------------------------------------------------------------------- */

  const workflows = createWorkflows({ map, hand: simulator.hand, reducedMotion });

  function setHand(hand) {
    if (hand === simulator.hand) return;
    endHold(true);
    if (listening) setListening(false);
    simulator.chooseHand(hand);
    root.dataset.hand = hand;
    lastCell = null;
    workflows.setHand(hand);
    showHand();
    if (stage) showModel();
    tell(MICE[hand].name, plain(simulator.mode.title));
    render();
  }

  function showHand() {
    const { hand } = simulator;
    for (const button of all(".am-hands [data-hand]")) button.setAttribute("aria-pressed", String(button.dataset.hand === hand));
    for (const number of all("[data-printed]"))
      number.textContent = map.sources[hand].modes.default.controls.find((control) => control.cell === Number(number.dataset.printed)).printed;
    const photo = one("[data-photo]");
    if (!photo.src.endsWith(MICE[hand].photo.slice(1))) photo.src = MICE[hand].photo;
    photo.alt = `${MICE[hand].name} with 12 numbered thumb buttons`;
    one("[data-stage-name]").textContent = MICE[hand].name;
  }

  for (const button of all(".am-hands [data-hand]")) button.addEventListener("click", () => setHand(button.dataset.hand));
  for (const button of all("[data-main-roll]")) button.addEventListener("click", () => rollSelected(button.dataset.mainRoll));
  for (const button of all("[data-show-legend]")) button.addEventListener("click", () => {
    endHold(true);
    simulator.state.legend = true;
    lastCell = null;
    tell("Default shortcuts shown");
    render();
    button.parentElement.previousElementSibling.querySelector(".native-hud-card").focus({ preventScroll: true });
  });
  for (const button of all("[data-act]")) button.addEventListener("click", () => {
    const { state } = simulator;
    const action = button.dataset.act;
    if (action === "up" || action === "down") { rollSelected(action); return; }
    endHold(true);
    if (action === "long") simulator.hold(state.selected);
    if (action === "double") simulator.doublePress(state.selected);
    tell(simulator.state.output);
    render();
  });
  one("[data-start-again]").addEventListener("click", () => {
    endHold(true);
    setListening(false);
    const { hand } = simulator;
    for (const name of Object.keys(map.sources)) { simulator.chooseHand(name); simulator.reset(); }
    simulator.chooseHand(hand);
    simulator.chooseApp(initialApp);
    phrase = 0;
    lastCell = null;
    stage?.reset();
    tell("Choose a shortcut", "Click a number on the mouse or in the grid.");
    render();
  });
  follow(cueKey, () => lastCell);
  follow(one("[data-selected-key]"), () => simulator.state.selected);

  const mainSurface = (id) => ({ element: document.getElementById(id), press: (printed) => main(cellFor(printed)) });
  const surfaces = [mainSurface("top"), mainSurface("hud"), ...workflows.surfaces];
  /** The number row belongs to whichever example fills most of the window. — Claude Opus 5.6 */
  function surfaceOnScreen() {
    let best = null, most = innerHeight * .3;
    for (const surface of surfaces) {
      const box = surface.element.getBoundingClientRect();
      const overlap = Math.min(box.bottom, innerHeight) - Math.max(box.top, 0);
      if (overlap > most) { most = overlap; best = surface; }
    }
    return best;
  }
  let numberRow = true;
  const numberRowButton = one("[data-number-row]");
  const enabledLabel = numberRowButton.textContent;
  numberRowButton.addEventListener("click", () => {
    endHold(true);
    numberRow = !numberRow;
    numberRowButton.setAttribute("aria-pressed", String(numberRow));
    numberRowButton.textContent = numberRow ? enabledLabel : "Turn keyboard shortcuts on";
  }); // Single-key shortcuts need an off switch for people who dictate commands to their computer. — Claude Opus 5.6
  listenToNumberRow((printed) => surfaceOnScreen()?.press(printed), () => numberRow);

  showHand();
  render();
  root.classList.add("is-ready");
  if (location.hash.length > 1 && !userScrolled) document.getElementById(location.hash.slice(1))?.scrollIntoView({ behavior: "instant" }); // The examples above a linked section have just grown, so line the page up once before anyone has scrolled. — Claude Opus 5.6

  // A slow connection may leave the visitor with a static photo. Keep the legend usable and
  // retry the selected hand without resetting the app or shortcut. Found and fixed by GPT-6.3 Astra.
  const retry = one("[data-retry-model]"), modelStatus = one("[data-model-status]");
  let request = 0;
  async function showModel() {
    const ticket = ++request;
    retry.hidden = true;
    modelStatus.textContent = "Loading 3D…";
    try {
      await stage.setHand(simulator.hand);
      if (ticket === request) modelStatus.textContent = "";
    } catch (error) {
      if (ticket !== request) return;
      modelStatus.textContent = "Use the grid";
      retry.hidden = false;
      console.warn("3D mouse unavailable.", error);
    }
  }
  retry.addEventListener("click", showModel);
  import("./mouse-stage.mjs?v=__SITE_VERSION__").then(({ createMouseStage }) => {
    stage = createMouseStage(one("[data-stage]"), {
      sources: map.sources,
      press: main,
      speech: () => speechButton.click(),
      label: (cell) => { const control = simulator.control(cell); return `${control.printed}  ${plain(control.title)}`; },
      view: () => ({
        lit: simulator.state.mode !== "default",
        color: simulator.mode.color,
        held: simulator.state.held,
        down,
        cue: lastCell,
        listening,
        colorOf(cell) { const control = simulator.control(cell); return control.destinationColor ?? control.color; },
      }),
    });
    return showModel();
  }).catch((error) => {
    modelStatus.textContent = "Use the button grid";
    console.warn("3D mouse unavailable.", error);
  });
}
