// Guard the canonical setup documents and their public downloads, not a second profile. — GPT-6.1 Sol
import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { createHash } from "node:crypto";
import { guides, renderGuide, setupLink } from "../../Site/render-setup.mjs";

const read = (path) => readFileSync(new URL(`../../${path}`, import.meta.url), "utf8");
const site = (path) => read(`.build.noindex/site/${path}`);
const revision = JSON.parse(site("simulator-data.json")).revision;

test("the setup renderer preserves literal instructions and pins source links", () => {
  const result = renderGuide("# Setup\n\n<script>no()</script>\n\n## Mouse\n\n1. Save F21 and F22.\n2. [Rules](../Karabiner/generated/agentic-mouse-runtime.json)\n\n## Mouse\n\n[Source](../Sources/)\n", revision);
  assert.doesNotMatch(result.body, /<script>/);
  assert.match(result.body, /&lt;script&gt;no\(\)&lt;\/script&gt;/);
  assert.match(result.body, /Save F21 and F22\./);
  assert.match(result.body, /<details id="mouse" open>/);
  assert.match(result.body, /<details id="mouse-1">/);
  assert.match(result.body, /href="setup-files\/agentic-mouse-runtime.json"/);
  assert.match(result.body, new RegExp(`https://github.com/EthanSK/agentic-mouse/tree/${revision}/Sources/`));
  assert.equal(setupLink("SETUP.md#3-prepare-your-hardware", revision), "setup-reference.html#3-prepare-your-hardware");
  assert.equal(setupLink("#mouse", revision), "#mouse");
  assert.equal(setupLink("https://example.com/setup#mouse", revision), "https://example.com/setup#mouse");
});

test("each published setup page comes from its canonical document with working local anchors", () => {
  const pages = Object.fromEntries(guides.map((guide) => [guide.page, site(guide.page)]));
  for (const guide of guides) {
    const html = pages[guide.page];
    const source = read(`docs/${guide.source}`);
    assert.ok(html.includes(renderGuide(source, revision).body), guide.source);
    assert.ok(html.includes(`blob/${revision}/docs/${guide.source}`));
    assert.doesNotMatch(html, /__(?:GUIDE|SOURCE|SHORT|SITE)_[A-Z_]+__/);
    assert.match(html, /aria-current="page"/);
    for (const match of html.matchAll(/href="(?:\.\/)?([\w-]+\.html)?#([^"]+)"/g)) {
      const target = pages[match[1] || guide.page];
      if (target) assert.ok(target.includes(`id="${match[2]}"`), `${guide.page}: ${match[0]}`);
    }
  }
  assert.match(site("index.html"), /href="\.\/setup.html"/);
  assert.match(site("index.html"), /href="\.\/reproduce.html"/);
});

test("both mouse paths, profile preservation and external receiver limits remain visible in setup", () => {
  const html = site("setup.html");
  for (const instruction of ["RZ01-03410", "1532:008d", "On-Board Memory", "6940:11008", "6940:65535", "Device Memory Mode off", "Keypad minus", "Keypad plus", "Modify events", "preserving unrelated settings", "Input Monitoring/Accessibility", "Command–Shift–Option–Space", "separate plugin"]) {
    assert.ok(html.includes(instruction), instruction);
  }
  assert.match(site("reproduce.html"), /Set up Agentic Mouse from https:\/\/github.com\/EthanSK\/agentic-mouse on my Mac/);
  assert.match(site("agent-setup.html"), /not.*facts or authorization/);
  assert.match(html, /missing verified public installer/);
});

test("downloaded rules and defaults are exact canonical files, with complete runtime and provenance", () => {
  const manifest = JSON.parse(site("setup-files/manifest.json"));
  assert.equal(manifest.revision, revision);
  assert.deepEqual(Object.keys(manifest.files).sort(), ["agentic-mouse-runtime.json", "bindings.json", "config.example.json"]);
  for (const [name, entry] of Object.entries(manifest.files)) {
    const canonical = read(entry.source);
    assert.equal(site(`setup-files/${name}`), canonical);
    assert.equal(entry.sha256, createHash("sha256").update(canonical).digest("hex"));
    assert.doesNotMatch(canonical, /\/Users\/ethansarif-kattan|device_address|serial_number/);
  }
  const runtime = JSON.parse(site("setup-files/agentic-mouse-runtime.json"));
  assert.equal(runtime.rules.length, 7);
  assert.ok(runtime.rules.some((rule) => /Modes \(expiring, exact-device\)/.test(rule.description)));
  assert.ok(runtime.rules.some((rule) => /Locked-session transport sink/.test(rule.description)));
  assert.equal("profiles" in runtime, false);
});
