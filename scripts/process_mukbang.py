#!/usr/bin/env python3
"""
Mukbang Highlight Processing Pipeline

Implements OpenSpec requirements from:
- openspec/HANDOFF-MUKBANG-GEMINI.md
- openspec/changes/offline-video-budget-and-mukbang-highlights/

Requirements:
- Extract five one-minute clips: 0-1m, 2-3m, 4-5m, 6-7m, 8-9m.
- Stitch in order into one final MP4 (<= 5 minutes).
- Convert to H.264/AAC at 640x360.
- Strict 8 GiB budget enforcement with atomic moves.
- Never modify source files; isolated per-source staging.
- Full validation: ffprobe streams/codecs + ffmpeg full decode pass.
"""

import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

MAX_BUDGET_BYTES = 8 * 1024 * 1024 * 1024  # 8 GiB
TARGET_WIDTH = 640
TARGET_HEIGHT = 360
TARGET_V_CODEC = "h264"
TARGET_A_CODEC = "aac"

INTERVALS = [
    (0, 60),      # 0:00 - 1:00
    (120, 180),   # 2:00 - 3:00
    (240, 300),   # 4:00 - 5:00
    (360, 420),   # 6:00 - 7:00
    (480, 540),   # 8:00 - 9:00
]


def run_command(cmd: List[str], check: bool = True) -> subprocess.CompletedProcess:
    return subprocess.run(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        check=check
    )


def inspect_streams(input_file: Path) -> Tuple[Optional[float], bool, bool]:
    """Inspects file for duration, video stream presence, and audio stream presence."""
    cmd = [
        "ffprobe",
        "-v", "error",
        "-show_entries", "format=duration:stream=codec_type",
        "-of", "json",
        str(input_file)
    ]
    try:
        proc = run_command(cmd)
        data = json.loads(proc.stdout)
        duration_str = data.get("format", {}).get("duration")
        duration = float(duration_str) if duration_str is not None else None
        streams = data.get("streams", [])
        has_video = any(s.get("codec_type") == "video" for s in streams)
        has_audio = any(s.get("codec_type") == "audio" for s in streams)
        return duration, has_video, has_audio
    except Exception as e:
        return None, False, False


def extract_segment(
    source_file: Path,
    start_sec: float,
    duration_sec: float,
    out_segment: Path
) -> bool:
    """Extracts and normalizes one segment to H.264 / AAC 640x360."""
    out_segment.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-hide_banner",
        "-loglevel", "error",
        "-y",
        "-ss", str(start_sec),
        "-i", str(source_file),
        "-t", str(duration_sec),
        "-map", "0:v:0",
        "-map", "0:a:0",
        "-vf", f"scale={TARGET_WIDTH}:{TARGET_HEIGHT}:force_original_aspect_ratio=decrease,pad={TARGET_WIDTH}:{TARGET_HEIGHT}:(ow-iw)/2:(oh-ih)/2",
        "-c:v", "libx264",
        "-profile:v", "main",
        "-level", "3.1",
        "-pix_fmt", "yuv420p",
        "-preset", "veryfast",
        "-crf", "28",
        "-c:a", "aac",
        "-b:a", "96k",
        "-movflags", "+faststart",
        str(out_segment)
    ]
    proc = run_command(cmd, check=False)
    return proc.returncode == 0 and out_segment.exists() and out_segment.stat().st_size > 0


def concatenate_segments(
    segment_paths: List[Path],
    concat_list_file: Path,
    out_final: Path
) -> bool:
    """Concatenates normalized segments using ffmpeg concat demuxer."""
    with open(concat_list_file, "w") as f:
        for seg in segment_paths:
            f.write(f"file '{seg.resolve()}'\n")

    cmd = [
        "ffmpeg",
        "-hide_banner",
        "-loglevel", "error",
        "-y",
        "-f", "concat",
        "-safe", "0",
        "-i", str(concat_list_file),
        "-c", "copy",
        "-movflags", "+faststart",
        str(out_final)
    ]
    proc = run_command(cmd, check=False)
    return proc.returncode == 0 and out_final.exists() and out_final.stat().st_size > 0


