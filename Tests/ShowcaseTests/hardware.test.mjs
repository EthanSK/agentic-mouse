import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const site = new URL("../../.build.noindex/site/", import.meta.url);
const map = JSON.parse(readFileSync(new URL("simulator-data.json", site)));

test("published mouse assets expose every native printed button and the speech control", () => {
  for (const hand of Object.keys(map.sources)) {
    const bytes = readFileSync(new URL(`models/${hand}.glb`, site));
    assert.equal(bytes.toString("ascii", 0, 4), "glTF");
    assert.equal(bytes.readUInt32LE(4), 2);
    assert.equal(bytes.readUInt32LE(8), bytes.length);
    const gltf = JSON.parse(bytes.toString("utf8", 20, 20 + bytes.readUInt32LE(12)));
    const buttons = gltf.nodes.filter((node) => node.extras?.button);
    assert.deepEqual(
      buttons.map((node) => node.extras.button).sort((a, b) => a - b),
      map.sources[hand].modes.default.controls.map((control) => control.printed).sort((a, b) => a - b),
    );
    assert.equal(gltf.nodes.filter((node) => node.extras?.speech === true).length, 1);
    // The same twelve numbers in the wrong order are still a broken mouse. Follow each native row
    // across the actual key centres, including the mirrored left-hand shell. — GPT-6.3 Astra
    const side = hand === "razer" ? 1 : -1;
    const source = map.sources[hand];
    const physical = source.rows.map(row => row.map(cell => {
      const { printed } = source.modes.default.controls.find(item => item.cell === cell);
      return buttons.find(button => button.extras.button === printed);
    }));
    for (const [row, keys] of physical.entries()) {
      for (const [column, button] of keys.entries()) {
        const [x, y, z] = button.translation;
        assert.ok(side * x > 0, "Keys belong on the thumb side");
        if (column) assert.ok(side * (keys[column - 1].translation[2] - z) > 0, "The horizontal order must match the legend");
        if (row) assert.ok(physical[row - 1][column].translation[1] > y, "The vertical order must match the legend");
        const materials = button.children.flatMap(i => gltf.meshes[gltf.nodes[i].mesh].primitives)
          .map(part => gltf.materials[part.material].name);
        assert.ok(materials.some(name => /^(Keycaps|Textured keycaps)/.test(name)), "Each key needs a surface to press");
        assert.ok(materials.some(name => /lighting|markings/i.test(name)), "Each number needs to light up");
      }
    }
    assert.ok(gltf.extensionsRequired.includes("KHR_draco_mesh_compression"));
    assert.ok(bytes.length < 2_000_000, "Keep each interactive mouse within the mobile asset budget");
    assert.deepEqual(bytes, readFileSync(new URL(`../../docs/models/${hand}.glb`, import.meta.url)));
  }
  const decoder = readFileSync(new URL("lib/draco/draco_decoder.wasm", site));
  assert.deepEqual([...decoder.subarray(0, 4)], [0, 97, 115, 109]);
});
