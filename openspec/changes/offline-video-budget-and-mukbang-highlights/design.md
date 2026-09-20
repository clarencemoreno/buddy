# Design

## Pipeline
1. Read the approved playlist and classify entries by their existing category metadata.
2. Shuffle each category using an optional seed and take at most 20 candidates.
3. Download each candidate to a temporary source directory using `yt-dlp`.
4. Apply the category-specific FFmpeg transform:
   - CoComelon/ABC: full source duration, scaled to 640x360.
   - Mukbang Kautol: five one-minute clips sampled across the first ten minutes, concatenated, then scaled and encoded to 640x360.
5. Validate codec, dimensions, duration, and playable audio/video streams.
6. Add the file to the final library only if `currentBytes + outputBytes < 8 GiB`.

## Safety and Repeatability
- Use a staging file and atomic move after validation.
- Keep source downloads separate from final iPad assets.
- Delete or ignore failed staging outputs; never count them toward the budget.
- Use unique stable filenames derived from playlist ID and sanitized title.
- Record selected IDs, output sizes, skipped reasons, and running total in a manifest/log.
- Treat the 8 GiB value as a strict exclusive ceiling, with no rounding-based overflow.
