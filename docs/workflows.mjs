/**
 * The five working examples in #examples and the buttons that choose between them. Each one shows what a real button
 * changes on a Mac, using a small local stand-in for the app. Nothing here opens a microphone, controls a browser or
 * touches the visitor's computer.
 *
 * All five start closed. An example is built the first time it opens, only one is open at a time, and closing it stops
 * whatever it was playing. #talk, #chats, #windows, #engineers and #watch-and-talk open their example directly.
 *
 * Buttons are chosen by cell, the same physical position on both mice. Printed numbers, labels, wheel directions and
 * the one-move-per-hold rule all come from the exported button map through MouseSimulator. The stories and the drawings
 * are the only things written by hand here. — Claude Opus 5.6
 */
import { MouseSimulator } from "./simulator.mjs?v=__SITE_VERSION__";
import { bindKey, bindRoll, endHold } from "./thumb-input.mjs?v=__SITE_VERSION__";

/** Black or white, whichever reads better on a mode colour from the map. — Claude Opus 5.6 */
export function inkFor(hex) {
  const [r, g, b] = [1, 3, 5].map((start) => {
    const value = parseInt(hex.slice(start, start + 2), 16) / 255;
    return value <= .04045 ? value / 12.92 : ((value + .055) / 1.055) ** 2.4;
  });
  const light = .2126 * r + .7152 * g + .0722 * b;
  return (light + .05) / .05 >= 1.05 / (light + .05) ? "#08090a" : "#ffffff";
}

function make(tag, className, text) {
  const element = document.createElement(tag);
  if (className) element.className = className;
  if (text !== undefined) element.textContent = text;
  if (tag === "button") element.type = "button";
  return element;
}

const clamp = (value, low, high) => Math.min(high, Math.max(low, value));