def validate_final_output(final_file: Path) -> Tuple[bool, str]:
    """Validates codec, resolution, duration <= 5 mins (+ margin), and passes decode pass."""
    cmd_probe = [
        "ffprobe",
        "-v", "error",
        "-show_entries", "stream=codec_name,codec_type,width,height:format=duration",
        "-of", "json",
        str(final_file)
    ]
    try:
        proc = run_command(cmd_probe)
        data = json.loads(proc.stdout)
    except Exception as e:
        return False, f"ffprobe error: {e}"

    duration_str = data.get("format", {}).get("duration")
    if not duration_str:
        return False, "Missing container duration"
    duration = float(duration_str)

    # 5 minutes + 2 seconds container tolerance
    if duration > 302.0:
        return False, f"Duration exceeds 5 minutes: {duration:.2f}s"

    video_streams = [s for s in data.get("streams", []) if s.get("codec_type") == "video"]
    audio_streams = [s for s in data.get("streams", []) if s.get("codec_type") == "audio"]

    if not video_streams:
        return False, "Missing video stream"
    if not audio_streams:
        return False, "Missing audio stream"

    v = video_streams[0]
    if v.get("codec_name") != TARGET_V_CODEC:
        return False, f"Video codec is {v.get('codec_name')}, expected {TARGET_V_CODEC}"
    if v.get("width") != TARGET_WIDTH or v.get("height") != TARGET_HEIGHT:
        return False, f"Video resolution is {v.get('width')}x{v.get('height')}, expected {TARGET_WIDTH}x{TARGET_HEIGHT}"

    a = audio_streams[0]
    if a.get("codec_name") != TARGET_A_CODEC:
        return False, f"Audio codec is {a.get('codec_name')}, expected {TARGET_A_CODEC}"

    # Full decode pass
    cmd_decode = [
        "ffmpeg",
        "-v", "error",
        "-i", str(final_file),
        "-f", "null",
        "-"
    ]
    proc_decode = run_command(cmd_decode, check=False)
    if proc_decode.returncode != 0:
        return False, f"Decode verification failed: {proc_decode.stderr.strip()}"

    return True, "Valid"


def get_current_library_size(library_dir: Path) -> int:
    """Calculates total bytes across all files in library_dir."""
    if not library_dir.exists():
        return 0
    total = 0
    for root, _, files in os.walk(library_dir):
        for f in files:
            fp = Path(root) / f
            if fp.is_file() and not fp.is_symlink():
                total += fp.stat().st_size
    return total


def process_mukbang_source(
    source_id: str,
    source_path: Path,
    staging_dir: Path,
    output_dir: Path,
    budget_limit: int = MAX_BUDGET_BYTES,
    current_library_bytes: Optional[int] = None
) -> Dict:
    """Processes a single Mukbang source according to specs."""
    result = {
        "source_id": source_id,
        "category": "Mukbang Kautol",
        "status": "pending",
        "reason": None,
        "segments": [],
        "output_path": None,
        "duration": None,
        "bytes": 0
    }

    if not source_path.exists():
        result["status"] = "skipped"
        result["reason"] = f"Source file does not exist: {source_path}"
        return result

    # 1. Inspect source
    duration, has_video, has_audio = inspect_streams(source_path)
    if not has_video or not has_audio or duration is None:
        result["status"] = "rejected"
        result["reason"] = f"Corrupt or missing stream(s): video={has_video}, audio={has_audio}, duration={duration}"
        return result

    # Check minimum duration: if shorter than 5 minutes, cannot form minimum highlight safely
    if duration < 60.0:
        result["status"] = "skipped"
        result["reason"] = f"Source duration {duration:.2f}s is shorter than 1 minute"
        return result

    source_staging = staging_dir / source_id
    source_staging.mkdir(parents=True, exist_ok=True)
    seg_dir = source_staging / "segments"
    seg_dir.mkdir(parents=True, exist_ok=True)

    # 2. Extract valid intervals
    valid_segments = []
    for idx, (start, end) in enumerate(INTERVALS, 1):
        if duration <= start:
            # Source is not long enough for this interval
            continue
        seg_dur = min(end - start, duration - start)
        if seg_dur < 1.0:
            continue
        
        seg_file = seg_dir / f"segment-{idx:02d}.mp4"
        success = extract_segment(source_path, start, seg_dur, seg_file)
        if not success:
            result["status"] = "failed"
            result["reason"] = f"Failed extracting segment {idx} ({start}s-{start+seg_dur}s)"
            shutil.rmtree(source_staging, ignore_errors=True)
            return result
        
        valid_segments.append(seg_file)
        result["segments"].append(str(seg_file))

    if not valid_segments:
        result["status"] = "skipped"
        result["reason"] = "No valid segments extracted"
        shutil.rmtree(source_staging, ignore_errors=True)
        return result

    # 3. Concatenate segments
    concat_list = source_staging / "concat_list.txt"
    staged_final = source_staging / f"{source_id}.mp4"
    if len(valid_segments) == 1:
        shutil.copyfile(valid_segments[0], staged_final)
        concat_success = True
    else:
        concat_success = concatenate_segments(valid_segments, concat_list, staged_final)

    if not concat_success:
        result["status"] = "failed"
        result["reason"] = "Failed concatenating segments"
        shutil.rmtree(source_staging, ignore_errors=True)
        return result

    # 4. Validate staged final
    is_valid, val_msg = validate_final_output(staged_final)
    if not is_valid:
        result["status"] = "failed"
        result["reason"] = f"Validation failed: {val_msg}"
        shutil.rmtree(source_staging, ignore_errors=True)
        return result

    final_size = staged_final.stat().st_size
    probe_dur, _, _ = inspect_streams(staged_final)
    result["bytes"] = final_size
    result["duration"] = probe_dur

    # 5. Check budget
    if current_library_bytes is None:
        current_library_bytes = get_current_library_size(output_dir)

    if current_library_bytes + final_size >= budget_limit:
        result["status"] = "skipped_budget"
        result["reason"] = f"Output size ({final_size} bytes) exceeds budget limit ({budget_limit} bytes, current={current_library_bytes})"
        shutil.rmtree(source_staging, ignore_errors=True)
        return result

    # 6. Atomic move to final output
    output_dir.mkdir(parents=True, exist_ok=True)
    dest_final = output_dir / f"{source_id}.mp4"
    shutil.move(str(staged_final), str(dest_final))
    result["output_path"] = str(dest_final)
    result["status"] = "success"

    # Cleanup staging
    shutil.rmtree(source_staging, ignore_errors=True)
    return result


