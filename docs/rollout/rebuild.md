# Cross-repository rebuild waves

A parameterised procedure for propagating a change across the Spine SDK
repositories from `summit`, in dependency order, ending in one pull request per
repository plus a closing `config` PR that records the new version vector.

The deterministic mechanics live in the repo-owned [`cascade`](../../cascade)
script; the judgement steps — fixing build breakage, the pre-PR review, and the
version edge cases — are agent-driven, requested by the script via **exit code 3**
(the message always names a resume command, and a skill when the fix needs
judgement). State is derived, never remembered: interrupt anything, re-run it,
and the wave resumes.

How a wave uses [`../dependency-graph.md`](../dependency-graph.md): only
dependencies on repositories *earlier* in that document's canonical build
order sequence a wave — the repo re-pins those at their wave versions, along
with its other pins of artifacts those repositories publish (see `PREP`
below). The reverse directions of the mutual dependencies are satisfied by
previously published artifacts, impose nothing on the wave, and are advanced
only by the closing `config` PR.

Wave kinds:

| kind       | trigger                                          | scope                  |
|------------|--------------------------------------------------|------------------------|
| `refresh`  | `config` master advanced                         | all non-excluded repos |
| `ripple`   | one upstream published a new version             | its downstream closure |
| `retarget` | coordinated version assignment (e.g. `2.0.0-M1`) | all non-excluded repos |

## 0. Prerequisites (once per machine)

- A durable `JAVA_HOME` pointing at a JDK 17 in your shell profile — agent-run
  builds (`pre-pr`, `bump-version`) do not inherit the script's own export. On
  macOS that is `export JAVA_HOME="$(/usr/libexec/java_home -v 17)"`; elsewhere
  set it to the JDK 17 path directly, or use your distribution's alternatives
  mechanism.
- `gh auth status` shows a token with `repo` + `workflow` scope, plus
  `read:packages` — `delivery` publishes to GitHub Packages, and
  `ship` and `close` cannot verify its artifacts without that scope.
- Builds run **strictly sequentially** — never start a second Gradle build while
  a wave build runs. Maven Central consumption blocks (HTTP 429) are machine-wide
  and retries extend them up to 24 h; the script halts the wave on the first 429
  and `./cascade resume` requires your explicit acknowledgement.

## 1. Plan

```bash
./cascade plan --kind refresh                      # after a config merge
./cascade plan --kind ripple --seed base-libraries@2.0.0-SNAPSHOT.442
./cascade plan --kind retarget --target 2.0.0-M1
```

`plan` verifies [`../dependency-graph.md`](../dependency-graph.md) against a
fresh derivation (drift → fix the graph first), validates the registry probe
markers, refuses to run over open `cascade-*` PRs, and writes the wave manifest
pair to `.agents/tasks/<wave>.{json,md}`. **Review the printed order before
continuing.** `plan` prints every repository it leaves out, with the reason;
`--include <repo>` opts a default-excluded repository back in. The former
stragglers (`reflect`, `testlib`, `money`) were caught up one at a time in
October 2026 and are no longer excluded.

A `ripple` wave rebuilds the repositories that depend on the seed, directly or not,
and come after it in the canonical order. A repository that comes before the seed keeps
using its previously published version. For example, a ripple from `core-jvm-compiler`
rebuilds `money`, `jdbc-storage`, `gcloud-jvm`, `delivery`, and `BuildSpeed`, but not
`time` or `core-jvm`.

To run a wave for a single repository, scope the wave to it with one
`--exclude <repo>` for each other repository (the option takes a single
repository and is repeated) and give it its own name with `--slug-suffix <repo>`.
`refresh` waves planned against the same `config` commit otherwise share a name,
and `plan` refuses a name whose wave is already archived:

```bash
./cascade plan --kind refresh \
    --exclude base-libraries --exclude reflect --exclude logging ... \
    --slug-suffix testlib                          # -> cascade-refresh-<sha>-testlib
```

`retarget` prerequisite: every repository must be caught up to the current
baseline first, so that every module carries the target version. Verify the
version guards accept the jump. The local `version-bumped` gate and
`checkVersionIncrement` in CI both accept a numbered milestone or release
candidate of the snapshot line's own release (`2.0.0-SNAPSHOT.N` → `2.0.0-M1`).
Any other qualifier keeps the plain ordering, which may rank it below the
`SNAPSHOT` line.

A wave of any kind can also carry a per-repo **edit step**, `--edit <kind>`:
a mechanical change that `prep` applies after `./config/pull` and commits on its
own. Until that commit lands, or the change turns out to be in place already,
`status` holds the repository at `pulled`, so the change cannot be skipped. The
only edit so far is `copyright`. It re-stamps every
project-owned source header from the `CodeMatters Open-Source` IDEA profile,
using the year `plan` recorded, in a commit `Update copyright headers`. A
repository whose default profile is still `TeamDev Open-Source` is switched to
`CodeMatters Open-Source` first. Any other default profile stops `prep` with
exit 3, because choosing a different notice is a human decision. A file in
which the updater would drop another holder's copyright notice is left out of
the edit and named in the commit message; when no other file changes, the
commit is empty and still records the edit. `prep` stops before the edit when
the tree has uncommitted changes other than a pin fixed by hand or
`version.gradle.kts`, which the edit would take into its commit or lose. The
header change to `version.gradle.kts` is committed by the version step instead,
which keeps that file's last commit subject a version subject:

