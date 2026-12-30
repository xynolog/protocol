# Xynolog Protocol

**One protocol for knowledge work: any app, any worker, over a record you own.**

The cross-implementation contracts shared by the Xynolog SDKs, services,
CLI, Desktop app, and independent implementations.

[Media independence](contract/README.md#media-independence) lets a knowledge
base hold resources in their original formats and record annotations and
bindings separately from the source bytes.

The [xyno URI scheme draft](drafts/xyno-uri.md) proposes a link format and
a provisional IANA registration.

The [architecture overview](contract/README.md#separate-identity-interaction-representation-and-application-behavior)
explains how object identity, protocol interactions, content representations
and application behavior fit together.

## What is here

| Path | What it is |
| --- | --- |
| [`contract/`](contract/README.md) | Normative behavior and compatibility rules, in prose. |
| [`definitions/`](definitions/) | Normative machine-readable definitions, written as OCaml values: the gateway's and Archivist's OpenAPI documents, the launcher's control API, schemas, registries, configuration formats, language-neutral case tables, and each case of the conformance corpus, a module for each file the compiler prints. |
| [`compiler/`](compiler/README.md) | The compiler, in OCaml: it holds `definitions/` to Protocol's rules, types each table by the model its schema gives, and prints `specs/` and the conformance corpus from it. Consumers read Protocol through it. |
| [`specs/`](specs/README.md) | Where `make generate` prints `specs/src/`, a JSON file for each schema, OpenAPI file and table of `definitions/`, each OpenAPI document's bundle, `specs/openapi.json` and `specs/archivist.openapi.json`, and in `specs/lean/` the types that `lean/` reads. Protocol keeps only its README. |
| [`conformance/`](conformance/README.md) | Black-box suites that hold an implementation to Protocol, run by one OCaml program, `xynolog-conformance`, and the case files of the SDK and worker suites, which the compiler prints. |
| [`lean/`](lean/README.md) | Normative: what each event of the record changes, and which commands about a conversation the Archivist records, and what becomes of a request to the launcher's control API, in Lean, with what is proved of each. `contract/ARCHIVIST.md` and `contract/LAUNCHER-CONTROL.md` show them as they are there, so no reader needs Lean. |
| `build-tools/` | A Git submodule, [xynolog/build-tools](https://github.com/xynolog/build-tools): the OCaml toolchain's image, the container runtime's detection, and the scripts CI shares with the other repositories. |
| `scripts/` | `make-target.sh`, which runs each `make` target in the OCaml toolchain's container. |
| [`NOTICE`](NOTICE), [`HISTORY-MAP.md`](HISTORY-MAP.md) | Provenance and authorship, and how the history was extracted from its source. |

Only `contract/`, `definitions/`, and the rules and the control API's steps of
`lean/` are normative. Every JSON file of
`specs/` and every case file of the conformance corpus (`conformance/sdk`,
`conformance/worker`) is printed from `definitions/` by `make generate`.
Protocol keeps none of them: git ignores them, and `make validate` refuses
one that Protocol tracks.
Implementation code, SDK generators, launch commands and deployment
configuration live in the repositories that own them: sdk, images, cli and
desktop.

## Work in this repository

Clone it with its submodule, since every `make` target needs `build-tools/`:

```sh
git clone --recurse-submodules https://github.com/xynolog/protocol.git
```

Every target runs in a container, the OCaml toolchain's or Lean's, so the host
needs only a container runtime: `container`, `docker` or `podman`, the first
that responds, or the one `CONTAINER_RUNTIME` names.

| Target | What it does |
| --- | --- |
| `make validate` | The default, and what CI runs: builds and tests the compiler, holds Protocol as `definitions/` writes it with it (`xynolog-protocol check`), builds the OCaml conformance harness and runs its cases that need no store, then prints Protocol and refuses a file the printer writes that Protocol tracks or does not ignore, or that is outside the directories `make generate` clears, and last builds `lean/` and holds it to the print. |
| `make generate` | Removes what git ignores in `specs/`, `conformance/sdk` and `conformance/worker`, so no file an earlier print wrote outlives it, then writes each JSON file of `specs/src`, the bundles `specs/openapi.json` and `specs/archivist.openapi.json`, each case of the conformance corpus and the types in `specs/lean/` as the compiler's printer writes it of `definitions/` (`xynolog-protocol generate`), for whoever reads them. Git ignores them. |
| `make help` | Lists the targets and variables. |

To change Protocol, edit `definitions/`, `contract/` for prose, or `lean/` for
what an event of the record changes and what becomes of a request to the
control API. `make validate` checks it.
[`CONTRIBUTING.md`](CONTRIBUTING.md) says what a change carries.

## Use this repository

Consumers should pin a specific protocol revision. Do not build against the
moving `main` branch. The canonical consumer path is a Git submodule named
`protocol`, pinned to the commit that the consumer supports:

```sh
git submodule add https://github.com/xynolog/protocol.git protocol
git submodule update --init --recursive
```

The selected revision is part of the consumer's compatibility contract. Update
it deliberately, regenerate any owned output, and run that consumer's checks.

An OCaml consumer reads Protocol through the compiler's library, the dune
package `xynolog-protocol`, by vendoring the pinned submodule: sdk's
generator does this with `(vendored_dirs protocol)`. The library gives each
table a typed model derived from its schema, so a consumer restates none of
Protocol's shapes.

## Implement the protocol

1. Start with [`contract/README.md`](contract/README.md) and the relevant
   service or SDK surface.
2. Generate types and validators from `specs/src/`, as `make generate`
   prints it in your checkout of the pinned commit, or read Protocol through
   the compiler; do not maintain a second authoritative copy.
3. Run the language-neutral case tables in your implementation's own tests.
4. Run the applicable black-box suite with `xynolog-conformance` and an
   implementations manifest that names your build and driver commands.

The conformance kit does not contain Xynolog's process launch commands. Each
implementation repository owns its manifest and build setup. See
[`conformance/README.md`](conformance/README.md) for the manifest and each
suite's requirements.

## CI and provenance

CI runs `make validate`, in the OCaml toolchain's image from
`ghcr.io/xynolog/ci-build-tools` and Lean's from `ghcr.io/xynolog/ci-protocol`,
which a push to `main` publishes (`.github/workflows/ci-images.yml`). It
refuses a file that names a container image `ci-images.json` does not declare
(`build-tools/ci-images.py`), and scans every lockfile for advisories nobody
has judged (`build-tools/advisories.py`). Coverage reporting is not enabled:
the executable conformance suites exercise consumer processes and external
stores supplied by each implementation, so a protocol-only coverage percentage
would not represent implementation coverage.

See [`NOTICE`](NOTICE) for source provenance and authorship.
