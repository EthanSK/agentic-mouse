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
PUBLIC_URL = "https://ethansk.github.io/agentic-mouse/"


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
    grid = subprocess.check_output(["node", "Site/render-grid.mjs"], input=raw, cwd=ROOT)
    files = [item for item in (ROOT / "docs").rglob("*") if item.is_file() and not item.is_symlink() and item.suffix in {".html", ".css", ".js", ".mjs", ".svg", ".webp", ".png", ".jpg", ".ico", ".webmanifest", ".xml", ".txt", ".glb", ".wasm"}]
    digest = hashlib.sha256(raw)
    digest.update(grid)
    digest.update(json.dumps(guides, sort_keys=True).encode())
    for path in setup_sources.values():
        digest.update(path.read_bytes())
    for item in sorted(files):
        digest.update(str(item.relative_to(ROOT / "docs")).encode())
        digest.update(item.read_bytes())
    # The publisher also supplies metadata and the directory of public pages. — GPT-6.3 Astra
    digest.update(Path(__file__).read_bytes())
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
            content = item.read_text()
            if item == ROOT / "docs/index.html":
                # Chats Selection follows the exported position shared by both mice. — GPT-6.3 Astra
                chat_cell, = {control["cell"] for source in data["sources"].values()
                              for control in source["modes"]["codex"]["controls"]
                              if (control.get("wheel") or {}).get("id") == "codexChatHistory"}
                content = content.replace("__STARTING_GRID__", grid.decode()).replace("__CODEX_CHAT_CELL__", str(chat_cell))
            destination.write_text(content.replace("__SITE_VERSION__", version).replace("__AGENT_SETUP_LINK__", guides["homeAgentLink"]))
        else:
            shutil.copyfile(item, destination)
    (OUTPUT / "simulator-data.json").write_bytes(raw)
    (OUTPUT / ".nojekyll").touch()
    (OUTPUT / "mouse-map.html").write_text(full_map(data, version))  # Both public views use this native export; do not restore a second hand-written map. (Codex task: 01a06ee5-4aa0-7a61-a029-704e5c44a8f2)
    for name, content in guides["pages"].items():
        (OUTPUT / name).write_text(content.replace("__SITE_VERSION__", version))
    publish_page_links(["index.html", "mouse-map.html", *guides["pages"]], version)
    # The offline build links to Releases. Pages adds a checked copy of the published download metadata. — GPT-6.3 Astra
    (OUTPUT / "mac-release.json").write_text("{}\n")
    setup_output = OUTPUT / "setup-files"
    setup_output.mkdir()
    manifest = {"revision": revision, "files": {}}
    for name, path in setup_sources.items():
        shutil.copyfile(path, setup_output / name)
        manifest["files"][name] = {"source": str(path.relative_to(ROOT)), "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}
    (setup_output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"Built {OUTPUT} · {len(data['apps'])} apps · source {revision[:7]} · assets {version}")


def publish_page_links(pages: list[str], version: str) -> None:
    """Use each page's title and summary for both link previews, including setup guides. — GPT-6.3 Astra"""
    urls = []
    image = f"{PUBLIC_URL}assets/social-card.png?v={version}"
    image_alt = "Agentic Mouse with the left-handed Razer Naga and Corsair Scimitar"
    for page in pages:
        url = PUBLIC_URL if page == "index.html" else PUBLIC_URL + page
        urls.append(url)
        target = OUTPUT / page
        content = target.read_text()
        title = re.search(r"<title>([^<]+)</title>", content)
        summary = re.search(r'<meta\s+name="description"\s+content="([^"]+)"', content)
        if not title or not summary or content.count("__SHARE_TAGS__") != 1:
            raise ValueError(f"Missing or ambiguous preview data on {page}")
        if page == "index.html":
            # Home-screen installs should describe the same app as the link preview. — GPT-6.3 Astra
            manifest_path = OUTPUT / "site.webmanifest"
            manifest = json.loads(manifest_path.read_text())
            manifest["description"] = html.unescape(summary[1])
            theme = re.search(r'<meta name="theme-color" content="([^"]+)"', content)
            if not theme:
                raise ValueError("Missing homepage theme colour")
            manifest["theme_color"] = manifest["background_color"] = theme[1]
            manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
        tags = [f'<link rel="canonical" href="{url}" />',
                f'<meta property="og:url" content="{url}" />',
                '<meta property="og:type" content="website" />',
                '<meta property="og:image:type" content="image/png" />',
                '<meta property="og:image:width" content="1200" />',
                '<meta property="og:image:height" content="630" />',
                '<meta name="twitter:card" content="summary_large_image" />']
        for key, value in (("title", title[1]), ("description", summary[1]),
                           ("image", image), ("image:alt", image_alt)):
            escaped = html.escape(html.unescape(value), quote=True)
            tags.append(f'<meta property="og:{key}" content="{escaped}" />')
            tags.append(f'<meta name="twitter:{key}" content="{escaped}" />')
        target.write_text(content.replace("__SHARE_TAGS__", "\n    ".join(tags)))
    entries = "".join(f"  <url><loc>{url}</loc></url>\n" for url in urls)
    (OUTPUT / "sitemap.xml").write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + entries + '</urlset>\n'
    )


def full_map(data, version):
    """Generate a readable, no-JavaScript reference alongside the interactive walkthrough."""
    sections = []
    for hand, source in data["sources"].items():
        modes = []
        # Show the controls you start with before the app-specific modes. — GPT-6.3 Astra
        for name, mode in sorted(source["modes"].items(), key=lambda item: item[0] != "default"):
            if name == "unsupported":
                continue
            rows = []
            for control in mode["controls"]:
                destination = source["modes"].get(control.get("next"), {}).get("title", "")
                wheel = control.get("wheel")
                detail = f"Opens {destination}" if destination else " · ".join(control["hud"].get("hint", []))
                if wheel:
                    turns = [f"roll {direction} for {wheel[direction]}" for direction in ("up", "down") if wheel.get(direction)]
                    detail = "Hold and " + " or ".join(turns) if turns else "Wheel action unavailable in this demo"
                    if wheel.get("clickTitle"):
                        detail = f"Tap for {wheel['clickTitle']}. {detail}"
                    if wheel.get("oncePerHold"):
                        detail += ". Release before repeating."
                # Keep gestures legible even when the compact native card has no secondary hint. — GPT-6.3 Astra
                elif control.get("keypad", {}).get("holdCaption"):
                    detail = "Tap or " + control["keypad"]["holdCaption"]
                elif control.get("doublePress"):
                    action = re.sub(r"([a-z])([A-Z])", r"\1 \2", control["doublePress"]).lower()
                    action = re.sub(r" and (previous|next)$", r" and open the \1 change", action)
                    detail = "Press twice to " + action
                elif control.get("unavailable"):
                    detail = "Unavailable"
                elif not detail:
                    detail = "Unassigned" if control["title"].lower() == "spare" else "Press"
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
