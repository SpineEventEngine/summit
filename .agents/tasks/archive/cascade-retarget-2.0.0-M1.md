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

- [x] base-libraries
- [x] reflect
- [x] logging
- [x] testlib
- [x] dokka-tools
- [x] tool-base
- [x] ProtoTap
- [x] compiler
- [x] validation
- [x] core-jvm-compiler
- [x] base-types
- [x] change
- [x] time
- [x] money
- [x] core-jvm
- [x] jdbc-storage
- [x] gcloud-jvm
- [x] delivery
- [x] BuildSpeed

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
- 2026-12-23 — `validation`: the published `2.0.0-M1` `validation-java-bundle` was empty (282 bytes, manifest only), so core-jvm-compiler#157's CI failed with `ClassNotFoundException: JavaValidationPlugin`. Cause: config `46ff6ad0` (`requireBeforeUploads`) moved `jar` after `shadowJar`, and both write one file because of `fat-jar.gradle.kts`'s empty classifier. The user unpublished M1; validation#351 disabled `jar` (`.481`), #352 added Plugin Portal publishing (`.482`), #354 changed the docs site (`.483`), and #355 re-published `2.0.0-M1` with a `./config/pull` to config `63904746` (config#864: Portal validation before uploads). The publish run `51410374331` succeeded: Artifact Registry bundle 1,379,860 bytes with `JavaValidationPlugin`, GitHub Packages re-accepted M1, and the Portal lists `io.spine.validation` `2.0.0-M1`. Downstream pins stay `2.0.0-M1`.
- 2026-12-23 — `core-jvm-compiler`: master gained #158, and #157 went `DIRTY`; a side session in `Spine/core-jvm-compiler` merged master (`53c7a8f812`: `ArtifactRegistry.kt` deletion taken, `M1` kept), rebuilt, published the merged M1 to Maven Local, and pushed #157.
- 2026-12-23 — `core-jvm`: merged master (#1833) as `ef225976a19` (`M1` and the wave's reports kept; the merged files are identical to master and already carry the new header); `./cascade build core-jvm` green against the merged core-jvm-compiler M1; reports `751adb795d6`; pre-pr PASS (spine-code-review APPROVE on the merge).
- 2026-12-23 — `core-jvm-compiler`: master's #159 (annotations excluded from `core-jvm-plugins`' POM) merged into #157, which fixed the perf test's `org.jetbrains:annotations` `strictly 13.0` clash. At the user's request the side session also added a test-only console fix, a `./config/pull` to `63904746`, and `Base.versionForBuildScript` `.477` -> `2.0.0-M1`: its root buildscript forces `Base.libForBuildScript` under `compiler-api:2.0.0-M1`. Cascade gap for the final report: the pin step rewrites only `const val version`, leaving `versionForBuildScript`, `Compiler.fallbackVersion`, and the `dogfoodingVersion`s at snapshots in every repo. Checked the other repos: the waiting repos (base-types, change, time, money, jdbc-storage, gcloud-jvm, delivery) never read `Base.libForBuildScript` (only `forceBaseInProtoTasks()`, uncalled); `compiler` reads it, but its buildscript runs the dogfooding Compiler `.111`, so `.477` fits there; core-jvm already has `M1`. No other repo needs the change.
- 2026-12-23 — **tooling fix, in-wave**: `./cascade build` gained a build-script Base gate. When `Base.versionForBuildScript` differs from `Base.version` and the repo's own build reads it (`libForBuildScript`, `annotationsForBuildScript`, or a `forceBaseInProtoTasks()` call), it exits 3 before Gradle. `cascade-adapt` records the choice with `./cascade buildscript-base <repo> follow|keep --reason`. Against today's trees it fires for `compiler` (keep: its build script runs the dogfooding Compiler), `core-jvm-compiler` (follow: fixed by hand in #157 as `14fa705ba7`), and `testlib` (a `force` of `annotationsForBuildScript`; already published). It stays quiet for the 7 waiting repos, which read neither pin. The `./config/pull` pin rollback goes to config in a side session (`config-keep-pins`).
- 2026-12-24 — `core-jvm-compiler`: the `2.0.0-M1` Publish run of #157 (`51453032851`) failed at "Validate the publication to the Gradle Plugin Portal" before any upload: `gradle-plugin` removed the `pluginMaven` publication that `plugin-publish` uploads. #160 kept `pluginMaven` (at `2.0.0-SNAPSHOT.135`, which the guard accepts above `M1` because `VersionComparator` orders `SNAPSHOT` after `M`), and #161 set `2.0.0-M1` again; its Publish run `51474670440` succeeded. Artifact Registry and the Portal serve `M1`. The wave record now points at #161. Downstream pins stay `2.0.0-M1`.
- 2026-12-24 — module kind (core-jvm-compiler#158): not applied in this wave. All remaining repos build with `CoreJvmCompiler.dogfoodingVersion` `2.0.0-SNAPSHOT.132`, which predates #158: no `spine-server` is added, and `module.kind.unsetConvention()` fails configuration ("has no value available"). The line is kept in a `git stash` in base-types, change, time and money for the move to a plugin `>= .133`.
- 2026-12-24 — snapshot references in `M1` POMs (published and local): the CoreJvm plugin adds `spine-time` at the version it recorded (`.255`), whatever the repo pins (base-types with Time pinned to `M1` still generates `.255`). Published examples: `spine-base` → `spine-reflect .204`; `compiler-api` → `spine-server .1080`, `spine-time .255`, `validation-jvm-runtime .480`; `validation-java` → `spine-time .255`. Cause: bootstrap cycles in the graph. Gradle ranks `SNAPSHOT` above `M1`, so consumers can resolve the snapshots. Final-report item.
- 2026-12-24 — module kind, revised: at the user's choice, base-types, change, time and money moved `CoreJvmCompiler.dogfoodingVersion` from `.132` to `2.0.0-M1` and discard the default kind (`spine.coreJvm.module.kind.unsetConvention()`; base-types: `coreJvmOptions...`, as it applies the plugin imperatively). Commits: base-types `9952152`, change `9e5df05`, time `c5adc0a0`, money `88448c2` + `8543a00` (forces `ToolBase.archive` at the `.461` pin: plugin `M1` requests `archive:2.0.0-M1`, and money fails on version conflicts; ToolBase `M1` has no source changes over `.461`). All four rebuilt; their `M1` POMs list no `spine-server`/`server-testlib`; time's POMs carry no snapshots. `spine-time .255` stays in base-types, change and money: the plugin adds it, and none of them uses time (no proto imports, no `io.spine.time` references in sources, generated code or classes). Reviewed by gradle-review, spine-code-review, dependency-audit (all approve). core-jvm and its downstream stay on `.132`: plugin `M1` would add `spine-server:2.0.0-SNAPSHOT.1080` to their modules.
- 2026-12-24 — **parked** `core-jvm`: M1 POMs of spine-server, spine-client and server-testlib depend on spine-time:2.0.0-SNAPSHOT.255, added by the CoreJvm plugin's Time plugin; held by the user until fixed
- 2026-12-24 — published: base-types (#59), change (#12), money (#35), time (#206). `core-jvm` was next (`SHIP`); its locally built `M1` POMs of `spine-server`, `spine-client` and `server-testlib` declare `spine-time:2.0.0-SNAPSHOT.255` (`runtime`), added by the Time plugin that CoreJvm plugin `.132` applies at its recorded version. Held at the user's decision (park above).
- 2026-12-24 — **canonical order bug**: `spine-base` and `spine-environment` `M1` depend on `spine-reflect .204` because the order built `base-libraries` before `reflect`, and every edge to a later repo stays at its last-published version whatever its scope. `reflect` depends on no Spine artifact in production (only `testlib`, in tests), so it should have come first. Fix prepared on summit branch `cascade-order-deps-first` (worktree, uncommitted, based on this wave branch): order `reflect base-libraries dokka-tools logging testlib tool-base ProtoTap compiler validation core-jvm-compiler base-types time change money core-jvm jdbc-storage gcloud-jvm delivery BuildSpeed`; `audit_order` now fails `graph --check` (run by `plan`) on a one-way floor edge and on a production floor edge whose provider depends back only through tests; `kmp-module`'s `testlib` edge derived as `test` (config adds it to `jvmTest`). Not applied mid-wave: it would reclassify pins of published repos.
- 2026-12-24 — follow-ups filed: config#869 (fail a release build whose POMs depend on snapshot versions); summit#10 (versions of libraries our plugins add — Spine BOM analysis). Analyses for the final report: (1) `base-libraries` <-> `logging` is a production cycle only through `spine-annotations` (logging's only use of base-libraries); moving `annotations`, or `environment`, out of base-libraries removes it. (2) Libraries-first for the tools cycle: libraries use the tools as build-script plugins (never in POMs), tools use libraries at runtime (in POMs), so building libraries first would keep release POMs clean — blocked by plugin-injected libraries (summit#10), `spine-validation-jvm-runtime` living in the `validation` tool repo (a production dependency of time, base-types, change, money, core-jvm), and `time-gradle-plugin` living in the `time` library repo (depends on `compiler-gradle-api`).
- 2026-12-24 — cascade display glitch: `status` prints a blocked repo's STATE as `blockedblocked by <repo>`.
- 2026-12-24 — `core-jvm` (still parked): `2b7e254c954` forces `Time.gradlePlugin` in the root build script, so the build-script classpath resolves `time-gradle-plugin:2.0.0-SNAPSHOT.255 -> 2.0.0-M1` (no conflict) and the Time plugin adds `spine-time:2.0.0-M1`. All seven generated POMs (`core`, `client`, `server`, `server-otel`, `client-testlib`, `server-testlib`, `core-testlib`) declare no snapshots. Not yet built, reviewed or shipped. jdbc-storage, gcloud-jvm and delivery apply the same CoreJvm plugin `.132` and likely need the same force.
- 2026-12-24 — order fix committed as `0ea2647` on summit branch `cascade-order-deps-first` (not pushed). summit#11 filed: release libraries before tools.
- 2026-12-24 — **parked** `core-jvm`: waits for core-jvm#1834 (Send only event messages to clients) to merge before M1; then merge master into the wave branch (keep M1 and the wave's headers, take #1834's deletions), rebuild, pre-pr, ship. Includes 2b7e254c954 (time-gradle-plugin force)
- 2026-12-24 — resumed `core-jvm`.
- 2026-12-24 — **closed**: config#873 records the versions of the wave. `BuildSpeed` stays `parked` in the machine state: its versions were set by hand in BuildSpeed#16, which is merged. Archived in summit#15, which renames the `validation` folder to `validation-compiler`.
