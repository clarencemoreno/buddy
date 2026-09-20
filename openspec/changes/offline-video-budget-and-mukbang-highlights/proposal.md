# Offline Video Budget and Mukbang Highlights

## Status
Proposed

## Context & Motivation
BuddyPlayer's offline library can grow beyond practical iPad storage limits because source videos vary widely in duration. The library needs a deterministic storage budget while preserving a useful mix of CoComelon, ABC, and Mukbang Kautol content.

## Requirements
- Randomly select up to 20 source videos from each category: CoComelon, ABC, and Mukbang Kautol.
- Process videos one at a time and stop before the generated collection reaches 8 GB.
- Convert generated files to iPad-compatible H.264 video with AAC audio at 640x360.
- For Mukbang Kautol sources, create a highlight of at most five minutes by extracting five one-minute clips from minutes 0–10 (`0–1`, `2–3`, `4–5`, `6–7`, `8–9`) and concatenating them.
- Never modify source downloads; failed or oversized items must not consume the final output budget.

## Acceptance Criteria
- The output directory contains only validated MP4 files with H.264 video, AAC audio, and 640x360 video dimensions.
- The sum of output file sizes is strictly less than 8 GB.
- Selection is reproducible when a seed is supplied and random when no seed is supplied.
- Mukbang outputs are no longer than five minutes and contain the specified sampled segments when the source is long enough.
- A failed download, conversion, or validation is logged and skipped without aborting the remaining eligible work.