```bash
./cascade plan --kind retarget --target 2.0.0-M1 --edit copyright
```

## 2. Drive the wave

`./cascade next` prints the wave's pending actions; the **driver** is whatever
executes them — the `/cascade` slash-command session locally, a cloud workflow
later, or you at the terminal. Action tokens name *wave steps*, not Gradle
tasks: `BUILD:time` means "run `./cascade build time`", which wraps the Gradle
build in the step's gates and bookkeeping (listed below). To drive by hand,
repeat:

```bash
./cascade next
```

and execute what it prints, in order:

- `PREP:<repo>` → `./cascade prep <repo>` — branch, `./config/pull` (own commit),
  the wave's edit step, if any (own commit), pin deltas (own commit), version
  bump/assignment (own commit). Exit 3 names what to do: run `bump-version`
  (deprecated `by extra(...)`, non-snapshot lines), edit a pin the step could
  not rewrite, or choose the repository's copyright profile.
  The pin deltas cover every pin of a wave artifact in the repo's
  `buildSrc/.../dependency/local/` files, not only its upstreams in the graph: a
  `force(...)` list names Base, Reflect, Time, ToolBase, and Logging without
  creating an edge, and the build still resolves them at the repo's pins. A pin
  moves when the wave builds its artifact earlier in the wave's order and no
  park holds it; one outside the wave, or later in the order, stays at its
  published version. Only the tracking constants move: `version`, the
  Compiler's `fallbackVersion`, and Validation's `compilerVersion`, which
  replaced its `version` in config#872. The published floors
  (`versionForBuildScript`, `dogfoodingVersion`, `fallbackDfVersion`) are left
  to `close`. Neither `prep` nor `close` moves a nested object such as
  `ToolBase.JavadocFilter`, which versions another artifact, or
  `Validation.runtimeVersion`, which `validation-runtime` versions on a line of
  its own. Every moved pin is recorded in the manifest's `pin_vector`, and
  `next` and `ship` treat it as an upstream: the repo waits for its
  publication, and a park of it blocks the repo.
- `BUILD:<repo>` → `./cascade build <repo>` — version self-gate, build-script
  Base gate, clean build + Dokka, mavenLocal publication, dependency-reports
  commit. Exit 3 routes to the `cascade-adapt` skill (mechanical fixes
  committed; semantic breakage parks the repo — three adapt→rebuild rounds,
  then auto-park). Exit 5 = throttling halt. The build-script Base gate stops
  the build when `Base.versionForBuildScript` differs from `Base.version` and
  the repo's build reads it: the pin step moves only `version`, and which Base
  a build script needs depends on the tools it runs. `cascade-adapt` records
  the choice with `./cascade buildscript-base <repo> follow` (rewrite and
  commit the pin) or `keep --reason "..."`. Neither choice uses an adapt round.
  A `keep` covers only the current value: a later pull that changes the pin
  asks again.
- `PREPR:<repo>` → run the `pre-pr` skill inside the repo (writes the sentinel).
- `SHIP:<repo>` → `./cascade ship <repo>` — sentinel gate, upstream-published
  gate (the upstream has not re-bumped since this repo pinned it, the registry
  serves its version *and* the upstream's wave PR for it has merged, and its
  `publish.yml` run for the merge commit succeeded), floor gate (every version
  the repo pins of an artifact the cascade tracks — forward upstreams *and*
  published floors — proven in the registry, derived from the pin files by
  content, since floors never appear in the manifest; `Validation.runtimeVersion`
  has no owner in the cascade yet, so it is not checked), drift gate, push, PR.
  Exit 4 means an upstream is not published yet: wait, don't force. Exit 3
  from the upstream gate (the upstream re-bumped, collided with the base
  branch, or failed to publish) means
  re-pinning with `./cascade refresh <repo>` once the upstream is fixed.
  The PR opens as a draft, because the organization's ruleset requests a
  Copilot review for every PR opened as ready, before CI has run. Once all its
  checks pass, `next` prints `READY:<repo>`.
- `READY:<repo>` → `./cascade ready <repo>` — every check of the repo's draft
  PR passed: it marks the PR ready for review (`gh pr ready`), which makes the
  ruleset request that review now. Then enable auto-merge. Until then `next`
  prints `WAIT-REVIEW:<repo>`, and `status` says why: `draft, checks running`
  (a draft with no checks reported yet counts as running) or
  `draft, a check failed`, which needs a fix rather than a wait.
  `./cascade ready` checks again and does nothing to a PR that isn't green.
  `READY:config` does the same for the closing PR.
