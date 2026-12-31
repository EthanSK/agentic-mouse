'use strict';
const assert = require('node:assert/strict');
const test = require('node:test');
const { randomUUID } = require('node:crypto');
const { handleUri, EXTENSION_ID } = require('../bridge');
const { createDragGate } = require('../wand-history');

function fixture() {
  const f = { now: 1798741664031, config: { fontFamily: 'Menlo, Monaco' }, lines: ['a', 'b'], sent: [] };
  const document = { version: 1, uri: {scheme: 'file', toString: () => 'file:///synthetic'},
    lineAt: i => ({ text: f.lines[i] }), get lineCount() { return f.lines.length; } };
  const editor = f.editor = { document, options: { tabSize: 4 }, selections: [1], selection: {isEmpty: true}, viewColumn: 1 };
  class TabInputText { constructor() { this.uri = document.uri; } }
  const group = { activeTab: { input: new TabInputText() }, viewColumn: 1 };
  const window = f.window = { state: {focused: true}, activeTextEditor: editor, visibleTextEditors: [editor],
    tabGroups: {activeTabGroup: group, all:[group]} };
  const vscode = { window, TabInputText, commands: { executeCommand: async x => f.sent.push(x) },
    workspace: {getConfiguration: () => ({ get: (key, fallback) => f.config[key] ?? fallback })} };
  const dragGate = f.gate = createDragGate(() => f.now);
  f.uri = (path = '/wand/cursor-history/back', sentAt = f.now) => ({
    path, scheme: 'vscode', authority: EXTENSION_ID, fragment: '',
    query: 'id=' + randomUUID().toUpperCase() + '&sentAt=' + sentAt + '&viewportWidth=969&lineHeight=27' });
  f.send = (uri = f.uri()) => handleUri(vscode, {appendLine() {}}, uri, {dragGate});
  return f;
}

test('one qualified history request per ID, both directions, no replay', async () => {
  const f = fixture(), back = f.uri();
  assert(await f.send(back));
  assert.equal(await f.send(back), false);
  assert(await f.send(f.uri('/wand/cursor-history/forward', f.now - 250)));
  assert.deepEqual(f.sent, ['workbench.action.navigateBack','workbench.action.navigateForward']);
});

test('a refusal, focus change, changed document, late or ambiguous request cannot turn into an action', async () => {
  for (const mutate of [
    f => {f.window.state.focused = false;}, f => {f.editor.selection.isEmpty = false;},
    f => {f.editor.selections = [1,2];}, f => {f.window.visibleTextEditors.push({});},
    f => {f.window.tabGroups.all.push({});}, f => {f.window.tabGroups.activeTabGroup.activeTab.input = {};},
    f => {f.editor.document.isClosed = true;}, f => {f.editor.document.uri.scheme = 'git';},
    f => {f.editor.document.lineAt = () => { f.now += 251; return { text: 'a' }; };},
    f => {f.editor.document.lineAt = () => { f.editor.document.version++; return {text:'a'}; };},
    f => {f.config['scrollBeyondLastColumn'] = 80;}, f => {f.config['fontSize'] = 100;f.lines = ['long enough'];},
    f => {f.config.letterSpacing = 4;}, f => {f.config.fontFamily = 'Unknown';},
    f => {f.lines.push('x'.repeat(200));f.config.wordWrap = 'on';}, f => {f.lines = ['\t'.repeat(24)];},
    f => {f.lines.push('⚡');}, f => {f.lines = Array(2049).fill('a');},
    f => {f.gate.changed();}, f => {f.now += 251;}, f => {f.now -= 1;}
  ]) {
    const f = fixture(), request = f.uri();
    mutate(f);
    assert.equal(await f.send(request), false, String(mutate));
    assert.deepEqual(f.sent, []);
  }
  const f = fixture(), denied = f.uri();
  f.window.state.focused = false;
  assert.equal(await f.send(denied), false);
  f.window.state.focused = true;
  assert.equal(await f.send(denied), false);
});

test('refuse extra fields, control paths, malformed or missing evidence', async () => {
  const f = fixture();
  for (const suffix of ['&pid=1','&id=1','&lineHeight=4','\n']) {
    const u = f.uri();
    u.query += suffix;
    assert.equal(await f.send(u), false);
  }
  for (const path of ['/wand/terminal/toggle','/wand/cursor-history/next','/wand/codex/add-to-chat']) {
    assert.equal(await f.send(f.uri(path)), false);
  }
  assert.equal(await f.send({...f.uri(), query: ''}), false);
  assert.equal(await f.send({...f.uri(), fragment: 'extra'}), false);
  assert.deepEqual(f.sent, []);
});

test('preserve the installed companion’s background Codex Add to Chat and existing foreground-only history', async () => {
  const f = fixture();
  f.window.state.focused = false;
  assert(await f.send(f.uri('/codex/add-to-chat')));
  assert.equal(await f.send(f.uri('/cursor-history/back')), false);
  assert.deepEqual(f.sent,['chatgpt.addToThread']);
});

test('measured Mac fonts use the actual AX row size, preserve wide and zoomed lines', async () => {
  for (const fontFamily of ['Menlo, Monaco', 'Monaco', "'Courier New'", 'Andale Mono']) {
    const f = fixture();
    Object.assign(f.config,{fontFamily,fontSize:18,lineHeight:0,zoomLevel:0});
    f.lines = ['x'.repeat(64)];
    assert.equal(await f.send(), true, fontFamily);
    f.lines = ['x'.repeat(82)];
    assert.equal(await f.send(), false);
    f.config.wordWrap = 'on'; // The user could still have switched wrapping off for this file.
    assert.equal(await f.send(), false);
    f.lines = ['x'.repeat(60)];
    f.config.zoomLevel = 3;
    assert.equal(await f.send(), false);
    f.config.zoomLevel = 0;
    f.config.lineHeight = 1;
    assert.equal(await f.send(), false);
  }
});
