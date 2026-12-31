'use strict';

// The extension API's visibleRanges describes vertical scrolling only.
// Ethan wants horizontal movement to scroll first, even at either end.
// Receiver retains the ordinary wheel and proves the original focused
// editor. Decline ambiguous text, columns and large or stale requests.
const query = /^id=([0-9A-F]{8}-[0-9A-F]{4}-4[0-9A-F]{3}-[89AB][0-9A-F]{3}-[0-9A-F]{12})&sentAt=([1-9]\d{12})&viewportWidth=([1-9]\d{0,4})&lineHeight=([1-9]\d{0,2})$/;
const maxAge = 250;

function parseDrag(uri) {
  if (uri.fragment || typeof uri.query !== 'string' || uri.query.length > 120) return;
  const match = query.exec(uri.query);
  if (!match || match[0] !== uri.query) return;
  const [, id, sentAt, width, height] = match;
  if (+width > 65535 || +height < 6 || +height > 160) return;
  return { id, sentAt: +sentAt, width: +width, height: +height };
}

function soleTextEditor(vscode) {
  const { window } = vscode;
  const editor = window.activeTextEditor;
  const groups = window.tabGroups;
  const group = groups.activeTabGroup;
  const tab = group?.activeTab;
  if (!window.state.focused || !editor || window.visibleTextEditors.length !== 1 ||
      window.visibleTextEditors[0] !== editor || groups.all.length !== 1 || groups.all[0] !== group ||
      !editor.viewColumn || editor.viewColumn !== group.viewColumn ||
      !(tab?.input instanceof vscode.TabInputText) || editor.document.isClosed ||
      !['file', 'untitled'].includes(editor.document.uri.scheme) ||
      editor.document.uri.toString() !== tab.input.uri.toString() ||
      editor.selections.length !== 1 || !editor.selection.isEmpty) return;
  return editor;
}

// A deliberately conservative estimate for short monospaced documents.
// No file name, text or range ever leaves this extension host. Don't infer
// fit from wrapping, the end of a scrollbar, or the currently visible rows.
function shortLines(vscode, editor, drag) {
  const { document } = editor;
  const config = vscode.workspace.getConfiguration('editor', document);
  const family = config.get('fontFamily', '').split(',')[0].trim().replace(/^['"]|['"]$/g, '');
  const spacing = config.get('letterSpacing', 0);
  const beyond = config.get('scrollBeyondLastColumn', 4);
  const scrollBar = config.get('scrollbar.verticalScrollbarSize', 14);
  const font = config.get('fontSize', 12);
  const zoom = vscode.workspace.getConfiguration('window').get('zoomLevel', 0);
  const lineHeight = config.get('lineHeight', 0);
  const ligatures = config.get('fontLigatures', false);
  const tab = editor.options.tabSize;
  if (!/^(Menlo|Monaco|Courier New|Andale Mono)$/i.test(family) ||
      !Number.isInteger(tab) || tab < 1 || tab > 32 ||
      !Number.isFinite(spacing) || spacing !== 0 ||
      !Number.isSafeInteger(beyond) || beyond < 0 ||
      !Number.isSafeInteger(scrollBar) || scrollBar < 0 ||
      !Number.isFinite(font) || font < 6 || font > 100 ||
      !Number.isFinite(zoom) || Math.abs(zoom) > 8 || ligatures !== false ||
      !Number.isFinite(lineHeight) || lineHeight < 0 || lineHeight > 512 ||
      document.lineCount < 1 || document.lineCount > 2048) return false;
  // CoreText printable ASCII advances for these Mac faces were at most
  // 0.6021 em. Round up, including fractional browser pixels. VS Code first
  // rounds the configured line height (default 1.5 em), then truncates after
  // editor zoom. With editor zoom >= 0.5, two pre-zoom pixels bound that loss.
  // The AX row height already includes both editor zoom and window zoom.
  const row = Math.max(8, Math.round(lineHeight === 0 ? 1.5 * font :
    lineHeight < 8 ? lineHeight * font : lineHeight));
  const windowScale = Math.pow(1.2, zoom);
  const em = font * Math.max(windowScale, (drag.height + 1) / (row - 2));
  const column = Math.ceil(0.61 * em * 16) / 16;
  const chrome = (scrollBar + 2) * Math.max(windowScale, (drag.height + 1) / (row * 0.5 - 1));
  const columns = Math.floor((drag.width - chrome) / column) - beyond - 4;
  if (!Number.isSafeInteger(columns) || columns < 1) return false;
  for (let i = 0; i < document.lineCount; i++) {
    const { text } = document.lineAt(i);
    if (text.length > columns || /[^\t -~]/.test(text)) return false;
    let used = 0;
    for (let j = 0; j < text.length; j++) {
      used += text[j] === '\t' ? tab - used % tab : 1;
      if (used > columns) return false;
    }
  }
  return true;
}

function createDragGate(now = Date.now) {
  const seen = new Map();
  let changedAt = 0;
  function changed() { changedAt = now(); }
  function accept(vscode, uri) {
    const drag = parseDrag(uri);
    const at = now();
    if (!drag || at < drag.sentAt || at - drag.sentAt > maxAge || drag.sentAt <= changedAt) return false;
    for (const [id, sent] of seen) if (at - sent > maxAge) seen.delete(id);
    if (seen.has(drag.id) || seen.size >= 64) return false;
    seen.set(drag.id, drag.sentAt);
    const editor = soleTextEditor(vscode);
    if (!editor) return false;
    const revision = editor.document.version;
    if (!shortLines(vscode, editor, drag)) return false;
    const end = now();
    return end >= at && end - drag.sentAt <= maxAge && drag.sentAt > changedAt &&
      soleTextEditor(vscode) === editor && editor.document.version === revision;
  }
  return { accept, changed };
}

module.exports = { createDragGate };
