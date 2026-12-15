# Dave and Ava Offline Integration Design

## Existing Architecture

Reuse the existing offline architecture. Do not introduce a second local playback or playlist system.

The current app uses:

- `VideoItem.localVideo: String?`
- `PlayerModel.offlineMode`
- `PlayerModel.activePlaylist`
- `MediaResolver.localURL(for:)`
- `MediaResolver.hasLocalMedia(for:)`
- `MediaResolver.importedVideoItems(matching:)`
- `LocalVideoPlayerView` backed by `AVPlayer`
- `CaregiverVideoPickerView`
- `Documents/offline_videos` for imported MP4 files

These components are already implemented in `BuddyPlayer/BuddyPlayerApp.swift`.

## Category Model

Add an explicit Dave and Ava category to `VideoItem.Category`.

```swift
case daveAndAva = "Dave and Ava"
```

Do not infer Dave and Ava membership from video titles once explicit metadata is available. Existing categories and their fallback behavior must remain backward compatible.

The Dave and Ava subcategories from `dave_ava_playlist.json`—Learning, Christmas, Animals, Movement and Play, Bedtime, and Seasonal—can be retained as display metadata or a caregiver-only grouping feature. They must not replace the top-level Buddy category without a separate explicit requirement.

## Playlist Schema

Each Dave and Ava entry in `BuddyPlayer/playlist.json` should use the app-compatible shape:

```json
{
  "id": "source-id",
  "title": "Friendly title",
  "youtubeID": "source-id",
  "category": "Dave and Ava",
  "color": "6BB8A8",
  "symbol": "music.note",
  "localVideo": "title [source-id].mp4"
}
```

Existing `VideoItem` decoding must remain backward compatible. `category` and `localVideo` should default safely when absent.

## Media Resolution

Keep the existing `MediaResolver` precedence:

1. `Documents/offline_videos/<localVideo>`
2. `Documents/<localVideo>`
3. Bundled app resource `<baseName>.mp4`

For Dave and Ava deployment, the source filename must match `dave_ava_playlist.json` exactly. Titles may be friendly or retained from the source manifest, but filenames remain the stable deployment key.

## Offline Queue

`PlayerModel.offlinePlaylist` must continue to derive local entries from the master playlist. Dave and Ava entries become eligible automatically after their MP4 files resolve.

Offline selection must:

- preserve source order;
- never include remote-only Dave and Ava entries;
- wrap from last to first;
- reject caregiver selection for unresolved local items;
- remain calm if the local library is empty.

Do not add any special Dave-and-Ava-only next-video logic.

## Device Deployment

Use the existing script:

```sh
scripts/push_offline_videos_to_device.zsh \
  /Users/clycesbon/code/projects/buddy-mukbang/offline_videos_dave_ava_640 \
  <device-identifier>
```

The script copies files to the app data container at `Documents/offline_videos`. It does not delete existing Mukbang or CoComelon files.

The app must be installed before the copy. Offline mode must be enabled by a caregiver after the restart or library refresh.

## Simulator Deployment

For deterministic testing, copy the directory into the simulator's app sandbox `Documents/offline_videos` or, if the app already has a directory discovery mechanism, copy it through the existing test/setup workflow.

The simulator test should not depend on network access.

## Failure Handling

An unresolved or corrupt Dave and Ava MP4 must follow existing `LocalPlaybackFailurePolicy` behavior:

- stop the player;
- show the child-safe video-unavailable panel;
- preserve broad-tap and swipe advance behavior;
- skip the unresolved item if selection or queue derivation logic can determine it is unavailable.

No YouTube fallback is allowed while `offlineMode` is true.

## Verification

Required checks:

1. JSON manifest/playlist syntax.
2. Count and uniqueness of Dave and Ava entries.
3. Filename existence for all 20 entries.
4. H.264/AAC/640x360 and successful decode for all 20 files.
5. Xcode build and unit tests.
6. Simulator offline launch and cycling.
7. Physical iPad copy and airplane-mode cycling.
