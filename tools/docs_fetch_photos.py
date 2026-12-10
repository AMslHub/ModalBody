#!/usr/bin/env python3
"""Download attributed Commons photographs; no runtime remote dependencies."""
import html
import json
from pathlib import Path
import re
import time
import urllib.parse
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "docs/assets/photos"
TOPICS = {"djembe": "Djembe", "marimba": "Marimba", "gong": "Gong",
          "kalimba": "Mbira", "bowl": "Standing bell", "angklung": "Angklung",
          "snare": "Snare drum", "waterphone": "Waterphone"}


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "ModalBodyDocumentation/1.0 (educational instrument atlas)"})
    with urllib.request.urlopen(req, timeout=40) as response:
        return response.read()


def api(host, **params):
    return json.loads(get(f"https://{host}/w/api.php?" + urllib.parse.urlencode({"format": "json", **params})))


def plain(text):
    return html.unescape(re.sub(r"<[^>]+>", "", text)).strip()


def main():
    DEST.mkdir(parents=True, exist_ok=True)
    photos = []
    for key, topic in TOPICS.items():
        page = next(iter(api("en.wikipedia.org", action="query", titles=topic,
                             prop="pageimages", piprop="name", redirects=1)["query"]["pages"].values()))
        title = "File:" + page["pageimage"]
        info = next(iter(api("commons.wikimedia.org", action="query", titles=title,
                             prop="imageinfo", iiprop="url|extmetadata", iiurlwidth=700)["query"]["pages"].values()))["imageinfo"][0]
        meta = info["extmetadata"]
        license_name = plain(meta.get("LicenseShortName", {}).get("value", ""))
        if not (license_name.startswith("CC BY") or license_name in ("Public domain", "CC0", "FAL")):
            raise RuntimeError(f"Review required for {title}: {license_name}")
        url = info.get("thumburl", info["url"])
        # Wikimedia thumbnails sometimes live on an unavailable thumbnail host.
        existing = list(DEST.glob(f"{key}.*"))
        data = existing[0].read_bytes() if existing else get(url)
        if data[:3] != b"\xff\xd8\xff" and not data.startswith(b"\x89PNG"):
            raise RuntimeError(f"Expected photograph: {title}")
        ext = "png" if data.startswith(b"\x89PNG") else "jpg"
        path = DEST / f"{key}.{ext}"
        path.write_bytes(data)
        photos.append({"key": key, "title": plain(title.removeprefix("File:")),
                       "subject": topic, "path": f"assets/photos/{path.name}",
                       "author": plain(meta.get("Artist", {}).get("value", "Unknown")),
                       "license": license_name,
                       "licenseURL": meta.get("LicenseUrl", {}).get("value", "https://creativecommons.org/publicdomain/mark/1.0/"),
                       "source": info["descriptionurl"], "original": info["url"],
                       "changes": "Unveränderte Wikimedia-Vorschaudatei; Darstellung im Layout beschnitten.",
                       "retrieved": "2026-12-10"})
        print(f"{key}: {title}, {license_name}, {len(data)} bytes", flush=True)
        time.sleep(0.5)
    (DEST / "credits.json").write_text(json.dumps(photos, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()
