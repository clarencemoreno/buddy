#!/usr/bin/env python3
"""
Mukbang Highlight Download and Processing Runner

Downloads approved Mukbang videos and processes each into a validated 640x360
H.264/AAC highlight file (5 x 1-minute clips) enforcing the 8 GiB budget.
"""

import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path
from typing import List, Dict, Optional

from process_mukbang import (
    process_mukbang_source,
    get_current_library_size,
    MAX_BUDGET_BYTES,
)

YOUTUBE_URL_TEMPLATE = "https://www.youtube.com/watch?v={video_id}"


def download_video(video_id: str, download_dir: Path) -> Optional[Path]:
    """Downloads a video via yt-dlp to download_dir without re-downloading if already present."""
    download_dir.mkdir(parents=True, exist_ok=True)
    target_file = download_dir / f"{video_id}.mp4"
    if target_file.exists() and target_file.stat().st_size > 0:
        print(f"[{video_id}] Source already downloaded: {target_file} ({target_file.stat().st_size} bytes)")
        return target_file

    temp_template = str(download_dir / f"{video_id}.%(ext)s")
    cmd = [
        "yt-dlp",
        "--no-playlist",
        "--no-progress",
        "-f", "bv*[height<=720]+ba/b[height<=720]",
        "--merge-output-format", "mp4",
        "-o", temp_template,
        YOUTUBE_URL_TEMPLATE.format(video_id=video_id)
    ]
    print(f"[{video_id}] Downloading source...")
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if proc.returncode != 0 or not target_file.exists() or target_file.stat().st_size == 0:
        print(f"[{video_id}] Download failed: {proc.stderr.strip()[:200]}")
        return None
    print(f"[{video_id}] Downloaded successfully: {target_file.stat().st_size} bytes")
    return target_file


def load_mukbang_items(playlist_path: Path) -> List[Dict]:
    """Loads approved Mukbang items from playlist.json."""
    with open(playlist_path, "r", encoding="utf-8") as f:
        items = json.load(f)
    return [
        it for it in items
        if it.get("symbol") == "fork.knife" or "mukbang" in it.get("title", "").lower()
    ]


def main():
    parser = argparse.ArgumentParser(description="Download and process Mukbang highlights.")
    parser.add_argument("--playlist", type=Path, default=Path("BuddyPlayer/playlist.json"), help="Path to playlist.json")
    parser.add_argument("--download-dir", type=Path, default=Path("offline_downloads/mukbang"), help="Dir for source downloads")
    parser.add_argument("--staging-dir", type=Path, default=Path("staging"), help="Dir for intermediate staging")
    parser.add_argument("--output-dir", type=Path, default=Path("offline_videos_ios_640"), help="Final validated output dir")
    parser.add_argument("--manifest", type=Path, default=Path("mukbang_manifest.json"), help="Output manifest file")
    parser.add_argument("--budget-bytes", type=int, default=MAX_BUDGET_BYTES, help="8 GiB library budget limit")
    parser.add_argument("--limit", type=int, default=20, help="Max videos to process (default 20)")
    parser.add_argument("--video-id", type=str, help="Process a single specific video ID")
    parser.add_argument("--keep-sources", action="store_true", default=True, help="Keep source files after highlight extraction")
    args = parser.parse_args()

    mukbang_items = load_mukbang_items(args.playlist)
    if args.video_id:
        mukbang_items = [it for it in mukbang_items if it.get("id") == args.video_id]

    if args.limit:
        mukbang_items = mukbang_items[:args.limit]

    print(f"Target Mukbang items to process: {len(mukbang_items)}")
    current_bytes = get_current_library_size(args.output_dir)
    print(f"Current library size: {current_bytes} bytes ({current_bytes / (1024**3):.2f} GiB / {args.budget_bytes / (1024**3):.2f} GiB)")

    manifest_entries = []
    if args.manifest.exists():
        try:
            with open(args.manifest, "r", encoding="utf-8") as mf:
                manifest_entries = json.load(mf)
        except Exception:
            manifest_entries = []

    manifest_by_id = {e["source_id"]: e for e in manifest_entries if "source_id" in e}

    for idx, item in enumerate(mukbang_items, 1):
        v_id = item.get("id")
        v_title = item.get("title")
        print(f"\n[{idx}/{len(mukbang_items)}] Processing {v_id} - '{v_title}'")

        final_target = args.output_dir / f"{v_id}.mp4"
        if final_target.exists() and final_target.stat().st_size > 0:
            print(f"[{v_id}] Already processed and present in output library ({final_target.stat().st_size} bytes)")
            if v_id not in manifest_by_id:
                manifest_by_id[v_id] = {
                    "source_id": v_id,
                    "title": v_title,
                    "category": "Mukbang Kautol",
                    "status": "success",
                    "output_path": str(final_target),
                    "bytes": final_target.stat().st_size
                }
            continue

        source_file = download_video(v_id, args.download_dir)
        if not source_file:
            manifest_by_id[v_id] = {
                "source_id": v_id,
                "title": v_title,
                "category": "Mukbang Kautol",
                "status": "download_failed",
                "reason": "yt-dlp download failed"
            }
            continue

        res = process_mukbang_source(
            source_id=v_id,
            source_path=source_file,
            staging_dir=args.staging_dir,
            output_dir=args.output_dir,
            budget_limit=args.budget_bytes,
            current_library_bytes=current_bytes
        )
        res["title"] = v_title
        manifest_by_id[v_id] = res
        print(f"[{v_id}] Result: {res['status']} ({res.get('reason') or 'Success: ' + str(res.get('bytes', 0)) + ' bytes'})")

        if res["status"] == "success":
            current_bytes += res["bytes"]
            print(f"[{v_id}] New library size: {current_bytes} bytes ({current_bytes / (1024**3):.2f} GiB)")

        # Persist manifest progressively
        with open(args.manifest, "w", encoding="utf-8") as mf:
            json.dump(list(manifest_by_id.values()), mf, indent=2)

    print("\nProcessing complete!")
    print(f"Final library size: {get_current_library_size(args.output_dir)} bytes")
    print(f"Manifest written to: {args.manifest}")


if __name__ == "__main__":
    main()
