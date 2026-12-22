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
- 2026-12-22 — `validation`: recorded the green CI build of validation#350 at `6aa1e00b98` as the wave build (header commits and the Code Embedding mirror step; the local build ran at `0707335574`).
- 2026-12-22 — resumed `jdbc-storage`.
- 2026-12-22 — resumed `gcloud-jvm`.
- 2026-12-22 — `jdbc-storage`, `gcloud-jvm`: resumed; merged master (#189 / #215) into the wave branches (`e428848a` / `e7a3b966`), pulled config `6bab222` keeping the `M1` pins, committed gcloud-jvm's ToolBase forces (`c1f35e03`); clean builds green. spine-code-review APPROVE. dependency-audit REQUEST CHANGES, not acted on: (1) ToolBase family mixed `.461`/`M1` — the review traced it as conflict-free, forcing the `M1`-only modules down would downgrade what `compiler-api` M1 needs; (2) CoreJvm Compiler `dogfoodingVersion` `.132` — wave-wide, final report; (3) `M1` artifacts unpublished — wave order. Nit left: `c1f35e03`'s message swaps the two requested versions (the code comment is right; fixing it would rewrite history across a merge).
- 2026-12-22 — `gcloud-jvm` (`5b305d55`), `core-jvm-compiler` (`cadf28929b`): added the Google Central mirror step to the repo-owned workflows (`build-on-*-gcloud.yml`, `performance-test.yml`) that `config/pull` does not update; rebuilt both. `compiler` gets the same fix in its own PR (its wave PR had merged).
