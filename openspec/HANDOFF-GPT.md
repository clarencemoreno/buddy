# Handoff to GPT: Voice Fast-Forward & Phase 3 Roadmap

Date: 2026-09-20  
Branch: `main` (pushed to `origin/main` at `https://github.com/clarencemoreno/buddy.git`)

---

## 1. What Was Completed & Merged into `main`

1. **Voice Fast Forward Command & Seeking**:
   - `VoiceCommandController` listens for “fast forward”, “forward”, “skip forward”, etc., with a 3s cooldown.
   - Posts `.buddyFastForwardRequested` (handled by `AVPlayer` in `LocalVideoPlayerView` for offline media).
   - In `CaregiverView`, added persisted `fastForwardInterval` stepper (5–120s, default 30s) under `UserDefaults`.
   - Clamps seek cleanly to video duration (`min(currentTime + interval, duration)`).

2. **Visual Feedback Refinement**:
   - The top status pill in `PlayerView` now stays static (`🎤 Listening for caregiver`) without echoing raw spoken speech.
   - When an authorized command is recognized, a distinct visual badge (`⏩ Fast Forward` or `⏭ Next Video`) appears and automatically fades away after 2 seconds.

3. **Caregiver Settings UI Fixes**:
   - Added a `Done` toolbar button to dismiss the settings sheet.
   - Added bottom padding spacer so controls and steppers aren't cut off or obscured in simulator/iPad views.

4. **Testing & Infrastructure**:
   - Added `BuddyPlayerTests` with 18 unit tests (voice parser normalization, seek clamping, bounds, persistence, offline cycle, schema compatibility). **18/18 tests pass**.
   - Created `.gitignore` excluding caches, logs, xcuserdata, and large offline video directories.
   - Merged changes into `main` and created private GitHub repo `clarencemoreno/buddy`.

---

## 2. What's Left / Open Items for GPT

1. **YouTube Embed Fast-Forward Seeking Verification**:
   - In `LocalVideoPlayerView` (offline mode), `AVPlayer.seek(to:)` handles seeking smoothly.
   - In `YouTubePlayerView` (online mode), seeking currently relies on a postMessage ping-pong:
     ```javascript
     f.contentWindow.postMessage(JSON.stringify({event:'command',func:'getCurrentTime',args:[]}), '*');
     ```
     `getCurrentTime` via raw postMessage to the iframe embed can fail to return `d.info` depending on origin and listener status. If fast-forward doesn't seek on online YouTube videos on device:
     - **Fix**: Initialize the player using the official YouTube Iframe API (`YT.Player`) or expose `window.player.seekTo(window.player.getCurrentTime() + offset, true)`, eliminating the postMessage return hop.

2. **Phase 3 Voice Category Selection** (`openspec/changes/phase-3-next-video-voice/tasks.md`):
   - Category metadata is already defined on `VideoItem` (`.cocomelon`, `.food`, `.abc`).
   - Implement voice command recognition for:
     - “Cocomelon” -> plays CoComelon video.
     - “Food” -> plays Mukbang Kautol video.
     - “ABC” -> plays ABC video.
   - In offline mode, filter categories to locally available videos only before autoplay.

3. **Mukbang 5-Minute Highlight Offline Videos**:
   - **Where they are located**:
     - On disk in the dedicated worktree directory:
       `/Users/clycesbon/code/projects/buddy-mukbang/offline_videos_ios_640/`
     - All 30 files are named after their YouTube ID (e.g., `ULWgHwlyHP8.mp4`, `zLVSPaP3QWo.mp4`, `Xim5dvQB8hA.mp4`, etc.), totaling ~393 MB.
     - The validation manifest and pipeline scripts are in `/Users/clycesbon/code/projects/buddy-mukbang/` and committed on branch `gemini/mukbang-offline-pipeline`:
       - Manifest: `mukbang_manifest.json` (all 30 marked `status: "success"`, ~300.02s each).
       - Pipeline runner: `scripts/process_mukbang.py` & `scripts/download_and_process_mukbang.py`.
   - **Why they weren't committed to Git**:
     - `.gitignore` purposefully excludes `offline_videos*` and `.mp4` payloads to avoid bloating the git repository with hundreds of megabytes/gigabytes of binary media.
   - **How they are loaded onto the iPad**:
     - The app's `MediaResolver` resolves offline videos from the app's sandboxed `Documents/offline_videos` folder.
     - To push all 30 videos to the connected physical iPad (`11C308F0-2E07-5448-8C5C-9D1C105FB0E7`), run:
       ```bash
       ./scripts/push_offline_videos_to_device.zsh /Users/clycesbon/code/projects/buddy-mukbang/offline_videos_ios_640 11C308F0-2E07-5448-8C5C-9D1C105FB0E7
       ```
     - For simulator testing, copy the files directly into the simulator's app sandbox `Documents/offline_videos/`.

4. **On-Device Physical iPad Validation**:
   - Run on `Kaehline’s iPad 10` (`11C308F0-2E07-5448-8C5C-9D1C105FB0E7`) to confirm microphone permission flow and audio ducking behavior in real room conditions.

