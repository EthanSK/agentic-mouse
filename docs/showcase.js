/**
 * Homepage composition. One MouseSimulator holds the main mouse's state, and the 3D mouse, both legends, the suggested
 * button, the number row and the page colour are all views of it. The workflow examples keep their own small state in
 * workflows.mjs, so playing with one never changes the mode you left open in the hero. — Claude Opus 5.6
 */
import { MouseSimulator } from "./simulator.mjs?v=__SITE_VERSION__";
import { createNativeHUD } from "./native-hud.mjs?v=__SITE_VERSION__";
import { bindKey, chord, endHold, isHolding, listenToNumberRow } from "./thumb-input.mjs?v=__SITE_VERSION__";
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
  const MICE = {
    corsair: { name: "Corsair Scimitar", photo: "./assets/corsair.webp?v=__SITE_VERSION__" },
    razer: { name: "Razer Naga", photo: "./assets/razer.webp?v=__SITE_VERSION__" },
  };
  const progress = { entered: false, rolled: false, copied: false };
  let down = null; // The cell being pressed right now, for key travel. A latched button is simulator.state.held. — Claude Opus 5.6
  let lastCell = null;
  let stage = null;
  let listening = false;
  let cue = { cell: null, text: "" };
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

  /** Explain a button from its exported definition, so changed mappings update this text as well. — Claude Opus 5.6 */
  function describe(control) {
    const { state } = simulator;
    if (control.next === "default") return "Takes you back to the Default buttons.";
    if (control.next) return `Opens ${plain(map.sources[simulator.hand].modes[control.next].title)}. All 12 buttons change with it.`;
    if (control.keypad) {
      if (control.keypad.cycle.length) return `Tap for ${control.keypad.cycle.join(" ")}. Hold for ${control.keypad.digit}.`;
      return control.keypad.hold ? "Tap for Backspace. Hold for Return." : "Tap to type it below.";
    }
    if (control.wheel) {
      const { up, down: lower, oncePerHold } = control.wheel;
      if (!up && !lower) return "This wheel action is unavailable in the demo.";
      return [`Hold ${control.printed} and roll.`, up && `Up is ${plain(up)}.`, lower && `Down is ${plain(lower)}.`, oncePerHold && "It moves once each time you hold it."].filter(Boolean).join(" ");
    }
    if (control.effect === "toggleLegend") return "Shows or hides the Default legend. Each mouse remembers its own choice.";
    if (control.title === "Spare") return "Nothing is on this button yet.";
    if (control.unavailable) return "There is no working version of this one yet.";
    if (state.mode === "websites") return `Opens ${plain(control.title)} in Chrome.`;
    const app = appTitle(state.mode);
    return [app ? `One press in ${app}.` : "One press.", control.doublePress && "Press twice for its second action.", control.reportedBroken && "This physical button is reported as broken."].filter(Boolean).join(" ");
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
  /** The same press for a 3D key, a legend card, the suggested button and the number row. — Claude Opus 5.6 */
  function main(cell) {
    if (mainHandlers.has(cell)) return mainHandlers.get(cell);
    let latched = false, typed = false, result = null;
    const handlers = {
      down() {
        root.classList.add("has-tried");
        const control = simulator.control(cell);
        latched = simulator.state.held === cell;
        typed = false;
        result = null;
        down = cell;
        lastCell = cell;
        simulator.state.selected = cell;
        if (control.wheel) {
          if (!latched) simulator.hold(cell);
          tell(`Holding ${control.printed}`, "Roll your wheel.");
        }
        render();
      },
      long() {
        const key = simulator.control(cell).keypad;
        if (!key?.digit && !key?.hold) return false;
        typed = true;
        simulator.hold(cell);
        tell(simulator.state.output, "You held it down.");
        render();
        return true;
      },
      roll(direction) {
        const control = simulator.control(cell);
        if (simulator.state.held !== cell) { tell(`Just press ${control.printed}`, "This one does not use the wheel."); return; }
        simulator.wheel(direction);
        result = simulator.state.output;
        if (simulator.state.history.at(-1) === result) {
          progress.rolled ||= simulator.state.mode !== "default";
          progress.copied ||= control.wheel.id === "clipboard";
        }
        tell(result, `${control.printed} held, wheel ${direction}.`);
        render();
      },
      up({ cancelled, rolled, duration }) {
        down = null;
        const control = simulator.control(cell);
        if (simulator.state.held === cell) {
          if (cancelled || rolled || latched || duration > 600) {
            simulator.release();
            if (result) simulator.state.feedback = result; // Keep showing what the roll did instead of replacing it with the release. — Claude Opus 5.6
            else tell(`Let go of ${control.printed}`, describe(control));
          } else tell(`${control.printed} is held for you`, "Use ▲ or ▼ here, or hold the button and roll your wheel."); // The page never captures the wheel for a button you are no longer pressing. — Claude Opus 5.6
        } else if (!cancelled && !typed && !rolled) act(cell);
        render();
      },
    };
    mainHandlers.set(cell, handlers);
    return handlers;
  }

  function act(cell) {
    const control = simulator.control(cell);
    simulator.press(cell);
    const { state } = simulator;
    if (control.next && state.mode === "default") {
      tell("Back to Default", "Your everyday buttons are on the grid again.");
    } else if (control.next) {
      progress.entered = true;
      tell(simulator.mode.title, "All 12 buttons just changed.");
    } else tell(state.output, control.keypad ? "" : describe(control));
  }

  /** One suggestion at a time, chosen from what the visitor has already done. — Claude Opus 5.6 */
  function nextCue() {
    const { state, mode } = simulator;
    const pick = (test) => mode.controls.find(test);
    if (state.mode === "default") {
      const entry = pick((control) => control.followsApp && control.next);
      if (!progress.entered && entry) return { cell: entry.cell, text: `Press ${entry.printed} for ${appTitle(simulator.app)} controls` };
      const clipboard = pick((control) => control.wheel?.id === "clipboard");
      if (!progress.copied && clipboard) return { cell: clipboard.cell, text: `Hold ${clipboard.printed}. Roll down to copy, up to paste` };
      return { cell: null, text: "Try another button or switch hands" };
    }
    const wheel = pick((control) => control.cell === 9 && control.wheel) ?? pick((control) => control.wheel);
    if (!progress.rolled && wheel) return { cell: wheel.cell, text: `Hold ${wheel.printed} and roll your wheel` };
    const exit = pick((control) => control.cell === 10 && control.next === "default") ?? pick((control) => control.next === "default");
    return exit ? { cell: exit.cell, text: `Press ${exit.printed} to go back` } : { cell: null, text: "Press anything" };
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
    if (state.held === cell && !isHolding()) {
      if (control.wheel.oncePerHold && state.wheelUsed) { simulator.release(); simulator.hold(cell); }
      main(cell).roll(direction);
      return;
    }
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
      simulator.state.selected = cell;
      renderExplorer();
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
      simulator.chooseApp(app.id);
      lastCell = null;
      const { state, mode } = simulator;
      tell(`${app.title} is in front`, state.mode === "default" || state.followsApp ? "" : `You are still in ${plain(mode.title)}, as you would be on your Mac.`);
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
      if (!mode) return;
      lastCell = null;
      simulator.chooseMode(mode, id === "app");
      tell(simulator.mode.title, mode === "default" ? "Your everyday buttons." : "All 12 buttons just changed.");
      render();
    });
    modes.append(button);
    return { id, button };
  });

  function renderExplorer() {
    const { state } = simulator;
    const control = simulator.control(state.selected);
    explain.number.textContent = control.printed;
    explain.title.textContent = plain(control.title);
    explain.text.textContent = describe(control);
    one("[data-selected-key]").setAttribute("aria-label", `Press ${control.printed}, ${plain(control.title)}`);
    explain.typed.hidden = state.mode !== "keypad";
    explain.typed.textContent = `${state.text}${state.pending?.character ?? ""}` || "What you type shows up here";
    explain.typed.classList.toggle("is-empty", !state.text && !state.pending);
    for (const button of all("[data-act]")) {
      const action = button.dataset.act;
      button.hidden = !(action === "long" ? control.keypad?.digit || control.keypad?.hold : action === "double" ? control.doublePress : control.wheel?.[action]);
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
    if (!isHolding()) cue = nextCue(); // The suggestion waits for you to let go, so it never changes under your finger. — Claude Opus 5.6
    if (cueText.textContent !== cue.text) cueText.textContent = cue.text;
    cueKey.hidden = cue.cell === null;
    if (cue.cell !== null) one("[data-cue-number]").textContent = simulator.control(cue.cell).printed;
    cueKey.setAttribute("aria-label", cue.text);
    root.classList.toggle("has-tried", progress.entered); // The suggested key stops nudging once you have pressed one. — Claude Opus 5.6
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
      tell("Speech to text", "On your Mac, Agent Flow types out what you say.");
      return;
    }
    tell("Listening", "This is an example. Your microphone stays off.");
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
    simulator.chooseHand(hand);
    root.dataset.hand = hand;
    lastCell = null;
    workflows.setHand(hand);
    showHand();
    stage?.setHand(hand).catch((error) => console.warn("That mouse could not load, so its photo stays on screen.", error));
    tell(MICE[hand].name, "Each mouse keeps its own mode.");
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
    simulator.state.legend = true;
    render();
    button.parentElement.previousElementSibling.querySelector(".native-hud-card").focus({ preventScroll: true });
  });
  for (const button of all("[data-act]")) button.addEventListener("click", () => {
    const { state } = simulator;
    const action = button.dataset.act;
    if (action === "up" || action === "down") { rollSelected(action); return; }
    if (action === "long") simulator.hold(state.selected);
    if (action === "double") simulator.doublePress(state.selected);
    tell(simulator.state.output);
    render();
  });
  one("[data-start-again]").addEventListener("click", () => {
    endHold(true);
    setListening(false);
    root.classList.remove("has-tried");
    const { hand } = simulator;
    for (const name of Object.keys(map.sources)) { simulator.chooseHand(name); simulator.reset(); }
    simulator.chooseHand(hand);
    for (const step of Object.keys(progress)) progress[step] = false;
    lastCell = null;
    stage?.reset();
    tell("Try a button", "The result appears here.");
    render();
  });
  follow(cueKey, () => cue.cell);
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
    numberRow = !numberRow;
    numberRowButton.setAttribute("aria-pressed", String(numberRow));
    numberRowButton.textContent = numberRow ? enabledLabel : "Turn keyboard shortcuts on";
  }); // Single-key shortcuts need an off switch for people who dictate commands to their computer. — Claude Opus 5.6
  listenToNumberRow((printed) => surfaceOnScreen()?.press(printed), () => numberRow);

  showHand();
  render();
  root.classList.add("is-ready");
  if (location.hash.length > 1 && !userScrolled) document.getElementById(location.hash.slice(1))?.scrollIntoView({ behavior: "instant" }); // The examples above a linked section have just grown, so line the page up once before anyone has scrolled. — Claude Opus 5.6

  import("./mouse-stage.mjs?v=__SITE_VERSION__").then(async ({ createMouseStage }) => {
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
        cue: cue.cell,
        listening,
        colorOf(cell) { const control = simulator.control(cell); return control.destinationColor ?? control.color; },
      }),
    });
    await stage.setHand(simulator.hand);
  }).catch((error) => console.warn("The 3D mouse is not available here. The photo and the legend buttons still work.", error));
}
