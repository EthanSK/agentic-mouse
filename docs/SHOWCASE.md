# The Agentic Mouse showcase

Build with `make test-site`, then serve `.build.noindex/site`. GitHub Actions runs the same build and tests on every push to `main`, then publishes the artifact to GitHub Pages. Pull requests only build and test. The Pages publishing source must be **GitHub Actions**.

The offline build links to GitHub Releases. Pages runs `node Site/publish-download.mjs` to check the signed app’s published `release.json`, source commit and ZIP digest. It publishes the result in `mac-release.json`. The site builds again after a successful app release, so the download works even when the first site build finishes before notarization.

## Source of truth

`Sources/ShowcaseExporter` links `ScimitarKit` and exercises the real `ModePickerCoordinator` with inert leases, manual clocks, and recording HUDs. It exports the reachable mode graph, labels, colours, repair markers, physical crosswalk, wheel descriptions, app list, and keypad groups. No native configuration, installed app icons, hardware connection, or private preferences are read.

`docs/simulator.mjs` consumes that generated graph. Both hands keep their own mode and Default-legend state. Automatic app mode follows the app selector; manual selection stays fixed, including through Chrome’s website submenu. Keypad text and action feedback are disposable browser examples. Third-party apps, OS actions, external bridge execution, and the native input security system are not emulated. The homepage loads separately authored Naga Left-Handed Edition and Scimitar Elite Wireless SE meshes. Each physical key carries only its printed number; the browser resolves its action through the native crosswalk. The hardware geometry is a photo-based reconstruction, not manufacturer CAD or an automatic scan.

`Scripts/build-site.py` writes `.build.noindex/site`, including generated `simulator-data.json` and a no-JavaScript full map. It applies a content-derived cache version to the homepage, CSS and browser modules. The published data identifies the exact source commit; uncommitted native work is not silently bundled into a deployment. The historical `docs/script.js` table is no longer consumed by the homepage or the generated full map. Do not use it as the showcase’s source of truth.

The interactive mouse lives in `mouse-stage.mjs`. Its Three.js camera world matrix must be current **before** projecting the speech switch and button positions. Keep ordinary vertical scrolling available. The shared motion helper pauses off screen and yields to visitor input. The stage adapts pixel density to measured frame times and respects reduced motion. The two-mouse viewer on Ethan’s setup still uses `hero-mice.mjs`.

The homepage starts with no button selected. Pressing a key updates the number, the mode and the result together. `SiteWheel.clickTitle` comes from the native `hudClickTitle`, so a tap can show Space while holding the same button and turning the wheel shows Copy or Paste. A mode change keeps the key number and explains what pressing it again would do.

The examples start closed and open individually from the chooser or their direct links. Each example in `workflows.mjs` uses an independent simulator. The displayed numbers come from the hand’s exported crosswalk, including after a hand change. The scenes illustrate dictation, Codex, background playback, window control and Better Git with local examples. They neither request microphone access nor send input to other apps. `thumb-input.mjs` handles pointer, keyboard, cancellation and wheel gestures. Only an active hold takes the wheel. The number row works in the visible example and can be switched off.

`Scripts/build-site.py` derives the sitemap, page previews and web app metadata from the rendered pages. Edit the original page title or description, then rebuild. The complete map works without JavaScript. Its optional search filters the generated rows.

## Native HUD preview

The homepage and full interactive legend share `docs/native-hud.mjs`. A physical mouse key, HUD card or keyboard activation updates both views through the same simulator.
The browser renders the native 4 × 3 hierarchy: action titles above printed source
labels, navigation colours, quieter opaque action fills, selection borders, repair
crosses, the mode footer, and Keypad cycles with the pending character highlighted.
The main HUD sits beside the mouse on desktop and below it on phones. The native application
and the visitor's Mac are never controlled.

`ShowcaseExporter` derives card colours from `ModeHUDCardColors`, borders from
`ModeHUDCardBorderTreatment`, padding from `ModeHUDLayoutMetrics`, and the version
from the committed `Resources/Info.plist`. Mode definitions, not browser tables,
choose which cards receive app icons. `assets/apps/*.png` contains 128 × 128 exports
of the corresponding installed application's public icon artwork; the normal build
uses these committed assets and does not inspect installed applications. The icons
and trademarks remain their owners' property. Add the matching icon if a new named
app is introduced; the website test checks every referenced icon.

The CSS matches `ModeHUDView` and `HUDView` spacing and type hierarchy. Browser blur
approximates macOS glass; it does not reproduce AppKit's system compositor. Changes
to SwiftUI's layout still need a matching CSS change and visual comparison. Native
mapping, colour-role and mode changes rebuild automatically on a push. Action
feedback clears after the native panel's four-second interval. On the homepage,
both grids stay available as controls. The legend button explains its Mac action
without hiding either grid. Exit on that same button still returns to the default
shortcuts. Other simulator consumers keep the per-hand legend visibility state.
The build also puts the opening grid in the HTML from the same native export so
it remains readable if the interactive map is slow or unavailable.

## Dependencies

Browser dependencies are pinned and served from `lib/`, without runtime CDN imports:

