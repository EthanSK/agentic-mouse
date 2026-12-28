import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { MouseSimulator } from "../../docs/simulator.mjs";
import { hudPresentation } from "../../docs/native-hud.mjs";

const map = JSON.parse(readFileSync(new URL("../../.build.noindex/site/simulator-data.json", import.meta.url)));

test("the native HUD preserves each hand's physical order and printed repair markers", () => {
  const simulator = new MouseSimulator(map);
  for (const hand of Object.keys(map.sources)) {
    simulator.chooseHand(hand);
    for (const mode of Object.keys(map.sources[hand].modes)) {
      simulator.chooseMode(mode);
      const hud = hudPresentation(simulator);
      assert.equal(hud.showsDecorativeOutlines, mode !== "default");
      assert.deepEqual(hud.cards.map((card) => card.cell), map.sources[hand].rows.flat());
      for (const card of hud.cards) {
        const control = simulator.control(card.cell);
        assert.equal(card.printed, control.printed);
        assert.equal(card.label.includes("❌"), control.reportedBroken);
        assert.equal(card.label.includes("×"), control.unavailable);
        assert.equal(card.title, control.title);
        if ((mode === "chrome" || mode === "safari") && card.cell === 11) {
          assert.equal(card.title, "Reopen last tab");
          assert.equal(card.printed, 11);
        }
        if (mode === "default" && card.cell === 11) {
          assert.deepEqual(card.hint, ["Tap · Hold to choose", "11 + wheel click → next window"]);
        } else if (mode === "codex" && card.cell === 4) {
          assert.equal(card.printed, hand === "corsair" ? 4 : 6);
          assert.equal(control.wheel.id, "codexChatHistory");
        } else if (mode === "codex" && card.cell === 8) {
          assert.equal(card.printed, 8);
          assert.equal(card.title, "Open side chat");
        } else if (mode === "codex" && card.cell === 9) {
          assert.equal(card.printed, hand === "corsair" ? 9 : 7);
          assert.deepEqual(card.hint, ["Hold + wheel click → Reopen tab"]);
          assert.equal(control.effect, "⌘W Close tab");
        } else if (mode === "claude" && card.cell === 6) {
          assert.equal(card.printed, hand === "corsair" ? 6 : 4);
          assert.deepEqual(card.hint, ["Enter to set"]);
          assert.equal(card.title, "Choose effort · Browse ↕");
          assert.deepEqual(control.wheel, {
            id: "claudeEffort", clickTitle: "Choose effort", oncePerHold: false,
            up: "Next option", down: "Previous option"
          });
          assert.equal(simulator.control(7).printed, hand === "corsair" ? 7 : 9);
          assert.equal(simulator.control(7).title, "Enter");
        } else {
          assert.equal(card.hint, undefined);
        }
        assert.match(card.fill, /^#[0-9a-f]{6}$/);
        if (mode === "extra" && card.cell === 1) {
          assert.equal(card.title, "App Exposé ↑");
          assert.equal(control.wheel.up, "App Exposé");
          assert.equal(control.wheel.down, undefined);
          assert.equal(control.wheel.oncePerHold, true);
        }
        if (control.destinationColor) {
          assert.equal(card.fill, control.destinationColor);
          assert.equal(card.border, control.destinationColor);
          assert.equal(card.fillOpacity, 1);
        }
        if (mode === "default" && !control.destinationColor && !control.appIcon) {
          assert.equal(card.fillOpacity, map.hud.defaultActionFillOpacity);
        }
        if (control.appIcon) {
          const icon = readFileSync(new URL(`../../docs/assets/apps/${control.appIcon}.png`, import.meta.url));
          assert.equal(icon.readUInt32BE(16), 128);
          assert.equal(icon.readUInt32BE(20), 128);
        }
      }
    }
  }
});

test("a hidden Default legend stays hidden after a mode exits, independently for each mouse", () => {
  const simulator = new MouseSimulator(map);
  simulator.press(10);
  assert.equal(hudPresentation(simulator).visible, false);
  simulator.press(9);
  assert.equal(hudPresentation(simulator).title, "Keys mode");
  assert.equal(hudPresentation(simulator).visible, true);
  simulator.press(10);
  assert.equal(hudPresentation(simulator).visible, false);
  simulator.chooseHand("razer");
  assert.equal(hudPresentation(simulator).visible, true);
});

test("entering a mode clears the old selection and feedback; actions highlight only their native card", () => {
  const simulator = new MouseSimulator(map);
  simulator.press(7);
  assert.equal(hudPresentation(simulator).cards.some((card) => card.selected), false);
  simulator.press(2);
  let hud = hudPresentation(simulator);
  assert.equal(hud.title, "Codex mode");
  assert.equal(hud.feedback, null);
  assert.equal(hud.cards.some((card) => card.selected), false);
  simulator.press(5);
  hud = hudPresentation(simulator);
  assert.deepEqual(hud.cards.filter((card) => card.selected).map((card) => card.cell), [5]);
  assert.equal(hud.status, simulator.control(5).effect);
  simulator.press(10);
  assert.equal(hudPresentation(simulator).feedback, null);
});

test("Keypad HUD shows the native cycle, pending letter and case change after commit", () => {
  const simulator = new MouseSimulator(map);
  simulator.chooseMode("keypad");
  simulator.press(2, 0);
  simulator.press(2, 100);
  let hud = hudPresentation(simulator);
  const card = hud.cards.find((item) => item.cell === 2);
  assert.equal(hud.style, "keypad");
  assert.deepEqual(card.cycle, ["A", "B", "C"]);
  assert.equal(card.activeCycleIndex, 1);
  assert.equal(hud.status, "B  ·  tap 2 of 3");
  assert.equal(hud.cards.find((item) => item.cell === 1).cycle.length, simulator.control(1).keypad.cycle.length);
  simulator.tick(100 + map.keypadTimeout);
  hud = hudPresentation(simulator);
  assert.equal(hud.status, "Ready");
  assert.equal(hud.shift, "abc");
  assert.deepEqual(hud.cards.find((item) => item.cell === 2).cycle, ["a", "b", "c"]);
  assert.equal(hud.cards.some((item) => item.activeCycleIndex !== null), false);
});
