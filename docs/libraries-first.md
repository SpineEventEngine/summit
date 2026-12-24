# Releasing libraries before tools

Design for [summit#11](https://github.com/SpineEventEngine/summit/issues/11).

A release wave should publish the Spine libraries first, built with the already
published tools, and then the tools, pinned to the released libraries. Then no release
POM depends on a snapshot, and a released plugin adds released libraries to the projects
of our users.

## Why the direction matters

The libraries and the tools depend on each other, but not in the same way:

- **Libraries use the tools as Gradle plugins.** A plugin is on the build-script
  classpath, which is not declared in a POM.
- **Tools use the libraries in production code.** These dependencies are in the POMs.

Whichever side is released first is built against the previous generation of the other.
When the tools go first, that generation gets into their POMs. In `2.0.0-M1`,
`compiler-api` depends on `spine-server:2.0.0-SNAPSHOT.1080` and
`spine-time:2.0.0-SNAPSHOT.255`. Gradle ranks `SNAPSHOT` above `M1`, so on the classpath
of a consumer the snapshots win.

## What prevents it today

With `classpath(...)` and applied plugins counted as build-time dependencies, one
production cycle is left. It exists only because some modules live in the wrong place:

| Module | Lives in | Problem |
|---|---|---|
| `spine-validation-jvm-runtime` | `validation`, a tool | `time`, `base-types`, `change`, `money`, and `core-jvm` use it in production code |
| `time-gradle-plugin` | `time`, a library | Uses `compiler-gradle-api`, `gradle-plugin-api`, and `jvm-tools` |
| `time-validation` | `time`, a library | Extends the Validation compiler: compiled against `compiler-jvm` and `validation-java-bundle` |

The third row is not in the issue. The POM of `time-validation` declares no dependencies,
so it leaks nothing. But it has to be built after the tools, so moving only the Gradle
plugin would not break the cycle.

After these moves, the derived graph has no production cycles.

## Decisions

### 1. Plugins let the version of the project win

Two plugins always add libraries at the version they recorded when they were built:
`TimeGradlePlugin.addDependency()` and `ModuleOptions.addDependencies()` of
`core-jvm-compiler`. Both will follow `ValidationGradlePlugin`, which reuses the
declaration of the same artifact when the project has one.

A module that does not use a library should not get it:

- For the CoreJvm libraries, this is the subject of
  [core-jvm-compiler#162](https://github.com/SpineEventEngine/core-jvm-compiler/issues/162).
- `spine-time` needs an opt-out of its own. `base-types`, `change`, and `money` do not
  use it, so they declare no version of it that could win.

Until then, a repository can force `Time.gradlePlugin` in its root build script, as
`core-jvm` does in its `2.0.0-M1` branch. The plugin then adds the matching `spine-time`.

A Spine BOM ([summit#10](https://github.com/SpineEventEngine/summit/issues/10)) is not
needed for clean release POMs. It may still be useful to projects that want to choose the
versions themselves.

### 2. The Validation runtime gets its own repository

Its only Spine dependency in production is `spine-base`. Its build uses two plugins of
`tool-base` and does not need the Validation compiler. So it can be built right after
`tool-base`. This repeats the move of `annotations` out of `base-libraries`, with one
difference: the Maven coordinates change. config#872 renamed the module from
`io.spine:spine-validation-jvm-runtime` to `io.spine:spine-validation-runtime`, which has
a version line of its own (`Validation.runtimeVersion`). Gradle does not know that the
new module replaces the old one. A build that still gets the old module through a
dependency must substitute it with the new one or exclude it
(`Validation.jvmRuntimeModule`), or both runtimes end up on its classpath.

### 3. The tool modules of `time` move to `core-jvm-compiler`

`gradle-plugin`, `validation`, and `validation-tests` move together, along with the
`tests` build that verifies the plugin. `core-jvm-compiler` is the only production user of
the plugin: `CoreJvmPlugin` applies it. After the move, the plugin takes the version of
`spine-time` from the pin in `Time.kt`, not from `versionToPublish`.

`validation` tests the integration with the Time plugin in `tests/time`. This becomes
a dependency on `core-jvm-compiler`, which `validation` already has at build time.

### 4. The build order is derived from the scopes

`cascade` tells three scopes apart: `main`, `build`, and `test`. Only a lagging `main`
dependency is a problem, and `./cascade graph --check` rejects one that the order could
avoid. No separate "tools" or "libraries" convention is needed.

## The order

**Now.** `core-jvm-compiler` is built after `core-jvm`, because nothing uses it in
production code. A released CoreJvm Gradle Plugin therefore records the released
`spine-time` and `spine-server`. `compiler` still lags behind `time`, `core-jvm`, and
the Validation runtime.

**After the moves.** Nothing lags in production code:

1. `annotations`, `reflect`, `logging`, `base-libraries`, `dokka-tools`, `testlib`
2. `tool-base`
3. the Validation runtime, `base-types`, `time`, `change`, `core-jvm`
4. `ProtoTap`, `compiler`, `validation`, `core-jvm-compiler`
5. `money`, `jdbc-storage`, `gcloud-jvm`, `delivery`, `BuildSpeed`

`tool-base` is the one tool that comes early. It uses only the libraries of the first
group, and the build of the Validation runtime applies its plugins. Nothing depends on
the last group, so it is built with the current tools.

## Steps

- [x] Move `annotations` out of `base-libraries`, which removes its cycle with `logging`.
- [x] Add the `build` scope to `cascade`, and move `core-jvm-compiler` after `core-jvm`.
- [ ] Move the Validation runtime to its own repository.
- [ ] Move the tool modules of `time` to `core-jvm-compiler`.
- [ ] Make the Time plugin and the module kind respect the version of the project.
- [ ] Register the new repository in `cascade`, and switch to the final order.
- [ ] Fail a release build whose POMs depend on snapshots
      ([config#869](https://github.com/SpineEventEngine/config/issues/869)). It needs no
      exceptions for known lags once the steps above are done.

## Risks

- **Libraries are built with the tools of the previous generation.** Their generated code
  may call only the library API which those tools know. To change such an API, add the new
  one next to the old one, release the tools, and remove the old one in a later wave.
- **The generated code of a released library comes from snapshot tools.** The same code of
  the tools is released later in the wave, with only the pins changed, so the output
  should match. No released tool has produced it, though.
- **The versions used for dogfooding do not have to move within a wave.** The pin step
  never changes `dogfoodingVersion` or `fallbackDfVersion`; `./cascade close` does, when
  the whole wave is published. The libraries apply the CoreJvm plugin at
  `CoreJvmCompiler.dogfoodingVersion`, so they already build with a published one, and
  the order does not change this.
