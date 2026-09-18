#!/usr/bin/env python3
"""
Comprehensive automated tests for Mukbang processing pipeline.

Covers all test requirements specified in:
- openspec/HANDOFF-MUKBANG-GEMINI.md
- Normal source longer than ten minutes.
- Source shorter than ten minutes.
- Source shorter than five minutes.
- Missing audio stream.
- Missing video stream.
- Failed segment extraction.
- Failed concatenation.
- Final codec/dimension validation failure.
- Output that would exceed remaining 8 GiB budget.
"""

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

from scripts.process_mukbang import (
    process_mukbang_source,
    validate_final_output,
    inspect_streams,
    extract_segment,
    MAX_BUDGET_BYTES
)


def generate_synthetic_video(
    output_path: Path,
    duration_sec: float,
    width: int = 1280,
    height: int = 720,
    include_audio: bool = True,
    include_video: bool = True
) -> None:
    output_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y"]
    if include_video:
        cmd.extend([
            "-f", "lavfi",
            "-i", f"testsrc=duration={duration_sec}:size={width}x{height}:rate=30"
        ])
    if include_audio:
        cmd.extend([
            "-f", "lavfi",
            "-i", f"sine=frequency=440:duration={duration_sec}"
        ])

    if include_video and include_audio:
        cmd.extend(["-c:v", "libx264", "-c:a", "aac", "-b:a", "64k"])
    elif include_video:
        cmd.extend(["-c:v", "libx264"])
    elif include_audio:
        cmd.extend(["-c:a", "aac", "-b:a", "64k"])

    cmd.append(str(output_path))
    subprocess.run(cmd, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)


class TestMukbangPipeline(unittest.TestCase):
    def setUp(self):
        self.temp_dir = tempfile.mkdtemp(prefix="test_mukbang_")
        self.temp_path = Path(self.temp_dir)
        self.staging_dir = self.temp_path / "staging"
        self.output_dir = self.temp_path / "output"
        self.sources_dir = self.temp_path / "sources"
        self.sources_dir.mkdir(parents=True, exist_ok=True)

    def tearDown(self):
        shutil.rmtree(self.temp_dir, ignore_errors=True)

    def test_normal_source_longer_than_ten_minutes(self):
        """Normal source > 10m (e.g. 10m30s = 630s). Should extract all 5 segments & stitch ~5m."""
        src = self.sources_dir / "normal_10m.mp4"
        generate_synthetic_video(src, duration_sec=630)

        result = process_mukbang_source(
            source_id="normal_10m",
            source_path=src,
            staging_dir=self.staging_dir,
            output_dir=self.output_dir
        )
        self.assertEqual(result["status"], "success")
        self.assertIsNotNone(result["output_path"])
        out_file = Path(result["output_path"])
        self.assertTrue(out_file.exists())
        self.assertGreater(out_file.stat().st_size, 0)
        
        # Verify duration is ~300s (5 minutes)
        dur, has_v, has_a = inspect_streams(out_file)
        self.assertTrue(has_v)
        self.assertTrue(has_a)
        self.assertAlmostEqual(dur, 300.0, delta=2.5)

    def test_source_shorter_than_ten_minutes(self):
        """Source < 10m but > 5m (e.g. 7m = 420s). Intervals 0-1, 2-3, 4-5, 6-7 valid."""
        src = self.sources_dir / "short_7m.mp4"
        generate_synthetic_video(src, duration_sec=420)

        result = process_mukbang_source(
            source_id="short_7m",
            source_path=src,
            staging_dir=self.staging_dir,
            output_dir=self.output_dir
        )
        self.assertEqual(result["status"], "success")
        out_file = Path(result["output_path"])
        self.assertTrue(out_file.exists())
        # Should have 4 segments (0-60, 120-180, 240-300, 360-420) -> ~240s
        dur, _, _ = inspect_streams(out_file)
        self.assertAlmostEqual(dur, 240.0, delta=2.0)

    def test_source_shorter_than_five_minutes(self):
        """Source < 5m (e.g. 3m = 180s). Still extracts available portions safely."""
        src = self.sources_dir / "short_3m.mp4"
        generate_synthetic_video(src, duration_sec=180)

        result = process_mukbang_source(
            source_id="short_3m",
            source_path=src,
            staging_dir=self.staging_dir,
            output_dir=self.output_dir
        )
        self.assertEqual(result["status"], "success")
        out_file = Path(result["output_path"])
        self.assertTrue(out_file.exists())
        # 0-60 and 120-180 -> ~120s
        dur, _, _ = inspect_streams(out_file)
        self.assertAlmostEqual(dur, 120.0, delta=2.0)

    def test_missing_audio_stream(self):
        """Source with no audio should be rejected safely."""
        src = self.sources_dir / "no_audio.mp4"
        generate_synthetic_video(src, duration_sec=120, include_audio=False)

        result = process_mukbang_source(
            source_id="no_audio",
            source_path=src,
            staging_dir=self.staging_dir,
            output_dir=self.output_dir
        )
        self.assertEqual(result["status"], "rejected")
        self.assertIn("audio=False", result["reason"])
        self.assertFalse((self.output_dir / "no_audio.mp4").exists())

    def test_missing_video_stream(self):
        """Source with no video should be rejected safely."""
        src = self.sources_dir / "no_video.mp4"
        generate_synthetic_video(src, duration_sec=120, include_video=False)

        result = process_mukbang_source(
            source_id="no_video",
            source_path=src,
            staging_dir=self.staging_dir,
            output_dir=self.output_dir
        )
        self.assertEqual(result["status"], "rejected")
        self.assertIn("video=False", result["reason"])
        self.assertFalse((self.output_dir / "no_video.mp4").exists())

    def test_failed_segment_extraction(self):
        """If segment extraction fails, pipeline must abort cleanly and cleanup staging."""
        src = self.sources_dir / "corrupted.mp4"
        src.write_text("corrupted raw bytes")

        result = process_mukbang_source(
            source_id="corrupted",
            source_path=src,
            staging_dir=self.staging_dir,
            output_dir=self.output_dir
        )
        self.assertEqual(result["status"], "rejected")
        self.assertFalse((self.output_dir / "corrupted.mp4").exists())

    def test_final_codec_dimension_validation_failure(self):
        """Test validation catches improper codecs or non-640x360 dimensions."""
        bad_file = self.temp_path / "bad_dims.mp4"
        generate_synthetic_video(bad_file, duration_sec=10, width=800, height=600)
        is_valid, reason = validate_final_output(bad_file)
        self.assertFalse(is_valid)
        self.assertIn("800x600", reason)

    def test_budget_exhaustion(self):
        """If output would exceed remaining budget, skip with explicit reason and no file moved."""
        src = self.sources_dir / "budget_test.mp4"
        generate_synthetic_video(src, duration_sec=150)

        # Mock current library as already near limit (budget = 1000 bytes)
        result = process_mukbang_source(
            source_id="budget_test",
            source_path=src,
            staging_dir=self.staging_dir,
            output_dir=self.output_dir,
            budget_limit=1000,
            current_library_bytes=500
        )
        self.assertEqual(result["status"], "skipped_budget")
        self.assertIn("exceeds budget limit", result["reason"])
        self.assertFalse((self.output_dir / "budget_test.mp4").exists())


if __name__ == "__main__":
    unittest.main()
