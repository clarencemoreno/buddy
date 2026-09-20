# Caregiver narration requirements

## ADDED Requirements

### Requirement: Singleton native audio player narration
The system MUST provide a `@MainActor` singleton `NarrationPlayer` managing a single `AVAudioPlayer` instance configured for spoken audio session category with ducking/mixing options (`.mixWithOthers`). Narration assets MUST be pre-rendered, bundled M4A files.

#### Scenario: Playing matching narration
- **WHEN** a video with an approved narration segment (`ant_grasshopper` or `dWMERmTv5z0`) finishes initial video load and signals readiness
- **THEN** `NarrationPlayer` loads the bundled M4A audio asset and begins playback.

#### Scenario: Video without narration
- **WHEN** a video without an approved narration segment begins playback
- **THEN** `NarrationPlayer` remains stopped and performs no audio session activation.

### Requirement: Idempotent ready callbacks
Calling `NarrationPlayer.play(for:)` multiple times for the currently playing video ID MUST be idempotent. It MUST NOT restart playback from the beginning, recreate the `AVAudioPlayer`, or interrupt existing audio output.

#### Scenario: Duplicate or repeated onReady signals
- **WHEN** a video view triggers multiple `onReady` callbacks during playback
- **THEN** `NarrationPlayer` ignores redundant invocations and continues playing without audio stutter or restart.

### Requirement: Mandatory stop on transition and disappearance
The system MUST invoke `NarrationPlayer.shared.stop()` before initiating any playlist advancement, caregiver selection, view disappearance, or offline mode change. Narration audio MUST terminate before the new video is loaded.

#### Scenario: Child taps or swipes for next video
- **WHEN** a gross touch or swipe triggers `next()`
- **THEN** `NarrationPlayer.shared.stop()` is invoked immediately
- **AND** the audio player is torn down before video changing begins.

#### Scenario: Caregiver selects a video from picker
- **WHEN** a caregiver taps an approved video in `CaregiverVideoPickerView`
- **THEN** `NarrationPlayer.shared.stop()` is invoked immediately prior to transitioning.

#### Scenario: Player view disappears
- **WHEN** `PlayerView` disappears or is closed
- **THEN** `NarrationPlayer.shared.stop()` is invoked and the audio session is deactivated.
