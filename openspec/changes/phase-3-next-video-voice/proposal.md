# Phase 3: Voice playback and category commands

## Status

Proposed

## Scope

Add optional caregiver-configured voice commands:

```text
Next video
```

```text
Fast forward
```

```text
Cocomelon
Food
ABC
```

When recognized above the configured confidence threshold, “Next video” advances exactly one approved video and autoplays it. “Fast forward” seeks the current video forward by a caregiver-configured interval, defaulting to 30 seconds. Category commands select and autoplay a video from the requested category: “Cocomelon” selects CoComelon, “Food” selects Mukbang Kautol, and “ABC” selects an ABC video.

## Native API decision

Use Apple’s modern Speech framework APIs as the primary path:

- `SpeechAnalyzer`
- `SpeechTranscriber`
- `CaptureInputSequenceProvider`
- Swift concurrency and `AsyncSequence`

Use availability checks and a compatibility fallback only where the target iPad cannot support the modern APIs. Do not make `SFSpeechRecognizer` the primary design.

## Constraints

- Disabled by default until configured.
- Child speech is never required.
- Prefer on-device recognition.
- Cloud recognition requires explicit caregiver opt-in.
- No audio recordings are stored.
- Apply a 3-second cooldown after recognition.

## Acceptance criteria

- “Next video” advances exactly one playlist item.
- The next item autoplays.
- Low-confidence or unrelated speech does nothing.
- Repeated recognition during cooldown does not advance again.
- Voice control can be disabled without affecting tap-to-next.
- Fast-forward interval is configurable in the caregiver menu and defaults to 30 seconds.
- Fast-forward clamps safely at the end of the current video and never crashes when duration is unavailable.
- Category commands select only videos from their matching category and autoplay them.
- Category commands work in offline mode using only locally available videos.
- The app handles unsupported speech APIs or unavailable on-device assets without crashing.