- `FIX-PUBLISH:<repo>` → the repo's `publish.yml` run failed after its PR
  merged, or never started: GitHub can delay or drop a merge's push event, and
  an hour without a run counts as a failure. A run that fails midway may already have uploaded some modules, so
  the registry's marker artifact proves nothing; `./cascade status` links the
  run. Fix the cause (often in `config`), then run `./cascade refresh <repo>`:
  it branches again from the base branch, pulls `config`, and bumps to a new
  version. Build, pre-pr, and ship it as usual, and re-pin each downstream repo
  with `./cascade refresh <downstream>`. Downstream repos wait meanwhile.
- `REBUMP:<repo>` → the registry serves the repo's wave version, but the repo's
  wave PR has not merged: the base branch took the same version first, so the
  registry holds the base branch's build, not the wave's. Merge the base branch
  into the wave branch, resolving a `version.gradle.kts` conflict by the
  `bump-version` Conflict Rule, then run `./cascade refresh <repo>` to re-bump
  past the base branch's version. Rebuild the repo, and re-pin each downstream
  repo with `./cascade refresh <downstream>`. Downstream repos wait meanwhile.
- `WAIT-*` only → `./cascade await` (background it) — exits the moment the
  action set changes; then run `next` again.
- `CLOSE` → `./cascade close` — stages the final vector in `config` (floors
  included, now provably published), exit 3 → `pre-pr` in config →
  `./cascade close --ship` opens the closing PR. `close` never moves a pin back:
  a constant already above the wave's version, set on purpose
  (`CoreJvmCompiler.version` was set to `2.0.0-M2-SNAPSHOT.001` by hand when the
  `2.0.0-M1` wave closed), stays and is reported. Versions rank as
  `version-policy.md` says: within a release, `SNAPSHOT.N` < `M<n>` < `RC<n>` <
  the release, and `M2-SNAPSHOT.001` sits between `M1` and `M2`. A value of
  another form stays too, with a warning. So a wave that resumes the snapshot
  line after a milestone (`2.0.0-SNAPSHOT.479` after `2.0.0-M1`) leaves the
  milestone in the vector. `--ship` ships the vector branch as `pre-pr` reviewed
  it and re-pins nothing, so a pin set there by hand, at an off-wave version on
  purpose, survives. It does check that the registry serves every pin the vector
  ships (the constants each repository owns, as the floor gate of `ship` does),
  a kept or hand-set one included, and exits 3 naming any it does not. Commit
  such an edit before `pre-pr`: `--ship` refuses uncommitted pin edits. Run
  again, it reuses the open closing PR. A closing PR opened by hand instead is
  recorded with `./cascade close --record <url>`: it must be a `config` PR, open
  or merged. `next` then stops asking for `CLOSE`. The closing PR is a draft
  too: `next` prints `WAIT-REVIEW:config` while its checks run or after one
  fails (or while `gh` cannot read it), `READY:config` once they pass, and
  `DONE` when it is ready for review or merged. A closing PR closed without
  merging recorded no vector, so `next` asks for `CLOSE` again.

A park holds every repository that depends on the parked one, directly or
through others: `next` prints no action for them, and `./cascade status` shows
each as `blocked`, naming in its NOTE the repository in its way.

Humans do exactly: review/merge PRs, resolve parks (`./cascade resume`), fix failed
publishes, choose a copyright profile when `prep` stops on one, and acknowledge throttle
halts. Everything else is the loop.

## 3. Drift

If an upstream re-bumps while a downstream PR is in review (registry collision
or breaking-PR reclassification), `ship` detects it:

```bash
./cascade refresh <repo>     # re-pin, then rebuild + pre-pr + ship again
```

## Cost & caveats

- A full `refresh` wave is roughly one clean build + one Dokka run per repo,
  sequentially — budget hours, not minutes; `pre-pr` adds reviewer passes.
- **Parallel builds of graph-independent repos** are viable: the historical
  blocker — `ProjectBuilder`/TestKit test JVMs re-resolving their graphs against
  Maven Central past the shared cache — is retired by the stub-repository
  fixture (`core-jvm-compiler/gradle-plugin/build.gradle.kts`, `stubRepoDeps` →
  `build/stub-repo` → `-Dstub.repository`), which keeps test resolution local.
  The initial implementation of the driver loop still runs one
  `./cascade build` at a time purely for simplicity. The planned first refinement adds a
  concurrency option to the `cascade` script (styled after `make --jobs N`):
  the driver would then run up to `N` graph-independent builds at once.
  Prerequisites for that refinement: a manifest write-lock (concurrent state
  writes) and a Gradle-daemon RAM budget. The HTTP 429 halt in
  `./cascade build` stays as cheap insurance regardless.
- `BuildSpeed` is `verify-only` (generated settings, no publishing); expect it
  parked in the first wave until its pin mechanics earn a per-class hook.
- The wave state pair `.agents/tasks/<wave>.{json,md}` is committed to the
  summit wave branch by the script at checkpoints; delete both when the wave is
  done (house task-file lifecycle).
