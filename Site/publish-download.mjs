// Only the Pages build downloads this public asset. Never execute or unpack a release. — GPT-6.3 Astra
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { writeFileSync } from 'node:fs';
import { releaseDownload } from '../docs/release-download.mjs';

const repo = 'EthanSK/agentic-mouse';
const output = new URL('../.build.noindex/site/mac-release.json', import.meta.url);

function latest() {
  const gh = (...args) => execFileSync('gh', args, { timeout: 20000, maxBuffer: 1024 * 1024 });
  const { tag_name, target_commitish, draft, prerelease, assets } =
    JSON.parse(gh('api', 'repos/' + repo + '/releases/latest'));
  if (!/^v\d+\.\d+\.\d+-build\.\d+$/.test(tag_name) || draft || prerelease) throw Error('Expected a published release');
  const file = assets.find(asset => asset.name === 'release.json' && asset.state === 'uploaded');
  if (!file || file.size > 8192) throw Error('Missing or oversized manifest');
  const bytes = gh('release', 'download', tag_name, '--repo', repo, '--pattern', 'release.json', '--output', '-');
  if ('sha256:' + createHash('sha256').update(bytes).digest('hex') !== file.digest) throw Error('Manifest digest mismatch');
  const manifest = JSON.parse(bytes);
  const release = { tag_name, target_commitish, draft, prerelease, assets: assets
    .filter(asset => asset.name === manifest.archive)
    .map(({ name, browser_download_url, state, digest }) => ({ name, browser_download_url, state, digest })) };
  if (!releaseDownload(release, manifest)) throw Error('The archive did not match the published manifest');
  return { release, manifest };
}

let record = {};
try {
  record = latest();
  console.log('Verified Mac download', record.release.tag_name);
} catch (error) {
  console.warn('::warning::Showing the GitHub releases link instead of a direct download.', error.message);
}
writeFileSync(output, JSON.stringify(record) + '\n');
