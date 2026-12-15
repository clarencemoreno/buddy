# Dave and Ava offline playback requirements

## ADDED Requirements

### Requirement: Dave and Ava category metadata

The system MUST represent Dave and Ava as an explicit Buddy playlist category.

#### Scenario: Decoding Dave and Ava playlist entries

- **WHEN** a playlist item has `"category": "Dave and Ava"`
- **THEN** the item decodes into the explicit Dave and Ava category
- **AND** the item remains backward-compatible with legacy playlist entries.

### Requirement: Dave and Ava local media schema

Every deployed Dave and Ava playlist entry MUST include the exact validated MP4 filename in `localVideo`.

#### Scenario: Resolving a Dave and Ava MP4

- **WHEN** a Dave and Ava item has `localVideo` set to a valid 640x360 H.264/AAC MP4 filename
- **AND** that filename exists in `Documents/offline_videos`
- **THEN** `MediaResolver` resolves the item to a playable local URL.

#### Scenario: Missing Dave and Ava MP4

- **WHEN** a Dave and Ava item declares a filename that is absent or cannot be resolved
- **THEN** the item is excluded from the offline queue
- **AND** the app does not fall back to YouTube while offline.

### Requirement: Dave and Ava offline queue

When offline mode is active, Dave and Ava items with resolved local media MUST participate in the existing derived local queue.

#### Scenario: Next video through Dave and Ava

- **WHEN** the child triggers next through tap, swipe, voice, or end-of-video
- **AND** the next active item is Dave and Ava local media
- **THEN** the app renders it with native `AVPlayer`
- **AND** zero `WKWebView` or YouTube loads occur.

#### Scenario: Dave and Ava queue wraps

- **WHEN** the child advances past the last local Dave and Ava item
- **THEN** playback continues at the next item according to the master local queue order
- **AND** the queue wraps cyclically from the final item to the first.

### Requirement: Caregiver Dave and Ava picker

The caregiver picker MUST identify Dave and Ava items in a category and respect offline eligibility.

#### Scenario: Opening the picker in offline mode

- **WHEN** a caregiver opens the picker while offline mode is active
- **THEN** Dave and Ava rows appear only for resolved local MP4s
- **AND** the currently playing item is highlighted.

#### Scenario: Selecting a Dave and Ava item offline

- **WHEN** a caregiver selects a resolved Dave and Ava local item
- **THEN** the player transitions to that item through the guarded active-queue selection path.

#### Scenario: Selecting an unavailable Dave and Ava item

- **WHEN** a Dave and Ava item is unresolved or corrupt
- **THEN** the item is unavailable or rejected for offline selection
- **AND** the current playing item remains unchanged.

### Requirement: Dave and Ava media format

Every final Dave and Ava MP4 deployed to the app MUST be an iPad-compatible local video.

#### Scenario: Format validation

- **WHEN** a Dave and Ava MP4 is validated
- **THEN** it contains H.264 video
- **AND** it contains AAC audio
- **AND** it has 640x360 video dimensions
- **AND** it completes a full decode pass.
