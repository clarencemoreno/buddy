# Gemini Handoff: Mukbang Offline Video Processing

## Objective

Process approved Mukbang Kautol videos into iPad-compatible offline videos. Each final output must be one approximately five-minute MP4 made from five separate one-minute clips sampled from the source.

## Existing OpenSpec requirement

This is defined in:

`openspec/changes/offline-video-budget-and-mukbang-highlights/`

The required samples are:

1. Source `0:00–1:00`
2. Source `2:00–3:00`
3. Source `4:00–5:00`
4. Source `6:00–7:00`
5. Source `8:00–9:00`

The five clips are concatenated in that order. The final output is converted to H.264 video with AAC audio at 640×360.

## Required workflow

For each Mukbang source:

1. Download the source into a temporary directory with `yt-dlp`.
2. Inspect duration and audio/video streams with `ffprobe`.
3. Extract five one-minute intermediate clips into a per-source staging directory:

   ```text
   segments/<source-id>/segment-01.mp4
   segments/<source-id>/segment-02.mp4
   segments/<source-id>/segment-03.mp4
   segments/<source-id>/segment-04.mp4
   segments/<source-id>/segment-05.mp4
   ```

4. If the source is shorter than a requested segment, include only the available valid portions or skip the source with an explicit reason. Never create a corrupt or silent placeholder clip.
5. Normalize each segment to the same H.264/AAC-compatible intermediate format before concatenation.
6. Stitch the five valid segments in order into one final five-minute output.
7. Encode or verify the final output as:

   - H.264 video;
   - AAC audio;
   - 640×360;
   - playable video and audio streams;
   - duration no greater than five minutes, except for normal container timing tolerance.

8. Validate the final file with `ffprobe` and a decode pass such as:

   ```sh
   ffmpeg -v error -i final.mp4 -f null -
   ```

9. Add the final output to the library only after validation succeeds and only if the strict 8 GiB budget remains available.
10. Record source ID, category, segment paths, final path, duration, bytes, and status in the manifest.

## FFmpeg implementation guidance

The implementation may use either:

- five explicit `-ss`/`-t` extraction commands followed by the concat demuxer; or
- one `filter_complex` graph that trims the five intervals and concatenates them.

The explicit intermediate-file approach is preferred for debugging and handoff review. It makes missing, short, or corrupt segments visible and prevents one failed segment from silently producing a bad final file.

## Safety requirements

- Do not overwrite source downloads.
- Use unique per-source staging directories.
- Use temporary output names and atomic moves after validation.
- Do not count failed or partial files toward the storage budget.
- Do not add unvalidated files to the iPad or simulator.
- Keep the processing offline after the source download; no playback network access is required.

## Tests required before reporting completion

- Normal source longer than ten minutes.
- Source shorter than ten minutes.
- Source shorter than five minutes.
- Missing audio stream.
- Missing video stream.
- Failed segment extraction.
- Failed concatenation.
- Final codec/dimension validation failure.
- Output that would exceed the remaining 8 GiB budget.

## Current project context

- Target output: `offline_videos_ios_640/`.
- Existing validated files must not be reprocessed unnecessarily.
- Current iPad target uses `Documents/offline_videos`.
- Mukbang category metadata is not yet explicit in `playlist.json`; classification currently requires the approved title/category mapping and should eventually be replaced by explicit metadata.
