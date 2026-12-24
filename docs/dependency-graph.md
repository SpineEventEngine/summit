# Spine SDK dependency graph

How the Spine SDK repositories depend on each other, which of them must be
built before which, and the artifact coordinates each one publishes. In the
dependency diagrams arrows point **at the dependency**: `compiler --> tool-base`
reads "`compiler` depends on artifacts published by `tool-base`". The
mutual-pair section reverses the direction — its arrows show already-published
artifacts flowing into their consumers — and says so in place.

## Mutual dependencies and how the SDK stays buildable

The raw dependency relation is **cyclic**, because the SDK is self-hosting:
`tool-base` depends on `base-libraries` (its API uses `spine-base` types), while
the build of `base-libraries` applies Gradle plugins published by `tool-base`;
`compiler` and `validation` depend on each other even in production code. Taken
literally, neither member of such a pair could ever be built first.

The cycles resolve because the two directions of a mutual pair are satisfied
by **different generations of artifacts**. One direction — from the repository
*later* in the canonical order below to the one *earlier* — behaves as a
normal build-order dependency on current artifacts. The reverse direction is
satisfied by a version **already published** to the registry, built against an
older generation, so it never constrains what must be built before what. On
each successive release the two sides catch up alternately, staying about one
generation apart.

## Canonical build order

A repository is built after every repository it depends on, so repositories
that depend on no others come first. Only a cycle forces one of its members to
be built against a previously published version of another, and the order
chooses which by these rules, in turn:

1. **Tests and builds lag first.** A repository whose remaining dependencies in
   the cycle are test-only is built first: only its tests use the previous
   generation, and tests reach no published POM. That is why `reflect`, whose only
   dependency is a test-scope one on `testlib`, comes before `base-libraries`,
   whose `spine-base` and `spine-environment` use `spine-reflect` in
   production code. For the same reason `annotations`, which has no production
   dependencies on other repositories, is the first of all, and `logging`,
   which needs only `annotations` and `reflect` in production code, comes
   before `base-libraries`.
   The same holds for build-time dependencies: a Gradle plugin on the
   build-script classpath, or a code generator, is not declared in the POMs.
   Libraries use `core-jvm-compiler` only this way, while it uses `time` and
   `core-jvm` in production code. So the libraries come first, though they
   apply the plugin it publishes.
2. **Production cycles follow a convention.** Which member of a genuinely
   mutual pair counts as "earlier" is not a derivable fact, so it is recorded
   here, as reviewed documentation.

`./cascade graph --check`, which `./cascade plan` runs before a wave starts,
fails when the order places a repository before one it depends on one-way, or
lets a production dependency lag where the provider depends back only in tests
or at build time.

One production cycle is left. `compiler` uses `time`, `core-jvm`, and the
Validation runtime. In turn, `time` and `core-jvm` use this runtime, which
the `validation` repository publishes, and `time` also publishes two extensions
of the tools. In this cycle `compiler` and `validation` come first, so `compiler`
is built against the previous generation of the libraries, and in a release wave
its POMs depend on snapshots. This follows from where the modules live, and is
not a goal: [`libraries-first.md`](libraries-first.md) describes the moves that
remove the cycle and let all the libraries be released before the tools.

1. `annotations`
2. `reflect`
3. `logging`
4. `base-libraries`
5. `dokka-tools`
6. `testlib`
7. `tool-base`
8. `ProtoTap`
9. `compiler`
10. `validation`
11. `base-types`
12. `time`
13. `change`
14. `core-jvm`
15. `core-jvm-compiler`
16. `money`
17. `jdbc-storage`
18. `gcloud-jvm`
19. `delivery`
20. `BuildSpeed`

## Documentation tooling

`dokka-tools` publishes `io.spine.tools:dokka-extensions`, the Dokka plugin
that hides `@Internal` declarations. Every repository adds it to the
`dokkaPlugin` configuration, but none of them says so: the dependency is
declared once in `buildSrc/src/main/kotlin/DokkaExts.kt`, which `config`
distributes to all of them identically. It is therefore a property of the
shared build configuration rather than of any repository, and the edges below
— derived from repository-owned build files — do not show it.

The direction that *is* shown, `dokka-tools -> annotations`, is a real
declared dependency: the plugin uses `io.spine.annotation.Internal`. The
reverse direction is a documentation-time dependency on a published version,
so it constrains nothing about build order.

