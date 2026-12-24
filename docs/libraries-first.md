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
production cycle is left, between `time` and the tools. It exists because `time` also
publishes tools, and releases them together with the library:

| Module | Lives in | Problem |
|---|---|---|
| `time-gradle-plugin` | `time`, a library | Uses `compiler-gradle-api`, `gradle-plugin-api`, and `jvm-tools` |
| `time-validation` | `time`, a library | Extends the Validation compiler: compiled against `compiler-jvm` and `validation-java-bundle` |

The second row is not in the issue. The POM of `time-validation` declares no dependencies,
so it leaks nothing. But it has to be built after the tools, so handling only the Gradle
plugin would not break the cycle.

There was a third module, `spine-validation-jvm-runtime` of `validation`: a library in the
repository of a tool, which `time`, `base-types`, `change`, `money`, and `core-jvm` use in
production code. It now has a repository of its own, see Decision 2.

Once the tools of `time` are released apart from the library (Decision 3), no production
cycles are left.

## Decisions

### 1. Plugins let the version of the project win

Two plugins used to add libraries always at the version they recorded when they were built:
the Time Gradle plugin and the CoreJvm Gradle plugin. Now both look at what the project
declares ([time#207](https://github.com/SpineEventEngine/time/pull/207),
[core-jvm-compiler#165](https://github.com/SpineEventEngine/core-jvm-compiler/pull/165)).
They do it after the project is evaluated, so the order of applying the plugin and
declaring the library does not matter:

- A library declared in the target configuration, or in one it extends, is not added again.
  The declaration may have no version, if a BOM provides it.
- A library declared with a version only in another configuration of a source set, such as
  `compileOnly`, is added with that version. The Time plugin also keeps the constraints of
  the version, such as `strictly`; the CoreJvm plugin takes only the version.
- Otherwise, the plugin adds the version it was built with. The optional Time modules
  (`spine-time-java`, `spine-time-kotlin`, and `time-testlib`) get the version found for
  `spine-time` instead.

The following does not count as a declaration: a version set only through
`resolutionStrategy.force(...)`, a dependency constraint, or a BOM alone, and a dependency
of a tool, such as KSP or the Spine Compiler. So a repository that only forces `Time.lib`,
as `base-types` and `money` do, still gets the recorded version in its POMs.

A module that does not use a library can turn it off:

- `spine { time { addLibraries.set(false) } }` adds none of the Time libraries. This is
  for `base-types`, `change`, and `money`, which do not use `spine-time`.
- `spine.coreJvm { module.addLibraries = false }` adds neither the CoreJvm library nor its
  test library. The kind `protoModel()` selects `spine-core` instead of `spine-server`
  ([core-jvm-compiler#162](https://github.com/SpineEventEngine/core-jvm-compiler/issues/162)).

A repository gets this behavior only when it applies a CoreJvm Gradle plugin built with
these changes. Until then, it can force `Time.gradlePlugin` in its root build script, as
`core-jvm` does. The plugin then adds the matching `spine-time`.

A Spine BOM ([summit#10](https://github.com/SpineEventEngine/summit/issues/10)) is not
needed for clean release POMs. It may still be useful to projects that want to choose the
versions themselves.

### 2. The Validation runtime gets its own repository

It is [`validation-runtime`](https://github.com/SpineEventEngine/validation-runtime). The
only Spine artifact it uses in production code is `spine-base`. Its build uses two plugins of
`tool-base` and does not need the Validation compiler. So it can be built right after
`tool-base`. This repeats the move of `annotations` out of `base-libraries`. The repository
`validation` was renamed to `validation-compiler`.

Unlike `annotations`, the runtime gets new Maven coordinates.
[config#872](https://github.com/SpineEventEngine/config/pull/872) renamed the module from
`io.spine:spine-validation-jvm-runtime` to `io.spine:spine-validation-runtime` and gave it a
version of its own, `Validation.runtimeVersion`, next to `Validation.compilerVersion`. Gradle
does not know that the new module replaces the old one, though they have the same classes.
A build that still gets the old module (`Validation.jvmRuntimeModule`) through a dependency
must substitute it with the new one or exclude it. Otherwise, both end up on the classpath.
The libraries switch to the new module when they pull `config`.

### 3. `time` releases its library and its tools separately

`gradle-plugin`, `validation`, and `validation-tests` stay in `time`. Moving them to
`core-jvm-compiler` was considered and rejected.

Instead, `time` is to declare two versions in `version.gradle.kts`: `runtimeVersion` for
the library modules, and `compilerVersion` for the tools. Each module takes the one it
needs, as `Validation` in `config` already tells the two apart. A release wave can then
visit `time` twice: first to release the library, and, after `compiler` and
`validation-compiler`, to release the tools with the released versions of everything they
use. The approach is being tried out in `time`. If it works, `cascade` has to learn to
treat the two parts as separate steps of a wave.

### 4. The build order is derived from the scopes

`cascade` tells three scopes apart: `main`, `build`, and `test`. Only a lagging `main`
dependency is a problem, and `./cascade graph --check` rejects one that the order could
avoid. No separate "tools" or "libraries" convention is needed.

## The order

**Now.** The libraries that the tools use are built before them, except that `tool-base`
and `ProtoTap` come early:

1. `annotations`, `reflect`, `logging`, `base-libraries`, `dokka-tools`, `testlib`
2. `tool-base`, `ProtoTap`
3. `validation-runtime`, `base-types`, `time`, `change`, `core-jvm`
4. `compiler`, `validation-compiler`, `core-jvm-compiler`
5. `money`, `jdbc-storage`, `gcloud-jvm`, `delivery`, `BuildSpeed`

The tool modules of `time` cause all the differences from the final order:

| Dependency of `time` | Used by | Effect |
|---|---|---|
| `compiler`, production | `gradle-plugin`, `validation` | Lags: the POM of `time-gradle-plugin` depends on the previous `compiler-gradle-api` |
| `validation-compiler`, production | `validation`, `validation-tests` | Lags, but no POM declares it |
| `ProtoTap`, tests | `validation-tests` | `ProtoTap` is built before `time` |

**With two versions in `time`.** Nothing lags in production code, and `ProtoTap` joins
the other tools:

1. `annotations`, `reflect`, `logging`, `base-libraries`, `dokka-tools`, `testlib`
2. `tool-base`
3. `validation-runtime`, `base-types`, the library of `time`, `change`, `core-jvm`
4. `ProtoTap`, `compiler`, `validation-compiler`, the tools of `time`, `core-jvm-compiler`
5. `money`, `jdbc-storage`, `gcloud-jvm`, `delivery`, `BuildSpeed`

`tool-base` is the one tool that comes early. It uses only the libraries of the first
group, and the build of `validation-runtime` applies its plugins. Nothing depends on
the last group, so it is built with the current tools.

## Steps

- [x] Move `annotations` out of `base-libraries`, which removes the cycle of
      `base-libraries` and `logging`.
- [x] Add the `build` scope to `cascade`, and move `core-jvm-compiler` after `core-jvm`.
- [x] Move the Validation runtime to its own repository.
- [x] Make the Time and CoreJvm plugins respect the version of the project.
- [x] Register `validation-runtime` in `cascade`, and build the libraries before the tools.
- [ ] Give `time` separate versions of its library and its tools.
- [ ] Release the two parts of `time` at different steps of a wave in `cascade`, and move
      `ProtoTap` after the libraries.
- [ ] Fail a release build whose POMs depend on snapshots
      ([config#869](https://github.com/SpineEventEngine/config/issues/869)). It needs no
      exceptions for known lags once the steps above are done.

## Risks

- **Libraries are built with the tools of the previous generation.** Their generated code
  may call only the library API that those tools know. To change such an API, add the new
  one next to the old one, release the tools, and remove the old one in a later wave.
- **The generated code of a released library comes from snapshot tools.** The tools are
  released later in the wave from the same code, with only the pins changed, so the output
  should match. No released tool has produced it, though.
- **The versions used for dogfooding do not have to move within a wave.** The pin step
  never changes `dogfoodingVersion` or `fallbackDfVersion`; `./cascade close` does, when
  the whole wave is published. The libraries apply the CoreJvm plugin at
  `CoreJvmCompiler.dogfoodingVersion`, so they already build with a published one, and
  the order does not change this.
