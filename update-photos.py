"""Refresh the photo manifest for static hosts without directory listings."""

import json
from pathlib import Path
from urllib.parse import quote

folder = Path(__file__).resolve().parent / "media" / "pictures"
extensions = {".avif", ".gif", ".jpeg", ".jpg", ".png", ".webp"}
photos = sorted(
    quote(path.name)
    for path in folder.iterdir()
    if path.is_file() and not path.name.startswith(".")
    and path.suffix.lower() in extensions
)
(folder / "photos.json").write_text(json.dumps(photos, indent=2) + "\n", encoding="utf-8")
