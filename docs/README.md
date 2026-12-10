# Modal Body documentation PWA

Static, buildless release for **DSP 2.9.1**. The generated `index.html` already
contains all 37 profiles, all 53 parameters and the searchable reference text.
There are no runtime dependencies, CDNs, tracking requests or server components.

## GitHub Pages

In **Settings → Pages → Build and deployment**, choose **Deploy from a branch**,
branch **main**, folder **/docs**, and save. GitHub serves the contents of this
folder at the project URL (normally `https://amslhub.github.io/ModalBody/`).
`.nojekyll` disables Jekyll processing. No Actions workflow or build command is
required. All resource paths, manifest scope and service worker scope are relative.

Pages eligibility for a private repository depends on the GitHub plan. This
documentation does not change repository visibility or enable Pages settings.
Check the audience of the Pages site separately from repository visibility.

## Local inspection

From the repository root, `python3 -m http.server 8000`, then open
`http://localhost:8000/docs/`. This temporary development server is optional;
production requires only a static HTTPS host. `file://` supports reading the
HTML and playing the WAVs, but cannot install a service worker.

## Rebuild after a DSP/documentation change

1. Keep the WASM/schema and `ModalBody.dsp` synchronized using the existing
   Strudel build workflow. The documentation builder rejects a source hash drift.
2. Edit editorial text in `tools/docs_content.py`, layout in `tools/docs_build.py`,
   styles in `docs/styles.css`, and client behavior in `docs/app.js`.
3. Run `python3 tools/docs_build.py` to prepare `atlas.json`.
4. If DSP, preview presets or schema changed, run `node tools/docs_audio.mjs`.
   Requires a recent Node with WebAssembly; no npm dependencies.
5. Run `python3 tools/docs_build.py` again to include all media in the cache.
6. Run `node tests/docs_browser.mjs` with Playwright available at the existing
   project-local path (`build/strudel-tools/node_modules/playwright`). The browser
   installation must match that Playwright version. Tests use disposable profiles
   and a disposable copy of the site, mounted at `/ModalBody/`.

The documentation release number lives in `DOC_VERSION` in `tools/docs_build.py`.
The service worker revision also hashes every published file and its own template,
so changing content or media always creates a new cache. Do not edit `docs/sw.js`
directly: edit `tools/docs_sw.js` and regenerate. `build-info.json` records the release.

## Offline/update behavior

Installation checks SHA256 for every resource and only completes after the full
release is stored. New workers wait for the user to click **Aktualisieren**.
Existing tabs remain pinned to their original release cache until their own reload;
byte-range requests from media elements are served from cached complete WAV files.
Older release caches are removed only when a sole current tab requests cleanup.
Offline availability depends on browser storage retention; no web app can prevent
the browser or user from removing website data.

## Media and attribution

Eight Wikimedia photographs are bundled locally. Exact source, author, license,
original URL and modification notes are in `assets/photos/credits.json` and in the
visible **Quellen & Lizenzen** section. `tools/docs_fetch_photos.py` retrieves this
metadata and the photographs. It needs network access only at authoring time.
Each photograph retains its stated license; no blanket project license is added.

The 37 original previews are rendered from the unchanged project WASM, as mono
16-bit PCM WAV, 22,050 Hz, three seconds each, without normalization. Presets,
peaks, RMS values and file hashes are in `assets/audio/render-report.json`.
The diagrams and icons are original programmatic work, not external photographs.
