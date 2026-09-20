# Design Decisions & Invariants: Offline Media and Narration

## Architecture Overview
`PlayerModel` serves as the single source of truth for queue indexing, playback lifecycle, and transition gating. Rendering responsibility is decoupled into `LocalVideoPlayerView` (native `AVPlayer`/`AVPlayerLayer`) and `YouTubePlayerView` (`WKWebView`), coordinated by `MediaResolver`. Spoken audio is governed by a dedicated `@MainActor` singleton `NarrationPlayer`.

```
                    ┌─────────────────────────┐
                    │       PlayerModel       │
                    │ (offlineMode, cooldown) │
                    └────────────┬────────────┘
                                 │
                 ┌───────────────┴───────────────┐
                 ▼                               ▼
       [ offlineMode == true ]         [ offlineMode == false ]
                 │                               │
       ┌─────────┴─────────┐           ┌─────────┴─────────┐
       ▼                   ▼           ▼                   ▼
LocalMediaPreloader   LocalVideoView  VideoPreloader   YouTubePlayerView
 (AVQueuePlayer)       (AVPlayer)       (WKWebView)       (WKWebView)
```

---

## Rationale & "Why" on Design Decisions

### 1. Why `localVideo: String?` in `VideoItem` Schema
- **Decision:** Add an optional `localVideo` property to `VideoItem` defaulting to `nil`, alongside existing `youtubeID`.
- **Why:** 
  - **Backward Compatibility:** Guarantees existing `playlist.json` entries without `localVideo` continue decoding without error or migration scripts.
  - **Dual-Mode Hybrid Capability:** Allows individual video items to declare both a remote YouTube stream and an app-owned local asset, providing seamless offline fallbacks.

### 2. Why Dedicated `MediaResolver` Abstraction
- **Decision:** Encapsulate file resolution and asset presence checks inside `MediaResolver.localURL(for:)` rather than within SwiftUI view bodies.
- **Why:** 
  - Decouples UI rendering from bundle/filesystem access.
  - Ensures a single, audited place resolves assets, checking both base filenames and extension-stripped resources in `Bundle.main` and sandbox storage.

### 3. Why Caregiver-Only Persisted `offlineMode`
- **Decision:** Persist `offlineMode` via `UserDefaults.standard` and restrict toggling strictly to the `CaregiverView` sheet.
- **Why:**
  - **Accidental Escape Prevention:** The target child user navigates via broad multi-touch gestures and whole-hand swipes. Child controls must never expose settings toggles.
  - **Airplane-Mode Resilience:** Persisting to `UserDefaults` ensures that launching the app directly in airplane mode retains offline mode immediately without waiting for network timeouts.

### 4. Why Non-Mutating `offlinePlaylist` Derivation
- **Decision:** Derive `offlinePlaylist` as a computed filter over `playlist` where `MediaResolver.hasLocalMedia(for:) == true`.
- **Why:**
  - **Preserves Source Curation:** Never mutates or destructively splices the master approved playlist.
  - **Stable Order & Predictability:** When switching between offline and online modes, the relative order of curated videos remains identical, preventing cognitive disorientation for the child.

### 5. Why Strict Elimination of `WKWebView` in Offline Mode
- **Decision:** When `offlineMode` is active, completely prevent the creation or loading of `WKWebView` / YouTube iframes.
- **Why:**
  - **No Failed Connection Loops:** Prevents WebKit timeout errors, blank rendering artifacts, or system alerts.
  - **Battery & Privacy:** Eliminates background Google tracking scripts and unnecessary network stack polling when disconnected.

### 6. Why `AVQueuePlayer` for Local Preloading
- **Decision:** Use `AVQueuePlayer` inside `LocalMediaPreloader` to retain the next local `AVPlayerItem` at volume zero. Avoid `preroll(atRate:)` during mode transitions because cancelling a pending preroll can raise an Objective-C exception on the simulator/device.
- **Why:**
  - **Zero-Latency Transitions:** Eliminates audio/video startup lag when advancing videos. Instantaneous visual transition is essential for children with sensory sensitivities.
  - **Resource Efficiency:** Preloads only the immediate next video item rather than keeping multiple heavy video players in memory.

### 7. Why Native `AVAudioPlayer` Singleton for Narration
- **Decision:** Implement `NarrationPlayer` as a `@MainActor` singleton wrapping `AVAudioPlayer`, separate from the video track.
- **Why:**
  - **Single-Channel Discipline:** Guarantees that only one narration stream can play at any time, eliminating echo or overlapping voices.
  - **Independent Volume & Ducking:** Uses `.spokenAudio` category with `.mixWithOthers`, allowing the soothing caregiver voiceover to sit cleanly on top of the video's musical audio.
  - **Clean Handoff:** Allows narration to be explicitly stopped prior to video transitions.

### 8. Why Idempotent Ready Callbacks
- **Decision:** Guard `NarrationPlayer.play(for:)` with `guard playingVideoID != videoID || player?.isPlaying != true else { return }`.
- **Why:**
  - Both `AVPlayer` status observations and `WKWebView` navigation delegates can emit multiple asynchronous readiness notifications during initial load.
  - Making `play(for:)` strictly idempotent prevents audio stutter, audio session restarts, or narration desynchronization.

### 9. Why Calm Empty-State View
- **Decision:** Render `EmptyLocalLibraryView` when `offlineMode` is true and `offlinePlaylist.isEmpty`.
- **Why:**
  - Prevents fatal array out-of-bounds crashes or frozen black screens when offline mode is enabled on an installation that has not yet bundled or downloaded local videos.
  - Provides a soothing visual notice and actionable caregiver instructions.
