---
slug: cascade-retarget-2.0.0-M1
branch: cascade-retarget-2.0.0-M1
owner: cascade
status: in-progress
started: 2026-12-18
---

# Wave `cascade-retarget-2.0.0-M1` (retarget, edit: copyright)

Machine state: [`cascade-retarget-2.0.0-M1.json`](cascade-retarget-2.0.0-M1.json). Park reasons and decisions land here.

## Repos

- [ ] base-libraries
- [ ] reflect
- [ ] logging
- [ ] testlib
- [ ] dokka-tools
- [ ] tool-base
- [ ] ProtoTap
- [ ] compiler
- [ ] validation
- [ ] core-jvm-compiler
- [ ] base-types
- [ ] change
- [ ] time
- [ ] money
- [ ] core-jvm
- [ ] jdbc-storage
- [ ] gcloud-jvm
- [ ] delivery
- [ ] BuildSpeed

## Log

- 2026-12-18 — wave planned.
- 2026-12-18 — **parked** `BuildSpeed`: verify-only: its Spine versions live in .github/workflows/build.yml env (COMPILER/VALIDATION/CORE_JVM/CORE_JVM_COMPILER_VERSION), which the buildSrc pin step cannot edit; copyright commit 109fb5d kept on its wave branch for a hand-made PR once all four publish 2.0.0-M1
- 2026-12-18 — **parked** `gcloud-jvm`: Base 5973d35 emulates sub-microsecond nanos in Time.currentTime(); Datastore columns store microseconds, so DsRecordStorageTest.testPersistColumns fails and timestamp-column filters may miss records — needs a design decision
- 2026-12-18 — **parked** `core-jvm`: held for core-jvm#1829 (inclusive catch-up start; Base M1 sub-µs nanos make catch-up skip events on Datastore) — merge master in, rebuild, rerun pre-pr
- 2026-12-21 — resumed `core-jvm`.
- 2026-12-21 — **parked** `jdbc-storage`: deferred: timestamp-column issues (core-jvm#1829 dropped) — stays on snapshots until settled; continue the wave over it then
- 2026-12-21 — **parked** `gcloud-jvm`: deferred: timestamp-column issues (Base 5973d35 sub-µs nanos vs Datastore micros; core-jvm#1829 dropped) — stays on snapshots until settled; continue the wave over it then; ToolBase forces uncommitted in summit's checkout
- 2026-12-21 — **parked** `core-jvm`: held: waits until the timestamp-column issues are fixed and the PRs in gcloud-jvm/jdbc-storage are resolved; core-jvm may need updates too (core-jvm#1829 will not merge)
- 2026-12-22 — resumed `core-jvm`.
