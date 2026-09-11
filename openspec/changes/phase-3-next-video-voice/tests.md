# Verification matrix

## Automated/testable behavior

| Input | Expected result |
|---|---|
| `Next video` | Advance exactly once and autoplay |
| `next video` | Advance exactly once and autoplay |
| `Next video.` | Advance exactly once and autoplay |
| `next` | Ignore |
| `change video` | Ignore |
| `I do not want the next video` | Ignore |
| repeated `Next video` inside 3 seconds | Ignore subsequent command |

## Device verification

On a physical iPad, verify microphone permission, on-device recognition availability, listening indicator, exact command recognition, next-video autoplay, and no audio recording persistence.
