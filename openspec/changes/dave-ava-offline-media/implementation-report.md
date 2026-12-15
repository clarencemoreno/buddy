# Dave and Ava offline integration implementation report

Date: 2026-12-15

## Summary

The Dave and Ava playlist and category metadata have been integrated into the primary Buddy Player repository.

Implemented:

- Added `Dave and Ava` to `VideoItem.Category`.
- Added backward-compatible `category` decoding with title-based fallback.
- Added optional `daveAvaCategory` metadata.
- Added all 20 Dave and Ava entries to `BuddyPlayer/playlist.json`.
- Added exact `localVideo` filenames to all 20 entries.
- Preserved source YouTube IDs for online fallback.
- Added a Dave and Ava category assertion to `BuddyPlayerTests/BuddyPlayerTests.swift`.
- Verified all 20 source MP4s with `ffprobe` and a full `ffmpeg` decode pass.

## Changed files

- `BuddyPlayer/BuddyPlayerApp.swift`
- `BuddyPlayer/playlist.json`
- `BuddyPlayerTests/BuddyPlayerTests.swift`
- `openspec/changes/dave-ava-offline-media/`

## Verification

### Source inventory

Verified:

- Popular count: 10
- Recent count: 10
- Combined unique count: 20
- Popular/recent overlap: 0
- Playlist IDs match source inventory: true
- Manifest IDs match source inventory: true
- All 20 playlist local files exist
- All 20 manifest output files exist

### Playlist

Verified with:

```sh
python3 -m json.tool BuddyPlayer/playlist.json >/dev/null
```

Result:

- Total playlist entries: 114
- Dave and Ava entries: 20
- Unique Dave and Ava IDs: 20
- Dave and Ava entries missing `localVideo`: 0

### Media format

Verified all 20 MP4 files with `ffprobe`:

- H.264 video
- AAC audio
- 640x360 video dimensions

Every file also completed `ffmpeg -v error -i <file> -f null -`.

Validated file count: 20

Validated library size: 345048986 bytes (approximately 329 MB)

### Buddy build

```sh
xcodebuild -project BuddyPlayer.xcodeproj \
  -scheme BuddyPlayer \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/buddy-dave-ava-build \
  build CODE_SIGNING_ALLOWED=NO
```

Result: `** BUILD SUCCEEDED **`

### Test execution limitation

The concrete XCTest run could not start because the installed CoreSimulator framework is out of date:

- CoreSimulator 1171.7.0 is older than the Xcode-required build 1174.21.0.
- `xcodebuild test` requires a concrete iOS Simulator device.

No passing simulator/test result is claimed.

## Remaining work

The remaining OpenSpec tasks require the simulator or physical iPad:

- Copy the 20 MP4 files into `Documents/offline_videos`.
- Verify offline mode filtering and cycling.
- Verify caregiver category selection.
- Verify playback on the physical iPad in airplane mode.

## Physical iPad deployment evidence

Date: 2026-12-15

Target: Kaehline’s iPad 10

Device UDID: `00008101-001E60983483001E`

Completed:

- iPad pairing/trust succeeded.
- Buddy Player was confirmed installed as `com.buddy.player`, version `0.1`, bundle version `1`.
- Updated Buddy app was built for `iphoneos` and signed for the physical iPad.
- Updated app bundle was installed and launched on the iPad.
- 20 Dave and Ava MP4 files were copied to `Documents/offline_videos`.
- Verified iPad app container download contained 93 MP4 files total.
- Verified 20 of those MP4 files matched Dave and Ava titles.
- Verified Dave and Ava iPad payload size: 345048986 bytes.

Pending in-device interaction:

- Enable Offline mode in caregiver settings.
- Confirm all 20 Dave and Ava titles appear.
- Play and cycle at least three Dave and Ava items.
- Verify airplane-mode playback.
- Confirm Mukbang and CoComelon local items remain available.
