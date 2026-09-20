#!/bin/zsh
set -euo pipefail

project_root=${1:-"$(cd "$(dirname "$0")/.." && pwd)"}
playlist="$project_root/BuddyPlayer/playlist.json"
output="$project_root/cocomelon_manifest.json"

python3 - "$project_root" "$playlist" "$output" <<'PY'
import json
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
playlist_path = pathlib.Path(sys.argv[2])
output_path = pathlib.Path(sys.argv[3])
items = json.loads(playlist_path.read_text())

search_roots = [
    root / "offline_videos_ios_640",
    root / "offline_videos",
]
files_by_stem = {}
for folder in search_roots:
    if folder.exists():
        for path in folder.rglob("*.mp4"):
            files_by_stem.setdefault(path.stem, path)

known_cocomelon_ids = {
    "qAZmYj1m0qg", "LPFFV8D9ZdE", "HtBQTn2tlFc",
    "VQTVrxj4l6o", "4NKvonsDQVw", "72pm_Y6iUrM",
}

def is_cocomelon(item):
    text = item.get("title", "").lower()
    return item.get("youtubeID") in known_cocomelon_ids or "cocomelon" in text or "coco" in text

manifest = []
for item in items:
    video_id = item.get("youtubeID")
    if not video_id or not is_cocomelon(item):
        continue
    path = files_by_stem.get(video_id)
    manifest.append({
        "source_id": video_id,
        "title": item.get("title", video_id),
        "category": "CoComelon",
        "status": "converted" if path else "not_downloaded",
        "path": path.name if path else None,
    })

output_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")
print(f"Wrote {len(manifest)} CoComelon entries to {output_path}")
print(f"Already converted: {sum(x['status'] == 'converted' for x in manifest)}")
PY
