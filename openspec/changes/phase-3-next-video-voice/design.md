# Design

## Recognition engine

The primary implementation uses the current native Speech framework:

```text
CaptureInputSequenceProvider
        ↓
SpeechAnalyzer actor
        ↓
SpeechTranscriber results AsyncSequence
        ↓
exact normalized phrase match: “next video”
```

`SpeechAnalyzer` owns the analysis session and is isolated as an actor. UI state is exposed through a `@MainActor` controller. Recognition output is treated as transient text; microphone buffers and recordings are never persisted.

The app checks locale support and required speech assets before listening. If the modern API is unavailable on a device, the feature remains disabled or uses a separately documented compatibility implementation.

## Command policy

Only the normalized phrase `next video` is actionable. Partial, unrelated, or low-confidence results are ignored. A successful command calls the existing singleton-controlled next-video action, which performs the normal transition and autoplay.