def main():
    parser = argparse.ArgumentParser(description="Process Mukbang videos into offline 640x360 highlights.")
    parser.add_argument("--source", type=Path, help="Single source video file to process.")
    parser.add_argument("--source-id", type=str, help="ID for the source video.")
    parser.add_argument("--sources-dir", type=Path, help="Directory containing source videos to batch process.")
    parser.add_argument("--staging-dir", type=Path, default=Path("staging"), help="Directory for temporary staging.")
    parser.add_argument("--output-dir", type=Path, default=Path("offline_videos_ios_640"), help="Output directory for validated videos.")
    parser.add_argument("--manifest", type=Path, default=Path("mukbang_manifest.json"), help="Path to write manifest.")
    parser.add_argument("--budget-bytes", type=int, default=MAX_BUDGET_BYTES, help="Budget ceiling in bytes (default 8 GiB).")
    args = parser.parse_args()

    results = []
    current_bytes = get_current_library_size(args.output_dir)
    print(f"Initial output library size: {current_bytes / (1024*1024):.2f} MB (Budget: {args.budget_bytes / (1024*1024*1024):.2f} GiB)")

    if args.source:
        s_id = args.source_id or args.source.stem
        print(f"Processing source {s_id}: {args.source}")
        res = process_mukbang_source(
            source_id=s_id,
            source_path=args.source,
            staging_dir=args.staging_dir,
            output_dir=args.output_dir,
            budget_limit=args.budget_bytes,
            current_library_bytes=current_bytes
        )
        print(f"Result: {res['status']} ({res.get('reason') or 'OK'})")
        results.append(res)
    elif args.sources_dir:
        files = sorted(list(args.sources_dir.glob("*.mp4")))
        for f in files:
            s_id = f.stem
            print(f"Processing {s_id} ({f.name})...")
            res = process_mukbang_source(
                source_id=s_id,
                source_path=f,
                staging_dir=args.staging_dir,
                output_dir=args.output_dir,
                budget_limit=args.budget_bytes,
                current_library_bytes=current_bytes
            )
            print(f" -> {res['status']}: {res.get('reason') or 'Success'}")
            results.append(res)
            if res["status"] == "success":
                current_bytes += res["bytes"]

    if args.manifest:
        args.manifest.parent.mkdir(parents=True, exist_ok=True)
        with open(args.manifest, "w") as mf:
            json.dump(results, mf, indent=2)
        print(f"Wrote manifest with {len(results)} items to {args.manifest}")


if __name__ == "__main__":
    main()
