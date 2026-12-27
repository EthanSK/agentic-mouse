// Compare both projections of every native page, including each app's Default overlay. — GPT-6.3 Astra
import assert from "node:assert/strict";
import { readFileSync, realpathSync } from "node:fs";
import { pathToFileURL } from "node:url";

// Only normalize the explicit handedness and printed-label rules. Compare every
// other field, including effects, wheel directions, destinations and captions. — GPT-6.3 Astra
function sharedPage(page, group, name, source) {
  const { controls: buttons, ...metadata } = page;
  const controls = buttons.map(({ printed, ...control }) => {
    const { cell } = control;
    if (group === "modes" && name === "keypad" && cell <= 9) {
      assert.equal(control.keypad.digit, String(printed));
      control.cell = printed;
    }
    if (group === "modes" && name === "keys" && source === "razer") {
      if (cell === 1 || cell === 7) control.cell = cell === 1 ? 7 : 1;
    }
    if ((group === "defaults" || name === "default") && cell === 5) {
      const partner = buttons.find(item => item.cell === 6).printed;
      for (const field of ["title", "effect"]) {
        control[field] = control[field].replace(`Hold + ${partner} for Volume`, "Hold + <partner> for Volume");
      }
    }
    return control;
  });
  return { metadata, controls: controls.sort((a, b) => a.cell - b.cell) };
}

// Run node Tests/ShowcaseTests/shared-controls.mjs with either a simulator export or a packaged SetupMap.json. — GPT-6.3 Astra
export function assertSharedControls({ corsair, razer }) {
  for (const group of ["modes", "defaults"]) {
    assert.ok(Object.keys(corsair[group]).length, `No ${group} to check`);
    assert.deepEqual(Object.keys(corsair[group]).sort(), Object.keys(razer[group]).sort());
    for (const name of Object.keys(corsair[group])) {
      const left = sharedPage(razer[group][name], group, name, "razer");
      const right = sharedPage(corsair[group][name], group, name, "corsair");
      const cells = Array.from({ length: 12 }, (_, i) => i + 1);
      for (const page of [left, right]) {
        assert.deepEqual(page.controls.map(c => c.cell), cells, `Incomplete ${group}/${name}`);
      }
      for (const [index, control] of left.controls.entries()) {
        assert.deepEqual(control, right.controls[index], `Mouse mismatch in ${group}/${name} at cell ${control.cell}`);
      }
      assert.deepEqual(left.metadata, right.metadata, `Mouse mismatch in ${group}/${name}`);
    }
  }
}

// Node resolves symlinks in import.meta.url but can keep them in argv[1].
// Found by Claude Opus 5.6. Fixed by GPT-6.3 Astra.
const entry = process.argv[1];
if (entry && entry !== "-" && import.meta.url === pathToFileURL(realpathSync(entry)).href) {
  const { sources } = JSON.parse(readFileSync(process.argv[2], "utf8"));
  assertSharedControls(sources);
  console.log("All mode and app-specific Default controls match.");
}
