# Granular implementation tasks

- [ ] Define category classification from the approved playlist schema.
- [ ] Add seeded random selection with a maximum of 20 candidates per category.
- [ ] Add a strict byte-budget accumulator using an 8 GiB exclusive ceiling.
- [ ] Add temporary source and staging directories that are separate from final output.
- [ ] Implement yt-dlp download invocation with stable output filenames.
- [ ] Implement 640x360 H.264/AAC conversion for full-length CoComelon and ABC videos.
- [ ] Implement five one-minute Mukbang segment extraction at minutes 0, 2, 4, 6, and 8.
- [ ] Concatenate Mukbang segments and encode the result as one MP4.
- [ ] Handle sources shorter than ten minutes without crashing or producing invalid output.
- [ ] Validate codec, dimensions, duration, and audio/video stream presence.
- [ ] Skip invalid, failed, and over-budget outputs with explicit reasons.
- [ ] Write a manifest containing category, source ID, output path, duration, bytes, and status.
- [ ] Add unit tests for selection limits, deterministic seeds, budget boundaries, and duplicate IDs.
- [ ] Add tests for short Mukbang inputs, missing streams, conversion errors, and partial files.
- [ ] Run a dry-run against the current 94-entry playlist and report the projected count/size.
- [ ] Process the collection and verify the final total is strictly below 8 GiB.
- [ ] Copy the validated output library to the simulator and test offline launch and cycling.
- [ ] Update the device-copy documentation with the new output directory and manifest.
