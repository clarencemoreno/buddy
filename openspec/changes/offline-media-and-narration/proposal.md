# Offline Media and Caregiver Narration

## Status
In review — narration temporarily disabled during local video validation.

## Context & Motivation
BuddyPlayer is designed for a young child who relies on predictable, calming video playback triggered by simple gross touches or swipes. When internet connectivity is absent (e.g. travel, airplane mode, or rural areas), the previous YouTube-based architecture would fail closed into blank screens, WebKit error loops, or network timeouts, resulting in frustration and sensory distress. Furthermore, YouTube Premium downloads cannot be programmatically accessed by third-party iOS applications due to sandbox and DRM restrictions.

To deliver true offline resilience, BuddyPlayer requires app-owned local MP4 media files, deterministic local cycling, zero network leaks, and synchronized calming caregiver narration.

## What Changes
1. **Schema Evolution:** Introduces an optional `localVideo: String?` property to `VideoItem` without mutating or breaking existing JSON schemas.
2. **Explicit Persisted Offline Mode:** Adds an explicit `offlineMode` setting controlled solely by caregivers and persisted across app restarts via `UserDefaults`.
3. **Derived Local Queue:** Filters the approved master playlist into `offlinePlaylist` preserving original curated source order.
4. **Strict Network Isolation:** Completely suppresses `WKWebView` and YouTube embeds when offline, routing all video rendering through native `AVPlayer`.
5. **AVQueuePlayer Preloading:** Leverages `AVQueuePlayer` to warm and preroll the next local video for instantaneous zero-latency advancement.
6. **Caregiver Guardrails:** Highlights offline availability with badges (`Offline ready` vs `Remote only`) and disables remote-only selections while offline.
7. **Calm Empty-State View:** Renders an explanatory, comforting empty-state message if offline mode is active without bundled local assets.
8. **Narration Governance & Idempotency:** Integrates single-channel native `AVAudioPlayer` narration, stops audio before all transitions, and prevents desync from redundant readiness callbacks.

## Key Outcomes & Operational Impact
- **Deterministic Disconnected Playback:** Children can continuously advance through local approved videos with zero network dependency.
- **Zero Accidental Online Leaks:** No WebKit instances or network requests are created during offline sessions.
- **Immediate Sensory Feedback:** Next-video transitions occur instantly without buffering spinner stalls due to `AVQueuePlayer` preloading.
- **Clean Fallback:** Preserves full online YouTube functionality when `offlineMode` is disabled.
