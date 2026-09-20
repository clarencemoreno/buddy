# Buddy Player handoff for Ornith

Date: 2026-09-14  
Repository: `/Users/clycesbon/code/projects/buddy`  
Branch: `feature/caregiver-video-picker`

## Current state

Buddy Player is a SwiftUI iPad app with a JSON-backed approved playlist. The child flow advances and autoplays on tap or broad swipe. Caregivers have a floating scrollable picker. The exact voice command `next video` uses the current compatibility Speech implementation.

The first slow narration segment is integrated for YouTube ID `dWMERmTv5z0`. It is `BuddyPlayer/VoiceAssets/carlisle_dino_00m13.m4a`, played by singleton `NarrationPlayer` using native `AVAudioPlayer`, and stopped before next/select transitions and view disappearance.

## Limitations

- The YouTube path is not offline-capable.
- YouTube Premium downloads cannot be read by this app.
- Offline video requires app-owned MP4 files and `AVPlayer`/`AVQueuePlayer`. Offline mode must cycle only through local videos, wrap continuously, and never attempt YouTube playback.
- There is no XCUITest target currently; picker documentation was corrected so unverified tests are not reported as passing.
- Do not claim physical audio, offline, or gesture verification without evidence from the connected iPad.

## Required next work

Implement `changes/offline-media-and-narration/tasks.md` in order. First establish explicit offline mode and its local-only cyclic queue, then add local playback and preloading. Keep online fallback working outside offline mode. Do not generate voice assets on-device; bundle finished M4A assets.

## Verification

```bash
python3 -m json.tool BuddyPlayer/playlist.json >/dev/null
xcodebuild -project BuddyPlayer.xcodeproj -scheme BuddyPlayer -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5)' \
  -derivedDataPath /tmp/buddy-voice-build build
find /tmp/buddy-voice-build/Build/Products -name '*.m4a' -print
```

Read each applicable proposal, design, and task file before coding. Mark tasks complete only with evidence and record commands, exit status, changed files, and limitations in an implementation report. Preserve unrelated worktree changes.
