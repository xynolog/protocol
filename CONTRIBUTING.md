# Contributing

Protocol changes affect independently released consumers. Keep one authoritative definition, in `definitions/` (or in `lean/`, for what an event of the record changes and what becomes of a request to the control API), update the relevant language-neutral cases with behavior changes, and link consumer implementation work to the exact protocol commit it supports.

## Change process

1. Describe the compatibility effect in the change.
2. Change the normative prose in `contract/`, and everything machine-readable in `definitions/`: Protocol written as OCaml values. What an event of the record changes, and what becomes of a request to the control API, are in [`lean/`](lean/README.md), and `contract/ARCHIVIST.md` and `contract/LAUNCHER-CONTROL.md` show them as they are there. The files of `specs/` and the case files of the conformance corpus are what `make generate` prints of `definitions/`; Protocol keeps none of them, and git ignores them.
3. Add or adjust case tables when behavior changes. A table states its cases; each consumer records which of its tests runs it.
4. Run `make validate`, which holds Protocol to its rules, prints it, and refuses a file the printer writes that Protocol tracks or does not ignore. The conformance integration suites require implementation manifests and isolated external services; run those from the consumer repositories that provide them.

Consumers must pin a specific Git revision as a `protocol/` submodule. No generated output or build should silently follow `main`.
