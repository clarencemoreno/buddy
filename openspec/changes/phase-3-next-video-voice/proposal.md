# Phase 3: Next video voice command

## Status

Proposed

## Scope

Add one optional caregiver voice command:

```text
Next video
```

When recognized above the configured confidence threshold, the app advances to the next approved video and autoplays it. No other voice commands are included in this phase.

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
- The app handles unsupported speech APIs or unavailable on-device assets without crashing.
