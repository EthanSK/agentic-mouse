// Confirm the 3D preview recovers from a slow device without penalising a loading pause. — GPT-6.3 Astra
import test from "node:test";
import assert from "node:assert/strict";
import { renderScale } from "../../docs/render-scale.mjs";

test("sustained GPU pressure lowers resolution, the next visit can recover, and storage is optional", () => {
  const saved = new Map();
  globalThis.localStorage = { getItem: key => saved.get(key), setItem: (key, value) => saved.set(key, value) };
  const samples = [];
  const start = () => renderScale(2.5, scale => samples.push(scale));
  let frame = start();
  for (let i = 0; i < 120; i++) frame(1000 + i * 33);
  frame(18000);
  assert.deepEqual(samples, [2]);
  for (let i = 1; i <= 90; i++) frame(18000 + i * 80);
  frame = start();
  assert.deepEqual(samples, [2, 1.75, 1.75]);
  for (let i = 0; i <= 90; i++) frame(29000 + i * 34);
  assert.equal(samples.at(-1), 2);
  delete globalThis.localStorage;
  frame = start();
  for (let i = 0; i <= 90; i++) frame(33000 + i * 76);
  assert.equal(samples.at(-1), 1.75);
});
