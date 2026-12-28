// Exercise the actual Pages output, including all setup documents. Run with make test-site. — GPT-6.3 Astra
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';
import { guides } from '../../Site/render-setup.mjs';
import { MouseSimulator } from '../../docs/simulator.mjs';
import { hudPresentation } from '../../docs/native-hud.mjs';

const site = new URL('../../.build.noindex/site/', import.meta.url);
const read = path => readFileSync(new URL(path, site), 'utf8');
const home = 'https://ethansk.github.io/agentic-mouse/';
const pages = ['index.html', 'mouse-map.html', ...guides.map(guide => guide.page)];

test('the initial HTML already shows the same twelve shortcuts as the interactive mouse', () => {
  const page = read('index.html');
  const grid = page.split('id="mouse-hud"')[1].split('class="am-readout"')[0];
  const { cards } = hudPresentation(new MouseSimulator(JSON.parse(read('simulator-data.json'))));
  assert.equal(cards.length, 12);
  for (const kind of ['title', 'label']) {
    const labels = [...grid.matchAll(new RegExp('class="native-hud-' + kind + '">([^<]*)<', 'g'))].map(m => m[1]);
    assert.deepEqual(labels, cards.map(card => card[kind].replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;')));
  }
  assert.doesNotMatch(page, /data-legend-hidden|data-show-legend|__STARTING_GRID__/);
});

test('each public page has one matching share preview and appears in the sitemap', () => {
  const sitemap = read('sitemap.xml');
  const version = read('index.html').match(/simulator-data\.json\?v=([a-f0-9]{16})/)[1];
  for (const path of pages) {
    const page = read(path);
    const url = path === 'index.html' ? home : home + path;
    const tags = [...page.matchAll(/<meta (?:property|name)="([^"]+)" content="([^"]+)"\s*\/>/g)];
    const value = key => {
      const results = tags.filter(tag => tag[1] === key);
      assert.equal(results.length, 1, path + ' ' + key);
      return results[0][2];
    };
    assert.ok(sitemap.includes('<loc>' + url + '</loc>'), path);
    assert.ok(page.includes('<link rel="canonical" href="' + url + '"'), path);
    assert.equal(value('og:url'), url);
    assert.equal(value('og:type'), 'website');
    assert.equal(value('twitter:card'), 'summary_large_image');
    assert.equal(value('og:image'), home + 'assets/social-card.png?v=' + version);
    // Markdown and Python encode apostrophes differently in double-quoted attributes. — GPT-6.3 Astra
    assert.equal(value('og:title').replaceAll('&#x27;', "'"), page.match(/<title>([^<]+)<\/title>/)[1]);
    assert.equal(value('og:description'), value('description'));
    for (const key of ['title', 'description', 'image', 'image:alt']) {
      assert.equal(value('twitter:' + key), value('og:' + key));
    }
    assert.doesNotMatch(page, /__(?:SHARE_TAGS|SITE_VERSION|AGENT_SETUP_LINK)__/);
  }
});

test('published routes and local assets resolve beneath the Pages project path', () => {
  for (const path of pages) {
    const page = read(path);
    for (const [, href] of page.matchAll(/(?:href|src)="([^"]+)"/g)) {
      const url = new URL(href, home + path);
      if (!url.href.startsWith(home)) continue;
      const file = url.pathname.slice(new URL(home).pathname.length) || 'index.html';
      assert.ok(existsSync(new URL(file, site)), path + ' links to missing ' + file);
      if (url.hash && file.endsWith('.html')) {
        const id = decodeURIComponent(url.hash.slice(1));
        assert.ok(read(file).includes('id="' + id + '"'), path + ' links to missing ' + href);
      }
    }
  }
});

test('the mouse has one hand selector, a speech demo and a separate Agent Flow link', () => {
  const page = read('index.html');
  const stage = page.match(/<figure\b[^>]*data-stage[^>]*>([\s\S]+?)<\/figure>/)[1];
  assert.equal(page.match(/class="am-hands"/g).length, 1);
  assert.match(stage, /class="am-hands"[^>]*aria-label="Mouse hand"/);
  assert.deepEqual([...stage.matchAll(/<button\b[^>]*data-hand="(\w+)"/g)].map(m => m[1]), ['razer', 'corsair']);
  assert.equal(page.match(/\bdata-speech\b/g).length, 1);
  assert.match(stage, /<button\b[^>]*data-speech aria-pressed="false">Speak to Agent Flow<\/button>/);
  const link = stage.match(/<a class="am-flow-link"([^>]*)>([\s\S]*?)<\/a>/);
  assert.ok(link);
  assert.match(link[1], /href="https:\/\/ethansk\.github\.io\/AgentFlow\/"/);
  assert.match(link[1], /target="_blank" rel="noopener"/);
  assert.match(link[2], /<img src="https:\/\/ethansk\.github\.io\/AgentFlow\/assets\/agentflow-icon\.png"[^>]*alt=""/);
  assert.equal(link[2].replace(/<[^>]*>/g, '').trim(), 'Open Agent Flow in a new tab');
  assert.doesNotMatch(link[2], /<button/);
});

test('the footer links to both the terms and their scope', () => {
  const footer = read('index.html').split('<footer')[1].split('</footer>')[0];
  for (const file of ['LICENSE', 'LICENSING.md']) {
    assert.ok(footer.includes('href="https://github.com/EthanSK/agentic-mouse/blob/main/' + file + '"'));
  }
  for (const path of pages) assert.doesNotMatch(read(path), /written with AI\b/i);
});

test('each example still teaches the action assigned to that button on both mice', () => {
  // If Swift moves a control, update the story and its gesture together before publishing. — GPT-6.3 Astra
  const { sources } = JSON.parse(read('simulator-data.json'));
  const page = read('index.html');
  for (const source of Object.values(sources)) {
    const { defaults, modes } = source;
    for (const [section, mode, expected] of [
      ['talk', defaults.codex, ['top', 'screenshotPaste', 'Enter']],
      ['chats', modes.codex, ['codexChatHistory', 'codexReasoningEffort', 'Pin/Unpin', 'Voice mode']],
      ['watch-and-talk', defaults.codex, ['youtubeScrub', 'top']],
      ['windows', modes.utility, ['magnetWindow', 'spaces', 'systemOverview', 'zoom']],
      ['engineers', defaults.vsCode, ['Next · Eyes', 'Previous · Eyes']],
    ]) {
      const scene = page.split('id="' + section + '"')[1].split('</section>')[0];
      const gesture = [...scene.matchAll(/data-move="(\w+)"/g)].map(([, key]) => {
        if (key === 'top') return key;
        const control = mode.controls.find(entry => entry.cell === Number(key));
        return control.wheel?.id ?? control.title;
      });
      assert.deepEqual(gesture, expected, source.name + ' ' + section);
    }
  }
});

test('saved website, reference links and browser modules follow the published homepage', () => {
  const page = read('index.html');
  const manifest = JSON.parse(read('site.webmanifest'));
  const theme = page.match(/name="theme-color" content="([^"]+)"/)[1];
  assert.equal(manifest.theme_color, theme);
  assert.equal(manifest.background_color, theme);
  assert.equal(manifest.description, page.match(/name="description" content="([^"]+)"/)[1]);
  const readme = readFileSync(new URL('../../README.md', import.meta.url), 'utf8');
  for (const [, id] of readme.matchAll(/ethansk\.github\.io\/agentic-mouse\/#([a-z-]+)/g)) {
    assert.ok(page.includes('id="' + id + '"'), 'Missing section ' + id);
  }
  const version = page.match(/simulator-data\.json\?v=([a-f0-9]+)/)[1];
  for (const name of ['showcase.js', 'mouse-stage.mjs', 'workflows.mjs', 'thumb-input.mjs', 'map.mjs']) {
    const code = read(name);
    assert.doesNotMatch(code, /__SITE_VERSION__/);
    for (const [, path, tag] of code.matchAll(/"\.\/([\w-]+\.mjs)([^"]*)"/g)) {
      assert.ok(existsSync(new URL(path, site)), name + ' uses ' + path);
      assert.equal(tag, '?v=' + version);
    }
  }
});

