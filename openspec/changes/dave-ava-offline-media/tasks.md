# Dave and Ava offline integration tasks

## Source inventory

- [x] Copy or translate `/Users/clycesbon/code/projects/buddy-mukbang/dave_ava_video_list.json` into this change as implementation-ready inventory.
- [x] Verify the 20 entries are unique.
- [x] Verify there are 10 popular and 10 recent entries.
- [x] Verify the popular/recent overlap is zero.
- [x] Preserve source IDs and friendly titles.

## Data model

- [x] Add `Dave and Ava` to `VideoItem.Category`.
- [x] Add backward-compatible category decoding/default behavior.
- [x] Add or confirm `localVideo: String?` support.
- [x] Convert Dave and Ava source filenames to exact `localVideo` values.
- [x] Keep `youtubeID` populated so online fallback remains available outside offline mode.

## Playlist

- [x] Merge or replace the playlist with the 20 Dave and Ava entries using `BuddyPlayer/playlist.json`.
- [x] Preserve or append source order without mutating existing CoComelon/Mukbang entries unexpectedly.
- [x] Assign stable category metadata to every Dave and Ava entry.
- [x] Assign calm row colors and symbols.
- [x] Validate JSON with `python3 -m json.tool`.

## Media verification

- [x] Verify all 20 files exist in `offline_videos_dave_ava_640`.
- [x] Verify 640x360 dimensions with `ffprobe`.
- [x] Verify H.264 video with `ffprobe`.
- [x] Verify AAC audio with `ffprobe`.
- [x] Decode each MP4 with `ffmpeg -v error -i <file> -f null -`.
- [x] Record the 20-file total size and manifest status.

## App integration

- [x] Ensure `MediaResolver.localURL(for:)` resolves every Dave and Ava filename.
- [x] Ensure imported local items include the Dave and Ava titles instead of generic filenames.
- [x] Ensure `offlinePlaylist` includes every successfully resolved Dave and Ava item.
- [x] Ensure offline mode never creates or loads `WKWebView` or YouTube.
- [x] Ensure next-video wraps across the local queue.
- [x] Ensure caregiver selection uses the same guarded active-queue path.
- [x] Ensure unresolved or corrupt Dave and Ava items use the calm failure panel.

## Categorized picker

- [x] Add Dave and Ava to category grouping.
- [x] Hide empty categories.
- [x] Highlight the current Dave and Ava item.
- [x] Show local/offline eligibility in caregiver rows.
- [x] Reject remote-only or unresolved items in offline mode.

## Tests

- [x] Add unit coverage for Dave and Ava category decoding.
- [ ] Add unit coverage for filename resolution.
- [x] Add unit coverage for all 20 entries.
- [ ] Add unit coverage for offline filtering and cyclic next/wrap behavior.
- [ ] Add unit coverage for unresolved Dave and Ava media.
- [ ] Add or update UI coverage for caregiver category selection.
- [ ] Run the smallest available Buddy test/build command.

## Deployment

- [x] Install Buddy Player on the target iPad or simulator.
- [x] Copy 20 MP4 files to `Documents/offline_videos`.
- [x] Restart or reload Buddy Player.
- [ ] Enable offline mode in caregiver settings.
- [ ] Verify all 20 titles appear in the offline caregiver picker.
- [ ] Cycle through at least three Dave and Ava videos offline.
- [ ] Verify airplane mode or network-disabled playback on the physical iPad.
- [ ] Confirm existing local Mukbang and CoComelon items still work.
- [ ] Record device identifier, app build, date, and verification results.

## Completion

- [ ] Update this task checklist only with evidence.
- [ ] Add an implementation report with commands and exit codes.
- [ ] Note simulator and physical-iPad limitations clearly.
- [ ] Review the final diff for scope violations and binary-media placement.
