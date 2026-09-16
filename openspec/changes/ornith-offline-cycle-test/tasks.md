# Tasks

- [ ] Inspect the existing offline playlist/model and test target; report the exact files that will be touched before editing.
- [ ] Add deterministic tests for local-only filtering, cyclic next selection, and empty offline media.
- [ ] Run the JSON validation and Xcode test/build commands; capture exit codes and relevant output.
- [ ] Review the diff for scope violations and confirm no production playback, playlist, media, or project-file changes.
- [ ] Commit the task on an isolated branch with message `test: cover Buddy offline playlist cycling`.
- [ ] Send A2A progress updates and a final report containing commit SHA, files changed, tests, and limitations.