test('the searchable map explains each gesture even with scripts turned off', () => {
  const reference = read('mouse-map.html');
  assert.equal(/<td><\/td>|Hold and <|__MAP_SECTIONS__/.test(reference), false);
  assert.match(reference, /Tap or hold 3/);
  assert.match(reference, /Press twice to stage and open the next change/);
  assert.match(reference, /Tap for Screenshot\. Hold and roll down for Paste screenshot/);
  assert.match(reference, /Tap for Space\. Hold and roll up for Paste or roll down for Copy/);
});

test('the homepage offers equal choices and the native map supplies both tap and wheel actions', () => {
  const html = read('index.html');
  assert.match(html, /The setup for the\s*<span>AGENTIC FUTURE\./);
  assert.ok(html.indexOf('id="hud"') < html.indexOf('data-example='));
  for (const id of ['talk', 'chats', 'windows', 'engineers', 'watch-and-talk']) {
    assert.ok(html.includes('data-example="' + id + '"'));
    assert.match(html, new RegExp('<section[^>]+id="' + id + '"[^>]* hidden'));
  }
  for (const source of Object.values(JSON.parse(read('simulator-data.json')).sources)) {
    for (const mode of Object.values(source.defaults)) {
      for (const [id, click] of [['clipboard', 'Space'], ['screenshotPaste', 'Screenshot']])
        assert.equal(mode.controls.find(c => c.wheel?.id === id)?.wheel.clickTitle, click);
    }
  }
});
