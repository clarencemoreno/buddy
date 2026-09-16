# Add deterministic offline-cycle coverage

## Why

The child playback flow must cycle only through available local videos when offline mode is enabled. This first autonomous task establishes a small regression test before behavior changes are delegated.

## Scope

Add deterministic unit coverage for offline playlist filtering, wraparound selection, and the empty-offline-library case. Do not change production playback behavior, playlist content, media files, or the Xcode project structure.

## Acceptance criteria

- Tests prove only local items appear in offline mode.
- Tests prove next-video selection wraps from the last local item to the first.
- Tests prove an empty local library does not select or play a remote item.
- Existing Buddy tests/build checks pass.
- Ornith reports progress and final results through the A2A task channel and commits only this scoped change.