export function createWorkflows({ map, hand, reducedMotion }) {
  const { modes } = map.sources.corsair;
  const section = document.getElementById("examples"), layer = section.querySelector("[data-example-flood]");
  const examples = new Map([
    ["talk", { build: talk }], // Speech has no mode colour in the map, so this one uses the black from styles.css. — Claude Opus 5.6
    ["chats", { build: chats, color: modes.codex.color }],
    ["windows", { build: windows, color: modes.utility.color }],
    ["engineers", { build: review, color: modes.vsCode.color }],
    ["watch-and-talk", { build: watch, color: modes.default.controls.find((control) => control.wheel?.id === "youtubeScrub")?.color }],
  ]);
  let current = null;

  for (const [id, example] of examples) {
    example.element = document.getElementById(id);
    example.button = section.querySelector(`[data-example="${id}"]`);
    example.color ??= getComputedStyle(example.element).getPropertyValue("--band").trim();
    example.button.style.setProperty("--mode", example.color);
    example.button.addEventListener("click", () => {
      const next = current === id ? null : id;
      show(next, example.button);
      history[next ? "pushState" : "replaceState"](null, "", `#${next ?? section.id}`);
      if (next) {
        example.element.scrollIntoView();
        if (example.button.matches(":focus-visible")) example.element.focus({ preventScroll: true });
      }
    });
  }
  document.querySelector("[data-app-count]").textContent = map.apps.length;

  followHash(); // Before showcase.js lines the page up with the address, so a linked example already has its height. — Claude Opus 5.6
  addEventListener("hashchange", () => {
    if (!followHash()) return;
    const { element } = examples.get(current);
    element.scrollIntoView(); // The browser looked for the example while it was still closed, so go to it again. — Claude Opus 5.6
    element.focus({ preventScroll: true });
  });

  return {
    surfaces: [...examples.values()].map((example) => ({ element: example.element, press: (printed) => example.scene?.press(printed) })),
    setHand(name) {
      hand = name; // An example that has not opened yet picks this up when it is built. — Claude Opus 5.6
      for (const { scene } of examples.values()) scene?.setHand(name);
    },
  };

  /** Open one example, or close them all with null. — Claude Opus 5.6 */
  function show(id, from) {
    if (id === current) return;
    endHold(true);
    const before = examples.get(current), after = examples.get(id);
    if (before) {
      before.scene.stop?.();
      before.scene.reset();
      before.element.hidden = true;
      before.button.setAttribute("aria-expanded", "false");
    }
    current = id;
    if (after) {
      after.element.hidden = false; // Shown before it is built, because the drawing measures its own lines. — Claude Opus 5.6
      after.button.setAttribute("aria-expanded", "true");
      after.scene ??= after.build();
    }
    spread(after?.color ?? getComputedStyle(section).getPropertyValue("--base").trim(), from);
  }

  /** Returns true when the address names an example. Links to other parts of the page leave the open example alone. — Claude Opus 5.6 */
  function followHash() {
    const id = location.hash.slice(1);
    if (examples.has(id)) { show(id); return true; }
    if (!id || id === section.id) show(null);
    return false;
  }

  /** The same colour flood as the hero, starting at the button that opened the example. — Claude Opus 5.6 */
  function spread(color, from) {
    section.style.setProperty("--ink", inkFor(color));
    if (!from || reducedMotion.matches || !layer.animate) {
      layer.replaceChildren();
      section.style.setProperty("--lit", color);
      return;
    }
    const box = section.getBoundingClientRect(), start = from.getBoundingClientRect();
    const x = start.left + start.width / 2 - box.left, y = start.top + start.height / 2 - box.top;
    const reach = Math.hypot(Math.max(x, box.width - x), Math.max(y, box.height - y));
    const wash = layer.appendChild(make("i"));
    wash.style.background = color;
    wash.animate(
      [{ clipPath: `circle(0px at ${x}px ${y}px)` }, { clipPath: `circle(${Math.ceil(reach)}px at ${x}px ${y}px)` }],
      { duration: 760, easing: "cubic-bezier(.32,0,.16,1)", fill: "forwards" },
    ).onfinish = () => {
      if (!wash.isConnected) return;
      section.style.setProperty("--lit", color);
      while (layer.firstChild !== wash) layer.firstChild.remove();
      wash.remove();
    };
  }

  /** Shared keycaps, wheel arrows, captions and status line for one example. — Claude Opus 5.6 */
  function createScene(id, { app = "codex", mode = "default" } = {}) {
    const element = document.getElementById(id);
    const sim = new MouseSimulator(map);
    sim.chooseApp(app);
    for (const name of Object.keys(map.sources)) {
      sim.chooseHand(name);
      if (mode !== "default") sim.chooseMode(mode);
    }
    sim.chooseHand(hand);
    const status = element.querySelector("[data-status]"), opening = status.textContent;
    const say = (text) => { status.textContent = text; };
    const keys = new Map(), handlers = new Map(), captions = new Map();
    const number = (cell) => cell === "top" ? "the top button" : sim.control(cell).printed;

    function handlersFor(cell, action) {
      const wheelOf = () => cell === "top" ? null : sim.control(cell).wheel;
      return {
        down() {
          keys.get(cell)?.classList.add("is-down");
          if (!action.free && wheelOf()) sim.hold(cell);
          action.down?.();
        },
        long: action.long,
        middle: action.middle,
        afterRoll: action.afterRoll,
        roll(direction) {
          if (action.free) { action.roll(direction); return; } // VS Code review rolls inside the editor extension, so the mouse map has no wheel entry for it. — Claude Opus 5.6
          const wheel = wheelOf();
          if (!wheel) { say(`Just press ${number(cell)}. It doesn’t use the wheel.`); return; }
          const spent = wheel.oncePerHold && sim.state.wheelUsed;
          sim.wheel(direction);
          if (spent) say(`It moves once per hold. Let go of ${number(cell)}, then hold it again.`);
          else if (!wheel[direction]) say(`Rolling ${direction} does nothing on ${number(cell)}. Roll ${direction === "up" ? "down" : "up"} instead.`);
          else action.roll?.(direction, wheel[direction]);
        },
        up(info) {
          keys.get(cell)?.classList.remove("is-down");
          if (sim.state.held !== null) sim.release();
          if (!info.cancelled && !info.rolled && !info.long) {
            if (action.tap) action.tap();
            else if (!action.free) say(`Hold ${number(cell)} and roll your wheel.`);
          }
          action.up?.(info);
        },
      };
    }

    function mount(actions) {
      for (const item of element.querySelectorAll("[data-move]")) {
        const cell = item.dataset.move === "top" ? "top" : Number(item.dataset.move);
        const action = actions[cell];
        const handler = handlersFor(cell, action);
        const key = make("button", `am-key${cell === "top" ? " am-key-top" : ""}`);
        key.append(make("span"));
        bindKey(key, handler);
        keys.set(cell, key);
        handlers.set(cell, handler);
        item.prepend(key);
        if (action.free || (cell !== "top" && sim.control(cell).wheel)) {
          const wheel = make("div", "am-wheel");
          wheel.setAttribute("role", "group");
          for (const [direction, arrow] of [["up", "▲"], ["down", "▼"]]) {
            const button = make("button", "", arrow);
            button.dataset.roll = direction;
            bindRoll(button, key, handler, direction, () => ({ fresh: Boolean(!action.free && sim.control(cell).wheel?.oncePerHold), linger: action.linger }));
            wheel.append(button);
          }
          key.after(wheel);
        }
        const caption = make("small");
        item.querySelector("p").append(caption);
        captions.set(cell, caption);
      }
      paint();
    }

    function paint() {
      for (const [cell, key] of keys) {
        const control = cell === "top" ? null : sim.control(cell);
        const title = control?.title.replace(/\s+/g, " ") ?? "Speech to text";
        key.firstElementChild.textContent = control?.printed ?? "Top";
        key.setAttribute("aria-label", control ? `Button ${control.printed}, ${title}` : "Top button, speech to text");
        const wheel = control?.wheel;
        // The captions use the same arrows as the legend and the hero readout. — Claude Opus 5.6
        const rolls = [["up", "↑"], ["down", "↓"]].filter(([direction]) => wheel?.[direction]).map(([direction, arrow]) => make("span", "am-roll", `${arrow} ${wheel[direction]}`));
        captions.get(cell).replaceChildren(...(rolls.length ? rolls : [control ? title : "Agent Flow"]));
        for (const button of key.parentElement.querySelectorAll("[data-roll]")) {
          const action = wheel?.[button.dataset.roll];
          button.disabled = Boolean(wheel && !action);
          button.setAttribute("aria-label", [`Hold ${control.printed} and roll ${button.dataset.roll}`, action].filter(Boolean).join(", "));
        }
      }
    }

    return {
      element, say, mount, number,
      reset() { say(opening); },
      press(printed) {
        const cell = sim.mode.controls.find((control) => control.printed === printed)?.cell;
        if (handlers.has(cell)) return handlers.get(cell);
        say(`${printed} isn’t used in this example.`);
        return null;
      },
      setHand(name) { sim.chooseHand(name); paint(); say(opening); },
    };
  }

  /** Speech, highlights and a screenshot land in one sentence, at the word you had reached. — Claude Opus 5.6 */
  function talk() {
    const scene = createScene("talk");
    const said = scene.element.querySelector("[data-said]");
    const page = scene.element.querySelector("[data-page]");
    const wave = scene.element.querySelector("[data-wave]");
    const words = "Move this button next to the title and show me how it looks on a phone.".split(" ");
    const idle = said.innerHTML;
    const bars = Array.from({ length: 64 }, () => wave.appendChild(make("i")));
    let next = 0, listening = false, wordTimer = 0, clearTimer = 0, energy = 0, frame = 0;
    let captured = null, pointed = 0, pasted = 0;

    function add(node) {
      said.querySelector(".am-ghost")?.remove();
      said.append(node, " ");
      said.scrollTop = said.scrollHeight;
    }
    function clear() {
      clearTimeout(clearTimer);
      said.classList.remove("is-sent");
      said.innerHTML = idle;
      for (const line of page.children) line.classList.remove("is-marked");
      next = 0;
      captured = null;
      pointed = 0;
      pasted = 0;
    }
    function speak() {
      if (!listening) return;
      if (next >= words.length) {
        listen(false, `Press ${scene.number(7)} to send it, or the top button to start again.`);
        return;
      }
      const word = words[next];
      add(make("span", "am-word", word));
      energy = 1;
      next += 1;
      wordTimer = setTimeout(speak, 170 + word.length * 24 + (word.endsWith(".") ? 420 : 0));
    }
    function shake(now) {
      frame = 0;
      energy *= .965;
      const level = listening ? .12 + energy * .88 : 0;
      bars.forEach((bar, index) => {
        const height = Math.abs(Math.sin(index * .41 + now * .0061) * Math.sin(index * .13 - now * .0037));
        bar.style.transform = `scaleY(${(.05 + height * level).toFixed(3)})`;
      });
      if (listening && !reducedMotion.matches) frame = requestAnimationFrame(shake);
    }
    function listen(on, message) {
      if (on && (said.classList.contains("is-sent") || next >= words.length)) clear();
      listening = on;
      scene.element.classList.toggle("is-listening", on);
      clearTimeout(wordTimer);
      if (on) speak();
      if (!frame) frame = requestAnimationFrame(shake);
      if (message) scene.say(message);
    }
    function point(text, line) {
      if (!text) return;
      if (!listening) { scene.say("Press the top button first, then click the text while it’s talking."); return; }
      line?.classList.add("is-marked");
      add(make("mark", "am-chip", text.length > 60 ? `${text.slice(0, 60)}…` : text));
      pointed += 1;
      scene.say("Added to the sentence.");
    }
    scene.stop = () => {
      listen(false);
      clear();
      page.classList.remove("is-flashing"); // Otherwise the shutter would flash again when the example reopens. — Claude Opus 5.6
    };

    page.addEventListener("click", (event) => {
      const selection = getSelection();
      const picked = selection && !selection.isCollapsed && page.contains(selection.anchorNode) && page.contains(selection.focusNode) ? selection.toString().replace(/\s+/g, " ").trim() : "";
      const line = event.target.closest("[data-line]");
      point(picked || line?.textContent.trim(), line);
    });
    page.addEventListener("keydown", (event) => {
      if (event.key !== "Enter" && event.key !== " ") return;
      event.preventDefault();
      point(event.target.textContent.trim(), event.target);
    });
    new IntersectionObserver(([entry]) => { if (!entry.isIntersecting && listening) listen(false, "It stopped when you scrolled away."); }).observe(scene.element);

    scene.mount({
      top: {
        tap() {
          if (listening) listen(false, `Stopped. Press ${scene.number(7)} to send it.`);
          else listen(true, "Now click some text or take a screenshot. Your microphone stays off.");
        },
      },
      3: {
        tap() {
          // Keep the example screenshot as it was at capture, even if the selection changes.
          // Found and fixed by GPT-6.3 Astra.
          captured = page.cloneNode(true);
          page.classList.remove("is-flashing");
          void page.offsetWidth; // Restart the shutter flash when two screenshots are taken in a row. — Claude Opus 5.6
          page.classList.add("is-flashing");
          scene.say(`Screenshot taken. Hold ${scene.number(3)} and roll down to paste it.`);
        },
        roll() {
          if (!captured) { scene.say(`Press ${scene.number(3)} first to take a screenshot.`); return; }
          const copy = captured.cloneNode(true);
          if (said.classList.contains("is-sent")) clear();
          const shot = make("span", "am-shot");
          copy.removeAttribute("data-page");
          copy.classList.remove("is-flashing");
          copy.inert = true;
          shot.setAttribute("role", "img");
          shot.setAttribute("aria-label", "Screenshot of the page");
          shot.append(copy);
          add(shot);
          pasted += 1;
          scene.say("Screenshot pasted.");
        },
      },
      7: {
        tap() {
          if (said.querySelector(".am-ghost") || said.classList.contains("is-sent")) { scene.say("There’s nothing to send yet. Press the top button first."); return; }
          listen(false);
          // A quick Send finishes the demo sentence instead of leaving a fragment in the preview.
          // Found and fixed by GPT-6.3 Astra.
          if (next > 0 && next < words.length) {
            add(make("span", "am-word", words.slice(next).join(" ")));
            next = words.length;
          }
          said.classList.add("is-sent");
          const parts = [next && "your words", pointed && "the text you picked", pasted && "the screenshot"].filter(Boolean);
          scene.say(`Sent. Your agent gets ${parts.length > 1 ? `${parts.slice(0, -1).join(", ")} and ${parts.at(-1)}` : parts[0]}.`);
          clearTimer = setTimeout(() => { clear(); scene.reset(); }, 3600);
        },
      },
    });
    return scene;
  }

  /** Chat titles sit around a drum that turns one place for every notch. — Claude Opus 5.6 */
  function chats() {
    const scene = createScene("chats", { mode: "codex" });
    const drum = scene.element.querySelector("[data-drum]");
    const effort = scene.element.querySelector("[data-effort]");
    const bars = [...scene.element.querySelectorAll("[data-effort-bars] i")];
    const voiceLabel = scene.element.querySelector("[data-voice]");
    const levels = ["Low", "Medium", "High", "Extra high"];
    const chats = ["Test the new build", "Set up the mic", "Fix the scroll wheel", "Fix voice input", "Compare layouts", "Review the diff", "Snap the windows", "Test on mobile", "Check the video", "Update the README"]
      .map((name) => ({ name, effort: 1, pinned: false }));
    let at = 3, voice = false;

    const items = chats.map((chat, index) => {
      const item = make("button", "am-chat", chat.name);
      item.style.setProperty("--i", index);
      item.addEventListener("click", () => { at = index; show(); scene.say(chat.name); });
      drum.append(item);
      return item;
    });
    function show() {
      drum.style.setProperty("--at", at);
      items.forEach((item, index) => {
        const current = index === at;
        item.setAttribute("aria-current", String(current));
        item.tabIndex = current ? 0 : -1;
        item.classList.toggle("is-far", Math.abs(index - at) > 3);
        item.classList.toggle("is-pinned", chats[index].pinned);
        item.setAttribute("aria-label", `${chats[index].name}${chats[index].pinned ? ", pinned" : ""}`);
      });
      effort.textContent = levels[chats[at].effort];
      bars.forEach((bar, index) => bar.classList.toggle("is-on", index <= chats[at].effort));
      voiceLabel.textContent = voice ? "On" : "Off";
      scene.element.classList.toggle("is-voice", voice);
    }
    show();

    scene.mount({
      [modes.codex.controls.find(control => control.wheel?.id === "codexChatHistory").cell]: {
        roll(direction) {
          const target = clamp(at + (direction === "up" ? -1 : 1), 0, chats.length - 1);
          const stuck = target === at;
          at = target;
          show();
          scene.say(stuck ? "That’s the end of the list." : chats[at].name);
        },
      },
      6: {
        roll(direction) {
          const chat = chats[at];
          chat.effort = clamp(chat.effort + (direction === "up" ? 1 : -1), 0, levels.length - 1);
          show();
          scene.say(`Reasoning is now ${levels[chat.effort].toLowerCase()} for ${chat.name}.`);
        },
      },
      1: {
        tap() {
          chats[at].pinned = !chats[at].pinned;
          show();
          scene.say(chats[at].pinned ? `Pinned ${chats[at].name}.` : `Unpinned ${chats[at].name}.`);
        },
      },
      12: {
        tap() {
          voice = !voice;
          show();
          scene.say(voice ? `Voice mode is on in ${chats[at].name}. Your microphone stays off here.` : "Voice mode is off.");
        },
      },
    });
    return scene;
  }

  /** The drawing is the video. Its line grows, jumps and speeds up with the playback time. — Claude Opus 5.6 */
  function watch() {
    const scene = createScene("watch-and-talk");
    const find = (name) => scene.element.querySelector(`[data-${name}]`);
    const time = find("time"), speed = find("speed"), note = find("video-note"), track = find("track"), pen = find("pen"), play = find("play");
    const length = 90; // Seconds. Short enough that a five second jump clearly moves the line. — Claude Opus 5.6
    const lines = [...scene.element.querySelectorAll("path[data-from]")].map((path) => {
      const total = path.getTotalLength();
      path.style.strokeDasharray = `${total} ${total}`;
      return { path, total, from: Number(path.dataset.from), to: Number(path.dataset.to) };
    });
    let at = 38, shown = 38, playing = !reducedMotion.matches, fast = false, talking = false, pausedByTalking = false;
    let visible = false, frame = 0, last = 0;
    let locked = false, keepSpeed = false, inhibited = false;
    function boost() {
      if (inhibited) return;
      fast = true;
      note.textContent = "2× speed";
      refresh();
      scene.say(locked ? "Let go to go back to 1×." : "Let go to go back to 1×, or click the wheel to keep 2×.");
    }
    scene.stop = () => {
      cancelAnimationFrame(frame);
      frame = last = 0;
      talking = pausedByTalking = fast = locked = keepSpeed = inhibited = false;
      playing = !reducedMotion.matches;
      note.textContent = "";
      scene.element.classList.remove("is-fast", "is-talking");
    }; // The observer below starts it again when the example comes back on screen. — Claude Opus 5.6

    function draw() {
      const progress = shown / length;
      let tip = lines[0];
      for (const line of lines) {
        const part = clamp((progress - line.from) / (line.to - line.from), 0, 1);
        line.path.style.strokeDashoffset = line.total * (1 - part);
        line.path.style.visibility = part > 0 ? "visible" : "hidden";
        if (part > 0) { tip = line; tip.part = part; }
      }
      const position = tip.path.getPointAtLength(tip.total * (progress > 0 ? tip.part : 0));
      pen.setAttribute("cx", position.x);
      pen.setAttribute("cy", position.y);
      const seconds = Math.floor(shown);
      time.textContent = `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`;
      track.style.transform = `scaleX(${progress})`;
    }
    function tick(now) {
      frame = 0;
      const step = last ? Math.min(.1, (now - last) / 1000) : 0;
      last = now;
      const moving = playing;
      if (moving) { at += step * (fast ? 2 : 1); shown += step * (fast ? 2 : 1); }
      if (at >= length) { at = 0; shown = 0; }
      shown = reducedMotion.matches ? at : shown + (at - shown) * (1 - Math.exp(-step * 13));
      draw();
      if (visible && !document.hidden && (moving || Math.abs(at - shown) > .02)) frame = requestAnimationFrame(tick);
      else last = 0;
    }
    function refresh() {
      speed.textContent = !playing ? "Paused" : fast ? "2×" : "1×";
      play.textContent = playing ? "Pause" : "Play";
      scene.element.classList.toggle("is-fast", fast && playing);
      scene.element.classList.toggle("is-talking", talking);
      if (!frame) frame = requestAnimationFrame(tick);
    }
    function jump(seconds) {
      at = clamp(at + seconds, 0, length - .5);
      note.textContent = seconds > 0 ? `+${seconds} seconds` : `−${-seconds} seconds`;
      refresh();
    }
    new IntersectionObserver(([entry]) => { visible = entry.isIntersecting; if (visible) refresh(); }).observe(scene.element);
    document.addEventListener("visibilitychange", () => { if (!document.hidden && visible) refresh(); });
    play.addEventListener("click", () => {
      playing = !playing;
      pausedByTalking = false; // A pause you chose yourself is never undone when you stop talking. — Claude Opus 5.6
      note.textContent = "";
      refresh();
      scene.say(playing ? "Playing." : "Paused.");
    });
    draw();
    refresh();

    scene.mount({
      6: {
        tap() { jump(-5); scene.say("It went back five seconds."); },
        down() { inhibited = keepSpeed = false; },
        long: boost,
        afterRoll: boost,
        middle(held) {
          if (fast && held) {
            keepSpeed = true;
            scene.say("2× is locked. You can let go of the button.");
          } else {
            inhibited = true;
            locked = fast = false;
            play.click();
          }
        },
        roll(direction, label) {
          locked = fast = keepSpeed = false;
          jump(label.includes("+") ? 5 : -5);
          scene.say(label);
        },
        up({ cancelled, long, rolled }) {
          if (!fast || (!long && !rolled && !cancelled)) return;
          locked = fast = keepSpeed && !cancelled;
          note.textContent = locked ? "2× locked" : "";
          refresh();
          scene.say(locked ? "2× is locked. Hold the button again and let go to go back to 1×." : "It’s back to 1×.");
        },
      },
      top: {
        tap() {
          talking = !talking;
          if (talking) {
            pausedByTalking = playing;
            playing = false;
            note.textContent = "Paused while you talk";
            scene.say(pausedByTalking ? "The video paused because you started talking. Press the top button again when you finish." : "The video was already paused, so it stays paused.");
          } else {
            if (pausedByTalking) playing = true;
            note.textContent = "";
            scene.say(pausedByTalking ? "The video is playing again." : "The video stays paused because you had paused it.");
            pausedByTalking = false;
          }
          refresh();
        },
      },
    });
    return scene;
  }

  /** Three small Spaces with two windows each. Positions are percentages of the example display. — Claude Opus 5.6 */
  function windows() {
    const scene = createScene("windows", { mode: "utility" });
    const desk = scene.element.querySelector("[data-desk]"), strip = scene.element.querySelector("[data-spaces]");
    const thumbs = [...desk.querySelectorAll(".am-desk-thumbs i")];
    const places = {
      normal: { front: [27, 17, 50, 66], back: [7, 8, 50, 60] },
      mission: { front: [52, 32, 38, 50], back: [10, 32, 38, 50] },
      desktop: { front: [106, 22, 50, 66], back: [-58, 12, 50, 60] },
      left: [1.2, 2, 48.2, 96],
      right: [50.6, 2, 48.2, 96],
    };
    const spaces = [["vsCode", "chrome"], ["notion", "mail"], ["spotify", "telegram"]].map(([front, back]) => {
      const space = strip.appendChild(make("div", "am-space"));
      const [backWindow, frontWindow] = [back, front].map((app) => {
        const element = space.appendChild(make("div", "am-win"));
        const icon = make("img");
        icon.src = `./assets/apps/${app}.png?v=__SITE_VERSION__`;
        icon.alt = "";
        icon.width = 128;
        icon.height = 128;
        element.append(make("i"), icon);
        return element;
      });
      frontWindow.classList.add("is-front");
      return { front: frontWindow, back: backWindow, snapped: null };
    });
    let at = 0, view = "normal", zoom = 1;

    function place(element, [left, top, width, height]) {
      Object.assign(element.style, { left: `${left}%`, top: `${top}%`, width: `${width}%`, height: `${height}%` });
    }
    function show() {
      desk.dataset.view = view;
      strip.style.transform = `translateX(${at * -100 / 3}%)`;
      thumbs.forEach((thumb, index) => thumb.classList.toggle("is-current", index === at));
      for (const space of spaces) {
        place(space.back, places[view].back);
        place(space.front, view === "normal" && space.snapped ? places[space.snapped] : places[view].front);
        space.front.style.setProperty("--zoom", zoom);
      }
    }
    show();

    scene.mount({
      6: {
        roll(direction, label) {
          view = "normal";
          spaces[at].snapped = /left/i.test(label) ? "left" : "right";
          show();
          scene.say(`Snapped to the ${spaces[at].snapped}.`);
        },
      },
      3: {
        roll(direction, label) {
          const target = clamp(at + (/right/i.test(label) ? 1 : -1), 0, spaces.length - 1);
          const stuck = target === at;
          at = target;
          view = "normal";
          show();
          scene.say(stuck ? "There’s no Space on that side." : `Moved to Desktop ${at + 1}.`);
        },
      },
      4: {
        roll(direction, label) {
          const wanted = /mission/i.test(label) ? "mission" : "desktop";
          view = view === wanted ? "normal" : wanted;
          show();
          scene.say(view === "normal" ? "Your windows are back." : label);
        },
      },
      11: {
        roll(direction, label) {
          view = "normal";
          zoom = clamp(zoom + (/in/i.test(label) ? .3 : -.3), 1, 2.8);
          show();
          scene.say(zoom === 1 ? "It’s back to normal size." : label);
        },
      },
    });
    return scene;
  }

  /** Reading marks a file and letting go stages the marked files. A press with no roll only moves on. — Claude Opus 5.6 */
  function review() {
    const scene = createScene("engineers", { app: "vsCode" });
    const list = scene.element.querySelector("[data-files]"), eyes = scene.element.querySelector("[data-eyes]");
    const eyesName = eyes.querySelector("[data-eyes-name]"), eyesDiff = eyes.querySelector("[data-eyes-diff]");
    const files = [
      { name: "VoiceNote.tsx", diff: ["- <Title>Voice notes</Title>", "+ <Header>", "+   <Title>Voice notes</Title>", "+   <RecordButton />", "+ </Header>"] },
      { name: "RecordButton.tsx", diff: ["- <Button>Record</Button>", "+ <Button onClick={toggle}>", "+   {recording ? 'Stop' : 'Record'}", "+ </Button>"] },
      { name: "layout.css", diff: ["- display: block;", "+ display: flex;", "+ align-items: center;"] },
      { name: "voice.test.ts", diff: ["+ test('stops on second click', () => {", "+   clickRecordTwice()", "+   expect(isRecording()).toBe(false)", "+ })"] },
      { name: "README.md", diff: ["- Press Record to start.", "+ Press Record, then Stop to save."] },
    ].map(file => ({ ...file, state: "" }));
    const rows = files.map((file) => {
      const row = list.appendChild(make("li"));
      const added = file.diff.filter(line => line.startsWith("+")).length;
      const count = make("span", "am-count");
      count.append(make("b", "", `+${added}`), make("i", "", `−${file.diff.length - added}`));
      const badge = make("span", "am-badge");
      row.append(make("span", "am-file", file.name), count, badge);
      return { row, badge };
    });
    let at = 0, open = false;

    const nearest = (step) => {
      for (let index = at + step; index >= 0 && index < files.length; index += step) if (files[index].state !== "staged") return index;
      return -1;
    };
    function show() {
      files.forEach((file, index) => {
        const { row, badge } = rows[index];
        row.dataset.state = file.state;
        row.classList.toggle("is-current", index === at && file.state !== "staged");
        badge.textContent = { read: "Marked", staged: "Staged" }[file.state] ?? "";
      });
      eyes.dataset.open = String(open);
      if (eyesName.textContent === files[at].name && eyesDiff.childElementCount) return;
      eyesName.textContent = files[at].name;
      eyesDiff.replaceChildren(...files[at].diff.map((line) => make("span", line.startsWith("+") ? "is-added" : "is-removed", line)));
    }
    function moves(step) {
      return {
        free: true,
        linger: 1300,
        down() {
          if (files.every((file) => file.state === "staged")) { scene.say("Everything is staged. Reset the files to try it again."); return; }
          open = true;
          show();
          scene.say(`${files[at].name} is open. Keep holding and roll to mark it.`);
        },
        roll(direction) {
          if (!open) return;
          files[at].state = "read";
          const next = nearest(direction === "down" ? 1 : -1);
          if (next !== -1) at = next;
          show();
          const read = files.filter((file) => file.state === "read").length;
          scene.say(next === -1 ? "There are no more files that way. Let go to stage the ones you marked." : `${read} marked. Let go to stage ${read === 1 ? "it" : "them"}.`);
        },
        up({ cancelled, rolled }) {
          if (!open) return;
          open = false;
          const read = files.filter((file) => file.state === "read");
          if (cancelled) { for (const file of read) file.state = ""; scene.say("Cancelled. Nothing was staged."); }
          else if (rolled) {
            for (const file of read) file.state = "staged";
            const left = files.findIndex((file) => file.state !== "staged");
            if (left !== -1) at = left;
            scene.say(left === -1 ? `All ${files.length} files are staged.` : `Staged ${read.length} ${read.length === 1 ? "file" : "files"}.`);
          } else {
            const next = nearest(step);
            if (next !== -1) at = next;
            scene.say(next === -1 ? "There are no more files that way. Nothing was staged." : `Moved to ${files[at].name}. Nothing was staged.`);
          }
          show();
        },
      };
    }
    scene.element.querySelector("[data-again]").addEventListener("click", () => {
      for (const file of files) file.state = "";
      at = 0;
      show();
      scene.reset();
    });
    show();
    scene.mount({ 8: moves(1), 5: moves(-1) });
    return scene;
  }
}