- [Three.js 0.185.1](https://www.npmjs.com/package/three/v/0.185.1): module/core builds,
  `GLTFLoader`, `DRACOLoader`, and their geometry utilities. MIT; see `lib/THREE-LICENSE.txt`.
- Draco WebAssembly decoder, pinned from the Three.js 0.185.1 distribution.
  Apache 2.0; see `lib/draco/DRACO-LICENSE.txt`.
- [three-mesh-bvh 0.9.14](https://github.com/gkjohnson/three-mesh-bvh): a shared
  spatial index for exact mesh picking, so each frame does not scan every triangle
  twelve times. MIT; see `lib/THREE-MESH-BVH-LICENSE.txt`. The bundled module exports
  only `MeshBVH` and `acceleratedRaycast`, with Three.js kept external.
- [Archivo](https://fonts.google.com/specimen/Archivo), loaded through Google Fonts,
  with a system sans-serif fallback.

The repository's [Ethan Source-Available No-Sale Terms 1.1 terms](../LICENSE) cover only its first-party code, not third-party trademarks,
photography or separately licensed dependencies.

## Rebuild the 3D hardware

The browser starts with the Corsair and loads the left-handed Razer GLB on request. The opening view faces the thumb buttons. Drag the shell or use the arrow keys to turn it. Home, a double click on the shell or the reset control restores that orientation. A hidden key cannot intercept a click through the shell. Keep product photos and the HTML legend usable if WebGL or a model is unavailable.

To change the physical reconstruction, use Blender 5.3.1 and run:

```sh
blender --background --factory-startup -t 4 --python Scripts/build-mouse-models.py
make test-site
```

Append `-- --renders /absolute/output/directory` for seven comparison views per mouse.
The script fits separate shell profiles, panels, grip details, button assemblies,
and markings, then exports Draco-compressed GLBs. Blender is needed only when
editing the hardware meshes; normal site builds use the committed assets.

`models/marks.json` contains sampled emblem outlines from the
[Simple Icons Razer](https://github.com/simple-icons/simple-icons/blob/develop/icons/razer.svg)
and [Corsair](https://github.com/simple-icons/simple-icons/blob/develop/icons/corsair.svg)
SVGs. Simple Icons distributes its artwork under [CC0](https://github.com/simple-icons/simple-icons/blob/develop/LICENSE.md); the company trademarks
remain their owners' property. The physical references are the official galleries
linked below, including Razer Gallery 2/4/5 and Corsair SE images 1/4/5.

## Images

Keep the original proportions of product photos. These credits include artwork retained from earlier versions of the site.

- `corsair.webp`: [Corsair Scimitar Elite Wireless SE product image](https://assets.corsair.com/image/upload/c_scale,q_auto,w_1200/products/Gaming-Mice/CH-9314415-WW/gallery/SCIMITAR_ELITE_SE_BLK-YLO_01.png).
- `razer.webp`: [Razer Naga Left-Handed Edition thumbnail](https://medias-p1.phoenix.razer.com/sys-master-phoenix-images-container/h09/hba/9529652346910/naga-left-handed-2-500x500.png), used only at small sizes.
- `razer-angled.webp`: AI-assisted background replacement of Razer's high-resolution
  Gallery 3 photograph from the [official product gallery](https://www.razer.com/gaming-mice/razer-naga-left-handed-edition/RZ01-03410100-R3M1).
  In the earlier hero, the light background blended into the page; the physical grid remains in its
  original left-handed orientation. It is a presentation image, not a mapping source.
- `razer-side.webp`: Gallery 4 from the same official Razer product gallery, converted
  to WebP without changing its proportions, used as the thumb-grid reference inset.
- `hbada.webp`: [Hbada E3 Pro 2026 grey chair image](https://www.hbada.uk/cdn/shop/files/E3_Pro_2026_Gray_with_footrest_ergonomic_office_chair_front.png?v=1778028844&width=1200).
- `ethan-lounging.webp`: an AI composite using Ethan's actual desk photo from
  5 September 2026 and a recent portrait selected from his named People collection
  in iPhone Photos. The portrait, taken on 2 September 2026, supplies his short
  haircut, face and outfit: a black graphic T-shirt and beige shorts. The desk
  photo supplies the bamboo top, laptop, monitors, speakers and microphone setup.
  The final image was generated afresh from those two original photos, without
  feeding earlier AI composites back into the face reference.
  The reclining pose and chair are AI reimagined. Both mice rest on the main
  desktop, with one in use and the other parked beside it. Identify this image as AI-generated wherever used. Private photo-library originals stay outside the
  repository.

Product photography and names remain the property of their respective owners.
Original private identity reference files, native configuration, review transcripts,
and browser-test screenshots do not belong in the public site.

## Review before publishing

Check the page in a real browser at desktop and phone sizes, including 320 pixels.
Try the hand switch, every mode family, pointer selection, Tab/arrow/Enter input,
and the technical-map link. Inspect settled scroll states and image proportions.
Hardware details were checked against the purchase confirmations on 5 September
2026. The FlexiSpot order specifies a black E7 Pro frame and 180 × 80 cm bamboo
desktop. The Corsair invoice confirms
`CH-9314415-WW` (black/yellow), the Razer order names the Naga Left-Handed Edition,
and the Hbada order confirms the grey E3 Pro 2026 with footrest. The chair URL selects
that exact variant. FlexiSpot has replaced the original product page with the 2026
revision, so distinguish Ethan’s 2025 model when citing the replacement page. Keep private receipts, invoice files and order URLs outside Git.

The build advances asset cache versions automatically. After publication, verify
the exact live HTML, modules and generated data against the build artifact. A website preview cannot prove physical mouse
acceptance or native command delivery.
