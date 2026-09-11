# Implementation tasks

- [ ] Add optional caregiver voice-control setting, disabled by default.
- [ ] Request microphone and speech-recognition permissions only when enabled.
- [ ] Implement `SpeechAnalyzer` and `SpeechTranscriber` recognition for “Next video”.
- [ ] Check/install required on-device speech assets with `AssetInventory`.
- [ ] Add availability checks for the minimum supported iOS version.
- [ ] Decide and document the legacy `SFSpeechRecognizer` fallback path, if required.
- [ ] Add confidence threshold and 3-second cooldown.
- [ ] Duck video audio while listening.
- [ ] Connect recognition to the existing next-video/autoplay action.
- [ ] Add a calm listening indicator and permission/availability error state.
- [ ] Log command outcome locally without storing audio.
- [ ] Run end-to-end simulator/device tests for recognized, rejected, and repeated commands.
