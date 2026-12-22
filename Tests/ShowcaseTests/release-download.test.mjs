import test from 'node:test';
import assert from 'node:assert/strict';
import { releaseDownload, updateReleaseDownload } from '../../docs/release-download.mjs';
const manifest = { version: '1.2.3', build: 8, notarized: true, stapled: true, sha256: 'a'.repeat(64), commit: 'b'.repeat(40), archive: 'AgenticMouse-1.2.3-build.8-universal.zip' };
const url = 'https://github.com/EthanSK/agentic-mouse/releases/download/v1.2.3-build.8/AgenticMouse-1.2.3-build.8-universal.zip';
const release = { tag_name: 'v1.2.3-build.8', draft: false, prerelease: false, target_commitish: manifest.commit,
  assets: [{ name: manifest.archive, browser_download_url: url, state: 'uploaded', digest: 'sha256:' + manifest.sha256 }] };
test('only a published notarized version with its exact asset offers a download', () => {
  assert.equal(releaseDownload(release, manifest), url);
  for (const key of ['draft', 'prerelease']) assert.equal(releaseDownload({ ...release, [key]: true }, manifest), null);
  for (const key of ['notarized', 'stapled']) assert.equal(releaseDownload(release, { ...manifest, [key]: false }), null);
  assert.equal(releaseDownload({ ...release, assets: [] }, manifest), null);
  assert.equal(releaseDownload({ ...release, tag_name: 'v1.2.4-build.8' }, manifest), null);
  assert.equal(releaseDownload({ ...release, assets: [{ ...release.assets[0], browser_download_url: 'https://example.com/app.zip' }] }, manifest), null);
  assert.equal(releaseDownload(release, { ...manifest, archive: '../app.zip' }), null);
});

test('a changed commit, mismatched checksum or partial upload cannot produce a link', () => {
  assert.equal(releaseDownload({ ...release, target_commitish: 'd'.repeat(40) }, manifest), null);
  assert.equal(releaseDownload(release, { ...manifest, sha256: 'c'.repeat(64) }), null);
  assert.equal(releaseDownload({ ...release, assets: [{ ...release.assets[0], state: 'open' }] }, manifest), null);
});

test('Pages can offer the Mac download with no release notes, and retain setup links on failure', async () => {
  const button = { hidden: true }, status = { textContent: 'See releases' };
  const page = { querySelector(selector) { return selector === '[data-app-download]' ? button : status; } };
  const response = data => async () => ({ ok: true, json: async () => data });
  for (const fetcher of [response({}), response({ release }), async () => ({ ok: false }), async () => { throw Error('offline'); }]) {
    await updateReleaseDownload(fetcher, page);
    assert.deepEqual(button, { hidden: true });
    assert.equal(status.textContent, 'See releases');
  }
  await updateReleaseDownload(response({ release, manifest }), page);
  assert.deepEqual(button, { hidden: false, href: url });
  assert.match(status.textContent, /1\.2\.3 \(build 8\)/);
});
