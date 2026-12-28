// Render the opening shortcuts into the page, even if scripts or the map never arrive.
// Use the same initial hand, app, card order and labels as the interactive grid. — GPT-6.3 Astra
import { readFileSync } from "node:fs";
import MarkdownIt from "markdown-it";
import { MouseSimulator } from "../docs/simulator.mjs";
import { hudPresentation } from "../docs/native-hud.mjs";

const escape = new MarkdownIt().utils.escapeHtml;
const hud = hudPresentation(new MouseSimulator(JSON.parse(readFileSync(0, "utf8"))));
const cards = hud.cards.map(card => {
  const style = `--card-fill:${card.fill};--card-opacity:${card.fillOpacity * 100}%;--card-foreground:${card.foreground}`;
  return `<div class="native-hud-card" style="${escape(style)}">
    <span class="native-hud-title">${escape(card.title)}</span>
    ${card.hint ? `<span class="native-hud-hint">${escape(card.hint.join("\n"))}</span>` : ""}
    <span class="native-hud-label">${escape(card.label)}</span>
  </div>`;
});
process.stdout.write(`<div class="native-hud fill-only" style="--hud-accent:${escape(hud.color)}">
  <div class="native-hud-grid">${cards.join("")}</div>
</div>`);
