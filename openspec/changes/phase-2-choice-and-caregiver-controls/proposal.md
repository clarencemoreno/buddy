# Phase 2: Choice and caregiver controls

## Status

Deprecated — 2026-09-11

## Decision

Phase 2 is intentionally skipped for the current prototype. Its prompt, Stop/Play control, playlist editing, and expanded caregiver settings are not active implementation targets. These files remain as historical design context.

## Why

Phase 1 proves that the child can move to the next approved video by tapping. The next requirement is to give the child simple communication choices and give the caregiver control over the approved playlist and accessibility behavior.

## Scope

- Add a large Yes/No choice prompt: “Do you want another video?”
- Add child-accessible Stop / All Done behavior.
- Add configurable prompt timeout with a calm default.
- Allow caregivers to add, remove, reorder, and edit approved playlist entries.
- Persist caregiver settings and playlist changes locally.
- Preserve tap-to-next, autoplay, parent gate, and local-only logs.

## Out of scope

- Cry detection
- Voice or remote control
- Cloud accounts or uploads
- Narration and local LLM processing
- Importing YouTube Premium downloads

## Success criteria

1. A caregiver can open settings only through the parent gate.
2. A caregiver can manage the local approved playlist.
3. A prompt presents large, readable Yes and No targets.
4. Yes advances to the next approved video and autoplays it.
5. No stops playback and shows a calm completion state.
6. An unanswered prompt follows the configured timeout behavior.
