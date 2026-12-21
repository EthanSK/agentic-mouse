// Render the canonical setup documents for build-site.py; no second editable guide. — GPT-6.1 Sol
import MarkdownIt from "markdown-it";
import { readFileSync } from "node:fs";
import { posix, resolve } from "node:path";
import { fileURLToPath } from "node:url";

export const guides = [
  { source: "SETUP-GUIDE.md", page: "setup.html", description: "Prepare a Razer Naga or Corsair Scimitar for Agentic Mouse and check the buttons on your Mac." },
  { source: "AGENT-SETUP.md", page: "agent-setup.html", description: "Help someone set up their own mouse, apps and shortcuts while keeping their existing settings." },
  { source: "REPRODUCE.md", page: "reproduce.html", description: "Copy a setup prompt for your coding agent and download the rules, bindings and example settings." },
  { source: "SETUP.md", page: "setup-reference.html", description: "Build Agentic Mouse, configure Karabiner and connect the apps you use." },
];

const downloads = {
  "Karabiner/generated/agentic-mouse-runtime.json": "setup-files/agentic-mouse-runtime.json",
  "Config/config.example.json": "setup-files/config.example.json",
  "Karabiner/bindings/bindings.json": "setup-files/bindings.json",
};

// Keep relative source links useful from Pages, pinned to the displayed revision. — GPT-6.1 Sol
export function setupLink(href, revision) {
  if (/^(?:[a-z][a-z\d+.-]*:|\/\/|#)/i.test(href)) return href;
  const [path, fragment] = href.split("#", 2);
  const target = posix.normalize(posix.join("docs", path));
  const guide = guides.find((item) => `docs/${item.source}` === target);
  const destination = guide?.page ?? downloads[target];
  if (destination) return destination + (fragment ? `#${fragment}` : "");
  return `https://github.com/EthanSK/agentic-mouse/${path.endsWith("/") ? "tree" : "blob"}/${revision}/${target}${fragment ? `#${fragment}` : ""}`;
}

// Native disclosure sections keep the complete instructions short to scan. — GPT-6.1 Sol
export function renderGuide(source, revision) {
  const md = new MarkdownIt({ html: false, linkify: false, typographer: false });
  const tokens = md.parse(source, {});
  const sections = [];
  const names = new Map();
  for (let index = 0; index < tokens.length; index += 1) {
    const token = tokens[index];
    if (token.type === "heading_open") {
      const text = tokens[index + 1].content;
      const slug = text.toLowerCase().replace(/[^\p{L}\p{N}\s-]/gu, "").trim().replace(/\s+/g, "-");
      const occurrence = names.get(slug) ?? 0;
      names.set(slug, occurrence + 1);
      const id = slug + (occurrence ? `-${occurrence}` : "");
      token.attrSet("id", id);
      if (token.tag === "h2") sections.push({ index, id, text });
    }
    for (const child of token.children ?? []) {
      if (child.type === "link_open") child.attrSet("href", setupLink(child.attrGet("href"), revision));
    }
  }
  const escape = md.utils.escapeHtml;
  const intro = md.renderer.render(tokens.slice(0, sections[0]?.index ?? tokens.length), md.options, {});
  const body = sections.map((section, index) => {
    const content = tokens.slice(section.index + 3, sections[index + 1]?.index ?? tokens.length);
    return `<details id="${escape(section.id)}"${index === 0 ? " open" : ""}><summary><h2>${escape(section.text)}</h2></summary><div class="guide-section">${md.renderer.render(content, md.options, {})}</div></details>`;
  }).join("\n");
  return {
    title: tokens.find((token) => token.type === "inline")?.content ?? "Agentic Mouse",
    body: intro + body,
    contents: sections.map((section) => `<a href="#${escape(section.id)}">${escape(section.text)}</a>`).join("\n"),
  };
}

// Render the canonical documents; the website never owns a second guide. — GPT-6.1 Sol
export function renderSetupPages(root, revision) {
  const template = readFileSync(resolve(root, "Site/setup-page.html"), "utf8");
  const documents = guides.map((guide) => ({ ...guide, ...renderGuide(readFileSync(resolve(root, "docs", guide.source), "utf8"), revision) }));
  const escape = new MarkdownIt().utils.escapeHtml;
  const pages = Object.fromEntries(documents.map((guide) => {
    const navigation = documents.map((item) => `<a href="./${item.page}"${item.page === guide.page ? ' aria-current="page"' : ""}>${escape(item.title)}</a>`).join("\n");
    const pageTitle = guide.title.includes("Agentic Mouse") ? guide.title : guide.title + " · Agentic Mouse";
    const html = template.replaceAll("__GUIDE_TITLE__", escape(pageTitle))
      .replace("__GUIDE_DESCRIPTION__", escape(guide.description))
      .replace("__GUIDE_NAV__", navigation).replace("__GUIDE_CONTENTS__", guide.contents)
      .replace("__GUIDE_BODY__", guide.body)
      .replaceAll("__GUIDE_SOURCE__", guide.source).replaceAll("__SOURCE_REVISION__", revision)
      .replaceAll("__SHORT_REVISION__", revision.slice(0, 7));
    return [guide.page, html];
  }));
  return { pages, downloads, homeAgentLink: `<a class="text-link" href="./reproduce.html">${escape(documents[2].title)} <span aria-hidden="true">→</span></a>` };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  process.stdout.write(JSON.stringify(renderSetupPages(resolve(process.argv[2]), process.argv[3])));
}
