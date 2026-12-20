#!/usr/bin/env python3
"""Build the Pages artifact from Swift source; never install or contact the native app."""

import argparse
import hashlib
import html
import json
from pathlib import Path
import shutil
import subprocess
import re


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / ".build.noindex" / "site"


def build(revision=None):
    # Fleet/archive snapshots can bind their recorded source revision without a .git directory. — GPT-6.1 Sol
    revision = revision or subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    if not re.fullmatch(r"[0-9a-f]{40}", revision):
        raise ValueError("Site source revision must be a full Git commit SHA")
    # Match the native build's bounded parallelism on small hosted Mac runners.
    raw = subprocess.check_output(["swift", "run", "--jobs", "2", "--scratch-path", str(ROOT / ".build.noindex"), "agentic-mouse-site"], cwd=ROOT)
    data = json.loads(raw)
    data["revision"] = revision
    subprocess.run(["npm", "ci", "--ignore-scripts", "--prefix", str(ROOT / "Site")], cwd=ROOT, check=True)
    guides = json.loads(subprocess.check_output(["node", str(ROOT / "Site/render-setup.mjs"), str(ROOT), revision], cwd=ROOT))
    setup_sources = {Path(destination).name: ROOT / source for source, destination in guides["downloads"].items()}
    raw = (json.dumps(data, sort_keys=True, ensure_ascii=False, separators=(",", ":")) + "\n").encode()
    files = [item for item in (ROOT / "docs").rglob("*") if item.is_file() and not item.is_symlink() and item.suffix in {".html", ".css", ".js", ".mjs", ".svg", ".webp", ".png", ".jpg", ".ico", ".webmanifest", ".xml", ".txt", ".glb", ".wasm"}]
    digest = hashlib.sha256(raw)
    digest.update(json.dumps(guides, sort_keys=True).encode())
    for path in setup_sources.values():
        digest.update(path.read_bytes())
    for item in sorted(files):
        digest.update(str(item.relative_to(ROOT / "docs")).encode())
        digest.update(item.read_bytes())
    version = digest.hexdigest()[:16]
    if OUTPUT.is_symlink():
        raise RuntimeError("Refusing a symlinked site output directory")
    if OUTPUT.exists():
        shutil.rmtree(OUTPUT)  # Only this command's disposable artifact is replaced; Swift products and source files remain untouched.
    OUTPUT.mkdir(parents=True)
    for item in files:
        destination = OUTPUT / item.relative_to(ROOT / "docs")
        destination.parent.mkdir(parents=True, exist_ok=True)
        if item.suffix in {".html", ".js", ".mjs", ".css"}:
            destination.write_text(item.read_text().replace("__SITE_VERSION__", version).replace("__AGENT_SETUP_LINK__", guides["homeAgentLink"]))
        else:
            shutil.copyfile(item, destination)
    (OUTPUT / "simulator-data.json").write_bytes(raw)
    (OUTPUT / ".nojekyll").touch()
    (OUTPUT / "mouse-map.html").write_text(full_map(data, version))  # Both public views use this native export; do not restore a second hand-written map. (Codex task: 01a06ee5-4aa0-7a61-a029-704e5c44a8f2)
    for name, content in guides["pages"].items():
        (OUTPUT / name).write_text(content.replace("__SITE_VERSION__", version))
    setup_output = OUTPUT / "setup-files"
    setup_output.mkdir()
    manifest = {"revision": revision, "files": {}}
    for name, path in setup_sources.items():
        shutil.copyfile(path, setup_output / name)
        manifest["files"][name] = {"source": str(path.relative_to(ROOT)), "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}
    (setup_output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"Built {OUTPUT} · {len(data['apps'])} apps · source {revision[:7]} · assets {version}")


def full_map(data, version):
    """Generate a readable, no-JavaScript reference alongside the interactive walkthrough."""
    sections = []
    for hand, source in data["sources"].items():
        modes = []
        for name, mode in source["modes"].items():
            if name == "unsupported":
                continue
            rows = []
            for control in mode["controls"]:
                destination = source["modes"].get(control.get("next"), {}).get("title", "")
                wheel = control.get("wheel")
                detail = f"Opens {destination}" if destination else " · ".join(control["hud"].get("hint", []))
                if wheel:
                    detail = f"Wheel up: {wheel.get('up') or 'No action'}. Wheel down: {wheel.get('down') or 'No action'}."
                if control.get("reportedBroken"):
                    detail += " Reported physical issue."
                rows.append(f"<tr><th>{control['printed']}</th><td>{html.escape(control['title'])}</td><td>{html.escape(detail)}</td></tr>")
            modes.append(f"<details><summary>{html.escape(mode['title'])}</summary><table><thead><tr><th>Button</th><th>Action</th><th>Gesture</th></tr></thead><tbody>{''.join(rows)}</tbody></table></details>")
        sections.append(f"<section><h2>{hand.title()}</h2>{''.join(modes)}</section>")
    return ((ROOT / "docs" / "mouse-map.html").read_text()
            .replace("__SITE_VERSION__", version)
            .replace("__MAP_SECTIONS__", "".join(sections))
            .replace("__SOURCE_REVISION__", data["revision"])
            .replace("__SHORT_REVISION__", data["revision"][:7]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", help="Full commit SHA for a verified archive or Fleet snapshot; defaults to Git HEAD")
    build(parser.parse_args().revision)
