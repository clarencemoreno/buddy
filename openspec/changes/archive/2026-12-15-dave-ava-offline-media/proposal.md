# Dave and Ava Offline Media

## Status

Archived — implementation merged; physical-iPad interaction verification remains pending

## Context and Motivation

The primary Buddy Player repository already supports app-owned local MP4 playback through `localVideo`, persisted `offlineMode`, `MediaResolver`, and native `AVPlayer`.

The Dave and Ava work has been completed in the `/Users/clycesbon/code/projects/buddy-mukbang` repository:

- 20 source videos are listed with titles and YouTube IDs.
- 10 are the top 10 popular videos found in the channel upload listing.
- 10 are the 10 most recent uploads.
- Every source was processed one at a time into a five-minute highlight where possible.
- All 20 outputs were validated as H.264/AAC, 640x360 MP4 files.
- The source downloads were removed after processing.
- Final outputs are approximately 329 MB.

This change defines how those existing outputs are integrated into the actual Buddy Player application without changing the local-media architecture already implemented in `/Users/clycesbon/code/projects/buddy`.

## Scope

This change covers:

- Translating Dave and Ava metadata into Buddy's `VideoItem` JSON schema.
- Adding explicit Dave and Ava category metadata.
- Deploying the 20 validated MP4 files to `Documents/offline_videos`.
- Filtering the caregiver picker in offline mode to playable Dave and Ava media.
- Cycling, wrapping, and selecting Dave and Ava local videos through `AVPlayer`.
- Updating the implementation checklist and verification evidence.

This change does not cover:

- Processing or downloading additional Dave and Ava videos.
- Reprocessing the existing validated 20 MP4 files.
- Online YouTube playback changes.
- Adding or changing the Mukbang, CoComelon, or ABC queues.

## Source of Truth

The Dave and Ava processing repository remains the source for generated media and manifests:

- `/Users/clycesbon/code/projects/buddy-mukbang/dave_ava_video_list.json`
- `/Users/clycesbon/code/projects/buddy-mukbang/dave_ava_playlist.json`
- `/Users/clycesbon/code/projects/buddy-mukbang/dave_ava_manifest.json`
- `/Users/clycesbon/code/projects/buddy-mukbang/offline_videos_dave_ava_640/`

The Buddy application source is `/Users/clycesbon/code/projects/buddy`.

## Requirements

- Add a `Dave and Ava` category to Buddy's explicit category model.
- Convert Dave and Ava playlist entries to JSON with `localVideo` filenames.
- Preserve each source title and YouTube ID in Buddy playlist metadata.
- Register all 20 MP4 filenames in the app-resolved offline library.
- Keep source order and preserve category order within the master playlist.
- In offline mode, include only the Dave and Ava entries that resolve to local MP4 files.
- In online mode, preserve existing YouTube behavior for entries that have a YouTube ID.
- Do not alter the existing local-media or Mukbang resolution behavior.
- Validate every MP4 for H.264 video, AAC audio, and 640x360 resolution before deployment.
- Copy files one batch at a time or as one direct existing-device-copy operation after installation.

## Acceptance Criteria

- `BuddyPlayer/playlist.json` contains all 20 Dave and Ava items.
- Every Dave and Ava item has `Dave and Ava` category metadata and a `localVideo` filename.
- All 20 MP4s exist in the app's `Documents/offline_videos` directory on the target iPad or in the simulator app sandbox.
- Offline mode filters to playable Dave and Ava and existing local media only.
- Next-video wraps cyclically within the offline queue.
- Caregiver selection starts only an eligible local item in offline mode.
- A new Dave and Ava item that cannot resolve locally does not cause a crash or remote fallback.
- Existing Mukbang and CoComelon offline behavior remains intact.