## Production dependencies (transitive reduction)

Declared production-scope dependencies between the repositories — the
structure of the published artifacts. For readability the diagram omits edges
implied by longer paths: `c --> b --> a` means `c` also depends on `a`
directly. Arrows point at the dependency. The complete relation (production,
build, and test scope) is the machine-readable list at the bottom of this file.
References that merely manage versions — `force(...)`, `constraints`,
`exclude` — are not dependencies and create no edge.

```mermaid
flowchart BT
    dokka-tools --> annotations
    logging --> annotations
    tool-base --> base-libraries
    core-jvm --> base-types
    core-jvm --> change
    validation --> compiler
    core-jvm-compiler --> core-jvm
    delivery --> core-jvm
    gcloud-jvm --> core-jvm
    jdbc-storage --> core-jvm
    base-libraries --> logging
    testlib --> logging
    logging --> reflect
    tool-base --> testlib
    core-jvm --> time
    ProtoTap --> tool-base
    compiler --> tool-base
    base-types --> validation
    change --> validation
    money --> validation
    time --> validation
```

<details>
<summary>Test-only dependencies (used by the repository's tests, not by its
published artifacts). `ProtoTap` is test-only by design — it taps `protoc`
output in tests — so every edge pointing at it lives here or among the mutual
pairs, never in the production diagram.</summary>

```mermaid
flowchart BT
    compiler --> ProtoTap
    core-jvm-compiler --> ProtoTap
    time --> ProtoTap
    validation --> ProtoTap
    time --> logging
    validation --> logging
    ProtoTap --> testlib
    base-types --> testlib
    delivery --> testlib
    gcloud-jvm --> testlib
    money --> testlib
    time --> testlib
    validation --> testlib
    change --> time
    delivery --> time
```

</details>

<details>
<summary>Build-time dependencies (Gradle plugins on the build-script classpath
and code generators, not declared in the published POMs).</summary>

```mermaid
flowchart BT
    base-types --> compiler
    change --> compiler
    core-jvm --> compiler
    delivery --> compiler
    gcloud-jvm --> compiler
    jdbc-storage --> compiler
    money --> compiler
    BuildSpeed --> core-jvm-compiler
    delivery --> core-jvm-compiler
    gcloud-jvm --> core-jvm-compiler
    jdbc-storage --> core-jvm-compiler
    money --> core-jvm-compiler
```

</details>

<details>
<summary>Reverse directions of the mutual dependencies — satisfied by
previously published versions, so they impose no build order. The arrow leads
from the already-published artifact to the repository consuming it.</summary>

```mermaid
flowchart BT
    core-jvm -.-> compiler
    core-jvm-compiler -.-> base-types
    core-jvm-compiler -.-> change
    core-jvm-compiler -.-> compiler
    core-jvm-compiler -.-> core-jvm
    core-jvm-compiler -.-> time
    core-jvm-compiler -.-> validation
    testlib -.-> annotations
    testlib -.-> base-libraries
    testlib -.-> logging
    testlib -.-> reflect
    time -.-> compiler
    time -.-> validation
    tool-base -.-> base-libraries
    tool-base -.-> testlib
    validation -.-> compiler
```

</details>

## Repository metadata

Class `library` publishes Maven artifacts; `verify-only` builds but publishes
nothing. The marker is one published artifact whose registry metadata answers
"is version X of this repository published?"; the version property is the name
of the literal in the repository's `version.gradle.kts`.

