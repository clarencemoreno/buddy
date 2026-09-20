# Offline playback requirements

## ADDED Requirements

### Requirement: Backward-compatible local media schema
The system MUST support an optional `localVideo` string property in `VideoItem` representing a bundled or local media asset filename. Deserialization of existing playlists omitting `localVideo` MUST succeed with `localVideo == nil` without data loss or schema rejection.

#### Scenario: Decoding legacy playlist item
- **WHEN** a JSON playlist item without `localVideo` is decoded
- **THEN** decoding succeeds and `localVideo` is initialized to `nil`.

#### Scenario: Decoding local media playlist item
- **WHEN** a JSON playlist item with `"localVideo": "ant_grasshopper.mp4"` is decoded
- **THEN** decoding succeeds and `localVideo` matches the filename string.

### Requirement: Persisted offline mode and non-mutating queue derivation
The system MUST provide an explicit `offlineMode` boolean setting persisted in `UserDefaults` and accessible exclusively within caregiver controls. When `offlineMode` is active, `PlayerModel` MUST derive `offlinePlaylist` by filtering items where `MediaResolver.hasLocalMedia(for:) == true`, preserving the exact original source order of the master playlist.

#### Scenario: Switching to offline mode
- **WHEN** a caregiver toggles `offlineMode` to true
- **THEN** `activePlaylist` contains only locally playable videos in their original sequence
- **AND** the preference is saved to `UserDefaults`.

#### Scenario: Advancing within offline queue
- **WHEN** the child triggers `next` via tap, swipe, or ended event in offline mode
- **THEN** playback advances to the next local video in `offlinePlaylist`
- **AND** wraps cyclically from the last local video back to the first local video.

### Requirement: Strict offline network isolation
When `offlineMode` is active, the system MUST NEVER instantiate, load, or evaluate `WKWebView` or YouTube embed URLs. All playback MUST be routed through native `AVPlayer` / `AVPlayerLayer`.

#### Scenario: Playback while offline
- **WHEN** a local video plays in offline mode
- **THEN** `LocalVideoPlayerView` with `AVPlayer` renders the media
- **AND** zero network requests or YouTube iframe loads are issued.

### Requirement: Local preloading via AVQueuePlayer
The system MUST maintain an `AVQueuePlayer` instance in `LocalMediaPreloader` to preroll and warm the upcoming local video asset in the active queue before transition.

#### Scenario: Preloading next local asset
- **WHEN** playback begins on the current local video
- **THEN** `LocalMediaPreloader` loads and prerolls the succeeding local asset in the queue at volume zero.

### Requirement: Calm empty local library state
When `offlineMode` is active and `offlinePlaylist` contains zero playable local videos, the app MUST display a calm empty state view explaining that offline videos are unavailable, without crashing, looping, or attempting remote fallback.

#### Scenario: Offline mode with no local media
- **WHEN** `offlineMode` is active and no items have local video assets
- **THEN** `EmptyLocalLibraryView` is displayed
- **AND** gross child touch or swipe events safely no-op.

### Requirement: Caregiver picker offline availability indicators
`CaregiverVideoPickerView` MUST display visual indicators distinguishing local offline-ready media from remote-only media. When `offlineMode` is active, remote-only media MUST be disabled and non-selectable.

#### Scenario: Caregiver selecting media offline
- **WHEN** a caregiver attempts to select a remote-only item in offline mode
- **THEN** the selection is rejected and the current playing item remains unchanged.

#### Scenario: Caregiver selecting local media offline
- **WHEN** a caregiver selects an offline-ready item in offline mode
- **THEN** the player transitions to the selected local item and updates queue index.
