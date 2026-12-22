// Leave source/setup links usable when GitHub is offline or rate-limited.
export function releaseDownload(release, manifest) {
  if (!release || release.draft !== false || release.prerelease !== false || !manifest ||
      release.target_commitish !== manifest.commit ||
      manifest.notarized !== true || manifest.stapled !== true ||
      !/^[0-9a-f]{64}$/.test(manifest.sha256 || '') ||
      !/^[0-9a-f]{40}$/.test(manifest.commit || '') ||
      !/^\d+\.\d+\.\d+$/.test(manifest.version || '') ||
      !Number.isSafeInteger(manifest.build) || manifest.build < 1 ||
      release.tag_name !== `v${manifest.version}-build.${manifest.build}`) return null;
  const name = `AgenticMouse-${manifest.version}-build.${manifest.build}-universal.zip`;
  if (manifest.archive !== name) return null;
  const url = `https://github.com/EthanSK/agentic-mouse/releases/download/${release.tag_name}/${name}`;
  return release.assets?.some(asset => asset.name === name && asset.browser_download_url === url &&
    asset.state === 'uploaded' && asset.digest === 'sha256:' + manifest.sha256) ? url : null;
}

// The Pages build reads the actual release.json asset. GitHub's generated release notes
// contain no manifest and asset downloads can block browser fetches. Found and fixed by GPT-6.3 Astra.
export async function updateReleaseDownload(fetcher = fetch, page = document) {
  const button = page.querySelector('[data-app-download]');
  if (!button) return;
  try {
    const response = await fetcher('./mac-release.json', { cache: 'no-store', signal: AbortSignal.timeout(5000) });
    if (!response.ok) return;
    const { release, manifest } = await response.json();
    const download = releaseDownload(release, manifest);
    if (!download) return;
    button.href = download;
    button.hidden = false;
    page.querySelector('.release-status').textContent = `Version ${manifest.version} (build ${manifest.build}) is signed by Ethan S-K and notarized by Apple.`;
  } catch { /* The GitHub releases and setup links work even without the download data. */ }
}
if (typeof document !== 'undefined') updateReleaseDownload();