| Repository | Class | Registry : marker | Version property |
|---|---|---|---|
| `annotations` | library | gcar : `io.spine:spine-annotations` | `versionToPublish` |
| `reflect` | library | gcar : `io.spine:spine-reflect` | `versionToPublish` |
| `logging` | library | gcar : `io.spine:spine-logging` | `versionToPublish` |
| `base-libraries` | library | gcar : `io.spine:spine-base` | `versionToPublish` |
| `dokka-tools` | library | gcar : `io.spine.tools:dokka-extensions` | `versionToPublish` |
| `testlib` | library | gcar : `io.spine.tools:base-testlib` | `versionToPublish` |
| `tool-base` | library | gcar : `io.spine.tools:jvm-tools` | `versionToPublish` |
| `ProtoTap` | library | gcar : `io.spine.tools:prototap-gradle-plugin` | `versionToPublish` |
| `compiler` | library | gcar : `io.spine.tools:compiler-jvm` | `compilerVersion` |
| `validation` | library | gcar : `io.spine.tools:validation-java` | `validationVersion` |
| `base-types` | library | gcar : `io.spine:spine-base-types` | `versionToPublish` |
| `time` | library | gcar : `io.spine:spine-time` | `versionToPublish` |
| `change` | library | gcar : `io.spine:spine-change` | `versionToPublish` |
| `core-jvm` | library | gcar : `io.spine:spine-core` | `versionToPublish` |
| `core-jvm-compiler` | library | gcar : `io.spine.tools:core-jvm-gradle-plugin` | `coreJvmCompilerVersion` |
| `money` | library | gcar : `io.spine:spine-money` | `versionToPublish` |
| `jdbc-storage` | library | gcar : `io.spine:spine-rdbms` | `versionToPublish` |
| `gcloud-jvm` | library | gcar : `io.spine.gcloud:spine-datastore` | `versionToPublish` |
| `delivery` | library | github : `io.spine.delivery:spine-delivery-server` | `versionToPublish` |
| `BuildSpeed` | verify-only | — | — |

`documentation` is not on the graph: it is the documentation area of the
spine.io site, not part of the SDK build line.

## Maintenance

The relation is derived from `import io.spine.dependency.local.*` usages in
each repository's own build files (never the config-distributed `buildSrc/`,
whose files exist in every repository regardless of use), plus the manual
edges kept in `extra_edges()` in [`../cascade`](../cascade) for dependencies
wired through convention scripts. Regenerate after a topology change with:

```bash
./cascade graph
```

Cross-repository automation ([`rollout/rebuild.md`](rollout/rebuild.md))
consumes this file as its ordering contract and verifies it against a fresh
derivation before acting, so changes — including changes to the canonical
order — must land here, reviewed, first.

## Complete dependency list (machine-readable)

Every direct **declared** dependency (production, build, and test scope), one
`dependent dependency` pair per line — the left repository depends on
artifacts published by the right one. Both directions of the mutual pairs are
included; version-management references are excluded; the diagrams above are
renderings of this list.

```edges
BuildSpeed core-jvm-compiler
ProtoTap base-libraries
ProtoTap logging
ProtoTap testlib
ProtoTap tool-base
annotations testlib
base-libraries annotations
base-libraries logging
base-libraries reflect
base-libraries testlib
base-libraries tool-base
base-types base-libraries
base-types compiler
base-types core-jvm-compiler
base-types testlib
base-types validation
change base-libraries
change compiler
change core-jvm-compiler
change time
change validation
compiler ProtoTap
compiler base-libraries
compiler core-jvm
compiler core-jvm-compiler
compiler logging
compiler reflect
compiler testlib
compiler time
compiler tool-base
compiler validation
core-jvm base-libraries
core-jvm base-types
core-jvm change
core-jvm compiler
core-jvm core-jvm-compiler
core-jvm logging
core-jvm reflect
core-jvm testlib
core-jvm time
core-jvm validation
core-jvm-compiler ProtoTap
core-jvm-compiler annotations
core-jvm-compiler base-libraries
core-jvm-compiler compiler
core-jvm-compiler core-jvm
core-jvm-compiler logging
core-jvm-compiler reflect
core-jvm-compiler testlib
core-jvm-compiler time
core-jvm-compiler tool-base
core-jvm-compiler validation
delivery compiler
delivery core-jvm
delivery core-jvm-compiler
delivery logging
delivery testlib
delivery time
delivery validation
dokka-tools annotations
gcloud-jvm base-libraries
gcloud-jvm base-types
gcloud-jvm compiler
gcloud-jvm core-jvm
gcloud-jvm core-jvm-compiler
gcloud-jvm logging
gcloud-jvm testlib
gcloud-jvm validation
jdbc-storage compiler
jdbc-storage core-jvm
jdbc-storage core-jvm-compiler
jdbc-storage validation
logging annotations
logging reflect
logging testlib
money base-libraries
money compiler
money core-jvm-compiler
money logging
money testlib
money validation
reflect testlib
testlib logging
testlib tool-base
time ProtoTap
time base-libraries
time compiler
time core-jvm-compiler
time logging
time testlib
time tool-base
time validation
tool-base base-libraries
tool-base logging
tool-base testlib
validation ProtoTap
validation base-libraries
validation compiler
validation core-jvm-compiler
validation logging
validation testlib
validation time
validation tool-base
```
